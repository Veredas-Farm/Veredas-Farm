extends Node

var _items_by_id: Dictionary = {}

func _ready() -> void:
	_load_resources_from_dir("res://data")

func _load_resources_from_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		push_warning("ResourceRegistry: Pasta não encontrada: " + path)
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()

	while file_name != "":
		if not file_name.begins_with("."):
			var full_path := path.path_join(file_name)
			if dir.current_is_dir():
				_load_resources_from_dir(full_path)
			elif file_name.ends_with(".tres") or file_name.ends_with(".res"):
				var res := load(full_path)
				if res is ItemResource and res.id != &"":
					_items_by_id[res.id] = res
		file_name = dir.get_next()

	dir.list_dir_end()

func get_item(id: StringName) -> ItemResource:
	return _items_by_id.get(id, null)
	
func get_world_node(node_id: StringName) -> WorldNodeResource:
	for res in DadosJogo.get_all_world_nodes():
		if res != null and res.id == node_id:
			return res
	return null
