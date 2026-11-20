class_name InventoryUI
extends Control

@export var inventory: InventoryManager
@onready var slots_container = $Background/Margin/Slots
@onready var background_panel = $Background

var slots : Array = []
var active_slot_index : int = 0
var active_item_label : Label

# Estilos programáticos na paleta Apollo (spritesheet.png)
var bg_style = StyleBoxFlat.new()
var normal_style = StyleBoxFlat.new()
var active_style = StyleBoxFlat.new()
var pixel_font: Font = preload("res://old_assets/Fonts/Silkscreen-Regular.ttf")

func _ready() -> void:
	_setup_styles()
	_create_slots()
	_create_active_item_label()
	
	# Força o painel a crescer a partir do centro para os lados
	background_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	background_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	background_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	
	if inventory != null:
		setup_inventory(inventory)
	else:
		push_warning("ERRO: InventoryUI não está conectada a um InventoryManager!")
	
func setup_inventory(target_inventory: InventoryManager) -> void:
	inventory = target_inventory
	if inventory == null:
		push_warning("InventoryUI sem InventoryManager!")
	if not inventory.inventory_updated.is_connected(_sync_with_inventory):
		inventory.inventory_updated.connect(_sync_with_inventory)
	if not inventory.slot_selected.is_connected(_on_slot_selected):
		inventory.slot_selected.connect(_on_slot_selected)
		
	_on_slot_selected(inventory.selected_slot_index)
	_sync_with_inventory()
	
func _setup_styles() -> void:
	# Fundo da barra na paleta rústica de spritesheet.png (#151d28 / #341c27)
	bg_style.bg_color = Color("#151d28e6")
	bg_style.border_width_left = 2
	bg_style.border_width_top = 2
	bg_style.border_width_right = 2
	bg_style.border_width_bottom = 2
	bg_style.border_color = Color("#7a4841")
	bg_style.corner_radius_top_left = 4
	bg_style.corner_radius_top_right = 4
	bg_style.corner_radius_bottom_left = 4
	bg_style.corner_radius_bottom_right = 4
	background_panel.add_theme_stylebox_override("panel", bg_style)
	
	# Estilo normal (madeira rústica #341c27 / #4d2b32)
	normal_style.bg_color = Color("#341c27d9")
	normal_style.border_width_left = 2
	normal_style.border_width_top = 2
	normal_style.border_width_right = 2
	normal_style.border_width_bottom = 2
	normal_style.border_color = Color("#7a4841")
	normal_style.corner_radius_top_left = 3
	normal_style.corner_radius_top_right = 3
	normal_style.corner_radius_bottom_left = 3
	normal_style.corner_radius_bottom_right = 3
	
	# Estilo ativo (dourado do Cerrado #de9e41 / #e8c170)
	active_style.bg_color = Color("#4d2b32f2")
	active_style.border_width_left = 2
	active_style.border_width_top = 2
	active_style.border_width_right = 2
	active_style.border_width_bottom = 2
	active_style.border_color = Color("#e8c170")
	active_style.corner_radius_top_left = 3
	active_style.corner_radius_top_right = 3
	active_style.corner_radius_bottom_left = 3
	active_style.corner_radius_bottom_right = 3

func _create_active_item_label() -> void:
	active_item_label = Label.new()
	active_item_label.name = "LabelItemAtivo"
	active_item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if pixel_font != null:
		active_item_label.add_theme_font_override("font", pixel_font)
	active_item_label.add_theme_font_size_override("font_size", 13)
	active_item_label.add_theme_color_override("font_color", Color("#e8c170"))
	active_item_label.add_theme_color_override("font_outline_color", Color("#10141f"))
	active_item_label.add_theme_constant_override("outline_size", 2)
	add_child(active_item_label)
	active_item_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 72)
	active_item_label.grow_horizontal = Control.GROW_DIRECTION_BOTH

func _create_slots() -> void:
	for i in range(10):
		var panel = PanelContainer.new()
		panel.custom_minimum_size = Vector2(42, 42)
		panel.add_theme_stylebox_override("panel", normal_style)
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		var idx_capturado = i
		panel.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				if inventory != null:
					inventory.select_slot(idx_capturado)
				else:
					_on_slot_selected(idx_capturado)
		)
		
		# Ícone do item em pixel art nítida
		var icon = TextureRect.new()
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(32, 32)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(icon)
		
		# Tecla de atalho (1..9, 0) no canto superior esquerdo
		var label_key = Label.new()
		label_key.text = str((i + 1) % 10)
		label_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label_key.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		if pixel_font != null:
			label_key.add_theme_font_override("font", pixel_font)
		label_key.add_theme_font_size_override("font_size", 10)
		label_key.add_theme_color_override("font_color", Color("#a8b5b2"))
		label_key.add_theme_color_override("font_outline_color", Color("#10141f"))
		label_key.add_theme_constant_override("outline_size", 2)
		panel.add_child(label_key)
		
		# Quantidade no canto inferior direito
		var label_amount = Label.new()
		label_amount.text = ""
		label_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label_amount.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		if pixel_font != null:
			label_amount.add_theme_font_override("font", pixel_font)
		label_amount.add_theme_font_size_override("font_size", 11)
		label_amount.add_theme_color_override("font_color", Color("#ffffff"))
		label_amount.add_theme_color_override("font_outline_color", Color("#10141f"))
		label_amount.add_theme_constant_override("outline_size", 2)
		panel.add_child(label_amount)
		
		slots_container.add_child(panel)
		slots.append({
			"panel": panel,
			"icon": icon,
			"label": label_amount
		})

func _on_slot_selected(index: int) -> void:
	if index < 0 or index >= slots.size():
		return
	var prev_panel = slots[active_slot_index]["panel"]
	prev_panel.add_theme_stylebox_override("panel", normal_style)
	
	active_slot_index = index
	var current_panel = slots[active_slot_index]["panel"]
	current_panel.add_theme_stylebox_override("panel", active_style)
	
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
	if inventory == null:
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

func update_slot(index: int, texture: Texture2D, amount: int) -> void:
	if index < 0 or index >= slots.size():
		return
	var slot_data = slots[index]
	slot_data["icon"].texture = texture
	if amount > 1:
		slot_data["label"].text = str(amount)
	else:
		slot_data["label"].text = ""
