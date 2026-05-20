extends Node

const SAVE_PATH = "user://save_game.json"

@onready var _inventory = $HUD/InventoryUI

func _ready() -> void:	
	if not _inventory:
		print("CRITICAL ERROR: Inventory node path is incorret!")
		return
	
	if FileAccess.file_exists(SAVE_PATH):
		print("Save found! Loading...")
		load_game()
	else:
		print("No save found. Starting NEW WORLD")
		setup_new_world()

func setup_new_world() -> void:
	if _inventory:
		_inventory.set_slot_item(0, "hoe", "tools", 1)
		_inventory.set_slot_item(1, "watering_can", "tools", 1)
		_inventory.set_slot_item(2, "knife", "tools", 1)

func load_game() -> void:
	pass
