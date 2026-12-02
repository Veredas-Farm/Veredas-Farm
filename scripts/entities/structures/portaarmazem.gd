extends Area2D

#const UITheme = preload("res://scripts/components/visuals/ui_theme.gd")

@export var storage_level: int = 1
@export var max_slots: int = 50

const DOOR_ANCHOR_POS := Vector2(-151.0, -432.0)
const PROMPT_WORLD_SCALE := Vector2(0.36, 0.36)

@onready var dica_label: Label = get_node_or_null("DicaInteracao")
@onready var armazem_inventory: InventoryManager = get_node_or_null("InventoryManager")

var jogador_proximo: bool = false
var _storage_ui: StorageUI = null

func _ready() -> void:
	add_to_group("storage")
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)

	if dica_label:
		dica_label.text = "[Ação] Abrir Armazém"
		_style_prompt_label()
		dica_label.visible = false

	if armazem_inventory == null:
		armazem_inventory = InventoryManager.new()
		armazem_inventory.name = "InventoryManager"
		armazem_inventory.max_slots = max_slots
		add_child(armazem_inventory)

func refresh_theme() -> void:
	if dica_label:
		_style_prompt_label()

func _style_prompt_label() -> void:
	UITheme.style_world_prompt_label(dica_label, 16)
	dica_label.z_index = 50
	dica_label.scale = PROMPT_WORLD_SCALE
	dica_label.reset_size()
	var min_sz := dica_label.get_combined_minimum_size()
	dica_label.position = Vector2(
		DOOR_ANCHOR_POS.x - (min_sz.x * PROMPT_WORLD_SCALE.x * 0.5),
		DOOR_ANCHOR_POS.y - (min_sz.y * PROMPT_WORLD_SCALE.y)
	)

func to_save_data() -> Dictionary:
	return {
		"level": storage_level,
		"items": armazem_inventory.to_save_data() if armazem_inventory else []
	}

func load_save_data(data: Dictionary) -> void:
	storage_level = int(data.get("level", storage_level))
	if armazem_inventory:
		armazem_inventory.load_save_data(data.get("items", []))

func _ao_entrar(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		jogador_proximo = true
		if dica_label:
			dica_label.visible = true

func _ao_sair(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		jogador_proximo = false
		if dica_label:
			dica_label.visible = false
		var ui := _get_storage_ui()
		if ui and ui.visible:
			ui.close()

func _unhandled_input(event: InputEvent) -> void:
	if not jogador_proximo:
		return

	if event.is_action_pressed("interact"):
		var ui := _get_storage_ui()
		if ui and not ui.visible:
			abrir_armazem()
			get_viewport().set_input_as_handled()

func interagir(_jogador: Node) -> void:
	abrir_armazem()

func abrir_armazem() -> void:
	var ui := _get_storage_ui()
	var player_inv := _get_player_inventory()

	if ui == null:
		push_warning("Armazém: Nenhum nó no grupo 'storage_ui' foi encontrado na cena.")
		return
	if player_inv == null or armazem_inventory == null:
		push_warning("Armazém: InventoryManager do jogador ou do armazém ausente.")
		return

	if dica_label:
		dica_label.visible = false

	ui.open(player_inv, armazem_inventory, storage_level)

func _get_storage_ui() -> StorageUI:
	if is_instance_valid(_storage_ui):
		return _storage_ui
	_storage_ui = get_tree().get_first_node_in_group("storage_ui") as StorageUI
	return _storage_ui

func _get_player_inventory() -> InventoryManager:
	if GameManager.inventory_manager != null:
		return GameManager.inventory_manager
	if GameManager.player != null:
		return GameManager.player.get_node_or_null("InventoryManager") as InventoryManager
	return null
