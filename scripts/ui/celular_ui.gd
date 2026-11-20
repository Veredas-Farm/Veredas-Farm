class_name CelularUI
extends Control

## Interface em Pixel Art de Celular Horizontal ("VeredasOS") com Aplicativos:
## 1. Inventário (Mochila)
## 2. Finanças & Crédito (Sistema Monetário)
## 3. AgroShop (Mercado via Celular com entrega no Correio em 1 dia)
## 4. Encomendas & Varejo (Contratos e Carreta diária)
## 5. Artesanal (Agroindústria Caipira - Tabela A.1)
## 6. Bioma & Rotina (Clima Embrapa, Ecologia do Cerrado e Dormir/Salvar)

var fonte_pixel: Font = preload("res://old_assets/Fonts/Silkscreen-Regular.ttf")
var tex_celular_frame: Texture2D = preload("res://old_assets/UI/celular_frame.png")
var tex_moeda: Texture2D = preload("res://old_assets/UI/icone_moeda.png")

var tex_apps: Dictionary = {
	"inventario": preload("res://old_assets/UI/app_inventario.png"),
	"financas": preload("res://old_assets/UI/app_financas.png"),
	"mercado": preload("res://old_assets/UI/app_mercado.png"),
	"encomendas": preload("res://old_assets/UI/app_encomendas.png"),
	"artesanal": preload("res://old_assets/UI/app_artesanal.png"),
	"clima": preload("res://old_assets/UI/app_clima.png")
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

# Referências de nós do Celular Horizontal
var overlay_fundo: ColorRect
var container_celular: Control
var painel_tela: Control
var btn_home_fisico: Button
var label_status_hora: Label
var label_status_saldo: Label
var label_status_clima: Label
var label_banner_notificacao: Label
var container_tela_interna: Control

# Geometria base da moldura em pixel art horizontal iPhone 4 Prata (196x88)
const FRAME_W: float = 196.0
const FRAME_H: float = 88.0
const SCREEN_X: float = 28.0
const SCREEN_Y: float = 7.0
const SCREEN_W: float = 141.0
const SCREEN_H: float = 73.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_configurar_nitidez_fonte()
	
	_construir_hud_superior()
	_construir_celular_horizontal()
	
	get_viewport().size_changed.connect(_ajustar_escala_responsiva)
	_ajustar_escala_responsiva()
	
	call_deferred("_conectar_sinais")
	_definir_celular_visivel(false)

func _configurar_nitidez_fonte() -> void:
	if fonte_pixel is FontFile:
		var ff: FontFile = fonte_pixel as FontFile
		ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		ff.generate_mipmaps = false
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

func _conectar_sinais() -> void:
	if DadosJogo != null:
		if not DadosJogo.saldo_alterado.is_connected(_on_saldo_alterado):
			DadosJogo.saldo_alterado.connect(_on_saldo_alterado)
		if not DadosJogo.inventario_atualizado.is_connected(_on_inventario_atualizado):
			DadosJogo.inventario_atualizado.connect(_on_inventario_atualizado)
		if not DadosJogo.atributos_alterados.is_connected(_on_atributos_alterados):
			DadosJogo.atributos_alterados.connect(_on_atributos_alterados)
		if not DadosJogo.notificacao_celular.is_connected(_on_notificacao_celular):
			DadosJogo.notificacao_celular.connect(_on_notificacao_celular)
		if not DadosJogo.dia_avancou.is_connected(_on_dia_avancou):
			DadosJogo.dia_avancou.connect(_on_dia_avancou)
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
		elif event.keycode == KEY_F11:
			var mode = DisplayServer.window_get_mode()
			if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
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
		_ajustar_escala_responsiva()
		_atualizar_hud()
		_renderizar_tela_atual()

# ==========================================
# 1. HUD SUPERIOR ESQUERDO (MOEDA, ENERGIA, CLIMA E BOTÃO DO CELULAR)
# ==========================================
func _construir_hud_superior() -> void:
	var painel_hud = PanelContainer.new()
	painel_hud.name = "PainelHUD"
	painel_hud.position = Vector2(16, 14)
	painel_hud.add_theme_stylebox_override("panel", _criar_stylebox(Color("#151d28e8"), Color("#c09473"), 2, 5))
	add_child(painel_hud)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	painel_hud.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)
	
	# Linha 1: Moeda + Saldo R$ + Botão Celular
	var hbox_topo = HBoxContainer.new()
	hbox_topo.add_theme_constant_override("separation", 10)
	vbox.add_child(hbox_topo)
	
	var icon_coin = TextureRect.new()
	icon_coin.texture = tex_moeda
	icon_coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_coin.custom_minimum_size = Vector2(24, 24)
	hbox_topo.add_child(icon_coin)
	
	label_hud_saldo = _criar_label("R$ 650", 16, Color("#e8c170"))
	hbox_topo.add_child(label_hud_saldo)
	
	var espacador = Control.new()
	espacador.custom_minimum_size = Vector2(10, 0)
	hbox_topo.add_child(espacador)
	
	btn_abrir_celular = _criar_botao("📱 Celular [C]", Color("#253a5e"), Color("#73bed3"), 12)
	btn_abrir_celular.custom_minimum_size = Vector2(128, 28)
	btn_abrir_celular.pressed.connect(alternar_celular)
	hbox_topo.add_child(btn_abrir_celular)
	
	# Linha 2: Barra de Energia
	var hbox_energia = HBoxContainer.new()
	hbox_energia.add_theme_constant_override("separation", 8)
	vbox.add_child(hbox_energia)
	
	var lbl_e_titulo = _criar_label("ENERGIA:", 12, Color("#a8ca58"))
	hbox_energia.add_child(lbl_e_titulo)
	
	barra_energia = ProgressBar.new()
	barra_energia.custom_minimum_size = Vector2(130, 14)
	barra_energia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra_energia.max_value = 100.0
	barra_energia.value = 100.0
	barra_energia.show_percentage = false
	barra_energia.add_theme_stylebox_override("background", _criar_stylebox(Color("#10141f"), Color("#394a50"), 1, 3))
	barra_energia.add_theme_stylebox_override("fill", _criar_stylebox(Color("#468232"), Color("#a8ca58"), 1, 3))
	hbox_energia.add_child(barra_energia)
	
	label_energia = _criar_label("100/100", 12, Color("#ffffff"))
	hbox_energia.add_child(label_energia)
	
	# Linha 3: Dia, Estação e Evento Climático
	label_hud_estacao = _criar_label("Dia 1 • Estação Seca • Sol do Cerrado", 12, Color("#a4dddb"))
	vbox.add_child(label_hud_estacao)

# ==========================================
# 2. ESTRUTURA EM PIXEL ART DO CELULAR NA HORIZONTAL (PAISAGEM)
# ==========================================
func _construir_celular_horizontal() -> void:
	overlay_fundo = ColorRect.new()
	overlay_fundo.name = "OverlayEscuro"
	overlay_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_fundo.color = Color(0.04, 0.05, 0.09, 0.72)
	overlay_fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_fundo.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_definir_celular_visivel(false)
	)
	add_child(overlay_fundo)
	
	container_celular = Control.new()
	container_celular.name = "CelularPixelArtHorizontal"
	container_celular.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(container_celular)
	
	# Textura da carcaça horizontal em Pixel Art gerada pelo PixelLab (187x95)
	var frame_rect = TextureRect.new()
	frame_rect.name = "CarcacaHorizontalPixelArt"
	frame_rect.texture = tex_celular_frame
	frame_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame_rect.stretch_mode = TextureRect.STRETCH_SCALE
	frame_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	container_celular.add_child(frame_rect)
	
	# Tela widescreen interna do celular (Control puro para respeitar exatamente size e clip_contents)
	var painel_tela_ctrl = Control.new()
	painel_tela_ctrl.name = "TelaVeredasOS"
	painel_tela_ctrl.clip_contents = true
	container_celular.add_child(painel_tela_ctrl)
	painel_tela = painel_tela_ctrl
	
	var bg_tela = Panel.new()
	bg_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_tela.add_theme_stylebox_override("panel", _criar_stylebox(Color("#172038"), Color("#3c5e8b"), 2, 4))
	painel_tela.add_child(bg_tela)
	
	# Barra de Status Superior Widescreen (ancorada no topo com 34px)
	var barra_status = PanelContainer.new()
	barra_status.name = "BarraStatus"
	barra_status.add_theme_stylebox_override("panel", _criar_stylebox(Color("#10141f"), Color("#253a5e"), 1, 0))
	painel_tela.add_child(barra_status)
	
	var margin_status = MarginContainer.new()
	margin_status.add_theme_constant_override("margin_left", 14)
	margin_status.add_theme_constant_override("margin_top", 4)
	margin_status.add_theme_constant_override("margin_right", 14)
	margin_status.add_theme_constant_override("margin_bottom", 4)
	barra_status.add_child(margin_status)
	
	var hbox_status = HBoxContainer.new()
	hbox_status.add_theme_constant_override("separation", 16)
	margin_status.add_child(hbox_status)
	
	var lbl_sinal = _criar_label("▲ VEREDAS-4G", 13, Color("#73bed3"))
	hbox_status.add_child(lbl_sinal)
	
	label_status_clima = _criar_label("Dia 1 • Estação Seca", 13, Color("#a4dddb"))
	label_status_clima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_status_clima.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hbox_status.add_child(label_status_clima)
	
	label_status_hora = _criar_label("06:00", 14, Color("#ffffff"))
	hbox_status.add_child(label_status_hora)
	
	var hbox_saldo_top = HBoxContainer.new()
	hbox_saldo_top.add_theme_constant_override("separation", 6)
	hbox_status.add_child(hbox_saldo_top)
	
	var ic_top = TextureRect.new()
	ic_top.texture = tex_moeda
	ic_top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic_top.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_top.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic_top.custom_minimum_size = Vector2(18, 18)
	hbox_saldo_top.add_child(ic_top)
	
	label_status_saldo = _criar_label("R$ 650,00", 14, Color("#e8c170"))
	hbox_saldo_top.add_child(label_status_saldo)
	
	# Área Central de Conteúdo Dinâmico dos Apps (Widescreen com clip_contents rigoroso)
	var area_meio = Control.new()
	area_meio.name = "AreaMeioApps"
	area_meio.clip_contents = true
	painel_tela.add_child(area_meio)
	
	container_tela_interna = VBoxContainer.new()
	container_tela_interna.add_theme_constant_override("separation", 6)
	area_meio.add_child(container_tela_interna)
	
	# Rodapé de Notificação fixo na base da Tela (28px)
	var barra_notif = PanelContainer.new()
	barra_notif.name = "BarraNotif"
	barra_notif.add_theme_stylebox_override("panel", _criar_stylebox(Color("#10141f"), Color("#394a50"), 1, 0))
	painel_tela.add_child(barra_notif)
	
	var margin_notif = MarginContainer.new()
	margin_notif.add_theme_constant_override("margin_left", 12)
	margin_notif.add_theme_constant_override("margin_top", 5)
	margin_notif.add_theme_constant_override("margin_right", 12)
	margin_notif.add_theme_constant_override("margin_bottom", 5)
	barra_notif.add_child(margin_notif)
	
	label_banner_notificacao = _criar_label("Bem-vindo ao VeredasOS Horizontal! Clique em um aplicativo ou pressione [C / Esc].", 12, Color("#a8ca58"))
	label_banner_notificacao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_banner_notificacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	margin_notif.add_child(label_banner_notificacao)
	
	# Botão Home físico na lateral direita da carcaça horizontal
	btn_home_fisico = Button.new()
	btn_home_fisico.name = "BotaoHomeFisico"
	btn_home_fisico.flat = true
	btn_home_fisico.tooltip_text = "Voltar para a Tela Inicial (Home)"
	btn_home_fisico.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_home_fisico.pressed.connect(func(): abrir_app("home"))
	container_celular.add_child(btn_home_fisico)

func _ajustar_escala_responsiva() -> void:
	if container_celular == null or painel_tela == null:
		return
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x <= 0 or vp_size.y <= 0:
		vp_size = Vector2(1280, 720)
	
	# Calcula a escala ideal para aproveitar a largura e altura do monitor sem cobrir a hotbar
	var max_w: float = vp_size.x * 0.86
	var max_h: float = (vp_size.y - 72.0) * 0.90
	var escala: float = clampf(minf(max_w / FRAME_W, max_h / FRAME_H), 3.6, 6.4)
	
	var larg_cel: float = roundf(FRAME_W * escala)
	var alt_cel: float = roundf(FRAME_H * escala)
	
	container_celular.custom_minimum_size = Vector2(larg_cel, alt_cel)
	container_celular.size = Vector2(larg_cel, alt_cel)
	container_celular.position = Vector2(
		roundf((vp_size.x - larg_cel) * 0.5),
		roundf((vp_size.y - 46.0 - alt_cel) * 0.5)
	)
	
	var scr_size = Vector2(roundf(SCREEN_W * escala), roundf(SCREEN_H * escala))
	painel_tela.position = Vector2(roundf(SCREEN_X * escala), roundf(SCREEN_Y * escala))
	painel_tela.size = scr_size
	painel_tela.custom_minimum_size = scr_size
	
	var alt_topo: float = 32.0
	var alt_rodape: float = 28.0
	var alt_meio: float = maxf(100.0, scr_size.y - alt_topo - alt_rodape)
	
	for ch in painel_tela.get_children():
		if ch.name == "BarraStatus":
			ch.position = Vector2.ZERO
			ch.size = Vector2(scr_size.x, alt_topo)
		elif ch.name == "BarraNotif":
			ch.position = Vector2(0.0, scr_size.y - alt_rodape)
			ch.size = Vector2(scr_size.x, alt_rodape)
		elif ch.name == "AreaMeioApps":
			ch.position = Vector2(12.0, alt_topo + 6.0)
			ch.size = Vector2(scr_size.x - 24.0, alt_meio - 12.0)
			if container_tela_interna != null:
				container_tela_interna.position = Vector2.ZERO
				container_tela_interna.size = ch.size
		elif ch is Control:
			ch.position = Vector2.ZERO
			ch.size = scr_size
	
	if btn_home_fisico != null:
		btn_home_fisico.position = Vector2(roundf(172.0 * escala), roundf(34.0 * escala))
		btn_home_fisico.size = Vector2(roundf(19.0 * escala), roundf(20.0 * escala))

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
	if DadosJogo == null or container_tela_interna == null:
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
	call_deferred("_ajustar_escala_responsiva")

# ==========================================
# TELA HOME DO CELULAR HORIZONTAL (BARRA FINANCEIRA + GRADE 3x2 LARGA)
# ==========================================
func _construir_tela_home() -> void:
	var dj = DadosJogo
	
	# Banner superior com resumo financeiro, energia e botão rápido de fechar
	var card_resumo = PanelContainer.new()
	card_resumo.add_theme_stylebox_override("panel", _criar_stylebox(Color("#202e37"), Color("#4f8fba"), 2, 5))
	container_tela_interna.add_child(card_resumo)
	
	var margin_res = MarginContainer.new()
	margin_res.add_theme_constant_override("margin_left", 14)
	margin_res.add_theme_constant_override("margin_top", 8)
	margin_res.add_theme_constant_override("margin_right", 14)
	margin_res.add_theme_constant_override("margin_bottom", 8)
	card_resumo.add_child(margin_res)
	
	var hbox_res = HBoxContainer.new()
	hbox_res.add_theme_constant_override("separation", 18)
	margin_res.add_child(hbox_res)
	
	var ic_coin = TextureRect.new()
	ic_coin.texture = tex_moeda
	ic_coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic_coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic_coin.custom_minimum_size = Vector2(28, 28)
	hbox_res.add_child(ic_coin)
	
	var vb_caixa = VBoxContainer.new()
	vb_caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_caixa.add_theme_constant_override("separation", 2)
	hbox_res.add_child(vb_caixa)
	
	vb_caixa.add_child(_criar_label("CAIXA DA FAZENDA: R$ %d,00" % dj.saldo_reais, 16, Color("#e8c170")))
	vb_caixa.add_child(_criar_label("Carreta Amanhã: +R$ %d,00  |  Correio: %d pedido(s)  |  Energia: %d/%d" % [
		dj.receita_varejo_pendente, dj.entregas_correio_pendentes.size(), int(dj.energia), int(dj.energia_maxima)
	], 12, Color("#a4dddb")))
	
	var btn_fechar = _criar_botao("✖ Fechar [C / Esc]", Color("#341c27"), Color("#ad7757"), 12)
	btn_fechar.custom_minimum_size = Vector2(150, 34)
	btn_fechar.pressed.connect(func(): _definir_celular_visivel(false))
	hbox_res.add_child(btn_fechar)
	
	# Grade 3 Colunas x 2 Linhas de Aplicativos com Ícones Grandes e Texto Nítido
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_child(grid)
	
	var definicoes_apps = [
		{"id": "inventario", "nome": "MOCHILA", "sub": "Inventário & Energia", "cor": Color("#25562e")},
		{"id": "financas", "nome": "FINANÇAS", "sub": "Caixa, Pronaf & Crédito", "cor": Color("#253a5e")},
		{"id": "mercado", "nome": "AGROSHOP", "sub": "Sementes & Mudas (1d)", "cor": Color("#752438")},
		{"id": "encomendas", "nome": "ENTREGAS", "sub": "Contratos & Varejo", "cor": Color("#3c5e8b")},
		{"id": "artesanal", "nome": "ARTESANAL", "sub": "Agroindústria Caipira", "cor": Color("#4d2b32")},
		{"id": "clima", "nome": "CERRADO", "sub": "Clima Embrapa & Dormir", "cor": Color("#394a50")}
	]
	
	for app_info in definicoes_apps:
		var btn_card = Button.new()
		btn_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn_card.custom_minimum_size = Vector2(160, 76)
		btn_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn_card.add_theme_stylebox_override("normal", _criar_stylebox(app_info["cor"], Color("#c09473"), 2, 6))
		btn_card.add_theme_stylebox_override("hover", _criar_stylebox(app_info["cor"].lightened(0.18), Color("#e8c170"), 2, 6))
		btn_card.add_theme_stylebox_override("pressed", _criar_stylebox(app_info["cor"].darkened(0.15), Color("#ffffff"), 2, 6))
		var id_alvo: String = app_info["id"]
		btn_card.pressed.connect(func(): abrir_app(id_alvo))
		
		var hbox_btn = HBoxContainer.new()
		hbox_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		hbox_btn.offset_left = 14
		hbox_btn.offset_top = 8
		hbox_btn.offset_right = -14
		hbox_btn.offset_bottom = -8
		hbox_btn.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox_btn.add_theme_constant_override("separation", 12)
		btn_card.add_child(hbox_btn)
		
		var tex_rect = TextureRect.new()
		tex_rect.texture = tex_apps[id_alvo]
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.custom_minimum_size = Vector2(48, 48)
		tex_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox_btn.add_child(tex_rect)
		
		var vbox_txt = VBoxContainer.new()
		vbox_txt.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox_txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vbox_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox_txt.add_theme_constant_override("separation", 4)
		hbox_btn.add_child(vbox_txt)
		
		var lbl_n = _criar_label(app_info["nome"], 15, Color("#ffffff"))
		vbox_txt.add_child(lbl_n)
		
		var lbl_s = _criar_label(app_info["sub"], 11, Color("#e8c170"))
		lbl_s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox_txt.add_child(lbl_s)
		
		grid.add_child(btn_card)

# ==========================================
# CABEÇALHO PADRÃO DOS APPS INTERNOS
# ==========================================
func _adicionar_cabecalho_app(titulo: String, cor_fundo: Color) -> void:
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	container_tela_interna.add_child(hbox)
	
	var btn_voltar = _criar_botao("◄ VOLTAR HOME", Color("#341c27"), Color("#e8c170"), 13)
	btn_voltar.custom_minimum_size = Vector2(148, 34)
	btn_voltar.pressed.connect(func(): abrir_app("home"))
	hbox.add_child(btn_voltar)
	
	var painel_t = PanelContainer.new()
	painel_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	painel_t.add_theme_stylebox_override("panel", _criar_stylebox(cor_fundo, Color("#c09473"), 2, 4))
	hbox.add_child(painel_t)
	
	var lbl = _criar_label(titulo, 15, Color("#ffffff"))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	painel_t.add_child(lbl)
	
	var btn_fechar = _criar_botao("✖ [Esc]", Color("#341c27"), Color("#ad7757"), 13)
	btn_fechar.custom_minimum_size = Vector2(90, 34)
	btn_fechar.pressed.connect(func(): _definir_celular_visivel(false))
	hbox.add_child(btn_fechar)

# ==========================================
# APP 1: MOCHILA / INVENTÁRIO COMPLETO (LAYOUT DIVIDIDO ESQUERDA/DIREITA)
# ==========================================
func _construir_app_inventario() -> void:
	_adicionar_cabecalho_app("MOCHILA & ARMAZÉM DA FAZENDA", Color("#25562e"))
	var dj = DadosJogo
	
	var hbox_split = HBoxContainer.new()
	hbox_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_split.add_theme_constant_override("separation", 14)
	container_tela_interna.add_child(hbox_split)
	
	# Coluna Esquerda: Grade de Slots (5 colunas) com Mochila + Armazém
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.25
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hbox_split.add_child(scroll)
	
	var vbox_grades = VBoxContainer.new()
	vbox_grades.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_grades.add_theme_constant_override("separation", 10)
	scroll.add_child(vbox_grades)
	
	# --- SEÇÃO 1: MOCHILA / INVENTÁRIO PESSOAL ---
	vbox_grades.add_child(_criar_label("MOCHILA PESSOAL (HOTBAR):", 12, Color("#73bed3")))
	var grid_mochila = GridContainer.new()
	grid_mochila.columns = 5
	grid_mochila.add_theme_constant_override("h_separation", 8)
	grid_mochila.add_theme_constant_override("v_separation", 8)
	grid_mochila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_grades.add_child(grid_mochila)
	
	for i in range(dj.slots.size()):
		var slot_data = dj.slots[i]
		var id_item: String = slot_data["id"]
		var qtd: int = int(slot_data["qtd"])
		if id_item == "" or qtd <= 0:
			continue
		if item_selecionado_id == "" or dj.contar_item(item_selecionado_id) <= 0:
			item_selecionado_id = id_item
		grid_mochila.add_child(_criar_botao_slot_celular(id_item, qtd, i, true))
		
	# --- SEÇÃO 2: ARMAZÉM DA CASA ---
	vbox_grades.add_child(_criar_label("ARMAZÉM DA CASA:", 12, Color("#e8c170")))
	var grid_armazem = GridContainer.new()
	grid_armazem.columns = 5
	grid_armazem.add_theme_constant_override("h_separation", 8)
	grid_armazem.add_theme_constant_override("v_separation", 8)
	grid_armazem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_grades.add_child(grid_armazem)
	
	for i in range(dj.armazem_slots.size()):
		var slot_data = dj.armazem_slots[i]
		var id_item: String = slot_data["id"]
		var qtd: int = int(slot_data["qtd"])
		if id_item == "" or qtd <= 0:
			continue
		if item_selecionado_id == "" or dj.contar_item(item_selecionado_id) <= 0:
			item_selecionado_id = id_item
		grid_armazem.add_child(_criar_botao_slot_celular(id_item, qtd, i, false))
	
	# Coluna Direita: Painel Amplo de Detalhes e Ações do Item Selecionado
	if item_selecionado_id != "" and dj.catalogo_itens.has(item_selecionado_id):
		var info = dj.obter_dados_item(item_selecionado_id)
		var card_det = PanelContainer.new()
		card_det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_det.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card_det.size_flags_stretch_ratio = 1.0
		card_det.add_theme_stylebox_override("panel", _criar_stylebox(Color("#202e37"), Color("#c09473"), 2, 5))
		hbox_split.add_child(card_det)
		
		var margin_d = MarginContainer.new()
		margin_d.add_theme_constant_override("margin_left", 14)
		margin_d.add_theme_constant_override("margin_top", 12)
		margin_d.add_theme_constant_override("margin_right", 14)
		margin_d.add_theme_constant_override("margin_bottom", 12)
		card_det.add_child(margin_d)
		
		var vbox_d = VBoxContainer.new()
		vbox_d.add_theme_constant_override("separation", 8)
		margin_d.add_child(vbox_d)
		
		var hb_item_top = HBoxContainer.new()
		hb_item_top.add_theme_constant_override("separation", 12)
		vbox_d.add_child(hb_item_top)
		
		var ic_grande = TextureRect.new()
		ic_grande.texture = dj.obter_textura_item(item_selecionado_id)
		ic_grande.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic_grande.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic_grande.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic_grande.custom_minimum_size = Vector2(48, 48)
		hb_item_top.add_child(ic_grande)
		
		var vb_tit = VBoxContainer.new()
		vb_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb_item_top.add_child(vb_tit)
		vb_tit.add_child(_criar_label(info["nome"], 15, Color("#e8c170")))
		
		var na_mochila: int = dj.contar_item(item_selecionado_id, false)
		var total_geral: int = dj.contar_item(item_selecionado_id, true)
		var no_armazem: int = total_geral - na_mochila
		vb_tit.add_child(_criar_label("Mochila: %d  |  Armazém: %d" % [na_mochila, no_armazem], 12, Color("#a4dddb")))
		
		var lbl_desc = _criar_label(info["descricao"], 12, Color("#ffffff"))
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox_d.add_child(lbl_desc)
		
		var hbox_acoes = HBoxContainer.new()
		hbox_acoes.add_theme_constant_override("separation", 8)
		vbox_d.add_child(hbox_acoes)
		
		if int(info.get("energia_recupera", 0)) > 0:
			var btn_comer = _criar_botao("🍽 Consumir (+%d E)" % int(info["energia_recupera"]), Color("#25562e"), Color("#a8ca58"), 12)
			btn_comer.custom_minimum_size = Vector2(0, 34)
			btn_comer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_comer.pressed.connect(func():
				var msg = dj.usar_item_por_id(item_selecionado_id)
				_mostrar_notificacao(msg)
				_renderizar_tela_atual()
			)
			hbox_acoes.add_child(btn_comer)
		
		if int(info.get("preco_venda", 0)) > 0:
			var preco_v = dj.obter_preco_mercado(item_selecionado_id, false)
			var btn_vender = _criar_botao("🚚 Carreta (+R$ %d)" % preco_v, Color("#884b2b"), Color("#e8c170"), 12)
			btn_vender.custom_minimum_size = Vector2(0, 34)
			btn_vender.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_vender.pressed.connect(func():
				var msg = dj.enviar_varejo_carreta(item_selecionado_id, 1)
				_mostrar_notificacao(msg)
				_renderizar_tela_atual()
			)
			hbox_acoes.add_child(btn_vender)


func _criar_botao_slot_celular(id_item: String, qtd: int, indice: int, da_mochila: bool) -> Button:
	var dj = DadosJogo
	var selecionado: bool = (id_item == item_selecionado_id)
	var btn_slot = Button.new()
	btn_slot.custom_minimum_size = Vector2(58, 50)
	
	# Azul escuro para itens da Mochila, Bordô para itens do Armazém
	var cor_padrao = Color("#172038") if da_mochila else Color("#341c27")
	var borda_padrao = Color("#4f8fba") if da_mochila else Color("#7a4841")
	var cor_borda = Color("#e8c170") if selecionado else borda_padrao
	var cor_bg = Color("#4d2b32") if selecionado else cor_padrao
	
	btn_slot.add_theme_stylebox_override("normal", _criar_stylebox(cor_bg, cor_borda, 2 if selecionado else 1, 5))
	btn_slot.add_theme_stylebox_override("hover", _criar_stylebox(Color("#602c2c"), Color("#e8c170"), 2, 5))
	
	btn_slot.pressed.connect(func():
		item_selecionado_id = id_item
		if da_mochila and indice < 10:
			dj.selecionar_slot(indice)
		_renderizar_tela_atual()
	)
	
	var tex_r = TextureRect.new()
	tex_r.texture = dj.obter_textura_item(id_item)
	tex_r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_r.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex_r.offset_left = 8
	tex_r.offset_top = 6
	tex_r.offset_right = -8
	tex_r.offset_bottom = -14
	tex_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_slot.add_child(tex_r)
	
	var lbl_q = _criar_label("x%d" % qtd, 12, Color("#ffffff"))
	lbl_q.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lbl_q.offset_left = -46
	lbl_q.offset_top = -20
	lbl_q.offset_right = -5
	lbl_q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	btn_slot.add_child(lbl_q)
	
	return btn_slot

# ==========================================
# APP 2: FINANÇAS & SISTEMA MONETÁRIO (A.6.2 - 2 COLUNAS)
# ==========================================
func _construir_app_financas() -> void:
	_adicionar_cabecalho_app("FINANÇAS, CAIXA & CRÉDITO RURAL", Color("#253a5e"))
	var dj = DadosJogo
	
	var hbox_fin = HBoxContainer.new()
	hbox_fin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_fin.add_theme_constant_override("separation", 14)
	container_tela_interna.add_child(hbox_fin)
	
	# Coluna Esquerda: Saldo & Linhas de Crédito
	var vb_esq = VBoxContainer.new()
	vb_esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_esq.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb_esq.add_theme_constant_override("separation", 8)
	hbox_fin.add_child(vb_esq)
	
	var card_caixa = PanelContainer.new()
	card_caixa.add_theme_stylebox_override("panel", _criar_stylebox(Color("#19332d"), Color("#75a743"), 2, 5))
	vb_esq.add_child(card_caixa)
	
	var m_caixa = MarginContainer.new()
	m_caixa.add_theme_constant_override("margin_left", 12)
	m_caixa.add_theme_constant_override("margin_top", 8)
	m_caixa.add_theme_constant_override("margin_right", 12)
	m_caixa.add_theme_constant_override("margin_bottom", 8)
	card_caixa.add_child(m_caixa)
	
	var vbox_c = VBoxContainer.new()
	vbox_c.add_theme_constant_override("separation", 4)
	m_caixa.add_child(vbox_c)
	
	vbox_c.add_child(_criar_label("SALDO EM CONTA: R$ %d,00" % dj.saldo_reais, 15, Color("#e8c170")))
	vbox_c.add_child(_criar_label("Carreta Varejo (Amanhã): +R$ %d,00" % dj.receita_varejo_pendente, 12, Color("#a8ca58")))
	vbox_c.add_child(_criar_label("Encomendas no Correio: %d lote(s)" % dj.entregas_correio_pendentes.size(), 12, Color("#73bed3")))
	
	# 1. Cooperativa Regional
	var card_coop = PanelContainer.new()
	card_coop.add_theme_stylebox_override("panel", _criar_stylebox(Color("#341c27"), Color("#ad7757"), 2, 4))
	vb_esq.add_child(card_coop)
	var m_coop = MarginContainer.new()
	m_coop.add_theme_constant_override("margin_left", 10)
	m_coop.add_theme_constant_override("margin_top", 6)
	m_coop.add_theme_constant_override("margin_right", 10)
	m_coop.add_theme_constant_override("margin_bottom", 6)
	card_coop.add_child(m_coop)
	var vb_coop = VBoxContainer.new()
	vb_coop.add_theme_constant_override("separation", 4)
	m_coop.add_child(vb_coop)
	vb_coop.add_child(_criar_label("Cooperativa Regional (Juros 15% - Liberação Rápida)", 12, Color("#e8c170")))
	if dj.divida_cooperativa == 0:
		var b_c = _criar_botao("Tomar Crédito R$ 1.000 Imediato", Color("#25562e"), Color("#a8ca58"), 12)
		b_c.custom_minimum_size = Vector2(0, 32)
		b_c.pressed.connect(func():
			_mostrar_notificacao(dj.contratar_credito("cooperativa"))
			_renderizar_tela_atual()
		)
		vb_coop.add_child(b_c)
	else:
		var b_q = _criar_botao("Quitar Dívida Cooperativa (R$ %d)" % dj.divida_cooperativa, Color("#752438"), Color("#e8c170"), 12)
		b_q.custom_minimum_size = Vector2(0, 32)
		b_q.pressed.connect(func():
			_mostrar_notificacao(dj.quitar_divida("cooperativa"))
			_renderizar_tela_atual()
		)
		vb_coop.add_child(b_q)
	
	# 2. Pronaf Agricultura Familiar
	var card_pro = PanelContainer.new()
	card_pro.add_theme_stylebox_override("panel", _criar_stylebox(Color("#202e37"), Color("#4f8fba"), 2, 4))
	vb_esq.add_child(card_pro)
	var m_pro = MarginContainer.new()
	m_pro.add_theme_constant_override("margin_left", 10)
	m_pro.add_theme_constant_override("margin_top", 6)
	m_pro.add_theme_constant_override("margin_right", 10)
	m_pro.add_theme_constant_override("margin_bottom", 6)
	card_pro.add_child(m_pro)
	var vb_pro = VBoxContainer.new()
	vb_pro.add_theme_constant_override("separation", 4)
	m_pro.add_child(vb_pro)
	vb_pro.add_child(_criar_label("Linha Governamental Pronaf (Juros Subsidiados 4%)", 12, Color("#73bed3")))
	if dj.divida_pronaf == 0:
		var b_p = _criar_botao("Financiar R$ 500 Subsidiado", Color("#253a5e"), Color("#73bed3"), 12)
		b_p.custom_minimum_size = Vector2(0, 32)
		b_p.pressed.connect(func():
			_mostrar_notificacao(dj.contratar_credito("pronaf"))
			_renderizar_tela_atual()
		)
		vb_pro.add_child(b_p)
	else:
		var b_qp = _criar_botao("Quitar Pronaf (R$ %d)" % dj.divida_pronaf, Color("#752438"), Color("#e8c170"), 12)
		b_qp.custom_minimum_size = Vector2(0, 32)
		b_qp.pressed.connect(func():
			_mostrar_notificacao(dj.quitar_divida("pronaf"))
			_renderizar_tela_atual()
		)
		vb_pro.add_child(b_qp)
	
	# Coluna Direita: Extrato Bancário
	var card_ext = PanelContainer.new()
	card_ext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_ext.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_ext.add_theme_stylebox_override("panel", _criar_stylebox(Color("#151d28"), Color("#394a50"), 2, 5))
	hbox_fin.add_child(card_ext)
	
	var m_ext = MarginContainer.new()
	m_ext.add_theme_constant_override("margin_left", 12)
	m_ext.add_theme_constant_override("margin_top", 10)
	m_ext.add_theme_constant_override("margin_right", 12)
	m_ext.add_theme_constant_override("margin_bottom", 10)
	card_ext.add_child(m_ext)
	
	var vb_dir = VBoxContainer.new()
	vb_dir.add_theme_constant_override("separation", 6)
	m_ext.add_child(vb_dir)
	
	vb_dir.add_child(_criar_label("HISTÓRICO & EXTRATO BANCÁRIO:", 14, Color("#c09473")))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb_dir.add_child(scroll)
	var vb_ext = VBoxContainer.new()
	vb_ext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_ext.add_theme_constant_override("separation", 6)
	scroll.add_child(vb_ext)
	for linha in dj.historico_transacoes:
		var l = _criar_label("• " + linha, 12, Color("#ebede9"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_ext.add_child(l)

# ==========================================
# APP 3: AGROSHOP / MERCADO VIA CELULAR (GRADE DE 2 COLUNAS)
# ==========================================
func _construir_app_mercado() -> void:
	_adicionar_cabecalho_app("AGROSHOP — INSUMOS & SEMENTES (ENTREGA EM 1 DIA)", Color("#752438"))
	var dj = DadosJogo
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container_tela_interna.add_child(scroll)
	
	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	
	var itens_loja = ["sementes", "milho", "feijao", "mandioca", "arroz", "cana", "abobora", "melancia", "soja", "capim", "biofertilizante"]
	for item_id in itens_loja:
		var info = dj.obter_dados_item(item_id)
		var preco = dj.obter_preco_mercado(item_id, true)
		
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _criar_stylebox(Color("#341c27"), Color("#7a4841"), 2, 4))
		grid.add_child(card)
		
		var m_card = MarginContainer.new()
		m_card.add_theme_constant_override("margin_left", 10)
		m_card.add_theme_constant_override("margin_top", 6)
		m_card.add_theme_constant_override("margin_right", 10)
		m_card.add_theme_constant_override("margin_bottom", 6)
		card.add_child(m_card)
		
		var hb = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		m_card.add_child(hb)
		
		var tr = TextureRect.new()
		tr.texture = dj.obter_textura_item(item_id)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(38, 38)
		hb.add_child(tr)
		
		var vb_txt = VBoxContainer.new()
		vb_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb_txt)
		vb_txt.add_child(_criar_label(info["nome"], 13, Color("#ffffff")))
		vb_txt.add_child(_criar_label("Estoque: %d  |  R$ %d,00 un." % [dj.contar_item(item_id), preco], 11, Color("#a8ca58")))
		
		var id_compra = item_id
		var btn_c = _criar_botao("Comprar", Color("#25562e"), Color("#e8c170"), 12)
		btn_c.custom_minimum_size = Vector2(96, 32)
		btn_c.pressed.connect(func():
			_mostrar_notificacao(dj.comprar_insumo_celular(id_compra, 1))
			_renderizar_tela_atual()
		)
		hb.add_child(btn_c)

# ==========================================
# APP 4: PAINEL DE ENCOMENDAS & VAREJO (GRADE DE 2 COLUNAS)
# ==========================================
func _construir_app_encomendas() -> void:
	_adicionar_cabecalho_app("CONTRATOS DE ENCOMENDAS & EXPORTAÇÃO", Color("#3c5e8b"))
	var dj = DadosJogo
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container_tela_interna.add_child(scroll)
	
	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	
	for i in range(dj.contratos_encomendas.size()):
		var c = dj.contratos_encomendas[i]
		var item_id: String = c["item_id"]
		var info = dj.obter_dados_item(item_id)
		var tenho: int = dj.contar_item(item_id)
		var req: int = int(c["qtd"])
		
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cor_bg = Color("#19332d") if c["concluido"] else Color("#202e37")
		card.add_theme_stylebox_override("panel", _criar_stylebox(cor_bg, Color("#4f8fba"), 2, 4))
		grid.add_child(card)
		
		var m_card = MarginContainer.new()
		m_card.add_theme_constant_override("margin_left", 10)
		m_card.add_theme_constant_override("margin_top", 8)
		m_card.add_theme_constant_override("margin_right", 10)
		m_card.add_theme_constant_override("margin_bottom", 8)
		card.add_child(m_card)
		
		var vb = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		m_card.add_child(vb)
		
		vb.add_child(_criar_label(c["titulo"], 13, Color("#e8c170")))
		
		var hb = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		vb.add_child(hb)
		
		var tr = TextureRect.new()
		tr.texture = dj.obter_textura_item(item_id)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(36, 36)
		hb.add_child(tr)
		
		var lbl_p = _criar_label("Progresso: %d/%d %s\nRecompensa: R$ %d,00" % [tenho, req, info["nome"], int(c["recompensa"])], 11, Color("#ffffff"))
		lbl_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(lbl_p)
		
		if c["concluido"]:
			hb.add_child(_criar_label("PAGO ✔", 13, Color("#a8ca58")))
		else:
			var idx_c = i
			var btn_ent = _criar_botao("Entregar", Color("#25562e") if tenho >= req else Color("#394a50"), Color("#e8c170"), 12)
			btn_ent.custom_minimum_size = Vector2(96, 32)
			btn_ent.pressed.connect(func():
				_mostrar_notificacao(dj.cumprir_contrato(idx_c))
				_renderizar_tela_atual()
			)
			hb.add_child(btn_ent)

# ==========================================
# APP 5: AGROINDÚSTRIA CAIPIRA / RECEITAS (GRADE DE 2 COLUNAS)
# ==========================================
func _construir_app_artesanal() -> void:
	_adicionar_cabecalho_app("AGROINDÚSTRIA CAIPIRA & MANUFATURA", Color("#4d2b32"))
	var dj = DadosJogo
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container_tela_interna.add_child(scroll)
	
	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	
	for i in range(dj.receitas_craft.size()):
		var r = dj.receitas_craft[i]
		var ing_info = dj.obter_dados_item(r["ingrediente_id"])
		var prod_info = dj.obter_dados_item(r["produto_id"])
		var tenho_ing = dj.contar_item(r["ingrediente_id"])
		
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _criar_stylebox(Color("#341c27"), Color("#c09473"), 2, 4))
		grid.add_child(card)
		
		var m_card = MarginContainer.new()
		m_card.add_theme_constant_override("margin_left", 10)
		m_card.add_theme_constant_override("margin_top", 8)
		m_card.add_theme_constant_override("margin_right", 10)
		m_card.add_theme_constant_override("margin_bottom", 8)
		card.add_child(m_card)
		
		var vb = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		m_card.add_child(vb)
		
		vb.add_child(_criar_label(r["estacao"], 12, Color("#e8c170")))
		
		var hb = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		vb.add_child(hb)
		
		var tr = TextureRect.new()
		tr.texture = dj.obter_textura_item(r["produto_id"])
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(36, 36)
		hb.add_child(tr)
		
		var txt_rec = "Insumo: %dx %s (Tem %d)\n➔ %dx %s (R$ %d)" % [
			int(r["ingrediente_qtd"]), ing_info["nome"], tenho_ing,
			int(r["produto_qtd"]), prod_info["nome"], int(prod_info["preco_venda"])
		]
		var lbl_r = _criar_label(txt_rec, 11, Color("#ffffff"))
		lbl_r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(lbl_r)
		
		var idx_r = i
		var btn_p = _criar_botao("Produzir", Color("#25562e"), Color("#a8ca58"), 12)
		btn_p.custom_minimum_size = Vector2(84, 30)
		btn_p.pressed.connect(func():
			_mostrar_notificacao(dj.produzir_receita(idx_r))
			_renderizar_tela_atual()
		)
		hb.add_child(btn_p)

# ==========================================
# APP 6: BIOMA CERRADO, CLIMA EMBRAPA & DORMIR/SALVAR (2 COLUNAS)
# ==========================================
func _construir_app_clima() -> void:
	_adicionar_cabecalho_app("BIOMA CERRADO, CLIMA EMBRAPA & ROTINA", Color("#394a50"))
	var dj = DadosJogo
	
	var hbox_clima = HBoxContainer.new()
	hbox_clima.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox_clima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_clima.add_theme_constant_override("separation", 14)
	container_tela_interna.add_child(hbox_clima)
	
	# Coluna Esquerda: Boletim Embrapa
	var card_clima = PanelContainer.new()
	card_clima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_clima.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_clima.add_theme_stylebox_override("panel", _criar_stylebox(Color("#202e37"), Color("#73bed3"), 2, 5))
	hbox_clima.add_child(card_clima)
	
	var m_clima = MarginContainer.new()
	m_clima.add_theme_constant_override("margin_left", 14)
	m_clima.add_theme_constant_override("margin_top", 12)
	m_clima.add_theme_constant_override("margin_right", 14)
	m_clima.add_theme_constant_override("margin_bottom", 12)
	card_clima.add_child(m_clima)
	
	var vb_c = VBoxContainer.new()
	vb_c.add_theme_constant_override("separation", 8)
	m_clima.add_child(vb_c)
	
	vb_c.add_child(_criar_label("BOLETIM AGROMETEOROLÓGICO EMBRAPA", 14, Color("#73bed3")))
	vb_c.add_child(_criar_label("Calendário Rural: Dia %d (Mês %d)" % [dj.dia_atual, dj.mes_atual], 13, Color("#ffffff")))
	vb_c.add_child(_criar_label("Estação Sazonal: %s" % dj.estacao_atual, 13, Color("#e8c170")))
	vb_c.add_child(_criar_label("Evento Climático: %s" % dj.evento_climatico, 13, Color("#a8ca58")))
	vb_c.add_child(_criar_label("Energia Atual: %d/%d  |  Cansaço: %d%%" % [int(dj.energia), int(dj.energia_maxima), int(dj.sono)], 12, Color("#a4dddb")))
	
	# Coluna Direita: Manejo Ecológico e Botão Dormir
	var vb_dir = VBoxContainer.new()
	vb_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_dir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb_dir.add_theme_constant_override("separation", 10)
	hbox_clima.add_child(vb_dir)
	
	var card_eco = PanelContainer.new()
	card_eco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_eco.add_theme_stylebox_override("panel", _criar_stylebox(Color("#19332d"), Color("#468232"), 2, 5))
	vb_dir.add_child(card_eco)
	
	var m_eco = MarginContainer.new()
	m_eco.add_theme_constant_override("margin_left", 14)
	m_eco.add_theme_constant_override("margin_top", 10)
	m_eco.add_theme_constant_override("margin_right", 14)
	m_eco.add_theme_constant_override("margin_bottom", 10)
	card_eco.add_child(m_eco)
	
	var vb_e = VBoxContainer.new()
	vb_e.add_theme_constant_override("separation", 6)
	m_eco.add_child(vb_e)
	vb_e.add_child(_criar_label("MANEJO ECOLÓGICO DO CERRADO:", 14, Color("#a8ca58")))
	var lbl_eco = _criar_label("• Pequizeiros preservados atraem o Lobo-guará, cujo território afasta manadas de javalis.\n• Uso de Biofertilizante preserva abelhas nativas e eleva a produtividade.\n• Pressione [F11] a qualquer momento para alternar Tela Cheia.", 12, Color("#ffffff"))
	lbl_eco.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_e.add_child(lbl_eco)
	
	var btn_dormir = _criar_botao("🌙 DORMIR & SALVAR PROGRESSO (100% ENERGIA)", Color("#253a5e"), Color("#e8c170"), 13)
	btn_dormir.custom_minimum_size = Vector2(0, 44)
	btn_dormir.pressed.connect(func():
		var msg = dj.dormir_e_salvar()
		_mostrar_notificacao(msg)
		_renderizar_tela_atual()
	)
	vb_dir.add_child(btn_dormir)

# ==========================================
# UTILITÁRIOS DE ESTILO E ATUALIZAÇÃO
# ==========================================
func _atualizar_hud() -> void:
	var dj = DadosJogo
	if dj == null:
		return
	if label_hud_saldo != null:
		label_hud_saldo.text = "R$ %d" % dj.saldo_reais
	if label_status_saldo != null:
		label_status_saldo.text = "R$ %d,00" % dj.saldo_reais
	if label_status_clima != null:
		label_status_clima.text = "Dia %d • %s • %s" % [dj.dia_atual, dj.estacao_atual, dj.evento_climatico]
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
	l.add_theme_constant_override("outline_size", 2)
	return l

func _criar_botao(texto: String, cor_bg: Color, cor_borda: Color, tam_fonte: int = 12) -> Button:
	var b = Button.new()
	b.text = texto
	if fonte_pixel != null:
		b.add_theme_font_override("font", fonte_pixel)
	b.add_theme_font_size_override("font_size", tam_fonte)
	b.add_theme_color_override("font_color", Color("#ffffff"))
	b.add_theme_color_override("font_hover_color", Color("#e8c170"))
	b.add_theme_color_override("font_outline_color", Color("#10141f"))
	b.add_theme_constant_override("outline_size", 2)
	b.add_theme_stylebox_override("normal", _criar_stylebox(cor_bg, cor_borda, 2, 4))
	b.add_theme_stylebox_override("hover", _criar_stylebox(cor_bg.lightened(0.18), Color("#e8c170"), 2, 4))
	b.add_theme_stylebox_override("pressed", _criar_stylebox(cor_bg.darkened(0.15), Color("#ffffff"), 2, 4))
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
