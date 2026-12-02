class_name InventoryUI
extends Control

#const UITheme = preload("res://scripts/components/visuals/ui_theme.gd")

@export var inventory: InventoryManager
@onready var slots_container: HBoxContainer = $Background/Margin/Slots
@onready var background_panel: PanelContainer = $Background

var slots: Array = []
var active_slot_index: int = 0
var hovered_slot_index: int = -1
var active_item_label: Label
var active_item_plaque: PanelContainer

var bg_style: StyleBox
var normal_style: StyleBox
var hover_style: StyleBox
var active_style: StyleBox

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_styles()
	_create_slots()
	_create_active_item_label()

	# Mantém a barra centralizada e crescendo simetricamente na base da tela
	background_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	background_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	background_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)

	if get_viewport() != null and not get_viewport().size_changed.is_connected(_update_responsive_layout):
		get_viewport().size_changed.connect(_update_responsive_layout)
	call_deferred("_update_responsive_layout")

	if inventory != null:
		setup_inventory(inventory)
	else:
		push_warning("ERRO: InventoryUI não está conectada a um InventoryManager!")

func setup_inventory(target_inventory: InventoryManager) -> void:
	inventory = target_inventory
	if inventory == null:
		push_warning("InventoryUI sem InventoryManager!")
		return
	if not inventory.inventory_updated.is_connected(_sync_with_inventory):
		inventory.inventory_updated.connect(_sync_with_inventory)
	if not inventory.slot_selected.is_connected(_on_slot_selected):
		inventory.slot_selected.connect(_on_slot_selected)

	_on_slot_selected(inventory.selected_slot_index)
	_sync_with_inventory()

func refresh_theme() -> void:
	_setup_styles()
	if active_item_plaque != null:
		UITheme.style_panel(active_item_plaque, &"plaque", Vector4i(16, 10, 16, 10))
	if active_item_label != null:
		UITheme.style_label(active_item_label, 16, UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	for i in range(slots.size()):
		var slot_data: Dictionary = slots[i]
		_apply_slot_style(i)
		UITheme.style_label(slot_data["key_label"], 12, Color("#ead4aa"), 1, UITheme.COLOR_INK, false)
		UITheme.style_label(slot_data["label"], 13, Color.WHITE, 1, UITheme.COLOR_INK, true)
	_update_responsive_layout()

func _setup_styles() -> void:
	bg_style = UITheme.make_panel_style(&"card", Vector4i(6, 6, 6, 6))
	normal_style = UITheme.make_slot_style(false, false, Vector4i(9, 8, 9, 8))
	hover_style = UITheme.make_slot_style(false, true, Vector4i(9, 8, 9, 8))
	active_style = UITheme.make_slot_style(true, false, Vector4i(9, 8, 9, 8))
	background_panel.add_theme_stylebox_override("panel", bg_style)
	UITheme.set_pixel_crisp(background_panel)

func _create_active_item_label() -> void:
	active_item_plaque = PanelContainer.new()
	active_item_plaque.name = "PlacaItemAtivo"
	active_item_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	active_item_plaque.grow_horizontal = Control.GROW_DIRECTION_BOTH
	active_item_plaque.grow_vertical = Control.GROW_DIRECTION_BEGIN
	UITheme.style_panel(active_item_plaque, &"plaque", Vector4i(16, 10, 16, 10))
	add_child(active_item_plaque)

	active_item_label = UITheme.create_label("", 16, UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	active_item_label.name = "LabelItemAtivo"
	active_item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	active_item_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	active_item_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	active_item_plaque.add_child(active_item_label)

	active_item_plaque.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 96)

func _create_slots() -> void:
	for i in range(10):
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(50, 50)
		panel.add_theme_stylebox_override("panel", normal_style)
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UITheme.set_pixel_crisp(panel)

		var idx_capturado := i
		panel.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				if inventory != null:
					inventory.select_slot(idx_capturado)
				else:
					_on_slot_selected(idx_capturado)
		)
		panel.mouse_entered.connect(func() -> void:
			hovered_slot_index = idx_capturado
			_apply_slot_style(idx_capturado)
		)
		panel.mouse_exited.connect(func() -> void:
			if hovered_slot_index == idx_capturado:
				hovered_slot_index = -1
			_apply_slot_style(idx_capturado)
		)

		var icon := TextureRect.new()
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(32, 32)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(icon)

		var label_key := UITheme.create_label(str((i + 1) % 10), 12, Color("#ead4aa"), 1, UITheme.COLOR_INK, false)
		label_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label_key.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		label_key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label_key.size_flags_vertical = Control.SIZE_EXPAND_FILL
		label_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(label_key)

		var label_amount := UITheme.create_label("", 13, Color.WHITE, 1, UITheme.COLOR_INK, true)
		label_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label_amount.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		label_amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label_amount.size_flags_vertical = Control.SIZE_EXPAND_FILL
		label_amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(label_amount)

		slots_container.add_child(panel)
		slots.append({
			"panel": panel,
			"icon": icon,
			"label": label_amount,
			"key_label": label_key
		})

func _apply_slot_style(index: int) -> void:
	if index < 0 or index >= slots.size():
		return
	var panel: PanelContainer = slots[index]["panel"]
	if index == active_slot_index:
		panel.add_theme_stylebox_override("panel", active_style)
	elif index == hovered_slot_index:
		panel.add_theme_stylebox_override("panel", hover_style)
	else:
		panel.add_theme_stylebox_override("panel", normal_style)

func _on_slot_selected(index: int) -> void:
	if index < 0 or index >= slots.size():
		return
	var prev_idx := active_slot_index
	active_slot_index = index
	_apply_slot_style(prev_idx)
	_apply_slot_style(active_slot_index)
	_update_active_item_text()

func _sync_with_inventory() -> void:
	if inventory == null:
		return
	for i in inventory.slots.size():
		var stack: ItemStackResource = inventory.slots[i]
		if stack != null and stack.item != null and stack.amount > 0:
			update_slot(i, stack.item.icon, stack.amount)
		else:
			update_slot(i, null, 0)
	_update_active_item_text()

func _update_active_item_text() -> void:
	if inventory == null or active_item_label == null:
		return

	var stack: ItemStackResource = inventory.slots[active_slot_index]
	if stack != null and stack.item != null and stack.amount > 0:
		var item := stack.item
		var extra := ""
		if item is ConsumableResource:
			extra = " [Z/Clique Esq: Restaura +%d Energia]" % int(item.energy_restored)
		elif item is ToolResource:
			extra = " [Z/Clique Esq: Consome -%d Energia]" % int(item.energy_cost)
		active_item_label.text = "%s%s" % [item.display_name, extra]
	else:
		active_item_label.text = "Slot Vazio — [C / Tab] Abrir Celular VeredasOS"

	call_deferred("_reposition_active_plaque")

func _reposition_active_plaque() -> void:
	if active_item_plaque == null or background_panel == null:
		return
	var hotbar_h: float = maxf(background_panel.size.y, background_panel.get_combined_minimum_size().y)
	var bottom_margin: int = int(roundf(hotbar_h + 24.0))
	active_item_plaque.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, bottom_margin)

func _update_responsive_layout() -> void:
	if slots.is_empty():
		return
	var vp_size: Vector2 = get_viewport_rect().size
	var boost := UITheme.get_compact_boost(vp_size)
	var slot_dim: float = roundf(50.0 * minf(boost, 1.35))
	var icon_dim: float = roundf(32.0 * minf(boost, 1.35))
	var key_sz: int = int(roundf(12.0 * minf(boost, 1.35)))
	var amt_sz: int = int(roundf(13.0 * minf(boost, 1.35)))
	for slot_data in slots:
		var panel: PanelContainer = slot_data["panel"]
		var icon: TextureRect = slot_data["icon"]
		panel.custom_minimum_size = Vector2(slot_dim, slot_dim)
		icon.custom_minimum_size = Vector2(icon_dim, icon_dim)
		UITheme.style_label(slot_data["key_label"], key_sz, Color("#ead4aa"), 1, UITheme.COLOR_INK, false)
		UITheme.style_label(slot_data["label"], amt_sz, Color.WHITE, 1, UITheme.COLOR_INK, true)
	if active_item_label != null:
		var f_size := int(roundf(16.0 * minf(boost, 1.4)))
		UITheme.style_label(active_item_label, f_size, UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	call_deferred("_reposition_active_plaque")

func update_slot(index: int, texture: Texture2D, amount: int) -> void:
	if index < 0 or index >= slots.size():
		return
	var slot_data: Dictionary = slots[index]
	slot_data["icon"].texture = texture
	if amount > 1:
		slot_data["label"].text = str(amount)
	else:
		slot_data["label"].text = ""
