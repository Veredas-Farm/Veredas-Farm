class_name StorageUI
extends Control

#const UITheme = preload("res://scripts/components/visuals/ui_theme.gd")

signal closed

@export var _player_inventory: InventoryManager
@export var _storage_inventory: InventoryManager
var _is_open: bool = false

# Nós da Interface
var _overlay_bg: ColorRect
var _main_panel: PanelContainer
var _hbox_columns: BoxContainer
var _columns_scroll: ScrollContainer
var _card_inv: PanelContainer
var _card_arm: PanelContainer
var _btn_close: Button
var _grid_player: GridContainer
var _grid_storage: GridContainer
var _storage_title_label: Label
var _info_label: Label
var _title_label: Label
var _player_title_label: Label

# Estilos compartilhados de slot
var _slot_normal_style: StyleBox
var _slot_hover_style: StyleBox

# Cache de slots para evitar queue_free() a cada transferência
var _player_slot_nodes: Array[Dictionary] = []
var _storage_slot_nodes: Array[Dictionary] = []

func _ready() -> void:
	add_to_group("storage_ui")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_update_responsive_layout):
		get_viewport().size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()

func _input(event: InputEvent) -> void:
	if not _is_open:
		return

	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

## Abre a interface conectando os dois inventários
func open(player_inv: InventoryManager, storage_inv: InventoryManager, level: int) -> void:
	if player_inv == null or storage_inv == null:
		push_warning("StorageUI: Inventário inválido fornecido.")
		return

	_disconnect_signals()

	_player_inventory = player_inv
	_storage_inventory = storage_inv

	_player_inventory.inventory_updated.connect(_refresh_grids)
	_storage_inventory.inventory_updated.connect(_refresh_grids)

	_storage_title_label.text = "ARMAZÉM — NÍVEL %d (%d SLOTS)" % [level, _storage_inventory.max_slots]
	_info_label.text = "[Clique Esq]: Mover Tudo  |  [Clique Dir]: Mover 1 Unidade"

	_ensure_slot_pool(_grid_player, _player_slot_nodes, _player_inventory.slots.size(), true)
	_ensure_slot_pool(_grid_storage, _storage_slot_nodes, _storage_inventory.slots.size(), false)

	_is_open = true
	visible = true
	_update_responsive_layout()
	_refresh_grids()

func close() -> void:
	if not _is_open:
		return

	_is_open = false
	visible = false
	_disconnect_signals()
	_player_inventory = null
	_storage_inventory = null
	closed.emit()

func refresh_theme() -> void:
	_slot_normal_style = UITheme.make_slot_style(false, false, Vector4i(9, 8, 9, 8))
	_slot_hover_style = UITheme.make_slot_style(false, true, Vector4i(9, 8, 9, 8))
	if _main_panel != null:
		UITheme.style_panel(_main_panel, &"wood", Vector4i(24, 16, 24, 16))
	if _card_inv != null:
		UITheme.style_panel(_card_inv, &"card", Vector4i(8, 8, 8, 8))
	if _card_arm != null:
		UITheme.style_panel(_card_arm, &"card", Vector4i(8, 8, 8, 8))
	if _btn_close != null:
		var close_icon := UITheme.get_texture(&"icon_close")
		_btn_close.icon = close_icon
		_btn_close.text = "Fechar [Esc]" if close_icon != null else "X Fechar [Esc]"
		UITheme.apply_button_theme(_btn_close, &"buriti", 15, Vector4i(22, 15, 22, 15), Color.WHITE, 16, true)
	if _title_label != null:
		UITheme.style_label(_title_label, 18, UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	if _player_title_label != null:
		UITheme.style_label(_player_title_label, 16, UITheme.COLOR_WATER, 1, UITheme.COLOR_INK, true)
	if _storage_title_label != null:
		UITheme.style_label(_storage_title_label, 16, UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	if _info_label != null:
		UITheme.style_label(_info_label, 16, UITheme.COLOR_LEAF, 1, UITheme.COLOR_INK, false)
	for slot_data in _player_slot_nodes:
		slot_data.panel.add_theme_stylebox_override("panel", _slot_normal_style)
		UITheme.style_label(slot_data.qty_label, 13, Color.WHITE, 1, UITheme.COLOR_INK, true)
	for slot_data in _storage_slot_nodes:
		slot_data.panel.add_theme_stylebox_override("panel", _slot_normal_style)
		UITheme.style_label(slot_data.qty_label, 13, Color.WHITE, 1, UITheme.COLOR_INK, true)

func _disconnect_signals() -> void:
	if _player_inventory != null and _player_inventory.inventory_updated.is_connected(_refresh_grids):
		_player_inventory.inventory_updated.disconnect(_refresh_grids)
	if _storage_inventory != null and _storage_inventory.inventory_updated.is_connected(_refresh_grids):
		_storage_inventory.inventory_updated.disconnect(_refresh_grids)

# ==============================================================================
# CONSTRUÇÃO E POOLING DA INTERFACE
# ==============================================================================

func _build_ui() -> void:
	_slot_normal_style = UITheme.make_slot_style(false, false, Vector4i(9, 8, 9, 8))
	_slot_hover_style = UITheme.make_slot_style(false, true, Vector4i(9, 8, 9, 8))

	_overlay_bg = ColorRect.new()
	_overlay_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_bg.color = UITheme.COLOR_OVERLAY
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
	UITheme.style_panel(_main_panel, &"wood", Vector4i(24, 16, 24, 16))
	center.add_child(_main_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 14)
	_main_panel.add_child(margin)

	var vbox_root := VBoxContainer.new()
	vbox_root.add_theme_constant_override("separation", 12)
	margin.add_child(vbox_root)

	# Cabeçalho (com margem extra nas pontas para não colidir com os cantos de escama de buriti)
	var hbox_top := HBoxContainer.new()
	hbox_top.add_theme_constant_override("separation", 16)
	vbox_root.add_child(hbox_top)

	_title_label = UITheme.create_label("ARMAZÉM DA PROPRIEDADE & INVENTÁRIO", 18, UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hbox_top.add_child(_title_label)

	var close_icon := UITheme.get_texture(&"icon_close")
	var close_txt := "Fechar [Esc]" if close_icon != null else "X Fechar [Esc]"
	_btn_close = UITheme.create_button(close_txt, &"buriti", 15, close_icon, Color.WHITE, 16, true)
	_btn_close.pressed.connect(close)
	hbox_top.add_child(_btn_close)

	_columns_scroll = ScrollContainer.new()
	_columns_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_columns_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_columns_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columns_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox_root.add_child(_columns_scroll)

	_hbox_columns = BoxContainer.new()
	_hbox_columns.vertical = false
	_hbox_columns.add_theme_constant_override("separation", 16)
	_hbox_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columns_scroll.add_child(_hbox_columns)

	# --- LADO ESQUERDO: INVENTÁRIO PESSOAL ---
	_card_inv = PanelContainer.new()
	UITheme.style_panel(_card_inv, &"card", Vector4i(8, 8, 8, 8))
	_hbox_columns.add_child(_card_inv)

	var m_inv := MarginContainer.new()
	m_inv.add_theme_constant_override("margin_left", 12)
	m_inv.add_theme_constant_override("margin_top", 10)
	m_inv.add_theme_constant_override("margin_right", 12)
	m_inv.add_theme_constant_override("margin_bottom", 10)
	_card_inv.add_child(m_inv)

	var vb_inv := VBoxContainer.new()
	vb_inv.add_theme_constant_override("separation", 8)
	m_inv.add_child(vb_inv)
	_player_title_label = UITheme.create_label("INVENTÁRIO PESSOAL", 16, UITheme.COLOR_WATER, 1, UITheme.COLOR_INK, true)
	vb_inv.add_child(_player_title_label)

	_grid_player = GridContainer.new()
	_grid_player.columns = 2
	_grid_player.add_theme_constant_override("h_separation", 8)
	_grid_player.add_theme_constant_override("v_separation", 8)
	vb_inv.add_child(_grid_player)

	# --- LADO DIREITO: ARMAZÉM ---
	_card_arm = PanelContainer.new()
	UITheme.style_panel(_card_arm, &"card", Vector4i(8, 8, 8, 8))
	_hbox_columns.add_child(_card_arm)

	var m_arm := MarginContainer.new()
	m_arm.add_theme_constant_override("margin_left", 12)
	m_arm.add_theme_constant_override("margin_top", 10)
	m_arm.add_theme_constant_override("margin_right", 12)
	m_arm.add_theme_constant_override("margin_bottom", 10)
	_card_arm.add_child(m_arm)

	var vb_arm := VBoxContainer.new()
	vb_arm.add_theme_constant_override("separation", 8)
	m_arm.add_child(vb_arm)

	_storage_title_label = UITheme.create_label("ARMAZÉM", 16, UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	vb_arm.add_child(_storage_title_label)

	_grid_storage = GridContainer.new()
	_grid_storage.columns = 10
	_grid_storage.add_theme_constant_override("h_separation", 8)
	_grid_storage.add_theme_constant_override("v_separation", 8)
	vb_arm.add_child(_grid_storage)

	_info_label = UITheme.create_label("[Clique Esq]: Mover Tudo  |  [Clique Dir]: Mover 1 Unidade", 16, UITheme.COLOR_LEAF, 1, UITheme.COLOR_INK, false)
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
	panel.custom_minimum_size = Vector2(50, 50)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.add_theme_stylebox_override("panel", _slot_normal_style)
	UITheme.set_pixel_crisp(panel)

	var icon := TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(34, 34)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(icon)

	var lbl_qty := UITheme.create_label("", 13, Color.WHITE, 1, UITheme.COLOR_INK, true)
	lbl_qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_qty.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	lbl_qty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_qty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(lbl_qty)

	var slot_info := {
		"panel": panel,
		"icon": icon,
		"qty_label": lbl_qty,
		"current_stack": null
	}

	panel.mouse_entered.connect(func() -> void:
		panel.add_theme_stylebox_override("panel", _slot_hover_style)
		var st: ItemStackResource = slot_info.current_stack
		if st != null and st.item != null and st.amount > 0:
			_info_label.text = "%s (x%d) — [Clique Esq]: Mover Tudo | [Clique Dir]: Mover 1" % [st.item.display_name, st.amount]
	)

	panel.mouse_exited.connect(func() -> void:
		panel.add_theme_stylebox_override("panel", _slot_normal_style)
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
				if not ok:
					_info_label.text = "Espaço insuficiente no destino!"
	)

	return slot_info

func _update_responsive_layout() -> void:
	if _grid_storage == null or _grid_player == null:
		return
	var vp_size := get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(1280, 720)
	var compact := UITheme.is_compact_viewport(vp_size)
	var portrait := UITheme.is_portrait_viewport(vp_size)
	var boost := UITheme.get_compact_boost(vp_size)

	if _hbox_columns != null:
		_hbox_columns.vertical = portrait
	_grid_player.columns = 5 if portrait else 2
	_grid_storage.columns = 5 if portrait else 10
	_grid_player.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if portrait else Control.SIZE_FILL
	_grid_storage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if portrait else Control.SIZE_FILL

	var slot_dim := roundf(74.0 if portrait else (56.0 if compact else 50.0))
	var icon_dim := roundf(50.0 if portrait else (38.0 if compact else 34.0))
	var qty_font := int(roundf(13.0 * boost))
	for s in _player_slot_nodes:
		s.panel.custom_minimum_size = Vector2(slot_dim, slot_dim)
		s.icon.custom_minimum_size = Vector2(icon_dim, icon_dim)
		UITheme.style_label(s.qty_label, qty_font, Color.WHITE, 1, UITheme.COLOR_INK, true)
	for s in _storage_slot_nodes:
		s.panel.custom_minimum_size = Vector2(slot_dim, slot_dim)
		s.icon.custom_minimum_size = Vector2(icon_dim, icon_dim)
		UITheme.style_label(s.qty_label, qty_font, Color.WHITE, 1, UITheme.COLOR_INK, true)

	if _title_label != null:
		UITheme.style_label(_title_label, int(roundf(18.0 * boost)), UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	if _player_title_label != null:
		_player_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT
		UITheme.style_label(_player_title_label, int(roundf(16.0 * boost)), UITheme.COLOR_WATER, 1, UITheme.COLOR_INK, true)
	if _storage_title_label != null:
		_storage_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT
		UITheme.style_label(_storage_title_label, int(roundf(16.0 * boost)), UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	if _info_label != null:
		UITheme.style_label(_info_label, int(roundf(16.0 * boost)), UITheme.COLOR_LEAF, 1, UITheme.COLOR_INK, false)
	if _btn_close != null:
		var btn_font := int(roundf(15.0 * boost))
		var icon_sz := int(roundf(16.0 * boost))
		_btn_close.custom_minimum_size = Vector2.ZERO
		UITheme.apply_button_theme(_btn_close, &"buriti", btn_font, Vector4i(22, 15, 22, 15), Color.WHITE, icon_sz, true)

	if _columns_scroll != null and _hbox_columns != null:
		var max_scroll_h := vp_size.y * 0.72
		var content_min_h := _hbox_columns.get_combined_minimum_size().y
		_columns_scroll.custom_minimum_size.y = minf(content_min_h, max_scroll_h)
		_columns_scroll.custom_minimum_size.x = _hbox_columns.get_combined_minimum_size().x + (16.0 if content_min_h > max_scroll_h else 0.0)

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
