extends Node

var _items: Dictionary[StringName, ItemResource] = {}
var _crops: Dictionary[StringName, CropResource] = {}
var _world_nodes: Dictionary[StringName, WorldNodeResource] = {}
var _seasons: Dictionary[GameEnums.SeasonType, SeasonResource] = {}
var _weathers: Dictionary[StringName, WeatherEventResource] = {}

func _ready() -> void:
	_load_resources_from_dir("res://data")

func _load_resources_from_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		push_warning("ResourceRegistry: Folder not found: " + path)
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()

	while file_name != "":
		if not file_name.begins_with("."):
			if dir.current_is_dir():
				_load_resources_from_dir(path.path_join(file_name))
			else:
				var clean_name := file_name.trim_suffix(".remap")
				if clean_name.ends_with(".tres") or clean_name.ends_with(".res"):
					var full_path := path.path_join(clean_name)
					var res := load(full_path)
					_register_resource(res)
		file_name = dir.get_next()

	dir.list_dir_end()

func _register_resource(res: Resource) -> void:
	if res == null:
		return

	if res is ItemResource and res.id != &"":
		_items[res.id] = res
	elif res is CropResource and res.id != &"":
		_crops[res.id] = res
	elif res is WorldNodeResource and res.id != &"":
		_world_nodes[res.id] = res
	elif res is WeatherEventResource and res.id != &"":
		_weathers[res.id] = res
	elif res is SeasonResource:
		_seasons[res.season_type] = res

# =========================================================================
# PUBLIC QUERIES
# =========================================================================

func get_starting_items() -> Dictionary[StringName, int]:
	return {
		&"enxada": 1,
		&"regador": 1,
		&"machado": 1,
		&"picareta": 1,
		#&"foice": 1, # sem animação para o jogador
		&"facao": 1
	}

func get_item(id: StringName) -> ItemResource:
	return _items.get(id, null)

func get_all_items() -> Array[ItemResource]:
	var list: Array[ItemResource] = []
	for item in _items.values():
		list.append(item)
	return list

func get_crop(id: StringName) -> CropResource:
	return _crops.get(id, null)

func get_world_node(id: StringName) -> WorldNodeResource:
	return _world_nodes.get(id, null)

func get_all_world_nodes() -> Array[WorldNodeResource]:
	var list: Array[WorldNodeResource] = []
	for node_res in _world_nodes.values():
		list.append(node_res)
	return list

func get_season(type: GameEnums.SeasonType) -> SeasonResource:
	return _seasons.get(type, null)

func get_weather(id: StringName) -> WeatherEventResource:
	return _weathers.get(id, null)

func get_all_seasons() -> Dictionary[GameEnums.SeasonType, SeasonResource]:
	return _seasons
