class_name StorageEntity
extends StaticBody2D

@export_group("Storage Settings")
@export var default_capacity: int = 50
@export var storage_ui: StorageUI
@export var storage_inventory: InventoryManager

var _player_inventory: InventoryManager

func _ready() -> void:
	if storage_inventory == null:
		push_warning("StorageEntity (%s): Filho 'InventoryManager' não encontrado na cena. Criando instância dinâmica." % name)
		storage_inventory = InventoryManager.new()
		storage_inventory.name = "InventoryManager"
		add_child(storage_inventory)
	
	storage_inventory.max_slots = default_capacity
	if storage_inventory.slots.size() != default_capacity:
		storage_inventory.slots.resize(default_capacity)

	if storage_ui == null:
		storage_ui = get_tree().get_first_node_in_group("storage_ui") as StorageUI
		if storage_ui == null:
			storage_ui = StorageUI.new()
			storage_ui.name = "storage_ui"
			add_child(storage_ui)

## Chamado diretamente pelo PlayerController ao interagir com o Shed
func interact(player: Node) -> void:
	if player == null:
		push_error("StorageEntity (%s): interact() chamado com referência de player nula." % name)
		return
	
	if storage_inventory == null:
		push_error("StorageEntity (%s): Impossível abrir o armazém — nenhum nó no grupo do tipo StorageInventory foi encontrado na árvore." % name)
		return

	_player_inventory = player.get_node_or_null("InventoryManager") as InventoryManager
	if _player_inventory == null:
		push_error("StorageEntity (%s): Nó 'InventoryManager' não encontrado como filho de '%s'." % [name, player.name])
		return

	open_storage()

func open_storage() -> void:
	if storage_ui == null:
		push_error("StorageEntity (%s): Impossível abrir o armazém — nenhum nó no grupo 'storage_ui' foi encontrado na árvore." % name)
		return

	if _player_inventory == null or storage_inventory == null:
		push_error("StorageEntity (%s): Inventário do jogador ou do armazém está nulo ao tentar abrir." % name)
		return

	storage_ui.open(_player_inventory, storage_inventory, 1)
