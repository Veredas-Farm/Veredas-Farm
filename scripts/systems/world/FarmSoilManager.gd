extends TileMapLayer

@export var decor_layer: TileMapLayer
@export var camadas_bloqueio: Array[TileMapLayer] = []

const TILE_TERRA_ARADA: Vector2i = Vector2i(0, 7)
const TILE_TERRA_MOLHADA: Vector2i = Vector2i(0, 6)
const CROP_ENTITY_SCENE: PackedScene = preload("res://scenes/crops/crop_entity.tscn")

var plantacoes_ativas: Dictionary = {} # Vector2i -> CropEntity

func _ready() -> void:
	if decor_layer == null:
		decor_layer = get_tree().current_scene.find_child("DecorLayer", true, false) as TileMapLayer
	
	if GameManager != null:
		if GameManager.has_signal("day_passed"):
			if not GameManager.day_passed.is_connected(_on_day_passed):
				GameManager.day_passed.connect(_on_day_passed)
		else:
			push_warning("TerrainLayer: GameManager não possui o sinal 'day_passed'!")

func use_tool(item: ToolResource, _player: Node2D, world_pos: Vector2 = Vector2.ZERO) -> bool:
	if item == null:
		return false
	
	var tool_id := str(item.id).to_lower()
	
	if "enxada" in tool_id or "hoe" in tool_id:
		return _arar_solo(world_pos)
	elif "regador" in tool_id or "watering" in tool_id:
		return _regar_solo(world_pos)
	
	return false

func plantar_semente(seed_item: SeedResource, world_pos: Vector2) -> bool:
	if seed_item == null or seed_item.crop_data == null:
		return false
	var cell := local_to_map(to_local(world_pos))
	var atlas_atual := get_cell_atlas_coords(cell)
	
	# Só permite plantar em terra arada (0, 7) ou terra molhada (0, 6)
	if atlas_atual != TILE_TERRA_ARADA and atlas_atual != TILE_TERRA_MOLHADA:
		return false
	
	# Não permite plantar onde já existe uma planta
	if plantacoes_ativas.has(cell) and is_instance_valid(plantacoes_ativas[cell]):
		return false
	
	var crop_instance := CROP_ENTITY_SCENE.instantiate() as CropEntity
	crop_instance.global_position = to_global(map_to_local(cell))
	get_parent().add_child(crop_instance)
	crop_instance.setup(seed_item.crop_data, cell, self)
	
	plantacoes_ativas[cell] = crop_instance
	return true

func remover_plantacao(cell: Vector2i) -> void:
	plantacoes_ativas.erase(cell)

func _arar_solo(world_pos: Vector2) -> bool:
	var cell := local_to_map(to_local(world_pos))
	var src_id := get_cell_source_id(cell)
	if src_id == -1:
		return false
	
	var tile_data := get_cell_tile_data(cell)
	if tile_data == null or str(tile_data.get_custom_data("type")).to_lower().strip_edges() != "grass":
		return false
	
	if _celula_bloqueada(cell):
		return false
	
	if decor_layer != null and decor_layer.get_cell_source_id(cell) != -1:
		decor_layer.erase_cell(cell)
	
	set_cell(cell, src_id, TILE_TERRA_ARADA)
	return true

func _regar_solo(world_pos: Vector2) -> bool:
	var cell := local_to_map(to_local(world_pos))
	var src_id := get_cell_source_id(cell)
	
	if src_id == -1 or get_cell_atlas_coords(cell) != TILE_TERRA_ARADA:
		return false
	
	set_cell(cell, src_id, TILE_TERRA_MOLHADA)
	return true

func _celula_bloqueada(cell: Vector2i) -> bool:
	for layer in camadas_bloqueio:
		if layer != null and layer.get_cell_source_id(cell) != -1:
			return true
	
	var centro_global := to_global(map_to_local(cell))
	var space_state := get_world_2d().direct_space_state
	
	var query := PhysicsPointQueryParameters2D.new()
	query.position = centro_global
	query.collide_with_areas = true
	query.collide_with_bodies = true
	
	for hit in space_state.intersect_point(query, 8):
		if not (hit["collider"] is CharacterBody2D):
			return true
	
	return false

func _on_day_passed(_day: int, _month: int, _season: GameEnums.SeasonType) -> void:
	print("TerrainLayer recebeu day_passed! Secando tiles...")
	for cell in get_used_cells():
		if get_cell_atlas_coords(cell) == TILE_TERRA_MOLHADA:
			var src_id := get_cell_source_id(cell)
			set_cell(cell, src_id, TILE_TERRA_ARADA)

func collect_save_data() -> Array[Dictionary]:
	var dados_solo: Array[Dictionary] = []
	for cell in get_used_cells():
		var atlas := get_cell_atlas_coords(cell)
		if atlas == TILE_TERRA_ARADA or atlas == TILE_TERRA_MOLHADA:
			dados_solo.append({
				"x": cell.x,
				"y": cell.y,
				"source_id": get_cell_source_id(cell)
			})
	return dados_solo

func restore_soil(saved_soil: Array) -> void:
	for entry in saved_soil:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var cell := Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0)))
		var src_id := int(entry.get("source_id", 0))
		
		if decor_layer != null and decor_layer.get_cell_source_id(cell) != -1:
			decor_layer.erase_cell(cell)
		
		set_cell(cell, src_id, TILE_TERRA_ARADA)
		
func collect_crops_save_data() -> Array[Dictionary]:
	var lista_crops: Array[Dictionary] = []
	for cell: Vector2i in plantacoes_ativas.keys():
		var crop_node: CropEntity = plantacoes_ativas[cell]
		if is_instance_valid(crop_node) and crop_node.crop_data != null:
			lista_crops.append(crop_node.to_save_data())
	return lista_crops

#func restore_crops(saved_crops: Array) -> void:
	## Limpa eventuais plantações antigas em memória
	#for crop_node in plantacoes_ativas.values():
		#if is_instance_valid(crop_node):
			#crop_node.queue_free()
	#plantacoes_ativas.clear()
	#
	#for entry in saved_crops:
		#if typeof(entry) != TYPE_DICTIONARY:
			#continue
		#var crop_id := StringName(entry.get("crop_id", ""))
		#var crop_res := ResourceRegistry.get_crop(crop_id)
		#if crop_res == null:
			#continue
		#
		#var cell := Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0)))
		#var crop_instance := CROP_ENTITY_SCENE.instantiate() as CropEntity
		#crop_instance.global_position = to_global(map_to_local(cell))
		#get_parent().add_child(crop_instance)
		#crop_instance.setup(crop_res, cell, self)
		#crop_instance.load_save_data(entry)
		#
		#plantacoes_ativas[cell] = crop_instance
