class_name WorldGenerator
extends Node2D

@export_group("Spawn Bounds & Spacing")
@export var grass_safe_radius: float = 100.0
@export var water_search_radius: float = 10.0
@export var min_bounds: Vector2 = Vector2(-3000, -3000)
@export var max_bounds: Vector2 = Vector2(3000, 3000)
@export var structure_safe_radius: float = 150.0
@export var fence_safe_radius: float = 50.0
@export var min_node_distance: float = 20.0
@export var valid_ground_type: String = "grass"
@export var water_ground_type: String = "water"

@onready var terrain_layer: TileMapLayer = $MapLayers/TerrainLayer
@onready var fence_layer: TileMapLayer = $MapLayers/FenceLayer
@onready var flora_container: Node2D = $Flora
@onready var structures_container: Node2D = $Structures

@onready var ciclo_dia_noite: CicloDiaNoite = $CicloDiaNoite
@onready var player: PlayerController = $Player
@onready var weather_system: WeatherSystem = $WeatherSystem

const BURITI_IDS: Array[StringName] = [&"buritizeiro1", &"buritizeiro2"]
const GRID_CELL_SIZE: float = 150.0 # Deve ser >= ao maior raio (structure_safe_radius)

var spawn_catalog: Array[WorldNodeResource] = []
var _scene_cache: Dictionary = {}

# Spatial Hash Grid: Dictionary[Vector2i, Array[Dictionary]]
# Cada entrada guarda { "pos": Vector2, "radius": float }
var _spatial_grid: Dictionary = {}

func _ready() -> void:
	spawn_catalog = ResourceRegistry.get_all_world_nodes()
	GameManager.register_world_systems(
		ciclo_dia_noite,
		weather_system,
		player,
		self
	)

func generate_new_world() -> void:
	_clear_existing_nodes()
	_collect_protected_positions()

	for resource in spawn_catalog:
		if not resource or not resource.scene:
			continue
		if resource.spawns_in_cluster:
			_spawn_clusters(resource)
		else:
			_spawn_scattered(resource)
			
	get_tree().call_group("flora", "new_day", 1)

func _get_cached_scene(scene_path: String) -> PackedScene:
	if scene_path == "":
		return null
	if not _scene_cache.has(scene_path):
		_scene_cache[scene_path] = load(scene_path) as PackedScene if ResourceLoader.exists(scene_path) else null
	return _scene_cache[scene_path]

func collect_save_data() -> Array[Dictionary]:
	var saved_nodes: Array[Dictionary] = []
	for child in flora_container.get_children():
		if not is_instance_valid(child) or child.is_queued_for_deletion():
			continue
		if child is WorldNodeEntity:
			var dados: Dictionary = child.to_save_data()
			if not dados.has("scene") or dados["scene"] == "":
				dados["scene"] = child.scene_file_path
			if dados.get("scene", "") != "":
				saved_nodes.append(dados)
	return saved_nodes

func restore_world(saved_nodes: Array) -> void:
	_clear_existing_nodes()

	var res_by_id: Dictionary = {}
	for res in spawn_catalog:
		if res != null and res.id != &"":
			res_by_id[res.id] = res

	for entry in saved_nodes:
		if typeof(entry) != TYPE_DICTIONARY:
			continue

		var node_id := StringName(entry.get("id", ""))
		var resource: WorldNodeResource = res_by_id.get(node_id, null)
		
		var scene_path: String = entry.get("scene", "")
		var packed_scene: PackedScene = resource.scene if (resource and resource.scene) else _get_cached_scene(scene_path)
		
		if packed_scene == null:
			continue

		var instance := packed_scene.instantiate()
		if instance is WorldNodeEntity:
			instance.node_data = resource
			instance.load_save_data(entry)
		elif instance is Node2D:
			instance.global_position = Vector2(entry.get("x", 0.0), entry.get("y", 0.0))

		flora_container.add_child(instance)
		if instance is Node2D:
			_register_obstacle(instance.global_position, min_node_distance)

func _clear_existing_nodes() -> void:
	_spatial_grid.clear()
	for child in flora_container.get_children():
		child.queue_free()

# =========================================================================
# SPATIAL HASH GRID (Busca Espacial Rápida)
# =========================================================================

func _world_to_grid(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / GRID_CELL_SIZE), floori(pos.y / GRID_CELL_SIZE))

func _register_obstacle(pos: Vector2, radius: float) -> void:
	var cell := _world_to_grid(pos)
	if not _spatial_grid.has(cell):
		_spatial_grid[cell] = []
	_spatial_grid[cell].append({ "pos": pos, "radius": radius })

func _is_space_free(pos: Vector2) -> bool:
	var center_cell := _world_to_grid(pos)
	
	# Verifica apenas a célula atual e as 8 vizinhas (3x3)
	for x in range(-1, 2):
		for y in range(-1, 2):
			var neighbor_cell := center_cell + Vector2i(x, y)
			if not _spatial_grid.has(neighbor_cell):
				continue
			for item in _spatial_grid[neighbor_cell]:
				# distance_squared_to evita raiz quadrada (muito mais rápido)
				var min_dist: float = item["radius"]
				if pos.distance_squared_to(item["pos"]) < (min_dist * min_dist):
					return false
	return true

func _collect_protected_positions() -> void:
	if structures_container:
		for struct in structures_container.get_children():
			if struct is Node2D:
				_register_obstacle(struct.global_position, structure_safe_radius)

	if fence_layer:
		for cell in fence_layer.get_used_cells():
			var fence_pos := fence_layer.to_global(fence_layer.map_to_local(cell))
			_register_obstacle(fence_pos, fence_safe_radius)

# =========================================================================
# SPAWN LOGIC
# =========================================================================

func _spawn_clusters(resource: WorldNodeResource) -> void:
	for c in range(resource.spawn_count):
		var center := _find_valid_position(resource)
		if center == Vector2.INF:
			continue

		for i in range(resource.items_per_cluster):
			var offset := Vector2(randf_range(-64.0, 64.0), randf_range(-64.0, 64.0))
			var candidate := center + offset
			if _is_valid_position(candidate, resource):
				_instantiate_node(resource, candidate)

func _spawn_scattered(resource: WorldNodeResource) -> void:
	var spawned := 0
	var attempts := 0
	var max_attempts := resource.spawn_count * 15

	while spawned < resource.spawn_count and attempts < max_attempts:
		attempts += 1
		var candidate := Vector2(
			randf_range(min_bounds.x, max_bounds.x),
			randf_range(min_bounds.y, max_bounds.y)
		)
		if _is_valid_position(candidate, resource):
			_instantiate_node(resource, candidate)
			spawned += 1

func _instantiate_node(resource: WorldNodeResource, pos: Vector2) -> void:
	var instance := resource.scene.instantiate()
	if instance is Node2D:
		instance.global_position = pos
	if instance is WorldNodeEntity:
		instance.node_data = resource

	flora_container.add_child(instance)
	_register_obstacle(pos, min_node_distance)

func _find_valid_position(resource: WorldNodeResource) -> Vector2:
	var max_tries := 150
	for t in range(max_tries):
		var candidate := Vector2(
			randf_range(min_bounds.x, max_bounds.x),
			randf_range(min_bounds.y, max_bounds.y)
		)
		if _is_valid_position(candidate, resource):
			return candidate
	return Vector2.INF

func _is_valid_position(pos: Vector2, resource: WorldNodeResource) -> bool:
	if pos.x < min_bounds.x or pos.x > max_bounds.x or pos.y < min_bounds.y or pos.y > max_bounds.y:
		return false

	# 1. Checa distância de cercas, estruturas e outras plantas em O(1)
	if not _is_space_free(pos):
		return false

	# 2. Checa o terreno (água para buritis, grama para o resto)
	if resource.id in BURITI_IDS:
		return _check_terrain_area(pos, water_search_radius, water_ground_type, false)
	else:
		return _check_terrain_area(pos, grass_safe_radius, valid_ground_type, true)

func _check_terrain_area(pos: Vector2, radius: float, expected_type: String, require_all: bool) -> bool:
	if terrain_layer == null:
		return require_all

	var sample_offsets: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(radius, 0),
		Vector2(-radius, 0),
		Vector2(0, radius * 0.5),
		Vector2(0, -radius * 0.5),
		Vector2(radius * 0.707, radius * 0.707),
		Vector2(-radius * 0.707, radius * 0.707),
		Vector2(radius * 0.707, -radius * 0.707),
		Vector2(-radius * 0.707, -radius * 0.707)
	]

	for offset in sample_offsets:
		var cell := terrain_layer.local_to_map(terrain_layer.to_local(pos + offset))
		var matches := _is_cell_type(cell, expected_type)
		
		if require_all and not matches:
			return false
		if not require_all and matches:
			return true

	return require_all

func _is_cell_type(cell: Vector2i, expected_type: String) -> bool:
	var tile_data := terrain_layer.get_cell_tile_data(cell)
	if tile_data == null:
		return false
	return str(tile_data.get_custom_data("type")).to_lower().strip_edges() == expected_type
