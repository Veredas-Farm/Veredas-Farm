class_name CropEntity
extends Area2D

@export var crop_data: CropResource

var cell_coords: Vector2i = Vector2i.ZERO
var current_stage: GameEnums.GrowthStage = GameEnums.GrowthStage.SEED
var days_in_current_stage: int = 0
var days_without_water: int = 0
var terrain_layer: TileMapLayer = null

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("crops")
	if crop_data != null:
		current_stage = crop_data.get_initial_stage()
		_atualizar_visual()
	else:
		push_warning("Sem crop_data")

func setup(p_crop: CropResource, p_cell: Vector2i, p_terrain: TileMapLayer) -> void:
	crop_data = p_crop
	print(crop_data.sprite_position)
	cell_coords = p_cell
	terrain_layer = p_terrain
	current_stage = crop_data.get_initial_stage()
	days_in_current_stage = 0
	days_without_water = 0
	_atualizar_visual()

func _atualizar_visual() -> void:
	if sprite == null or crop_data == null or crop_data.spritesheet == null:
		return
	sprite.texture = crop_data.spritesheet
	sprite.hframes = maxi(crop_data.hframes, 1)
	sprite.centered = true
	sprite.offset = Vector2.ZERO
	sprite.position = crop_data.sprite_position
	#print(sprite.position)
	sprite.frame = crop_data.stage_frames.get(current_stage, 0)

func advance_growth_day(is_raining: bool, current_temp: float) -> void:
	if crop_data == null or current_stage == GameEnums.GrowthStage.WILTED:
		return
	if current_stage == GameEnums.GrowthStage.HARVESTABLE:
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
	
	if crop_data.can_grow_today(current_temp, water_received):
		days_in_current_stage += 1
		var duracao := crop_data.get_stage_duration(current_stage)
		if duracao > 0 and days_in_current_stage >= duracao:
			days_in_current_stage = 0
			current_stage = crop_data.get_next_stage(current_stage)
			_atualizar_visual()

func _solo_esta_molhado() -> bool:
	if terrain_layer == null:
		return false
	return terrain_layer.get_cell_atlas_coords(cell_coords) == Vector2i(0, 6)

func interact(player: PlayerController) -> void:
	if crop_data == null:
		return
	if current_stage == GameEnums.GrowthStage.WILTED:
		_liberar_celula()
		queue_free()
		return
	if current_stage == GameEnums.GrowthStage.HARVESTABLE and crop_data.harvest_tool == GameEnums.ToolActionType.HAND:
		_colher(player)

func use_tool(tool: ToolResource, player: PlayerController) -> void:
	if crop_data == null or tool == null:
		return
	if current_stage == GameEnums.GrowthStage.WILTED:
		_liberar_celula()
		queue_free()
		return
	if current_stage == GameEnums.GrowthStage.HARVESTABLE and tool.action_type == crop_data.harvest_tool:
		_colher(player)

func _colher(player: PlayerController) -> void:
	var resultados := crop_data.get_harvest_results()
	for item_res: ItemResource in resultados.keys():
		var qtd: int = resultados[item_res]
		if player != null and player.inventory != null:
			player.inventory.add_item(item_res, qtd)
	
	if crop_data.is_perennial:
		current_stage = crop_data.get_regrow_stage(current_stage)
		days_in_current_stage = 0
		_atualizar_visual()
	else:
		_liberar_celula()
		queue_free()

func _liberar_celula() -> void:
	if terrain_layer != null and terrain_layer.has_method("remover_plantacao"):
		terrain_layer.remover_plantacao(cell_coords)
		
func to_save_data() -> Dictionary:
	return {
		"crop_id": String(crop_data.id) if crop_data != null else "",
		"x": cell_coords.x,
		"y": cell_coords.y,
		"stage": current_stage,
		"days_in_stage": days_in_current_stage,
		"days_without_water": days_without_water
	}

func load_save_data(data: Dictionary) -> void:
	current_stage = data.get("stage", crop_data.get_initial_stage()) as GameEnums.GrowthStage
	days_in_current_stage = int(data.get("days_in_stage", 0))
	days_without_water = int(data.get("days_without_water", 0))
	_atualizar_visual()
