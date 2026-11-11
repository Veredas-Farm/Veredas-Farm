extends Control

@onready var slots_container = $Background/Margin/Slots
@onready var background_panel = $Background

var slots : Array = []
var active_slot_index : int = 0
var label_item_ativo : Label

# Estilos programáticos na paleta Apollo (spritesheet.png)
var bg_style = StyleBoxFlat.new()
var normal_style = StyleBoxFlat.new()
var active_style = StyleBoxFlat.new()
var fonte_pixel: Font = preload("res://assets/Fonts/Silkscreen-Regular.ttf")

func _ready() -> void:
	_garantir_dados_jogo()
	_setup_styles()
	_create_slots()
	_criar_label_item_ativo()
	
	# Força o painel a crescer a partir do centro para os lados
	background_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	background_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	background_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	
	if DadosJogo.instancia != null:
		DadosJogo.instancia.inventario_atualizado.connect(_sincronizar_com_dados)
		DadosJogo.instancia.slot_ativo_alterado.connect(_on_slot_ativo_alterado)
	
	select_slot(0)
	_sincronizar_com_dados()

func _garantir_dados_jogo() -> void:
	if DadosJogo.instancia == null:
		var node = DadosJogo.new()
		node.name = "DadosJogo"
		get_tree().root.call_deferred("add_child", node)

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

func _criar_label_item_ativo() -> void:
	label_item_ativo = Label.new()
	label_item_ativo.name = "LabelItemAtivo"
	label_item_ativo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fonte_pixel != null:
		label_item_ativo.add_theme_font_override("font", fonte_pixel)
	label_item_ativo.add_theme_font_size_override("font_size", 13)
	label_item_ativo.add_theme_color_override("font_color", Color("#e8c170"))
	label_item_ativo.add_theme_color_override("font_outline_color", Color("#10141f"))
	label_item_ativo.add_theme_constant_override("outline_size", 2)
	add_child(label_item_ativo)
	label_item_ativo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 72)
	label_item_ativo.grow_horizontal = Control.GROW_DIRECTION_BOTH

func _create_slots() -> void:
	for i in range(10):
		var panel = PanelContainer.new()
		panel.custom_minimum_size = Vector2(42, 42)
		panel.add_theme_stylebox_override("panel", normal_style)
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		var idx_capturado = i
		panel.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed:
				if ev.button_index == MOUSE_BUTTON_LEFT:
					select_slot(idx_capturado)
				elif ev.button_index == MOUSE_BUTTON_RIGHT and DadosJogo.instancia != null:
					select_slot(idx_capturado)
					var msg = DadosJogo.instancia.usar_item_slot_ativo()
					if label_item_ativo != null and msg != "":
						label_item_ativo.text = msg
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
		if fonte_pixel != null:
			label_key.add_theme_font_override("font", fonte_pixel)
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
		if fonte_pixel != null:
			label_amount.add_theme_font_override("font", fonte_pixel)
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

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			var slot_idx = event.keycode - KEY_1
			select_slot(slot_idx)
		elif event.keycode == KEY_0:
			select_slot(9)
		elif event.keycode == KEY_E or event.keycode == KEY_F:
			if DadosJogo.instancia != null:
				var msg = DadosJogo.instancia.usar_item_slot_ativo()
				if label_item_ativo != null and msg != "":
					label_item_ativo.text = msg

func select_slot(index: int) -> void:
	if index < 0 or index >= slots.size():
		return
	var prev_panel = slots[active_slot_index]["panel"]
	prev_panel.add_theme_stylebox_override("panel", normal_style)
	
	active_slot_index = index
	var current_panel = slots[active_slot_index]["panel"]
	current_panel.add_theme_stylebox_override("panel", active_style)
	
	if DadosJogo.instancia != null and DadosJogo.instancia.slot_ativo != index:
		DadosJogo.instancia.selecionar_slot(index)
	_atualizar_texto_item_ativo()

func _on_slot_ativo_alterado(indice: int) -> void:
	if indice != active_slot_index and indice >= 0 and indice < slots.size():
		select_slot(indice)

func _sincronizar_com_dados() -> void:
	if DadosJogo.instancia == null:
		return
	for i in range(min(10, DadosJogo.instancia.slots.size())):
		var item_slot = DadosJogo.instancia.slots[i]
		var item_id: String = item_slot["id"]
		var qtd: int = int(item_slot["qtd"])
		if item_id != "" and qtd > 0:
			var tex = DadosJogo.instancia.obter_textura_item(item_id)
			update_slot(i, tex, qtd)
		else:
			update_slot(i, null, 0)
	_atualizar_texto_item_ativo()

func _atualizar_texto_item_ativo() -> void:
	if label_item_ativo == null or DadosJogo.instancia == null:
		return
	if active_slot_index >= 0 and active_slot_index < DadosJogo.instancia.slots.size():
		var slot_data = DadosJogo.instancia.slots[active_slot_index]
		var item_id: String = slot_data["id"]
		if item_id != "" and slot_data["qtd"] > 0:
			var info = DadosJogo.instancia.obter_dados_item(item_id)
			var extra = ""
			if int(info.get("energia_recupera", 0)) > 0:
				extra = " [E/Clique Dir: Consumir +%d Energia]" % int(info["energia_recupera"])
			elif float(info.get("energia_uso", 0)) > 0:
				extra = " [E: Usar -%d Energia]" % int(info["energia_uso"])
			label_item_ativo.text = "%s (%s)%s" % [info.get("nome", item_id), info.get("categoria", ""), extra]
		else:
			label_item_ativo.text = "Slot Vazio — [C / Tab] Abrir Celular VeredasOS"

func update_slot(index: int, texture: Texture2D, amount: int) -> void:
	if index < 0 or index >= slots.size():
		return
	var slot_data = slots[index]
	slot_data["icon"].texture = texture
	if amount > 1:
		slot_data["label"].text = str(amount)
	else:
		slot_data["label"].text = ""
