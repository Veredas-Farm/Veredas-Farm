class_name CropEntity
extends Node2D

const DROPPED_ITEM_SCENE: PackedScene = preload("res://scenes/itens/item_coletavel.tscn")
var crop_data = null
var cell_coords: Vector2i = Vector2i.ZERO
var current_stage: GameEnums.GrowthStage = GameEnums.GrowthStage.SEED
var days_in_current_stage: int = 0
var days_without_water: int = 0
var terrain_layer: TileMapLayer = null

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interact_area: Area2D = $Area2D

func _ready() -> void:
	add_to_group("crops")
	if GameManager != null and GameManager.has_signal("day_passed"):
		if not GameManager.day_passed.is_connected(_on_day_passed):
			GameManager.day_passed.connect(_on_day_passed)
	
	if crop_data != null:
		current_stage = crop_data.get_initial_stage()
	_atualizar_visual()

func setup(p_crop, p_cell: Vector2i, p_terrain: TileMapLayer) -> void:
	crop_data = p_crop
	cell_coords = p_cell
	terrain_layer = p_terrain
	if crop_data != null:
		current_stage = crop_data.get_initial_stage()
	days_in_current_stage = 0
	days_without_water = 0
	_atualizar_visual()

func _on_day_passed(_day: int, _month: int, _season: GameEnums.SeasonType) -> void:
	var is_raining := false # Conecte ao seu sistema de clima
	var current_temp := 25.0 # Conecte à sua temperatura atual
	advance_growth_day(is_raining, current_temp)

func _atualizar_visual() -> void:
	if sprite != null and sprite.sprite_frames != null and crop_data != null:
		var anim_name: StringName = crop_data.get_animation_for_stage(current_stage)
		if sprite.sprite_frames.has_animation(anim_name):
			sprite.play(anim_name)
		elif sprite.sprite_frames.has_animation(&"default"):
			sprite.play(&"default")

	if interact_area != null:
		var pode_interagir := current_stage in [GameEnums.GrowthStage.HARVESTABLE, GameEnums.GrowthStage.WILTED]
		interact_area.monitoring = pode_interagir
		interact_area.monitorable = pode_interagir
		for child in interact_area.get_children():
			if child is CollisionShape2D or child is CollisionPolygon2D:
				child.set_deferred("disabled", not pode_interagir)

func advance_growth_day(is_raining: bool, current_temp: float) -> void:
	if crop_data == null or current_stage == GameEnums.GrowthStage.WILTED:
		return
	
	var water_received: float = 0.0
	if is_raining or _solo_esta_molhado():
		water_received = crop_data.daily_water_requirement
		days_without_water = 0
	else:
		days_without_water += 1
		if days_without_water > crop_data.max_days_without_water:
			current_stage = GameEnums.GrowthStage.WILTED
			_atualizar_visual()
			return
	
	if current_stage == GameEnums.GrowthStage.HARVESTABLE:
		return
		
	if crop_data.can_grow_today(current_temp, water_received):
		days_in_current_stage += 1
		var duracao: int = crop_data.get_stage_duration(current_stage)
		if duracao > 0 and days_in_current_stage >= duracao:
			days_in_current_stage = 0
			current_stage = crop_data.get_next_stage(current_stage)
			_atualizar_visual()

func _solo_esta_molhado() -> bool:
	if terrain_layer == null or not terrain_layer.has_method("solo_esta_molhado"):
		return false
	return terrain_layer.solo_esta_molhado(cell_coords)

func interact(player: PlayerController) -> void:
	print ("[CropEntity] Interagindo com a planta")
	if crop_data == null:
		return
	if current_stage == GameEnums.GrowthStage.WILTED:
		print ("[CropEntity] Retirando planta murcha")
		queue_free()
		return
	if current_stage == GameEnums.GrowthStage.HARVESTABLE and crop_data.harvest_tool == GameEnums.ToolActionType.HAND:
		print ("[CropEntity] Tentando colher planta")
		_colher(player)

func use_tool(tool: ToolResource, player: PlayerController) -> void:
	if crop_data == null or tool == null:
		return
	if current_stage == GameEnums.GrowthStage.WILTED:
		queue_free()
		return
	if current_stage == GameEnums.GrowthStage.HARVESTABLE and tool.action_type == crop_data.harvest_tool:
		_colher(player)

func _colher(_player: PlayerController = null) -> void:
	if crop_data == null or DROPPED_ITEM_SCENE == null:
		return

	var resultados: Dictionary = crop_data.get_harvest_results()
	var container: Node = get_parent() if get_parent() != null else get_tree().current_scene
	var drop_index: int = 0

	for item_res: ItemResource in resultados.keys():
		if item_res == null:
			continue
		var qtd: int = int(resultados[item_res])
		if qtd <= 0:
			continue

		var drop := DROPPED_ITEM_SCENE.instantiate() as DroppedItem
		if drop == null:
			continue

		var angle := float(drop_index) * 2.1
		var dist := 0.0 if drop_index == 0 else 12.0
		drop.global_position = global_position + Vector2(cos(angle), sin(angle) * 0.6) * dist
		drop.setup(item_res, qtd)
		container.add_child(drop)
		drop_index += 1
		print("[CropEntity] ", item_res.display_name, " dropado (", qtd, ")")

	if crop_data.is_perennial:
		current_stage = crop_data.get_regrow_stage()
		days_in_current_stage = 0
		_atualizar_visual()
	else:
		queue_free()

func to_save_data() -> Dictionary:
	return {
		"crop_id": String(crop_data.id) if crop_data != null else "",
		"scene": scene_file_path,
		"x": cell_coords.x,
		"y": cell_coords.y,
		"stage": current_stage,
		"days_in_stage": days_in_current_stage,
		"days_without_water": days_without_water
	}

func load_save_data(data: Dictionary) -> void:
	var default_stage: GameEnums.GrowthStage = crop_data.get_initial_stage() if crop_data != null else GameEnums.GrowthStage.SEED
	current_stage = data.get("stage", default_stage) as GameEnums.GrowthStage
	days_in_current_stage = int(data.get("days_in_stage", 0))
	days_without_water = int(data.get("days_without_water", 0))
	_atualizar_visual()
