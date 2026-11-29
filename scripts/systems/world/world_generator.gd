class_name WorldGenerator
extends Node2D

@export_group("Spawn Bounds & Spacing")
@export var grass_safe_radius: float = 100.0
@export var min_bounds: Vector2 = Vector2(-3000, -3000)
@export var max_bounds: Vector2 = Vector2(3000, 3000)
@export var structure_safe_radius: float = 150.0
@export var buriti_safe_radius: float = 100.0
@export var fence_safe_radius: float = 50.0
@export var min_node_distance: float = 28.0
@export var valid_ground_type: String = "grass"

@onready var terrain_layer: TileMapLayer = $MapLayers/TerrainLayer
@onready var fence_layer: TileMapLayer = $MapLayers/FenceLayer
@onready var buritis_layer: TileMapLayer = $MapLayers/Buritis
@onready var flora_container: Node2D = $Flora
@onready var structures_container: Node2D = $Structures

@onready var ciclo_dia_noite: CicloDiaNoite = $CicloDiaNoite
@onready var player: PlayerController = $Player
# Ajuste os caminhos abaixo conforme o nome exato dos nós na sua cena jogo.tscn:
@onready var weather_system: WeatherSystem = $WeatherSystem

var spawn_catalog: Array[WorldNodeResource] = []
var _structure_positions: Array[Vector2] = []
var _buriti_positions: Array[Vector2] = []
var _fence_positions: Array[Vector2] = []
var _occupied_positions: Array[Vector2] = []

func _ready() -> void:
	print ("Jogo iniciado!")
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

var _scene_cache: Dictionary = {}

func _get_cached_scene(scene_path: String) -> PackedScene:
	if scene_path == "":
		return null
	if not _scene_cache.has(scene_path):
		_scene_cache[scene_path] = load(scene_path)
	return _scene_cache[scene_path]

func collect_save_data() -> Array[Dictionary]:
	var saved_nodes: Array[Dictionary] = []
	for child in flora_container.get_children():
		if not is_instance_valid(child) or child.is_queued_for_deletion():
			continue
		if child is WorldNodeEntity:
			var dados: Dictionary = child.to_save_data()
			# Garante que o caminho da cena esteja salvo para carregamento instantâneo
			if not dados.has("scene") or dados["scene"] == "":
				dados["scene"] = child.scene_file_path
			if dados.get("scene", "") != "":
				saved_nodes.append(dados)
	return saved_nodes

func restore_world(saved_nodes: Array) -> void:
	_clear_existing_nodes()
	_occupied_positions.clear()

	# Mapeia id -> resource uma única vez (O(1) em vez de buscar toda hora)
	var res_by_id: Dictionary = {}
	for res in spawn_catalog:
		if res != null and res.id != &"":
			res_by_id[res.id] = res

	for entry in saved_nodes:
		if typeof(entry) != TYPE_DICTIONARY:
			continue

		var node_id := StringName(entry.get("id", ""))
		var resource: WorldNodeResource = res_by_id.get(node_id, null)
		
		# Pega a cena direto do JSON ou do resource em cache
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
			_occupied_positions.append(instance.global_position)

func _clear_existing_nodes() -> void:
	_occupied_positions.clear()
	for child in flora_container.get_children():
		child.queue_free()

func _collect_protected_positions() -> void:
	_structure_positions.clear()
	_buriti_positions.clear()
	_fence_positions.clear()

	if structures_container:
		for struct in structures_container.get_children():
			if struct is Node2D:
				_structure_positions.append(struct.global_position)

	if buritis_layer:
		for cell in buritis_layer.get_used_cells():
			_buriti_positions.append(buritis_layer.to_global(buritis_layer.map_to_local(cell)))

	if fence_layer:
		for cell in fence_layer.get_used_cells():
			_fence_positions.append(fence_layer.to_global(fence_layer.map_to_local(cell)))

func _spawn_clusters(resource: WorldNodeResource) -> void:
	for c in range(resource.spawn_count):
		var center := _find_valid_position()
		if center == Vector2.INF:
			continue

		for i in range(resource.items_per_cluster):
			var offset := Vector2(randf_range(-64.0, 64.0), randf_range(-64.0, 64.0))
			var candidate := center + offset
			if _is_valid_position(candidate):
				_instantiate_node(resource, candidate)

func _spawn_scattered(resource: WorldNodeResource) -> void:
	var spawned := 0
	var attempts := 0
	var max_attempts := resource.spawn_count * 10

	while spawned < resource.spawn_count and attempts < max_attempts:
		attempts += 1
		var candidate := Vector2(
			randf_range(min_bounds.x, max_bounds.x),
			randf_range(min_bounds.y, max_bounds.y)
		)
		if _is_valid_position(candidate):
			_instantiate_node(resource, candidate)
			spawned += 1

func _instantiate_node(resource: WorldNodeResource, pos: Vector2) -> void:
	var instance := resource.scene.instantiate()
	if instance is Node2D:
		instance.global_position = pos
	if instance is WorldNodeEntity:
		instance.node_data = resource

	flora_container.add_child(instance)
	_occupied_positions.append(pos)

func _find_valid_position() -> Vector2:
	for t in range(100):
		var candidate := Vector2(
			randf_range(min_bounds.x, max_bounds.x),
			randf_range(min_bounds.y, max_bounds.y)
		)
		if _is_valid_position(candidate):
			return candidate
	return Vector2.INF

func _is_valid_position(pos: Vector2) -> bool:
	if pos.x < min_bounds.x or pos.x > max_bounds.x or pos.y < min_bounds.y or pos.y > max_bounds.y:
		return false

	if not _is_grass_area(pos, grass_safe_radius):
		return false

	for fence_pos in _fence_positions:
		if pos.distance_to(fence_pos) < fence_safe_radius:
			return false

	for buriti_pos in _buriti_positions:
		if pos.distance_to(buriti_pos) < buriti_safe_radius:
			return false

	for struct_pos in _structure_positions:
		if pos.distance_to(struct_pos) < structure_safe_radius:
			return false

	for occupied_pos in _occupied_positions:
		if pos.distance_to(occupied_pos) < min_node_distance:
			return false

	return true

func _is_grass_area(pos: Vector2, radius: float) -> bool:
	if terrain_layer == null:
		return true

	var offsets: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(radius, 0),
		Vector2(-radius, 0),
		Vector2(0, radius * 0.5),
		Vector2(0, -radius * 0.5)
	]
	for offset in offsets:
		var cell := terrain_layer.local_to_map(terrain_layer.to_local(pos + offset))
		if not _is_cell_grass(cell):
			return false
	return true

func _is_cell_grass(cell: Vector2i) -> bool:
	var tile_data := terrain_layer.get_cell_tile_data(cell)
	if tile_data == null:
		return false
	return str(tile_data.get_custom_data("type")).to_lower().strip_edges() == valid_ground_type
