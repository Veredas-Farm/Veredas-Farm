class_name CelularUI
extends Control

## Interface em Pixel Art de Celular Horizontal ("VeredasOS") com Aplicativos:
## 1. Inventário (Mochila)
## 2. Finanças & Crédito (Sistema Monetário)
## 3. AgroShop (Mercado via Celular)
## 4. Encomendas & Varejo (Contratos)
## 5. Artesanal (Agroindústria Caipira)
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
var app_atual: String = "home"
var item_selecionado_id: StringName = &""

# Estado financeiro/local gerenciado pelo CelularUI (caso ainda não exista no GameManager)
var divida_cooperativa: int = 0
var divida_pronaf: int = 0
var historico_transacoes: Array[String] = ["Conta rural aberta no VeredasOS."]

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

# Geometria base da moldura em pixel art horizontal (196x88)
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

func _process(_delta: float) -> void:
	# Mantém horário e energia sincronizados em tempo real caso não haja sinal específico
	if GameManager == null:
		return
	
	if label_status_hora != null and is_instance_valid(GameManager.time_manager):
		var tm = GameManager.time_manager
		if tm.has_method("get_formatted_time"):
			label_status_hora.text = tm.get_formatted_time()
		elif tm.has_method("obter_horario_formatado"):
			label_status_hora.text = tm.obter_horario_formatado()
		elif "current_hour" in tm and "current_minute" in tm:
			label_status_hora.text = "%02d:%02d" % [int(tm.current_hour), int(tm.current_minute)]
	
	if is_instance_valid(GameManager.player):
		var p = GameManager.player
		if "current_energy" in p and "max_energy" in p:
			if barra_energia != null:
				barra_energia.max_value = p.max_energy
				barra_energia.value = p.current_energy
			if label_energia != null:
				label_energia.text = "%d/%d" % [int(p.current_energy), int(p.max_energy)]

func _configurar_nitidez_fonte() -> void:
	if fonte_pixel is FontFile:
		var ff: FontFile = fonte_pixel as FontFile
		ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		ff.generate_mipmaps = false
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

func _conectar_sinais() -> void:
	if GameManager != null:
		if not GameManager.money_changed.is_connected(_on_money_changed):
			GameManager.money_changed.connect(_on_money_changed)
		if not GameManager.day_passed.is_connected(_on_day_passed):
			GameManager.day_passed.connect(_on_day_passed)
		if not GameManager.season_changed.is_connected(_on_season_changed):
			GameManager.season_changed.connect(_on_season_changed)
		
		if is_instance_valid(GameManager.inventory_manager):
			var inv = GameManager.inventory_manager
			if inv.has_signal("inventory_updated") and not inv.inventory_updated.is_connected(_on_inventory_changed):
				inv.inventory_updated.connect(_on_inventory_changed)
		
		_atualizar_hud()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("toggle_phone") or event.keycode == KEY_C:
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
		_ajustar_escala_responsiva()
		_atualizar_hud()
		_renderizar_tela_atual()

# ==========================================
# HELPERS DE LEITURA DOS SISTEMAS NOVOS
# ==========================================
func _obter_nome_estacao() -> String:
	if GameManager == null:
		return "Estação Seca"
	match GameManager.current_season:
		GameEnums.SeasonType.DRY:
			return "Estação Seca"
		GameEnums.SeasonType.RAINY:
			return "Estação Chuvosa"
		_:
			return "Estação Seca"

func _obter_texto_clima() -> String:
	if GameManager != null and is_instance_valid(GameManager.weather_system):
		var ws = GameManager.weather_system
		if ws.has_method("get_weather_name"):
			return ws.get_weather_name()
		if ws.is_raining():
			return "Chuva no Cerrado"
	return "Sol do Cerrado"

func _obter_itens_inventario() -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	if GameManager == null or not is_instance_valid(GameManager.inventory_manager):
		return resultado
	
	var inv: InventoryManager = GameManager.inventory_manager
	for stack: ItemStackResource in inv.slots:
		if stack != null and stack.item != null and stack.amount > 0:
			resultado.append({
				"id": stack.item.id,
				"qtd": stack.amount,
				"resource": stack.item
			})
	return resultado

func _contar_item_inventario(item_id: StringName) -> int:
	var total := 0
	for entry in _obter_itens_inventario():
		if entry["id"] == item_id:
			total += entry["qtd"]
	return total

func _registrar_transacao(texto: String) -> void:
	historico_transacoes.push_front("Dia %d: %s" % [GameManager.current_day if GameManager else 1, texto])
	if historico_transacoes.size() > 30:
		historico_transacoes.resize(30)

# ==========================================
# 1. HUD SUPERIOR ESQUERDO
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
	
	label_hud_saldo = _criar_label("R$ 500", 16, Color("#e8c170"))
	hbox_topo.add_child(label_hud_saldo)
	
	var espacador = Control.new()
	espacador.custom_minimum_size = Vector2(10, 0)
	hbox_topo.add_child(espacador)
	
	btn_abrir_celular = _criar_botao("📱 Celular [C]", Color("#253a5e"), Color("#73bed3"), 12)
	btn_abrir_celular.custom_minimum_size = Vector2(128, 28)
	btn_abrir_celular.pressed.connect(alternar_celular)
	hbox_topo.add_child(btn_abrir_celular)
	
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
	
	label_hud_estacao = _criar_label("Dia 1 • Estação Seca • Sol do Cerrado", 12, Color("#a4dddb"))
	vbox.add_child(label_hud_estacao)

# ==========================================
# 2. ESTRUTURA EM PIXEL ART DO CELULAR NA HORIZONTAL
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
	
	var frame_rect = TextureRect.new()
	frame_rect.name = "CarcacaHorizontalPixelArt"
	frame_rect.texture = tex_celular_frame
	frame_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame_rect.stretch_mode = TextureRect.STRETCH_SCALE
	frame_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	container_celular.add_child(frame_rect)
	
	var painel_tela_ctrl = Control.new()
	painel_tela_ctrl.name = "TelaVeredasOS"
	painel_tela_ctrl.clip_contents = true
	container_celular.add_child(painel_tela_ctrl)
	painel_tela = painel_tela_ctrl
	
	var bg_tela = Panel.new()
	bg_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_tela.add_theme_stylebox_override("panel", _criar_stylebox(Color("#172038"), Color("#3c5e8b"), 2, 4))
	painel_tela.add_child(bg_tela)
	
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
	
	label_status_saldo = _criar_label("R$ 500,00", 14, Color("#e8c170"))
	hbox_saldo_top.add_child(label_status_saldo)
	
	var area_meio = Control.new()
	area_meio.name = "AreaMeioApps"
	area_meio.clip_contents = true
	painel_tela.add_child(area_meio)
	
	container_tela_interna = VBoxContainer.new()
	container_tela_interna.add_theme_constant_override("separation", 6)
	area_meio.add_child(container_tela_interna)
	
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
	
	label_banner_notificacao = _criar_label("VeredasOS conectado! Selecione um aplicativo ou pressione [C / Esc].", 12, Color("#a8ca58"))
	label_banner_notificacao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_banner_notificacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	margin_notif.add_child(label_banner_notificacao)
	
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
	if container_tela_interna == null:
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
# TELA HOME DO CELULAR HORIZONTAL
# ==========================================
func _construir_tela_home() -> void:
	var saldo := int(GameManager.get_player_money()) if GameManager else 0
	var dia := GameManager.current_day if GameManager else 1
	var mes := GameManager.current_month if GameManager else 1
	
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
	
	vb_caixa.add_child(_criar_label("CAIXA DA FAZENDA: R$ %d,00" % saldo, 16, Color("#e8c170")))
	vb_caixa.add_child(_criar_label("Dia %d / Mês %d  |  %s  |  %s" % [
		dia, mes, _obter_nome_estacao(), _obter_texto_clima()
	], 12, Color("#a4dddb")))
	
	var btn_fechar = _criar_botao("✖ Fechar [C / Esc]", Color("#341c27"), Color("#ad7757"), 12)
	btn_fechar.custom_minimum_size = Vector2(150, 34)
	btn_fechar.pressed.connect(func(): _definir_celular_visivel(false))
	hbox_res.add_child(btn_fechar)
	
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_child(grid)
	
	var definicoes_apps = [
		{"id": "inventario", "nome": "MOCHILA", "sub": "Inventário & Itens", "cor": Color("#25562e")},
		{"id": "financas", "nome": "FINANÇAS", "sub": "Caixa, Pronaf & Crédito", "cor": Color("#253a5e")},
		{"id": "mercado", "nome": "AGROSHOP", "sub": "Sementes & Insumos", "cor": Color("#752438")},
		{"id": "encomendas", "nome": "ENTREGAS", "sub": "Contratos & Venda", "cor": Color("#3c5e8b")},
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
		
		vbox_txt.add_child(_criar_label(app_info["nome"], 15, Color("#ffffff")))
		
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
# APP 1: MOCHILA / INVENTÁRIO (InventoryManager)
# ==========================================
func _construir_app_inventario() -> void:
	_adicionar_cabecalho_app("MOCHILA PESSOAL & ITENS", Color("#25562e"))
	
	var itens := _obter_itens_inventario()
	if itens.is_empty():
		var lbl_vazio = _criar_label("Sua mochila está vazia no momento.", 14, Color("#a4dddb"))
		lbl_vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_vazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
		container_tela_interna.add_child(lbl_vazio)
		return
	
	var hbox_split = HBoxContainer.new()
	hbox_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_split.add_theme_constant_override("separation", 14)
	container_tela_interna.add_child(hbox_split)
	
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.25
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hbox_split.add_child(scroll)
	
	var grid_mochila = GridContainer.new()
	grid_mochila.columns = 5
	grid_mochila.add_theme_constant_override("h_separation", 8)
	grid_mochila.add_theme_constant_override("v_separation", 8)
	grid_mochila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid_mochila)
	
	var selecionado_entry: Dictionary = {}
	for i in range(itens.size()):
		var entry = itens[i]
		if item_selecionado_id == &"" or _contar_item_inventario(item_selecionado_id) <= 0:
			item_selecionado_id = entry["id"]
		if entry["id"] == item_selecionado_id and selecionado_entry.is_empty():
			selecionado_entry = entry
		grid_mochila.add_child(_criar_botao_slot_celular(entry, i))
	
	if not selecionado_entry.is_empty():
		var res = selecionado_entry["resource"]
		var nome_item: String = res.display_name if (res and "display_name" in res) else (res.name if (res and "name" in res) else str(selecionado_entry["id"]))
		var desc_item: String = res.description if (res and "description" in res) else "Item coletado ou adquirido na fazenda."
		var icone_item: Texture2D = res.icon if (res and "icon" in res) else null
		var pode_vender: bool = (res is ItemResource and res.has_category(GameEnums.CategoriesType.SELLABLE))
		var preco_venda: int = int(res.base_sell_price) if pode_vender else 0
		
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
		
		if icone_item != null:
			var ic_grande = TextureRect.new()
			ic_grande.texture = icone_item
			ic_grande.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic_grande.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic_grande.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic_grande.custom_minimum_size = Vector2(48, 48)
			hb_item_top.add_child(ic_grande)
		
		var vb_tit = VBoxContainer.new()
		vb_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb_item_top.add_child(vb_tit)
		vb_tit.add_child(_criar_label(nome_item, 15, Color("#e8c170")))
		vb_tit.add_child(_criar_label("Quantidade na Mochila: %d" % _contar_item_inventario(item_selecionado_id), 12, Color("#a4dddb")))
		
		var lbl_desc = _criar_label(desc_item, 12, Color("#ffffff"))
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox_d.add_child(lbl_desc)
		
		if preco_venda > 0 and is_instance_valid(GameManager.inventory_manager):
			var btn_vender = _criar_botao("💰 Vender 1x (+R$ %d)" % preco_venda, Color("#884b2b"), Color("#e8c170"), 12)
			btn_vender.custom_minimum_size = Vector2(0, 34)
			btn_vender.pressed.connect(func():
				var inv = GameManager.inventory_manager
				var removido := false
				if inv.has_method("remove_item"):
					removido = inv.remove_item(res, 1)
				elif inv.has_method("remove_item_by_id"):
					removido = inv.remove_item_by_id(item_selecionado_id, 1)
				if removido:
					GameManager.add_money(preco_venda)
					_registrar_transacao("Venda de 1x %s (+R$ %d)" % [nome_item, preco_venda])
					_mostrar_notificacao("Vendido 1x %s por R$ %d,00!" % [nome_item, preco_venda])
					_renderizar_tela_atual()
			)
			vbox_d.add_child(btn_vender)

func _criar_botao_slot_celular(entry: Dictionary, indice: int) -> Button:
	var id_item: StringName = entry["id"]
	var qtd: int = entry["qtd"]
	var res = entry["resource"]
	var selecionado: bool = (id_item == item_selecionado_id)
	
	var btn_slot = Button.new()
	btn_slot.custom_minimum_size = Vector2(58, 50)
	var cor_borda = Color("#e8c170") if selecionado else Color("#4f8fba")
	var cor_bg = Color("#4d2b32") if selecionado else Color("#172038")
	
	btn_slot.add_theme_stylebox_override("normal", _criar_stylebox(cor_bg, cor_borda, 2 if selecionado else 1, 5))
	btn_slot.add_theme_stylebox_override("hover", _criar_stylebox(Color("#602c2c"), Color("#e8c170"), 2, 5))
	
	btn_slot.pressed.connect(func():
		item_selecionado_id = id_item
		if is_instance_valid(GameManager.inventory_manager) and GameManager.inventory_manager.has_method("select_slot"):
			GameManager.inventory_manager.select_slot(indice)
		_renderizar_tela_atual()
	)
	
	if res != null and "icon" in res and res.icon != null:
		var tex_r = TextureRect.new()
		tex_r.texture = res.icon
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
# APP 2: FINANÇAS & CRÉDITO RURAL (GameManager)
# ==========================================
func _construir_app_financas() -> void:
	_adicionar_cabecalho_app("FINANÇAS, CAIXA & CRÉDITO RURAL", Color("#253a5e"))
	var saldo := int(GameManager.get_player_money()) if GameManager else 0
	
	var hbox_fin = HBoxContainer.new()
	hbox_fin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_fin.add_theme_constant_override("separation", 14)
	container_tela_interna.add_child(hbox_fin)
	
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
	vbox_c.add_child(_criar_label("SALDO EM CONTA: R$ %d,00" % saldo, 15, Color("#e8c170")))
	vbox_c.add_child(_criar_label("Dívida Cooperativa: R$ %d,00" % divida_cooperativa, 12, Color("#a4dddb")))
	vbox_c.add_child(_criar_label("Dívida Pronaf: R$ %d,00" % divida_pronaf, 12, Color("#73bed3")))
	
	# Cooperativa Regional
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
	vb_coop.add_child(_criar_label("Cooperativa Regional (Juros 15%)", 12, Color("#e8c170")))
	
	if divida_cooperativa == 0:
		var b_c = _criar_botao("Tomar Crédito R$ 1.000", Color("#25562e"), Color("#a8ca58"), 12)
		b_c.custom_minimum_size = Vector2(0, 32)
		b_c.pressed.connect(func():
			GameManager.add_money(1000.0)
			divida_cooperativa = 1150
			_registrar_transacao("Crédito Cooperativa +R$ 1.000 (Dívida R$ 1.150)")
			_mostrar_notificacao("Crédito de R$ 1.000 liberado!")
			_renderizar_tela_atual()
		)
		vb_coop.add_child(b_c)
	else:
		var b_q = _criar_botao("Quitar Cooperativa (R$ %d)" % divida_cooperativa, Color("#752438"), Color("#e8c170"), 12)
		b_q.custom_minimum_size = Vector2(0, 32)
		b_q.pressed.connect(func():
			if GameManager.spend_money(float(divida_cooperativa)):
				_registrar_transacao("Quitação Cooperativa -R$ %d" % divida_cooperativa)
				divida_cooperativa = 0
				_mostrar_notificacao("Dívida com a Cooperativa quitada!")
				_renderizar_tela_atual()
			else:
				_mostrar_notificacao("Saldo insuficiente para quitar a Cooperativa.")
		)
		vb_coop.add_child(b_q)
	
	# Pronaf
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
	vb_pro.add_child(_criar_label("Pronaf Agricultura Familiar (Juros 4%)", 12, Color("#73bed3")))
	
	if divida_pronaf == 0:
		var b_p = _criar_botao("Financiar R$ 500 Subsidiado", Color("#253a5e"), Color("#73bed3"), 12)
		b_p.custom_minimum_size = Vector2(0, 32)
		b_p.pressed.connect(func():
			GameManager.add_money(500.0)
			divida_pronaf = 520
			_registrar_transacao("Pronaf liberado +R$ 500 (Dívida R$ 520)")
			_mostrar_notificacao("Pronaf de R$ 500 liberado!")
			_renderizar_tela_atual()
		)
		vb_pro.add_child(b_p)
	else:
		var b_qp = _criar_botao("Quitar Pronaf (R$ %d)" % divida_pronaf, Color("#752438"), Color("#e8c170"), 12)
		b_qp.custom_minimum_size = Vector2(0, 32)
		b_qp.pressed.connect(func():
			if GameManager.spend_money(float(divida_pronaf)):
				_registrar_transacao("Quitação Pronaf -R$ %d" % divida_pronaf)
				divida_pronaf = 0
				_mostrar_notificacao("Financiamento Pronaf quitado!")
				_renderizar_tela_atual()
			else:
				_mostrar_notificacao("Saldo insuficiente para quitar o Pronaf.")
		)
		vb_pro.add_child(b_qp)
	
	# Extrato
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
	for linha in historico_transacoes:
		var l = _criar_label("• " + linha, 12, Color("#ebede9"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_ext.add_child(l)

# ==========================================
# APP 3: AGROSHOP (Catálogo de Items + GameManager)
# ==========================================
func _construir_app_mercado() -> void:
	_adicionar_cabecalho_app("AGROSHOP — INSUMOS & SEMENTES", Color("#752438"))
	
	var catalogo := _obter_todos_itens_compraveis()
	if catalogo.is_empty():
		var lbl_vazio = _criar_label("Nenhum item disponível no catálogo do AgroShop.", 14, Color("#a4dddb"))
		lbl_vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_vazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
		container_tela_interna.add_child(lbl_vazio)
		return
	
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
	
	for item_res: ItemResource in catalogo:
		var preco: int = int(item_res.base_buy_price)
		var id_item: StringName = item_res.id
		var nome_item: String = item_res.display_name if ("display_name" in item_res and item_res.display_name != "") else str(id_item)
		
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
		
		if item_res.icon != null:
			var tr = TextureRect.new()
			tr.texture = item_res.icon
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(38, 38)
			hb.add_child(tr)
		
		var vb_txt = VBoxContainer.new()
		vb_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb_txt)
		vb_txt.add_child(_criar_label(nome_item, 13, Color("#ffffff")))
		vb_txt.add_child(_criar_label("Mochila: %d  |  R$ %d,00 un." % [_contar_item_inventario(id_item), preco], 11, Color("#a8ca58")))
		
		var btn_c = _criar_botao("Comprar", Color("#25562e"), Color("#e8c170"), 12)
		btn_c.custom_minimum_size = Vector2(96, 32)
		btn_c.pressed.connect(func():
			if not is_instance_valid(GameManager.inventory_manager):
				return
			if GameManager.spend_money(item_res.base_buy_price):
				GameManager.inventory_manager.add_item(item_res, 1)
				_registrar_transacao("Compra AgroShop: 1x %s (-R$ %d)" % [nome_item, preco])
				_mostrar_notificacao("Comprou 1x %s por R$ %d,00!" % [nome_item, preco])
				_renderizar_tela_atual()
			else:
				_mostrar_notificacao("Saldo insuficiente para comprar %s." % nome_item)
		)
		hb.add_child(btn_c)

# ==========================================
# APP 4: ENCOMENDAS & VAREJO
# ==========================================
func _construir_app_encomendas() -> void:
	_adicionar_cabecalho_app("CONTRATOS DE ENCOMENDAS & EXPORTAÇÃO", Color("#3c5e8b"))
	var lbl = _criar_label("Os contratos cooperativos são atualizados conforme a safra da estação atual.", 13, Color("#a4dddb"))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_child(lbl)

# ==========================================
# APP 5: AGROINDÚSTRIA CAIPIRA / ARTESANAL
# ==========================================
func _construir_app_artesanal() -> void:
	_adicionar_cabecalho_app("AGROINDÚSTRIA CAIPIRA & MANUFATURA", Color("#4d2b32"))
	var lbl = _criar_label("Bancada artesanal pronta para beneficiamento de frutos do Cerrado e grãos.", 13, Color("#e8c170"))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_child(lbl)

# ==========================================
# APP 6: BIOMA CERRADO, CLIMA EMBRAPA & DORMIR/SALVAR
# ==========================================
func _construir_app_clima() -> void:
	_adicionar_cabecalho_app("BIOMA CERRADO, CLIMA EMBRAPA & ROTINA", Color("#394a50"))
	
	var dia := GameManager.current_day if GameManager else 1
	var mes := GameManager.current_month if GameManager else 1
	var estacao := _obter_nome_estacao()
	var clima := _obter_texto_clima()
	
	var hbox_clima = HBoxContainer.new()
	hbox_clima.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox_clima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_clima.add_theme_constant_override("separation", 14)
	container_tela_interna.add_child(hbox_clima)
	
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
	vb_c.add_child(_criar_label("Calendário Rural: Dia %d (Mês %d)" % [dia, mes], 13, Color("#ffffff")))
	vb_c.add_child(_criar_label("Estação Sazonal: %s" % estacao, 13, Color("#e8c170")))
	vb_c.add_child(_criar_label("Condição Climática: %s" % clima, 13, Color("#a8ca58")))
	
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
		if GameManager != null:
			GameManager.advance_day()
			_mostrar_notificacao("Você dormiu! Novo dia iniciado e jogo salvo com sucesso.")
			_renderizar_tela_atual()
	)
	vb_dir.add_child(btn_dormir)

# ==========================================
# UTILITÁRIOS DE ESTILO E ATUALIZAÇÃO
# ==========================================
func _atualizar_hud() -> void:
	if GameManager == null:
		return
	var saldo := int(GameManager.get_player_money())
	var resumo_clima := "Dia %d • %s • %s" % [GameManager.current_day, _obter_nome_estacao(), _obter_texto_clima()]
	
	if label_hud_saldo != null:
		label_hud_saldo.text = "R$ %d" % saldo
	if label_status_saldo != null:
		label_status_saldo.text = "R$ %d,00" % saldo
	if label_status_clima != null:
		label_status_clima.text = resumo_clima
	if label_hud_estacao != null:
		label_hud_estacao.text = resumo_clima

func _mostrar_notificacao(msg: String) -> void:
	if label_banner_notificacao != null and msg != "":
		label_banner_notificacao.text = msg

func _on_money_changed(_new_balance: float) -> void:
	_atualizar_hud()

func _on_day_passed(_day: int, _month: int, _season: GameEnums.SeasonType) -> void:
	_atualizar_hud()

func _on_season_changed(_new_season: GameEnums.SeasonType) -> void:
	_atualizar_hud()

func _on_inventory_changed() -> void:
	if celular_aberto and app_atual == "inventario":
		_renderizar_tela_atual()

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
	
func _obter_todos_itens_compraveis() -> Array[ItemResource]:
	var itens_compraveis: Array[ItemResource] = []
	var ids_vistos: Dictionary = {}

	var fontes_catalogo = ResourceRegistry.get_all_items()

	for res in fontes_catalogo:
		if res is ItemResource:
			var item_res: ItemResource = res
			if item_res.has_category(GameEnums.CategoriesType.BUYABLE) and not ids_vistos.has(item_res.id):
				ids_vistos[item_res.id] = true
				itens_compraveis.append(item_res)

	itens_compraveis.sort_custom(func(a: ItemResource, b: ItemResource) -> bool:
		return a.base_buy_price < b.base_buy_price
	)
	return itens_compraveis

func _coletar_resources_pasta(caminho_pasta: String, destino: Array) -> void:
	var dir := DirAccess.open(caminho_pasta)
	if dir == null:
		return
	dir.list_dir_begin()
	var arquivo := dir.get_next()
	while arquivo != "":
		if not arquivo.begins_with("."):
			var caminho_completo := caminho_pasta.path_join(arquivo)
			if dir.current_is_dir():
				_coletar_resources_pasta(caminho_completo, destino)
			elif arquivo.ends_with(".tres") or arquivo.ends_with(".remap"):
				var path_limpo := caminho_completo.trim_suffix(".remap")
				var res := load(path_limpo)
				if res is ItemResource:
					destino.append(res)
		arquivo = dir.get_next()
	dir.list_dir_end()
