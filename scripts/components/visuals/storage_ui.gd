class_name StorageUI
extends Control

signal closed

var pixel_font: Font = preload("res://old_assets/Fonts/Silkscreen-Regular.ttf")

@export var _player_inventory: InventoryManager
@export var _storage_inventory: InventoryManager
var _is_open: bool = false

# Nós da Interface
var _overlay_bg: ColorRect
var _main_panel: PanelContainer
var _grid_player: GridContainer
var _grid_storage: GridContainer
var _storage_title_label: Label
var _info_label: Label

# Cache de slots para evitar queue_free() a cada transferência
var _player_slot_nodes: Array[Dictionary] = []
var _storage_slot_nodes: Array[Dictionary] = []

func _ready() -> void:
	print("[StorageUI] _ready iniciado em: ", get_path())
	add_to_group("storage_ui")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()

func _input(event: InputEvent) -> void:
	if not _is_open:
		return
		
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		print("[StorageUI] Input de fechar detectado.")
		close()
		get_viewport().set_input_as_handled()

## Abre a interface conectando os dois inventários
func open(player_inv: InventoryManager, storage_inv: InventoryManager, level: int) -> void:
	print("[StorageUI] open() recebido! player_inv: ", player_inv, " | storage_inv: ", storage_inv, " | level: ", level)
	if player_inv == null or storage_inv == null:
		print("[StorageUI] ERRO: Um dos inventários é null!")
		push_warning("StorageUI: Inventário inválido fornecido.")
		return

	_disconnect_signals()
	
	_player_inventory = player_inv
	_storage_inventory = storage_inv
	
	_player_inventory.inventory_updated.connect(_refresh_grids)
	_storage_inventory.inventory_updated.connect(_refresh_grids)
	
	_storage_title_label.text = "ARMAZÉM - NÍVEL %d (%d SLOTS)" % [level, _storage_inventory.max_slots]
	_info_label.text = "[Clique Esq]: Mover Tudo  |  [Clique Dir]: Mover 1 Unidade"
	
	print("[StorageUI] Criando pool de slots -> Player: ", _player_inventory.slots.size(), " | Storage: ", _storage_inventory.slots.size())
	_ensure_slot_pool(_grid_player, _player_slot_nodes, _player_inventory.slots.size(), true)
	_ensure_slot_pool(_grid_storage, _storage_slot_nodes, _storage_inventory.slots.size(), false)
	
	_is_open = true
	visible = true
	print("[StorageUI] Visibilidade definida para TRUE. Tamanho do painel: ", _main_panel.size, " | Posição: ", _main_panel.position)
	_refresh_grids()

func close() -> void:
	if not _is_open:
		return
		
	print("[StorageUI] close() executado.")
	_is_open = false
	visible = false
	_disconnect_signals()
	_player_inventory = null
	_storage_inventory = null
	closed.emit()

func _disconnect_signals() -> void:
	if _player_inventory != null and _player_inventory.inventory_updated.is_connected(_refresh_grids):
		_player_inventory.inventory_updated.disconnect(_refresh_grids)
	if _storage_inventory != null and _storage_inventory.inventory_updated.is_connected(_refresh_grids):
		_storage_inventory.inventory_updated.disconnect(_refresh_grids)

# ==============================================================================
# CONSTRUÇÃO E POOLING DA INTERFACE
# ==============================================================================

func _build_ui() -> void:
	_overlay_bg = ColorRect.new()
	_overlay_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_bg.color = Color(0.04, 0.05, 0.09, 0.72)
	_overlay_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_bg.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close()
	)
	add_child(_overlay_bg)
	
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_main_panel = PanelContainer.new()
	_main_panel.add_theme_stylebox_override("panel", _create_stylebox(Color("#151d28f5"), Color("#e8c170"), 2, 6))
	center.add_child(_main_panel)
	
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	_main_panel.add_child(margin)
	
	var vbox_root := VBoxContainer.new()
	vbox_root.add_theme_constant_override("separation", 12)
	margin.add_child(vbox_root)
	
	# Cabeçalho
	var hbox_top := HBoxContainer.new()
	vbox_root.add_child(hbox_top)
	
	var lbl_title := _create_label("ARMAZÉM DA PROPRIEDADE & INVENTÁRIO", 15, Color("#e8c170"))
	lbl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_top.add_child(lbl_title)
	
	var btn_close := Button.new()
	btn_close.text = "✖ Fechar [Esc]"
	if pixel_font:
		btn_close.add_theme_font_override("font", pixel_font)
	btn_close.add_theme_font_size_override("font_size", 12)
	btn_close.add_theme_stylebox_override("normal", _create_stylebox(Color("#341c27"), Color("#ad7757"), 2, 4))
	btn_close.pressed.connect(close)
	hbox_top.add_child(btn_close)
	
	var hbox_columns := HBoxContainer.new()
	hbox_columns.add_theme_constant_override("separation", 20)
	vbox_root.add_child(hbox_columns)
	
	# --- LADO ESQUERDO: INVENTÁRIO PESSOAL ---
	var card_inv := PanelContainer.new()
	card_inv.add_theme_stylebox_override("panel", _create_stylebox(Color("#202e37"), Color("#73bed3"), 2, 5))
	hbox_columns.add_child(card_inv)
	
	var m_inv := MarginContainer.new()
	m_inv.add_theme_constant_override("margin_left", 12)
	m_inv.add_theme_constant_override("margin_top", 10)
	m_inv.add_theme_constant_override("margin_right", 12)
	m_inv.add_theme_constant_override("margin_bottom", 10)
	card_inv.add_child(m_inv)
	
	var vb_inv := VBoxContainer.new()
	vb_inv.add_theme_constant_override("separation", 8)
	m_inv.add_child(vb_inv)
	vb_inv.add_child(_create_label("INVENTÁRIO PESSOAL", 13, Color("#73bed3")))
	
	_grid_player = GridContainer.new()
	_grid_player.columns = 2
	_grid_player.add_theme_constant_override("h_separation", 8)
	_grid_player.add_theme_constant_override("v_separation", 8)
	vb_inv.add_child(_grid_player)
	
	# --- LADO DIREITO: ARMAZÉM ---
	var card_arm := PanelContainer.new()
	card_arm.add_theme_stylebox_override("panel", _create_stylebox(Color("#341c27"), Color("#c09473"), 2, 5))
	hbox_columns.add_child(card_arm)
	
	var m_arm := MarginContainer.new()
	m_arm.add_theme_constant_override("margin_left", 12)
	m_arm.add_theme_constant_override("margin_top", 10)
	m_arm.add_theme_constant_override("margin_right", 12)
	m_arm.add_theme_constant_override("margin_bottom", 10)
	card_arm.add_child(m_arm)
	
	var vb_arm := VBoxContainer.new()
	vb_arm.add_theme_constant_override("separation", 8)
	m_arm.add_child(vb_arm)
	
	_storage_title_label = _create_label("ARMAZÉM", 13, Color("#e8c170"))
	vb_arm.add_child(_storage_title_label)
	
	_grid_storage = GridContainer.new()
	_grid_storage.columns = 10
	_grid_storage.add_theme_constant_override("h_separation", 8)
	_grid_storage.add_theme_constant_override("v_separation", 8)
	vb_arm.add_child(_grid_storage)
	
	_info_label = _create_label("[Clique Esq]: Mover Tudo  |  [Clique Dir]: Mover 1 Unidade", 12, Color("#a8ca58"))
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox_root.add_child(_info_label)

func _ensure_slot_pool(grid: GridContainer, pool: Array[Dictionary], target_count: int, is_player: bool) -> void:
	while pool.size() < target_count:
		var idx := pool.size()
		var slot_data := _create_slot_node(is_player, idx)
		grid.add_child(slot_data.panel)
		pool.append(slot_data)
		
	for i in range(pool.size()):
		pool[i].panel.visible = i < target_count

func _create_slot_node(is_from_player: bool, index: int) -> Dictionary:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(48, 48)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	var bg_color := Color("#172038") if is_from_player else Color("#4d2b32")
	var border_color := Color("#4f8fba") if is_from_player else Color("#7a4841")
	panel.add_theme_stylebox_override("panel", _create_stylebox(bg_color, border_color, 2, 4))
	
	var icon := TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(34, 34)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(icon)
	
	var lbl_qty := _create_label("", 11, Color("#ffffff"))
	lbl_qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_qty.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	lbl_qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(lbl_qty)
	
	var slot_info := {
		"panel": panel,
		"icon": icon,
		"qty_label": lbl_qty,
		"current_stack": null
	}
	
	panel.mouse_entered.connect(func() -> void:
		var st: ItemStackResource = slot_info.current_stack
		if st != null and st.item != null and st.amount > 0:
			_info_label.text = "%s (x%d) — [Clique Esq]: Mover Tudo | [Clique Dir]: Mover 1" % [st.item.display_name, st.amount]
	)
	
	panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			var st: ItemStackResource = slot_info.current_stack
			if st == null or st.item == null or st.amount <= 0:
				return
				
			var source_inv := _player_inventory if is_from_player else _storage_inventory
			var dest_inv := _storage_inventory if is_from_player else _player_inventory
			var move_qty := st.amount if ev.button_index == MOUSE_BUTTON_LEFT else (1 if ev.button_index == MOUSE_BUTTON_RIGHT else 0)
			
			if move_qty > 0:
				var ok := source_inv.transfer_slot_to(index, dest_inv, move_qty)
				print("[StorageUI] Transferência slot ", index, " qtd ", move_qty, " -> Sucesso: ", ok)
				if not ok:
					_info_label.text = "Espaço insuficiente no destino!"
	)
	
	return slot_info

func _refresh_grids() -> void:
	if not _is_open or _player_inventory == null or _storage_inventory == null:
		return
		
	for i in range(_player_inventory.slots.size()):
		_update_slot_visual(_player_slot_nodes[i], _player_inventory.slots[i])
		
	for i in range(_storage_inventory.slots.size()):
		_update_slot_visual(_storage_slot_nodes[i], _storage_inventory.slots[i])

func _update_slot_visual(slot_data: Dictionary, stack: ItemStackResource) -> void:
	slot_data.current_stack = stack
	var panel: PanelContainer = slot_data.panel
	var icon: TextureRect = slot_data.icon
	var lbl_qty: Label = slot_data.qty_label
	
	if stack != null and stack.item != null and stack.amount > 0:
		icon.texture = stack.item.icon
		icon.visible = true
		panel.tooltip_text = "%s (x%d)\nClique Esq: Mover tudo | Clique Dir: Mover 1" % [stack.item.display_name, stack.amount]
		
		if stack.amount > 1:
			lbl_qty.text = str(stack.amount)
			lbl_qty.visible = true
		else:
			lbl_qty.visible = false
	else:
		icon.texture = null
		icon.visible = false
		lbl_qty.visible = false
		panel.tooltip_text = ""

func _create_label(text_str: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text_str
	if pixel_font:
		lbl.add_theme_font_override("font", pixel_font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#10141f"))
	lbl.add_theme_constant_override("outline_size", 2)
	return lbl

func _create_stylebox(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb
