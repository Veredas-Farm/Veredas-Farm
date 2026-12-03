class_name FarmSoilLayer
extends TileMapLayer

@export var decor_layer: TileMapLayer
@export var camadas_bloqueio: Array[TileMapLayer] = []

const TILE_TERRA_ARADA: Vector2i = Vector2i(0, 7)
const TILE_TERRA_MOLHADA: Vector2i = Vector2i(0, 6)

func _ready() -> void:
	if decor_layer == null:
		decor_layer = get_tree().current_scene.find_child("DecorLayer", true, false) as TileMapLayer
	
	if GameManager != null and GameManager.has_signal("day_passed"):
		if not GameManager.day_passed.is_connected(_on_day_passed):
			GameManager.day_passed.connect(_on_day_passed)

func use_tool(item: ToolResource, _player: Node2D, world_pos: Vector2 = Vector2.ZERO) -> bool:
	if item == null:
		return false
	
	var tool_id := str(item.id).to_lower()
	
	if "enxada" in tool_id or "hoe" in tool_id:
		return _arar_solo(world_pos)
	elif "regador" in tool_id or "watering" in tool_id:
		return _regar_solo(world_pos)
	
	return false

func pode_plantar(world_pos: Vector2) -> bool:
	var cell := local_to_map(to_local(world_pos))
	var atlas_atual := get_cell_atlas_coords(cell)
	if atlas_atual != TILE_TERRA_ARADA and atlas_atual != TILE_TERRA_MOLHADA:
		return false
	return not _celula_ocupada_por_planta(cell)

func solo_esta_molhado(cell: Vector2i) -> bool:
	return get_cell_atlas_coords(cell) == TILE_TERRA_MOLHADA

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

func _celula_ocupada_por_planta(cell: Vector2i) -> bool:
	for node in get_tree().get_nodes_in_group("crops"):
		if node is CropEntity and node.cell_coords == cell:
			return true
	return false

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
	call_deferred("_secar_solo_do_dia")

func _secar_solo_do_dia() -> void:
	for cell in get_used_cells():
		if get_cell_atlas_coords(cell) == TILE_TERRA_MOLHADA:
			var src_id := get_cell_source_id(cell)
			set_cell(cell, src_id, TILE_TERRA_ARADA)

func collect_save_data() -> Dictionary:
	var dados_solo: Array[Dictionary] = []
	for cell in get_used_cells():
		var atlas := get_cell_atlas_coords(cell)
		if atlas == TILE_TERRA_ARADA or atlas == TILE_TERRA_MOLHADA:
			dados_solo.append({
				"x": cell.x,
				"y": cell.y,
				"source_id": get_cell_source_id(cell)
			})

	var dados_plantas: Array[Dictionary] = []
	for node in get_tree().get_nodes_in_group("crops"):
		if node is CropEntity and is_instance_valid(node) and not node.is_queued_for_deletion():
			dados_plantas.append(node.to_save_data())

	return {
		"soil": dados_solo,
		"crops": dados_plantas
	}

func restore_soil(saved_data: Variant) -> void:
	var saved_soil: Array = []
	var saved_crops: Array = []

	if typeof(saved_data) == TYPE_ARRAY:
		saved_soil = saved_data
	elif typeof(saved_data) == TYPE_DICTIONARY:
		saved_soil = saved_data.get("soil", [])
		saved_crops = saved_data.get("crops", [])

	for entry in saved_soil:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var cell := Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0)))
		var src_id := int(entry.get("source_id", 0))

		if decor_layer != null and decor_layer.get_cell_source_id(cell) != -1:
			decor_layer.erase_cell(cell)

		set_cell(cell, src_id, TILE_TERRA_ARADA)

	for node in get_tree().get_nodes_in_group("crops"):
		if is_instance_valid(node):
			node.queue_free()

	for entry in saved_crops:
		if typeof(entry) != TYPE_DICTIONARY:
			continue

		var crop_id := StringName(str(entry.get("crop_id", "")))
		var crop_res: CropResource = ResourceRegistry.get_crop(crop_id)
		if crop_res == null:
			push_warning("[FarmSoilLayer] CropResource não encontrado ao carregar save: " + str(crop_id))
			continue

		var scene_path := str(entry.get("scene", ""))
		var packed_scene: PackedScene = load(scene_path) if scene_path != "" and ResourceLoader.exists(scene_path) else crop_res.crop_scene
		if packed_scene == null:
			continue

		var crop := packed_scene.instantiate() as CropEntity
		if crop == null:
			continue

		var cell := Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0)))
		crop.global_position = to_global(map_to_local(cell))
		get_parent().add_child(crop)
		crop.setup(crop_res, cell, self)
		crop.load_save_data(entry)
