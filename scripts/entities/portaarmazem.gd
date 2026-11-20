extends Area2D

@onready var dica_label: Label = get_node_or_null("DicaInteracao")

var fonte_pixel: Font = preload("res://old_assets/Fonts/Silkscreen-Regular.ttf")
var jogador_proximo: bool = false
var popup_aberto: bool = false

var canvas_layer: CanvasLayer
var overlay_fundo: ColorRect
var painel_principal: PanelContainer
var grid_inventario: GridContainer
var grid_armazem: GridContainer
var label_info_item: Label

func _ready() -> void:
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)
	
	if dica_label:
		dica_label.text = "[Ação] Abrir Armazém"
		dica_label.visible = false
		
	_construir_ui_armazem()
	DadosJogo.inventario_atualizado.connect(_atualizar_grades)


func _ao_entrar(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		jogador_proximo = true
		if dica_label:
			dica_label.visible = false


func _ao_sair(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		jogador_proximo = false
		if dica_label:
			dica_label.visible = false
		if popup_aberto:
			fechar_armazem()


func _unhandled_input(event: InputEvent) -> void:
	if popup_aberto and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		fechar_armazem()
		get_viewport().set_input_as_handled()
		return
		
	if not jogador_proximo:
		return
		
	if event.is_action_pressed("acaoPrimaria") and not popup_aberto:
		abrir_armazem()
		get_viewport().set_input_as_handled()


# Caso o RayCast2D do jogador também acerte diretamente a Area2D
func interagir(_jogador: Node) -> void:
	if not popup_aberto:
		abrir_armazem()


func abrir_armazem() -> void:
	popup_aberto = true
	overlay_fundo.visible = true
	painel_principal.visible = true
	_atualizar_grades()


func fechar_armazem() -> void:
	popup_aberto = false
	overlay_fundo.visible = false
	painel_principal.visible = false


# ==============================================================================
# CONSTRUÇÃO DA INTERFACE DO ARMAZÉM (10 SLOTS PESSOAIS x 50 SLOTS ARMAZÉM)
# ==============================================================================

func _construir_ui_armazem() -> void:
	canvas_layer = CanvasLayer.new()
	canvas_layer.layer = 25
	add_child(canvas_layer)
	
	overlay_fundo = ColorRect.new()
	overlay_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_fundo.color = Color(0.04, 0.05, 0.09, 0.72)
	overlay_fundo.visible = false
	overlay_fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_fundo.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			fechar_armazem()
	)
	canvas_layer.add_child(overlay_fundo)
	
	painel_principal = PanelContainer.new()
	painel_principal.visible = false
	painel_principal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	painel_principal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	painel_principal.grow_vertical = Control.GROW_DIRECTION_BOTH
	painel_principal.add_theme_stylebox_override("panel", _criar_stylebox(Color("#151d28f5"), Color("#e8c170"), 2, 6))
	canvas_layer.add_child(painel_principal)
	
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	painel_principal.add_child(margin)
	
	var vbox_raiz := VBoxContainer.new()
	vbox_raiz.add_theme_constant_override("separation", 12)
	margin.add_child(vbox_raiz)
	
	# Cabeçalho
	var hbox_topo := HBoxContainer.new()
	vbox_raiz.add_child(hbox_topo)
	
	var lbl_titulo := _criar_label("ARMAZÉM DA CASA & INVENTÁRIO PESSOAL", 15, Color("#e8c170"))
	lbl_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_topo.add_child(lbl_titulo)
	
	var btn_fechar := Button.new()
	btn_fechar.text = "✖ Fechar [Esc]"
	if fonte_pixel:
		btn_fechar.add_theme_font_override("font", fonte_pixel)
	btn_fechar.add_theme_font_size_override("font_size", 12)
	btn_fechar.add_theme_stylebox_override("normal", _criar_stylebox(Color("#341c27"), Color("#ad7757"), 2, 4))
	btn_fechar.pressed.connect(fechar_armazem)
	hbox_topo.add_child(btn_fechar)
	
	# Área dividida: Esquerda (Inventário 10 slots) | Direita (Armazém 50 slots)
	var hbox_colunas := HBoxContainer.new()
	hbox_colunas.add_theme_constant_override("separation", 20)
	vbox_raiz.add_child(hbox_colunas)
	
	# --- LADO ESQUERDO: INVENTÁRIO PESSOAL (10 SLOTS) ---
	var card_inv := PanelContainer.new()
	card_inv.add_theme_stylebox_override("panel", _criar_stylebox(Color("#202e37"), Color("#73bed3"), 2, 5))
	hbox_colunas.add_child(card_inv)
	
	var m_inv := MarginContainer.new()
	m_inv.add_theme_constant_override("margin_left", 12)
	m_inv.add_theme_constant_override("margin_top", 10)
	m_inv.add_theme_constant_override("margin_right", 12)
	m_inv.add_theme_constant_override("margin_bottom", 10)
	card_inv.add_child(m_inv)
	
	var vb_inv := VBoxContainer.new()
	vb_inv.add_theme_constant_override("separation", 8)
	m_inv.add_child(vb_inv)
	vb_inv.add_child(_criar_label("INVENTÁRIO (%d SLOTS)" % DadosJogo.TOTAL_SLOTS_INVENTARIO, 13, Color("#73bed3")))
	
	grid_inventario = GridContainer.new()
	grid_inventario.columns = 2 # 2 colunas x 5 linhas = 10 slots
	grid_inventario.add_theme_constant_override("h_separation", 8)
	grid_inventario.add_theme_constant_override("v_separation", 8)
	vb_inv.add_child(grid_inventario)
	
	# --- LADO DIREITO: ARMAZÉM DA CASA (50 SLOTS) ---
	var card_arm := PanelContainer.new()
	card_arm.add_theme_stylebox_override("panel", _criar_stylebox(Color("#341c27"), Color("#c09473"), 2, 5))
	hbox_colunas.add_child(card_arm)
	
	var m_arm := MarginContainer.new()
	m_arm.add_theme_constant_override("margin_left", 12)
	m_arm.add_theme_constant_override("margin_top", 10)
	m_arm.add_theme_constant_override("margin_right", 12)
	m_arm.add_theme_constant_override("margin_bottom", 10)
	card_arm.add_child(m_arm)
	
	var vb_arm := VBoxContainer.new()
	vb_arm.add_theme_constant_override("separation", 8)
	m_arm.add_child(vb_arm)
	vb_arm.add_child(_criar_label("ARMAZÉM DA CASA (%d SLOTS)" % DadosJogo.TOTAL_SLOTS_ARMAZEM, 13, Color("#e8c170")))
	
	grid_armazem = GridContainer.new()
	grid_armazem.columns = 10 # 10 colunas x 5 linhas = 50 slots
	grid_armazem.add_theme_constant_override("h_separation", 8)
	grid_armazem.add_theme_constant_override("v_separation", 8)
	vb_arm.add_child(grid_armazem)
	
	# Rodapé explicativo
	label_info_item = _criar_label("[Clique Esq]: Mover Tudo  |  [Clique Dir]: Mover 1 Unidade", 12, Color("#a8ca58"))
	label_info_item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox_raiz.add_child(label_info_item)


func _atualizar_grades() -> void:
	if not popup_aberto or grid_inventario == null or grid_armazem == null:
		return
		
	for child in grid_inventario.get_children():
		child.queue_free()
	for child in grid_armazem.get_children():
		child.queue_free()
		
	# Preenche os 10 slots do Inventário Pessoal
	for i in range(DadosJogo.slots.size()):
		var slot_ui := _criar_slot_ui("inventario", i, DadosJogo.slots[i])
		grid_inventario.add_child(slot_ui)
		
	# Preenche os 50 slots do Armazém
	for i in range(DadosJogo.armazem_slots.size()):
		var slot_ui := _criar_slot_ui("armazem", i, DadosJogo.armazem_slots[i])
		grid_armazem.add_child(slot_ui)


func _criar_slot_ui(origem: String, indice: int, dados_slot: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(48, 48)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	var cor_bg := Color("#172038") if origem == "inventario" else Color("#4d2b32")
	var cor_borda := Color("#4f8fba") if origem == "inventario" else Color("#7a4841")
	panel.add_theme_stylebox_override("panel", _criar_stylebox(cor_bg, cor_borda, 2, 4))
	
	var item_id: String = dados_slot.get("id", "")
	var qtd: int = int(dados_slot.get("qtd", 0))
	
	if item_id != "" and qtd > 0:
		var info := DadosJogo.obter_dados_item(item_id)
		panel.tooltip_text = "%s (x%d)\nClique Esq: Mover tudo | Clique Dir: Mover 1" % [info.get("nome", item_id), qtd]
		
		# Hover visual no texto inferior
		panel.mouse_entered.connect(func():
			if label_info_item:
				label_info_item.text = "%s (x%d) — [Clique Esq]: Mover Tudo | [Clique Dir]: Mover 1" % [info.get("nome", item_id), qtd]
		)
		
		# Clique Esquerdo (move tudo) e Clique Direito (move 1 unidade)
		panel.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed:
				if ev.button_index == MOUSE_BUTTON_LEFT:
					var ok := DadosJogo.transferir_item(origem, indice, qtd)
					if not ok and label_info_item:
						label_info_item.text = "Espaço insuficiente no destino!"
				elif ev.button_index == MOUSE_BUTTON_RIGHT:
					var ok := DadosJogo.transferir_item(origem, indice, 1)
					if not ok and label_info_item:
						label_info_item.text = "Espaço insuficiente no destino!"
		)
		
		var icon := TextureRect.new()
		icon.texture = DadosJogo.obter_textura_item(item_id)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(34, 34)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(icon)
		
		if qtd > 1:
			var lbl_qtd := _criar_label(str(qtd), 11, Color("#ffffff"))
			lbl_qtd.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			lbl_qtd.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			lbl_qtd.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(lbl_qtd)
			
	return panel


func _criar_label(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	if fonte_pixel:
		l.add_theme_font_override("font", fonte_pixel)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color("#10141f"))
	l.add_theme_constant_override("outline_size", 2)
	return l


func _criar_stylebox(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	return sb
