class_name CelularUI
extends Control

## Interface em Pixel Art de Celular ("VeredasOS") com Aplicativos:
## 1. Inventário (Mochila)
## 2. Finanças & Crédito (Sistema Monetário)
## 3. AgroShop (Mercado via Celular com entrega no Correio em 1 dia)
## 4. Encomendas & Varejo (Contratos e Carreta diária)
## 5. Artesanal (Agroindústria Caipira - Tabela A.1)
## 6. Bioma & Rotina (Clima Embrapa, Ecologia do Cerrado e Dormir/Salvar)

var fonte_pixel: Font = preload("res://assets/Fonts/Silkscreen-Regular.ttf")
var tex_celular_frame: Texture2D = preload("res://assets/UI/celular_frame.png")
var tex_moeda: Texture2D = preload("res://assets/UI/icone_moeda.png")

var tex_apps: Dictionary = {
	"inventario": preload("res://assets/UI/app_inventario.png"),
	"financas": preload("res://assets/UI/app_financas.png"),
	"mercado": preload("res://assets/UI/app_mercado.png"),
	"encomendas": preload("res://assets/UI/app_encomendas.png"),
	"artesanal": preload("res://assets/UI/app_artesanal.png"),
	"clima": preload("res://assets/UI/app_clima.png")
}

# Estado do Celular
var celular_aberto: bool = false
var app_atual: String = "home" # "home", "inventario", "financas", "mercado", "encomendas", "artesanal", "clima"
var item_selecionado_id: String = "pequi"

# Referências de nós do HUD Superior Esquerdo
var label_hud_saldo: Label
var barra_energia: ProgressBar
var label_energia: Label
var label_hud_estacao: Label
var btn_abrir_celular: Button

# Referências de nós do Celular
var overlay_fundo: ColorRect
var container_celular: Control
var label_status_hora: Label
var label_status_saldo: Label
var label_banner_notificacao: Label
var container_tela_interna: Control

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	_garantir_dados_jogo()
	_construir_hud_superior()
	_construir_celular()
	
	call_deferred("_conectar_sinais")
	# Abre o celular inicialmente ou deixa pronto (vamos iniciar fechado ou permitir abrir com C/Tab/Botão)
	_definir_celular_visivel(false)

func _garantir_dados_jogo() -> void:
	if DadosJogo.instancia == null:
		var dj = DadosJogo.new()
		dj.name = "DadosJogo"
		get_tree().root.call_deferred("add_child", dj)

func _conectar_sinais() -> void:
	if DadosJogo.instancia != null:
		if not DadosJogo.instancia.saldo_alterado.is_connected(_on_saldo_alterado):
			DadosJogo.instancia.saldo_alterado.connect(_on_saldo_alterado)
		if not DadosJogo.instancia.inventario_atualizado.is_connected(_on_inventario_atualizado):
			DadosJogo.instancia.inventario_atualizado.connect(_on_inventario_atualizado)
		if not DadosJogo.instancia.atributos_alterados.is_connected(_on_atributos_alterados):
			DadosJogo.instancia.atributos_alterados.connect(_on_atributos_alterados)
		if not DadosJogo.instancia.notificacao_celular.is_connected(_on_notificacao_celular):
			DadosJogo.instancia.notificacao_celular.connect(_on_notificacao_celular)
		if not DadosJogo.instancia.dia_avancou.is_connected(_on_dia_avancou):
			DadosJogo.instancia.dia_avancou.connect(_on_dia_avancou)
		_atualizar_hud()
	
	if CicloDiaNoite.instancia != null:
		CicloDiaNoite.instancia.minuto_passou.connect(func(_h, _m):
			if label_status_hora != null and CicloDiaNoite.instancia != null:
				label_status_hora.text = CicloDiaNoite.instancia.obter_horario_formatado()
		)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_C or event.keycode == KEY_TAB or event.keycode == KEY_M:
			alternar_celular()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and celular_aberto:
			if app_atual != "home":
				abrir_app("home")
			else:
				_definir_celular_visivel(false)
			get_viewport().set_input_as_handled()

func alternar_celular() -> void:
	_definir_celular_visivel(not celular_aberto)

func _definir_celular_visivel(visivel: bool) -> void:
	celular_aberto = visivel
	if overlay_fundo != null:
		overlay_fundo.visible = visivel
	if container_celular != null:
		container_celular.visible = visivel
	if visivel:
		_atualizar_hud()
		_renderizar_tela_atual()

# ==========================================
# 1. HUD SUPERIOR ESQUERDO (MOEDA, ENERGIA, CLIMA E BOTÃO DO CELULAR)
# ==========================================
func _construir_hud_superior() -> void:
	var painel_hud = PanelContainer.new()
	painel_hud.name = "PainelHUD"
	painel_hud.position = Vector2(14, 12)
	painel_hud.add_theme_stylebox_override("panel", _criar_stylebox(Color("#151d28e0"), Color("#7a4841"), 2, 4))
	add_child(painel_hud)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	painel_hud.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)
	
	# Linha 1: Moeda + Saldo R$ + Botão Celular
	var hbox_topo = HBoxContainer.new()
	hbox_topo.add_theme_constant_override("separation", 8)
	vbox.add_child(hbox_topo)
	
	var icon_coin = TextureRect.new()
	icon_coin.texture = tex_moeda
	icon_coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_coin.custom_minimum_size = Vector2(22, 22)
	hbox_topo.add_child(icon_coin)
	
	label_hud_saldo = _criar_label("R$ 650", 13, Color("#e8c170"))
	hbox_topo.add_child(label_hud_saldo)
	
	var espacador = Control.new()
	espacador.custom_minimum_size = Vector2(12, 0)
	hbox_topo.add_child(espacador)
	
	btn_abrir_celular = _criar_botao("📱 Celular [C]", Color("#253a5e"), Color("#73bed3"), 10)
	btn_abrir_celular.pressed.connect(alternar_celular)
	hbox_topo.add_child(btn_abrir_celular)
	
	# Linha 2: Barra de Energia e Sono
	var hbox_energia = HBoxContainer.new()
	hbox_energia.add_theme_constant_override("separation", 6)
	vbox.add_child(hbox_energia)
	
	var lbl_e_titulo = _criar_label("ENERGIA:", 9, Color("#a8ca58"))
	hbox_energia.add_child(lbl_e_titulo)
	
	barra_energia = ProgressBar.new()
	barra_energia.custom_minimum_size = Vector2(110, 12)
	barra_energia.max_value = 100.0
	barra_energia.value = 100.0
	barra_energia.show_percentage = false
	barra_energia.add_theme_stylebox_override("background", _criar_stylebox(Color("#10141f"), Color("#394a50"), 1, 2))
	barra_energia.add_theme_stylebox_override("fill", _criar_stylebox(Color("#468232"), Color("#a8ca58"), 1, 2))
	hbox_energia.add_child(barra_energia)
	
	label_energia = _criar_label("100/100", 9, Color("#ffffff"))
	hbox_energia.add_child(label_energia)
	
	# Linha 3: Dia, Estação e Evento Climático
	label_hud_estacao = _criar_label("Dia 1 • Estação Seca • Sol do Cerrado", 9, Color("#a4dddb"))
	vbox.add_child(label_hud_estacao)

# ==========================================
# 2. ESTRUTURA EM PIXEL ART DO CELULAR (MOLDURA + TELA INTERNA)
# ==========================================
func _construir_celular() -> void:
	overlay_fundo = ColorRect.new()
	overlay_fundo.name = "OverlayEscuro"
	overlay_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_fundo.color = Color(0.04, 0.05, 0.08, 0.65)
	overlay_fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_fundo.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_definir_celular_visivel(false)
	)
	add_child(overlay_fundo)
	
	# Container do Celular (96x161 escalado 3.75x = 360x604 para caber com folga em 1152x648)
	var escala: float = 3.75
	var larg_cel: float = 96.0 * escala   # 360 px
	var alt_cel: float = 161.0 * escala   # 603.75 px
	
	container_celular = Control.new()
	container_celular.name = "CelularPixelArt"
	container_celular.custom_minimum_size = Vector2(larg_cel, alt_cel)
	container_celular.size = Vector2(larg_cel, alt_cel)
	container_celular.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	container_celular.offset_left = -larg_cel * 0.5
	container_celular.offset_top = -alt_cel * 0.5
	container_celular.offset_right = larg_cel * 0.5
	container_celular.offset_bottom = alt_cel * 0.5
	container_celular.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(container_celular)
	
	# Textura da carcaça de celular em Pixel Art gerada pelo PixelLab
	var frame_rect = TextureRect.new()
	frame_rect.name = "CarcacaPixelArt"
	frame_rect.texture = tex_celular_frame
	frame_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame_rect.stretch_mode = TextureRect.STRETCH_SCALE
	frame_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	container_celular.add_child(frame_rect)
	
	# Área exata da tela interna do celular (x=14..82, y=21..124 na imagem 96x161)
	var screen_x: float = 14.0 * escala
	var screen_y: float = 21.0 * escala
	var screen_w: float = 68.0 * escala # 255 px
	var screen_h: float = 104.0 * escala # 390 px
	
	var painel_tela = PanelContainer.new()
	painel_tela.name = "TelaVeredasOS"
	painel_tela.position = Vector2(screen_x, screen_y)
	painel_tela.size = Vector2(screen_w, screen_h)
	painel_tela.custom_minimum_size = Vector2(screen_w, screen_h)
	painel_tela.clip_contents = true
	painel_tela.add_theme_stylebox_override("panel", _criar_stylebox(Color("#172038"), Color("#253a5e"), 1, 2))
	container_celular.add_child(painel_tela)
	
	var vbox_os = VBoxContainer.new()
	vbox_os.add_theme_constant_override("separation", 4)
	painel_tela.add_child(vbox_os)
	
	# Barra de Status Superior do Celular (VeredasOS)
	var barra_status = PanelContainer.new()
	barra_status.add_theme_stylebox_override("panel", _criar_stylebox(Color("#10141f"), Color("#253a5e"), 0, 0))
	vbox_os.add_child(barra_status)
	
	var margin_status = MarginContainer.new()
	margin_status.add_theme_constant_override("margin_left", 6)
	margin_status.add_theme_constant_override("margin_top", 4)
	margin_status.add_theme_constant_override("margin_right", 6)
	margin_status.add_theme_constant_override("margin_bottom", 4)
	barra_status.add_child(margin_status)
	
	var hbox_status = HBoxContainer.new()
	hbox_status.add_theme_constant_override("separation", 4)
	margin_status.add_child(hbox_status)
	
	var lbl_sinal = _criar_label("▲Veredas", 8, Color("#73bed3"))
	hbox_status.add_child(lbl_sinal)
	
	label_status_hora = _criar_label("06:00", 8, Color("#ffffff"))
	label_status_hora.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_status_hora.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hbox_status.add_child(label_status_hora)
	
	label_status_saldo = _criar_label("R$ 650", 8, Color("#e8c170"))
	hbox_status.add_child(label_status_saldo)
	
	# Área de Conteúdo Dinâmico dos Apps
	var margin_app = MarginContainer.new()
	margin_app.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin_app.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin_app.add_theme_constant_override("margin_left", 6)
	margin_app.add_theme_constant_override("margin_top", 4)
	margin_app.add_theme_constant_override("margin_right", 6)
	margin_app.add_theme_constant_override("margin_bottom", 4)
	vbox_os.add_child(margin_app)
	
	container_tela_interna = VBoxContainer.new()
	container_tela_interna.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_theme_constant_override("separation", 5)
	margin_app.add_child(container_tela_interna)
	
	# Rodapé de Notificação dentro da Tela
	var barra_notif = PanelContainer.new()
	barra_notif.add_theme_stylebox_override("panel", _criar_stylebox(Color("#10141f"), Color("#394a50"), 1, 0))
	vbox_os.add_child(barra_notif)
	
	label_banner_notificacao = _criar_label("Bem-vindo ao VeredasOS!", 8, Color("#a8ca58"))
	label_banner_notificacao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_banner_notificacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	barra_notif.add_child(label_banner_notificacao)
	
	# Botão Home físico na carcaça inferior do celular (x=38..58, y=132..153)
	var btn_home_fisico = Button.new()
	btn_home_fisico.name = "BotaoHomeFisico"
	btn_home_fisico.position = Vector2(36.0 * escala, 131.0 * escala)
	btn_home_fisico.size = Vector2(24.0 * escala, 22.0 * escala)
	btn_home_fisico.flat = true
	btn_home_fisico.tooltip_text = "Voltar para a Tela Inicial (Home)"
	btn_home_fisico.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_home_fisico.pressed.connect(func(): abrir_app("home"))
	container_celular.add_child(btn_home_fisico)

func abrir_app(nome_app: String) -> void:
	app_atual = nome_app
	_renderizar_tela_atual()

func _limpar_tela_interna() -> void:
	if container_tela_interna == null:
		return
	for child in container_tela_interna.get_children():
		child.queue_free()

func _renderizar_tela_atual() -> void:
	_limpar_tela_interna()
	if DadosJogo.instancia == null or container_tela_interna == null:
		return
	
	match app_atual:
		"home":
			_construir_tela_home()
		"inventario":
			_construir_app_inventario()
		"financas":
			_construir_app_financas()
		"mercado":
			_construir_app_mercado()
		"encomendas":
			_construir_app_encomendas()
		"artesanal":
			_construir_app_artesanal()
		"clima":
			_construir_app_clima()

# ==========================================
# TELA HOME DO CELULAR (GRADE DE APPS COM ÍCONES PIXEL ART)
# ==========================================
func _construir_tela_home() -> void:
	var dj = DadosJogo.instancia
	
	# Card Resumo Monetário & Fazenda no Topo da Home
	var card_resumo = PanelContainer.new()
	card_resumo.add_theme_stylebox_override("panel", _criar_stylebox(Color("#202e37"), Color("#4f8fba"), 1, 4))
	container_tela_interna.add_child(card_resumo)
	
	var vbox_res = VBoxContainer.new()
	vbox_res.add_theme_constant_override("separation", 2)
	card_resumo.add_child(vbox_res)
	
	var hbox_moeda = HBoxContainer.new()
	hbox_moeda.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox_res.add_child(hbox_moeda)
	
	var ic_coin = TextureRect.new()
	ic_coin.texture = tex_moeda
	ic_coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic_coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic_coin.custom_minimum_size = Vector2(18, 18)
	hbox_moeda.add_child(ic_coin)
	
	var lbl_caixa = _criar_label(" CAIXA: R$ %d,00" % dj.saldo_reais, 11, Color("#e8c170"))
	hbox_moeda.add_child(lbl_caixa)
	
	var lbl_sub = _criar_label("Dia %d • %s\n%s" % [dj.dia_atual, dj.estacao_atual, dj.evento_climatico], 8, Color("#a4dddb"))
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox_res.add_child(lbl_sub)
	
	var lbl_titulo_apps = _criar_label("APLICATIVOS DA FAZENDA", 9, Color("#c09473"))
	lbl_titulo_apps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	container_tela_interna.add_child(lbl_titulo_apps)
	
	# Grade 2x3 de Aplicativos com Ícones em Pixel Art
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_child(grid)
	
	var definicoes_apps = [
		{"id": "inventario", "nome": "Mochila", "sub": "Itens & Energia", "cor": Color("#25562e")},
		{"id": "financas", "nome": "Finanças", "sub": "Caixa & Crédito", "cor": Color("#253a5e")},
		{"id": "mercado", "nome": "AgroShop", "sub": "Sementes (1d)", "cor": Color("#752438")},
		{"id": "encomendas", "nome": "Entregas", "sub": "Contratos/Varejo", "cor": Color("#3c5e8b")},
		{"id": "artesanal", "nome": "Artesanal", "sub": "Agroindústria", "cor": Color("#4d2b32")},
		{"id": "clima", "nome": "Cerrado", "sub": "Clima & Dormir", "cor": Color("#394a50")}
	]
	
	for app_info in definicoes_apps:
		var btn_card = Button.new()
		btn_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn_card.custom_minimum_size = Vector2(112, 74)
		btn_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn_card.add_theme_stylebox_override("normal", _criar_stylebox(app_info["cor"], Color("#c09473"), 1, 5))
		btn_card.add_theme_stylebox_override("hover", _criar_stylebox(app_info["cor"].lightened(0.18), Color("#e8c170"), 2, 5))
		btn_card.add_theme_stylebox_override("pressed", _criar_stylebox(app_info["cor"].darkened(0.15), Color("#ffffff"), 2, 5))
		var id_alvo: String = app_info["id"]
		btn_card.pressed.connect(func(): abrir_app(id_alvo))
		
		var vbox_btn = VBoxContainer.new()
		vbox_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		vbox_btn.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox_btn.add_theme_constant_override("separation", 2)
		btn_card.add_child(vbox_btn)
		
		var tex_rect = TextureRect.new()
		tex_rect.texture = tex_apps[id_alvo]
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.custom_minimum_size = Vector2(36, 36)
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox_btn.add_child(tex_rect)
		
		var lbl_n = _criar_label(app_info["nome"], 9, Color("#ffffff"))
		lbl_n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox_btn.add_child(lbl_n)
		
		var lbl_s = _criar_label(app_info["sub"], 7, Color("#e8c170"))
		lbl_s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox_btn.add_child(lbl_s)
		
		grid.add_child(btn_card)
	
	# Botão Fechar Celular
	var btn_fechar = _criar_botao("Fechar Celular [C / Esc]", Color("#341c27"), Color("#ad7757"), 8)
	btn_fechar.pressed.connect(func(): _definir_celular_visivel(false))
	container_tela_interna.add_child(btn_fechar)

# ==========================================
# CABEÇALHO PADRÃO DOS APPS INTERNOS
# ==========================================
func _adicionar_cabecalho_app(titulo: String, cor_fundo: Color) -> void:
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	container_tela_interna.add_child(hbox)
	
	var btn_voltar = _criar_botao("◄ Home", Color("#341c27"), Color("#e8c170"), 8)
	btn_voltar.pressed.connect(func(): abrir_app("home"))
	hbox.add_child(btn_voltar)
	
	var painel_t = PanelContainer.new()
	painel_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	painel_t.add_theme_stylebox_override("panel", _criar_stylebox(cor_fundo, Color("#c09473"), 1, 3))
	hbox.add_child(painel_t)
	
	var lbl = _criar_label(titulo, 9, Color("#ffffff"))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	painel_t.add_child(lbl)

# ==========================================
# APP 1: MOCHILA / INVENTÁRIO COMPLETO
# ==========================================
func _construir_app_inventario() -> void:
	_adicionar_cabecalho_app("MOCHILA & ITENS", Color("#25562e"))
	var dj = DadosJogo.instancia
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_child(scroll)
	
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	
	for i in range(dj.slots.size()):
		var slot_data = dj.slots[i]
		var id_item: String = slot_data["id"]
		var qtd: int = int(slot_data["qtd"])
		if id_item == "" or qtd <= 0:
			continue
		if item_selecionado_id == "" or dj.contar_item(item_selecionado_id) <= 0:
			item_selecionado_id = id_item
		
		var selecionado: bool = (id_item == item_selecionado_id)
		var btn_slot = Button.new()
		btn_slot.custom_minimum_size = Vector2(52, 52)
		var cor_borda = Color("#e8c170") if selecionado else Color("#7a4841")
		var cor_bg = Color("#4d2b32") if selecionado else Color("#341c27")
		btn_slot.add_theme_stylebox_override("normal", _criar_stylebox(cor_bg, cor_borda, 2 if selecionado else 1, 4))
		btn_slot.add_theme_stylebox_override("hover", _criar_stylebox(Color("#602c2c"), Color("#e8c170"), 2, 4))
		var id_cap = id_item
		var idx_cap = i
		btn_slot.pressed.connect(func():
			item_selecionado_id = id_cap
			if idx_cap < 10:
				dj.selecionar_slot(idx_cap)
			_renderizar_tela_atual()
		)
		
		var tex_r = TextureRect.new()
		tex_r.texture = dj.obter_textura_item(id_item)
		tex_r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_r.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_r.offset_left = 4
		tex_r.offset_top = 4
		tex_r.offset_right = -4
		tex_r.offset_bottom = -4
		tex_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_slot.add_child(tex_r)
		
		var lbl_q = _criar_label("x%d" % qtd, 8, Color("#ffffff"))
		lbl_q.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		lbl_q.offset_left = -28
		lbl_q.offset_top = -14
		lbl_q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		btn_slot.add_child(lbl_q)
		
		grid.add_child(btn_slot)
	
	# Painel de Detalhes do Item Selecionado
	if item_selecionado_id != "" and dj.catalogo_itens.has(item_selecionado_id):
		var info = dj.obter_dados_item(item_selecionado_id)
		var card_det = PanelContainer.new()
		card_det.add_theme_stylebox_override("panel", _criar_stylebox(Color("#202e37"), Color("#c09473"), 1, 4))
		container_tela_interna.add_child(card_det)
		
		var vbox_d = VBoxContainer.new()
		vbox_d.add_theme_constant_override("separation", 3)
		card_det.add_child(vbox_d)
		
		var lbl_nome = _criar_label("%s (%s)" % [info["nome"], info["categoria"]], 9, Color("#e8c170"))
		vbox_d.add_child(lbl_nome)
		
		var lbl_desc = _criar_label(info["descricao"], 7, Color("#a8b5b2"))
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox_d.add_child(lbl_desc)
		
		var hbox_acoes = HBoxContainer.new()
		hbox_acoes.add_theme_constant_override("separation", 4)
		vbox_d.add_child(hbox_acoes)
		
		if int(info.get("energia_recupera", 0)) > 0:
			var btn_comer = _criar_botao("Consumir (+%d E)" % int(info["energia_recupera"]), Color("#25562e"), Color("#a8ca58"), 8)
			btn_comer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_comer.pressed.connect(func():
				var msg = dj.usar_item_por_id(item_selecionado_id)
				_mostrar_notificacao(msg)
				_renderizar_tela_atual()
			)
			hbox_acoes.add_child(btn_comer)
		
		if int(info.get("preco_venda", 0)) > 0:
			var preco_v = dj.obter_preco_mercado(item_selecionado_id, false)
			var btn_vender = _criar_botao("Carreta (+R$%d)" % preco_v, Color("#884b2b"), Color("#e8c170"), 8)
			btn_vender.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_vender.pressed.connect(func():
				var msg = dj.enviar_varejo_carreta(item_selecionado_id, 1)
				_mostrar_notificacao(msg)
				_renderizar_tela_atual()
			)
			hbox_acoes.add_child(btn_vender)

# ==========================================
# APP 2: FINANÇAS & SISTEMA MONETÁRIO (A.6.2)
# ==========================================
func _construir_app_financas() -> void:
	_adicionar_cabecalho_app("FINANÇAS & CRÉDITO", Color("#253a5e"))
	var dj = DadosJogo.instancia
	
	var card_caixa = PanelContainer.new()
	card_caixa.add_theme_stylebox_override("panel", _criar_stylebox(Color("#19332d"), Color("#75a743"), 1, 4))
	container_tela_interna.add_child(card_caixa)
	
	var vbox_c = VBoxContainer.new()
	vbox_c.add_theme_constant_override("separation", 2)
	card_caixa.add_child(vbox_c)
	
	vbox_c.add_child(_criar_label("SALDO EM CONTA: R$ %d,00" % dj.saldo_reais, 10, Color("#e8c170")))
	vbox_c.add_child(_criar_label("Carreta Varejo (Amanhã): +R$ %d,00" % dj.receita_varejo_pendente, 8, Color("#a8ca58")))
	vbox_c.add_child(_criar_label("Pedidos no Correio: %d lote(s)" % dj.entregas_correio_pendentes.size(), 8, Color("#73bed3")))
	
	# Linhas de Crédito Agrícola (A.6.2)
	container_tela_interna.add_child(_criar_label("LINHAS DE CRÉDITO RURAL:", 8, Color("#c09473")))
	
	# 1. Cooperativa Regional
	var card_coop = PanelContainer.new()
	card_coop.add_theme_stylebox_override("panel", _criar_stylebox(Color("#341c27"), Color("#ad7757"), 1, 3))
	container_tela_interna.add_child(card_coop)
	var vb_coop = VBoxContainer.new()
	card_coop.add_child(vb_coop)
	vb_coop.add_child(_criar_label("Cooperativa Regional (Juros 15%)", 8, Color("#e8c170")))
	if dj.divida_cooperativa == 0:
		var b_c = _criar_botao("Tomar R$ 1.000 Imediato", Color("#25562e"), Color("#a8ca58"), 8)
		b_c.pressed.connect(func():
			_mostrar_notificacao(dj.contratar_credito("cooperativa"))
			_renderizar_tela_atual()
		)
		vb_coop.add_child(b_c)
	else:
		var b_q = _criar_botao("Quitar Dívida (R$ %d)" % dj.divida_cooperativa, Color("#752438"), Color("#e8c170"), 8)
		b_q.pressed.connect(func():
			_mostrar_notificacao(dj.quitar_divida("cooperativa"))
			_renderizar_tela_atual()
		)
		vb_coop.add_child(b_q)
	
	# 2. Pronaf Agricultura Familiar
	var card_pro = PanelContainer.new()
	card_pro.add_theme_stylebox_override("panel", _criar_stylebox(Color("#202e37"), Color("#4f8fba"), 1, 3))
	container_tela_interna.add_child(card_pro)
	var vb_pro = VBoxContainer.new()
	card_pro.add_child(vb_pro)
	vb_pro.add_child(_criar_label("Linha Gov. Pronaf (Juros 4%)", 8, Color("#73bed3")))
	if dj.divida_pronaf == 0:
		var b_p = _criar_botao("Financiar R$ 500 Subsidiado", Color("#253a5e"), Color("#73bed3"), 8)
		b_p.pressed.connect(func():
			_mostrar_notificacao(dj.contratar_credito("pronaf"))
			_renderizar_tela_atual()
		)
		vb_pro.add_child(b_p)
	else:
		var b_qp = _criar_botao("Quitar Pronaf (R$ %d)" % dj.divida_pronaf, Color("#752438"), Color("#e8c170"), 8)
		b_qp.pressed.connect(func():
			_mostrar_notificacao(dj.quitar_divida("pronaf"))
			_renderizar_tela_atual()
		)
		vb_pro.add_child(b_qp)
	
	# Extrato de Transações
	container_tela_interna.add_child(_criar_label("EXTRATO BANCÁRIO:", 8, Color("#c09473")))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_child(scroll)
	var vb_ext = VBoxContainer.new()
	vb_ext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vb_ext)
	for linha in dj.historico_transacoes:
		var l = _criar_label(linha, 7, Color("#a8b5b2"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_ext.add_child(l)

# ==========================================
# APP 3: AGROSHOP / MERCADO VIA CELULAR (A.6.1)
# ==========================================
func _construir_app_mercado() -> void:
	_adicionar_cabecalho_app("AGROSHOP (ENTREGA 1D)", Color("#752438"))
	var dj = DadosJogo.instancia
	
	var lbl_info = _criar_label("Compras chegam amanhã na Caixa de Correio!", 7, Color("#e8c170"))
	lbl_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	container_tela_interna.add_child(lbl_info)
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_child(scroll)
	
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	scroll.add_child(vbox)
	
	var itens_loja = ["sementes", "milho", "feijao", "mandioca", "arroz", "cana", "abobora", "melancia", "soja", "capim", "biofertilizante"]
	for item_id in itens_loja:
		var info = dj.obter_dados_item(item_id)
		var preco = dj.obter_preco_mercado(item_id, true)
		
		var card = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _criar_stylebox(Color("#341c27"), Color("#7a4841"), 1, 3))
		vbox.add_child(card)
		
		var hb = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		card.add_child(hb)
		
		var tr = TextureRect.new()
		tr.texture = dj.obter_textura_item(item_id)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(26, 26)
		hb.add_child(tr)
		
		var vb_txt = VBoxContainer.new()
		vb_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb_txt)
		vb_txt.add_child(_criar_label(info["nome"], 8, Color("#ffffff")))
		vb_txt.add_child(_criar_label("Estoque: %d | R$ %d un." % [dj.contar_item(item_id), preco], 7, Color("#a8ca58")))
		
		var id_compra = item_id
		var btn_c = _criar_botao("Pedir", Color("#25562e"), Color("#e8c170"), 8)
		btn_c.pressed.connect(func():
			_mostrar_notificacao(dj.comprar_insumo_celular(id_compra, 1))
			_renderizar_tela_atual()
		)
		hb.add_child(btn_c)

# ==========================================
# APP 4: PAINEL DE ENCOMENDAS & VAREJO (A.6.2)
# ==========================================
func _construir_app_encomendas() -> void:
	_adicionar_cabecalho_app("CONTRATOS & ENCOMENDAS", Color("#3c5e8b"))
	var dj = DadosJogo.instancia
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_child(scroll)
	
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 5)
	scroll.add_child(vbox)
	
	for i in range(dj.contratos_encomendas.size()):
		var c = dj.contratos_encomendas[i]
		var item_id: String = c["item_id"]
		var info = dj.obter_dados_item(item_id)
		var tenho: int = dj.contar_item(item_id)
		var req: int = int(c["qtd"])
		
		var card = PanelContainer.new()
		var cor_bg = Color("#19332d") if c["concluido"] else Color("#202e37")
		card.add_theme_stylebox_override("panel", _criar_stylebox(cor_bg, Color("#4f8fba"), 1, 4))
		vbox.add_child(card)
		
		var vb = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)
		
		vb.add_child(_criar_label(c["titulo"], 8, Color("#e8c170")))
		
		var hb = HBoxContainer.new()
		vb.add_child(hb)
		
		var tr = TextureRect.new()
		tr.texture = dj.obter_textura_item(item_id)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(24, 24)
		hb.add_child(tr)
		
		var lbl_p = _criar_label("%d/%d %s\nPrêmio: R$ %d" % [tenho, req, info["nome"], int(c["recompensa"])], 7, Color("#ffffff"))
		lbl_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(lbl_p)
		
		if c["concluido"]:
			hb.add_child(_criar_label("PAGO ✔", 8, Color("#a8ca58")))
		else:
			var idx_c = i
			var btn_ent = _criar_botao("Entregar", Color("#25562e") if tenho >= req else Color("#394a50"), Color("#e8c170"), 8)
			btn_ent.pressed.connect(func():
				_mostrar_notificacao(dj.cumprir_contrato(idx_c))
				_renderizar_tela_atual()
			)
			hb.add_child(btn_ent)

# ==========================================
# APP 5: AGROINDÚSTRIA CAIPIRA / RECEITAS (A.5.2 TABELA A.1)
# ==========================================
func _construir_app_artesanal() -> void:
	_adicionar_cabecalho_app("AGROINDÚSTRIA CAIPIRA", Color("#4d2b32"))
	var dj = DadosJogo.instancia
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_child(scroll)
	
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 5)
	scroll.add_child(vbox)
	
	for i in range(dj.receitas_craft.size()):
		var r = dj.receitas_craft[i]
		var ing_info = dj.obter_dados_item(r["ingrediente_id"])
		var prod_info = dj.obter_dados_item(r["produto_id"])
		var tenho_ing = dj.contar_item(r["ingrediente_id"])
		
		var card = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _criar_stylebox(Color("#341c27"), Color("#c09473"), 1, 4))
		vbox.add_child(card)
		
		var vb = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)
		
		vb.add_child(_criar_label(r["estacao"], 8, Color("#e8c170")))
		
		var hb = HBoxContainer.new()
		vb.add_child(hb)
		
		var tr = TextureRect.new()
		tr.texture = dj.obter_textura_item(r["produto_id"])
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(26, 26)
		hb.add_child(tr)
		
		var txt_rec = "%dx %s (Tem %d)\n➔ %dx %s (R$ %d)" % [
			int(r["ingrediente_qtd"]), ing_info["nome"], tenho_ing,
			int(r["produto_qtd"]), prod_info["nome"], int(prod_info["preco_venda"])
		]
		var lbl_r = _criar_label(txt_rec, 7, Color("#ffffff"))
		lbl_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(lbl_r)
		
		var idx_r = i
		var btn_p = _criar_botao("Fazer", Color("#25562e"), Color("#a8ca58"), 8)
		btn_p.pressed.connect(func():
			_mostrar_notificacao(dj.produzir_receita(idx_r))
			_renderizar_tela_atual()
		)
		hb.add_child(btn_p)

# ==========================================
# APP 6: BIOMA CERRADO, CLIMA EMBRAPA & DORMIR/SALVAR
# ==========================================
func _construir_app_clima() -> void:
	_adicionar_cabecalho_app("BIOMA & ROTINA DIÁRIA", Color("#394a50"))
	var dj = DadosJogo.instancia
	
	var card_clima = PanelContainer.new()
	card_clima.add_theme_stylebox_override("panel", _criar_stylebox(Color("#202e37"), Color("#73bed3"), 1, 4))
	container_tela_interna.add_child(card_clima)
	
	var vb_c = VBoxContainer.new()
	vb_c.add_theme_constant_override("separation", 3)
	card_clima.add_child(vb_c)
	
	vb_c.add_child(_criar_label("BOLETIM EMBRAPA CERRADO", 9, Color("#73bed3")))
	vb_c.add_child(_criar_label("Calendário: Dia %d (Mês %d)" % [dj.dia_atual, dj.mes_atual], 8, Color("#ffffff")))
	vb_c.add_child(_criar_label("Estação: %s" % dj.estacao_atual, 8, Color("#e8c170")))
	vb_c.add_child(_criar_label("Clima: %s" % dj.evento_climatico, 8, Color("#a8ca58")))
	
	var card_eco = PanelContainer.new()
	card_eco.add_theme_stylebox_override("panel", _criar_stylebox(Color("#19332d"), Color("#468232"), 1, 4))
	container_tela_interna.add_child(card_eco)
	
	var vb_e = VBoxContainer.new()
	vb_e.add_theme_constant_override("separation", 2)
	card_eco.add_child(vb_e)
	vb_e.add_child(_criar_label("MANEJO ECOLÓGICO ATIVO:", 8, Color("#a8ca58")))
	var lbl_eco = _criar_label("• Pequizeiros em pé atraem o Lobo-guará, que espanta manadas de javalis.\n• Uso de Biofertilizante preserva as abelhas nativas e a produtividade.", 7, Color("#ffffff"))
	lbl_eco.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_e.add_child(lbl_eco)
	
	var btn_dormir = _criar_botao("🌙 Dormir & Salvar Progresso (Restaurar 100% Energia)", Color("#253a5e"), Color("#e8c170"), 8)
	btn_dormir.custom_minimum_size = Vector2(0, 36)
	btn_dormir.pressed.connect(func():
		var msg = dj.dormir_e_salvar()
		_mostrar_notificacao(msg)
		_renderizar_tela_atual()
	)
	container_tela_interna.add_child(btn_dormir)

# ==========================================
# UTILITÁRIOS DE ESTILO E ATUALIZAÇÃO
# ==========================================
func _atualizar_hud() -> void:
	var dj = DadosJogo.instancia
	if dj == null:
		return
	if label_hud_saldo != null:
		label_hud_saldo.text = "R$ %d" % dj.saldo_reais
	if label_status_saldo != null:
		label_status_saldo.text = "R$ %d" % dj.saldo_reais
	if barra_energia != null:
		barra_energia.value = dj.energia
	if label_energia != null:
		label_energia.text = "%d/%d" % [int(dj.energia), int(dj.energia_maxima)]
	if label_hud_estacao != null:
		label_hud_estacao.text = "Dia %d • %s • %s" % [dj.dia_atual, dj.estacao_atual, dj.evento_climatico]

func _mostrar_notificacao(msg: String) -> void:
	if label_banner_notificacao != null and msg != "":
		label_banner_notificacao.text = msg

func _on_saldo_alterado(_novo: int) -> void:
	_atualizar_hud()

func _on_inventario_atualizado() -> void:
	_atualizar_hud()

func _on_atributos_alterados(_e: float, _s: float) -> void:
	_atualizar_hud()

func _on_notificacao_celular(msg: String) -> void:
	_mostrar_notificacao(msg)
	_atualizar_hud()

func _on_dia_avancou(_d: int, _est: String, _cli: String) -> void:
	_atualizar_hud()

func _criar_label(texto: String, tamanho: int, cor: Color) -> Label:
	var l = Label.new()
	l.text = texto
	if fonte_pixel != null:
		l.add_theme_font_override("font", fonte_pixel)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color("#10141f"))
	l.add_theme_constant_override("outline_size", 1)
	return l

func _criar_botao(texto: String, cor_bg: Color, cor_borda: Color, tam_fonte: int = 9) -> Button:
	var b = Button.new()
	b.text = texto
	if fonte_pixel != null:
		b.add_theme_font_override("font", fonte_pixel)
	b.add_theme_font_size_override("font_size", tam_fonte)
	b.add_theme_color_override("font_color", Color("#ffffff"))
	b.add_theme_color_override("font_hover_color", Color("#e8c170"))
	b.add_theme_stylebox_override("normal", _criar_stylebox(cor_bg, cor_borda, 1, 3))
	b.add_theme_stylebox_override("hover", _criar_stylebox(cor_bg.lightened(0.18), Color("#e8c170"), 1, 3))
	b.add_theme_stylebox_override("pressed", _criar_stylebox(cor_bg.darkened(0.15), Color("#ffffff"), 1, 3))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b

func _criar_stylebox(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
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

