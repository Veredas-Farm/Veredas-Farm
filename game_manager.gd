extends Node

const SAVE_PATH = "user://veredasFarm.json"

@onready var _inventory = $HUD/InventoryUI
@onready var _generator = $BaseInicial/GeradorDeMundo
@onready var _tilemap = $BaseInicial

func _ready() -> void:	
	if not _inventory:
		print("CRITICAL ERROR: Inventory node path is incorrect!")
		return
		
	if not _generator:
		print ("CRITICAL ERROR: Generator node path is incorrect!")
		return
	
	if FileAccess.file_exists(SAVE_PATH):
		print("Save found! Loading...")
		load_game()
	else:
		print("No save found. Starting NEW WORLD")
		setup_new_world()
		
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_P:
		save_game()

func setup_new_world() -> void:
	if _inventory:
		_inventory.set_slot_item(0, "hoe", "tools", 1)
		_inventory.set_slot_item(1, "watering_can", "tools", 1)
		_inventory.set_slot_item(2, "knife", "tools", 1)
		
	_generator.world_seed = randi()
	_generator.generate_base_world()
	print("New world generated with seed: ", _generator.world_seed)

func save_game() -> void:
	if not _generator or not _tilemap or not _inventory: return
	
	var map_modifications = _collect_map_modifications()
	var inventory_data = _inventory.get_inventory_data()
	var save_data = {
		"world_seed": _generator.world_seed,
		"map_modifications": map_modifications,
		"inventory": inventory_data
	}
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		var json_string = JSON.stringify(save_data, "\t")
		file.store_string(json_string)
		file.close()
		print ("Game saved!")
	else:
		print ("Error: Could not create save file")

func load_game() -> void:
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
		
	var json_string = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	if json.parse(json_string) != OK:
		print("Error parsing save file")
		return
		
	var data = json.get_data()
	_generator.world_seed = data["world_seed"]
	_generator.generate_base_world()
	
	if data.has("map_modifications") and data["map_modifications"] != null:
		var mods = data["map_modifications"]
		for cell_key in mods:
			var coords_array = cell_key.split(",")
			var grid_pos = Vector2i(int(coords_array[0]), int(coords_array[1]))
			var saved_tile_vector = Vector2i(mods[cell_key]["x"], mods[cell_key]["y"])
			_tilemap.set_cell(grid_pos, 1, saved_tile_vector)

	if data.has("inventory") and _inventory:
		_inventory.load_inventory_data(data["inventory"])

func _collect_map_modifications():
	var mod = {}
	var w = _generator.map_width
	var h = _generator.map_height
	
	for x in range (-1 * w, w):
		for y in range(-1 * h, h):
			var grid_pos = Vector2i(x, y)
			var cur_tile = _tilemap.get_cell_atlas_coords(grid_pos)
			var original_tile = _generator.get_original_tile_coords(grid_pos)
			if cur_tile != original_tile:
				var cell_key = str(x) + "," + str(y)
				mod[cell_key] = {
					"x": cur_tile.x,
					"y": cur_tile.y
				}
	return mod
