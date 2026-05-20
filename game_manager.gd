extends Node

const SAVE_PATH = "user://save_game.json"

@onready var _inventario = $HUD/InventoryUI

func _ready() -> void:	
	if not _inventario:
		print("ERRO CRÍTICO: O caminho para o nó do Inventário está errado!")
		return
	
	if FileAccess.file_exists(SAVE_PATH):
		print("Save encontrado! Carregando histórico...")
		load_game()
	else:
		print("Nenhum save encontrado. Iniciando NOVO MUNDO...")
		setup_new_world()

func setup_new_world() -> void:
	if _inventario:
		_inventario.set_slot_item(0, "hoe", "tools", 1)
		_inventario.set_slot_item(1, "watering_can", "tools", 1)
		_inventario.set_slot_item(2, "knife", "tools", 1)

func load_game() -> void:
	pass
