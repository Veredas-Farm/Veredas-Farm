extends Control

@onready var slots_container = $Background/Margin/Slots
@onready var background_panel = $Background

var slots : Array = []
var active_slot_index : int = 0

# Estilos programáticos
var bg_style = StyleBoxFlat.new()
var normal_style = StyleBoxFlat.new()
var active_style = StyleBoxFlat.new()

func _ready() -> void:
	_setup_styles()
	_create_slots()
	
	# Força o painel a crescer a partir do centro para os lados
	background_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	background_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	
	# Forçar o alinhamento central-inferior depois que os slots já existem e têm tamanho
	background_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	
	select_slot(0)

func _setup_styles() -> void:
	# Fundo da barra inteira (translúcido escuro)
	bg_style.bg_color = Color(0.1, 0.1, 0.1, 0.6)
	bg_style.corner_radius_top_left = 3
	bg_style.corner_radius_top_right = 3
	background_panel.add_theme_stylebox_override("panel", bg_style)
	
	# Estilo normal (madeira/marrom)
	normal_style.bg_color = Color(0.25, 0.15, 0.1, 0.7)
	normal_style.border_width_left = 2
	normal_style.border_width_top = 2
	normal_style.border_width_right = 2
	normal_style.border_width_bottom = 2
	normal_style.border_color = Color(0.35, 0.2, 0.1) # Marrom
	normal_style.corner_radius_top_left = 3
	normal_style.corner_radius_top_right = 3
	normal_style.corner_radius_bottom_left = 3
	normal_style.corner_radius_bottom_right = 3
	
	# Estilo ativo (iluminado)
	active_style.bg_color = Color(0.4, 0.3, 0.15, 0.9)
	active_style.border_width_left = 2
	active_style.border_width_top = 2
	active_style.border_width_right = 2
	active_style.border_width_bottom = 2
	active_style.border_color = Color(0.8, 0.7, 0.3) # Amarelo/Dourado iluminado
	active_style.corner_radius_top_left = 3
	active_style.corner_radius_top_right = 3
	active_style.corner_radius_bottom_left = 3
	active_style.corner_radius_bottom_right = 3

func _create_slots() -> void:
	for i in range(10):
		var panel = PanelContainer.new()
		panel.custom_minimum_size = Vector2(32, 32)
		panel.add_theme_stylebox_override("panel", normal_style)
		
		# Ícone do item (vazio no início)
		var icon = TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		panel.add_child(icon)
		
		# Quantidade
		var label_amount = Label.new()
		label_amount.text = ""
		label_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label_amount.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		label_amount.add_theme_font_size_override("font_size", 10)
		label_amount.add_theme_color_override("font_outline_color", Color.BLACK)
		label_amount.add_theme_constant_override("outline_size", 2)
		panel.add_child(label_amount)
		
		slots_container.add_child(panel)
		slots.append({
			"panel": panel,
			"icon": icon,
			"label": label_amount,
			"item_name": "",
			"item_type": ""
		})

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# Verifica de KEY_1 a KEY_9 e KEY_0
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			var slot_idx = event.keycode - KEY_1
			select_slot(slot_idx)
		elif event.keycode == KEY_0:
			select_slot(9) # O zero geralmente é o décimo slot

func select_slot(index: int) -> void:
	if index < 0 or index >= slots.size():
		return
	
	# Desmarcar o anterior
	var prev_panel = slots[active_slot_index]["panel"]
	prev_panel.add_theme_stylebox_override("panel", normal_style)
	
	# Marcar o novo
	active_slot_index = index
	var current_panel = slots[active_slot_index]["panel"]
	current_panel.add_theme_stylebox_override("panel", active_style)

# Para simular atualizar um item
func update_slot(index: int, texture: Texture2D, amount: int) -> void:
	if index < 0 or index >= slots.size():
		return
	
	var slot_data = slots[index]
	slot_data["icon"].texture = texture
	if amount > 1:
		slot_data["label"].text = str(amount)
	else:
		slot_data["label"].text = ""
		
func get_active_item_name() -> String:
	if active_slot_index >= 0 and active_slot_index < slots.size():
		return slots[active_slot_index]["item_name"]
	return ""

func set_slot_item(index: int, item_name: String, item_type: String, amount: int = 1) -> void:
	if index < 0 or index >= slots.size():
		return
		
	var slot_data = slots[index]
	slot_data["item_name"] = item_name
	slot_data["item_type"] = item_type
	
	if item_name == "":
		slot_data["label"].text = ""
		slot_data["icon"].texture = null
	else:
		if amount > 1:
			slot_data["label"].text = str(amount)
		else:
			slot_data["label"].text = ""
			
		var path = "res://assets/" + item_type + "/" + item_name + ".png"
		if ResourceLoader.exists(path):
			slot_data["icon"].texture = load(path)
		else:
			slot_data["icon"].texture = null
			print("Aviso: Textura não encontrada em: ", path)

func get_inventory_data() -> Array:
	var data = []
	for slot in slots:
		var amount_value = 1
		if slot["label"].text != "":
			amount_value = int(slot["label"].text)
		elif slot["item_name"] == "":
			amount_value = 0
			
		data.append({
			"item_name": slot["item_name"],
			"amount": amount_value,
			"type": slot["item_type"]
		})
	return data

func load_inventory_data(inventory_data: Array) -> void:
	for i in range(inventory_data.size()):
		if i >= slots.size(): break
		
		var slot_info = inventory_data[i]
		set_slot_item(i, slot_info["item_name"], slot_info["type"], slot_info["amount"])
