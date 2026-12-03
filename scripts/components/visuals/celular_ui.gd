class_name CelularUI
extends Control

## Interface em Pixel Art de Tablet/Celular ("VeredasOS") adaptável ao tamanho da janela:
## - Modo Tablet (desktop/paisagem ampla): moldura estilo iPhone 4 (aço escovado e vidro escuro) com barra lateral de navegação em madeira & buriti e grids espaçosos.
## - Modo Portátil Compacto (janelas menores/retrato): layout compacto com barra superior e seções empilhadas.
## Aplicativos preservados:
## 1. Mochila (Inventário)
## 2. Finanças & Crédito (Sistema Monetário)
## 3. AgroShop (Mercado via Dispositivo)
## 4. Entregas & Contratos (Encomendas)
## 5. Artesanal (Agroindústria Caipira)
## 6. Bioma Cerrado & Clima Embrapa (Dormir/Salvar)

#const UITheme = preload("res://scripts/components/visuals/ui_theme.gd")

# Dimensões e período de repetição (tile) de assets/sprites/UI/device_frame.png (248x248, estilo iPhone 4)
const FRAME_CORNER_SUM: float = 104.0 # 52px + 52px
const FRAME_TILE_W: float = 16.0
const FRAME_TILE_H: float = 18.0
const FRAME_BEZEL_LEFT: float = 44.0
const FRAME_BEZEL_TOP: float = 44.0
const FRAME_BEZEL_RIGHT: float = 44.0
const FRAME_BEZEL_BOTTOM: float = 44.0
const SCREEN_BG_INSET := Vector4(38.0, 38.0, 38.0, 38.0)
const SCREEN_CONTENT_INSET := Vector4(46.0, 46.0, 46.0, 46.0)

# Estado do Celular/Tablet
var celular_aberto: bool = false
var app_atual: String = "home"
var item_selecionado_id: StringName = &""

# Estado financeiro/local gerenciado pelo CelularUI
var divida_cooperativa: int = 0
var divida_pronaf: int = 0
var historico_transacoes: Array[String] = ["Conta rural aberta no VeredasOS."]
var contratos_ativos: Array[Dictionary] = []

# Referências de nós do HUD Superior Esquerdo
var painel_hud: PanelContainer
var label_hud_saldo: Label
var barra_energia: ProgressBar
var label_energia: Label
var btn_abrir_celular: Button

# Referências de nós do Dispositivo Modular
var overlay_fundo: ColorRect
var container_celular: Control
var moldura_bg_tela: NinePatchRect
var moldura_frame: NinePatchRect
var hardware_speaker_cam: TextureRect
var btn_home_fisico: Button

var painel_tela: Control
var barra_status: PanelContainer
var hbox_status: HBoxContainer
var icon_status_sinal: TextureRect
var label_status_sinal: Label
var label_status_modo: Label
var espacador_status: Control
var label_status_clima: Label
var label_status_hora: Label
var icon_status_moeda: TextureRect
var label_status_saldo: Label

var area_meio: Control
var hbox_workspace: HBoxContainer
var painel_nav_lateral: PanelContainer
var label_nav_titulo: Label
var vbox_nav_botoes: VBoxContainer
var nav_botoes_por_app: Dictionary = {}
var btn_fechar_rail: Button
var container_tela_interna: Control

var barra_notif: Panel
var label_banner_notificacao: Label

# Estado responsivo atual (evita reconstruir conteúdo desnecessariamente durante redimensionamento contínuo)
var _modo_layout_atual: String = ""
var _colunas_home_atual: int = 3
var _colunas_mercado_atual: int = 2
var _ui_mult: float = 1.0
var _frame_mult: float = 1.0
var _hud_mult: float = 1.0
var _hud_mult_aplicado: float = -1.0
var _ultimo_vp_size: Vector2 = Vector2.ZERO
var _ultimo_win_size: Vector2i = Vector2i.ZERO
var _mensagem_notificacao_atual: String = "VeredasOS conectado! Selecione um aplicativo ou pressione [C / Esc]."

func _ready() -> void:
	add_to_group("celular")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.get_font()

	_construir_hud_superior()
	_construir_dispositivo_modular()

	if get_viewport() != null and not get_viewport().size_changed.is_connected(_on_viewport_size_changed):
		get_viewport().size_changed.connect(_on_viewport_size_changed)
	_ajustar_escala_responsiva()

	call_deferred("_conectar_sinais")
	_definir_celular_visivel(false)

func _process(_delta: float) -> void:
	var vp_atual := get_viewport_rect().size
	var win_atual := DisplayServer.window_get_size()
	if vp_atual != _ultimo_vp_size or win_atual != _ultimo_win_size:
		_ajustar_escala_responsiva()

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

func _conectar_sinais() -> void:
	if GlobalInputController != null and GlobalInputController.has_signal("phone_toggled"):
		if not GlobalInputController.phone_toggled.is_connected(alternar_celular):
			GlobalInputController.phone_toggled.connect(alternar_celular)

	if GameManager != null:
		if not GameManager.money_changed.is_connected(_on_money_changed):
			GameManager.money_changed.connect(_on_money_changed)
		if not GameManager.day_passed.is_connected(_on_day_passed):
			GameManager.day_passed.connect(_on_day_passed)
		if not GameManager.season_changed.is_connected(_on_season_changed):
			GameManager.season_changed.connect(_on_season_changed)
			
		var trailer_node := get_tree().get_first_node_in_group("trailer")
		if trailer_node != null and trailer_node.has_signal("payout_received"):
			if not trailer_node.payout_received.is_connected(_on_trailer_payout_received):
				trailer_node.payout_received.connect(_on_trailer_payout_received)

		if is_instance_valid(GameManager.inventory_manager):
			var inv = GameManager.inventory_manager
			if inv.has_signal("inventory_updated") and not inv.inventory_updated.is_connected(_on_inventory_changed):
				inv.inventory_updated.connect(_on_inventory_changed)
				
		_atualizar_contratos_diarios(true)

		_atualizar_hud()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("toggle_phone") or event.keycode == KEY_C:
			alternar_celular()
			get_viewport().set_input_as_handled()
		elif (event.keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel")) and celular_aberto:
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
# HELPERS DE ESCALA NATIVA DE FONTES E TAMANHOS
# ==========================================
func _fs(base: int) -> int:
	return maxi(10, int(roundf(float(base) * _ui_mult)))

func _sz(base: float) -> float:
	return roundf(base * _ui_mult)

func _sz_int(base: int) -> int:
	return int(roundf(float(base) * _ui_mult))

func _iv(l: int, t: int, r: int, b: int) -> Vector4i:
	return Vector4i(
		int(roundf(float(l) * _ui_mult)),
		int(roundf(float(t) * _ui_mult)),
		int(roundf(float(r) * _ui_mult)),
		int(roundf(float(b) * _ui_mult))
	)

func _hfs(base: int) -> int:
	return maxi(10, int(roundf(float(base) * _hud_mult)))

func _hsz(base: float) -> float:
	return roundf(base * _hud_mult)

# ==========================================
# HELPERS DE LEITURA DOS SISTEMAS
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
		if "active_weather" in ws and ws.active_weather != null and ws.active_weather.display_name != "":
			return ws.active_weather.display_name
		if ws.is_raining():
			return "Chuva no Cerrado"
	return "Sol do Cerrado"

func _obter_itens_inventario() -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	if GameManager == null or not is_instance_valid(GameManager.inventory_manager):
		return resultado

	var inv: InventoryManager = GameManager.inventory_manager
	for idx in range(inv.slots.size()):
		var stack: ItemStackResource = inv.slots[idx]
		if stack != null and stack.item != null and stack.amount > 0:
			resultado.append({
				"id": stack.item.id,
				"qtd": stack.amount,
				"resource": stack.item,
				"slot_idx": idx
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
# 1. HUD SUPERIOR ESQUERDO (MADEIRA & BURITI)
# ==========================================
func _construir_hud_superior() -> void:
	if painel_hud != null and is_instance_valid(painel_hud):
		remove_child(painel_hud)
		painel_hud.queue_free()

	painel_hud = PanelContainer.new()
	painel_hud.name = "PainelHUD"
	painel_hud.position = Vector2(16, 14)
	painel_hud.scale = Vector2.ONE
	var hm := int(roundf(14.0 * _hud_mult))
	var vm := int(roundf(8.0 * _hud_mult))
	UITheme.style_panel(painel_hud, &"card", Vector4i(hm, vm, hm, vm))
	add_child(painel_hud)
	if overlay_fundo != null and is_instance_valid(overlay_fundo):
		move_child(painel_hud, 0)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", int(roundf(5.0 * _hud_mult)))
	painel_hud.add_child(vbox)

	var hbox_topo := HBoxContainer.new()
	hbox_topo.add_theme_constant_override("separation", int(roundf(10.0 * _hud_mult)))
	vbox.add_child(hbox_topo)

	var icon_coin := TextureRect.new()
	_configurar_icone_pixel(icon_coin, UITheme.get_texture(&"icon_coin"), Vector2(_hsz(24.0), _hsz(24.0)))
	icon_coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_topo.add_child(icon_coin)

	label_hud_saldo = UITheme.create_label("R$ 500", _hfs(18), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, false)
	label_hud_saldo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_topo.add_child(label_hud_saldo)

	var espacador := Control.new()
	espacador.custom_minimum_size = Vector2(_hsz(8.0), 0)
	espacador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_topo.add_child(espacador)

	var tex_device := UITheme.get_texture(&"icon_device")
	btn_abrir_celular = UITheme.create_button(
		"VeredasOS [C]",
		&"buriti",
		_hfs(14),
		tex_device,
		Color.WHITE,
		int(roundf(18.0 * _hud_mult)),
		false
	)
	UITheme.apply_button_theme(
		btn_abrir_celular,
		&"buriti",
		_hfs(14),
		Vector4i(int(roundf(20.0 * _hud_mult)), int(roundf(12.0 * _hud_mult)), int(roundf(20.0 * _hud_mult)), int(roundf(12.0 * _hud_mult))),
		Color.WHITE,
		int(roundf(18.0 * _hud_mult)),
		false
	)
	btn_abrir_celular.custom_minimum_size = Vector2(_hsz(174.0), maxf(48.0, _hsz(48.0)))
	btn_abrir_celular.pressed.connect(alternar_celular)
	hbox_topo.add_child(btn_abrir_celular)

	var hbox_energia := HBoxContainer.new()
	hbox_energia.add_theme_constant_override("separation", int(roundf(6.0 * _hud_mult)))
	vbox.add_child(hbox_energia)

	var tex_energy := UITheme.get_texture(&"icon_energy")
	if tex_energy != null:
		var ic_energy := TextureRect.new()
		_configurar_icone_pixel(ic_energy, tex_energy, Vector2(_hsz(18.0), _hsz(18.0)))
		ic_energy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hbox_energia.add_child(ic_energy)

	var lbl_e_titulo := UITheme.create_label("ENERGIA:", _hfs(13), UITheme.COLOR_LEAF, 2, UITheme.COLOR_INK, true)
	lbl_e_titulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_energia.add_child(lbl_e_titulo)

	barra_energia = ProgressBar.new()
	barra_energia.custom_minimum_size = Vector2(_hsz(142.0), maxf(24.0, _hsz(24.0)))
	barra_energia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra_energia.max_value = 100.0
	barra_energia.value = 100.0
	barra_energia.show_percentage = false
	UITheme.style_progress_bar(barra_energia)
	hbox_energia.add_child(barra_energia)

	label_energia = UITheme.create_label("100/100", _hfs(13), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false)
	label_energia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_energia.add_child(label_energia)

	_hud_mult_aplicado = _hud_mult
	_atualizar_hud()

# ==========================================
# 2. MOLDURA MODULAR DE MADEIRA & BURITI
# ==========================================
func _construir_dispositivo_modular() -> void:
	overlay_fundo = ColorRect.new()
	overlay_fundo.name = "OverlayEscuro"
	overlay_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_fundo.color = UITheme.COLOR_OVERLAY
	overlay_fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_fundo.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_definir_celular_visivel(false)
	)
	add_child(overlay_fundo)

	container_celular = Control.new()
	container_celular.name = "CelularPixelArtHorizontal"
	container_celular.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(container_celular)

	# 1) Fundo recuado da tela (posicionado atrás do corte transparente do device_frame)
	moldura_bg_tela = UITheme.make_nine_patch_rect(&"screen", true)
	moldura_bg_tela.name = "FundoTelaRecuado"
	moldura_bg_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container_celular.add_child(moldura_bg_tela)

	# 2) Área interativa da tela VeredasOS (sempre scale=1.0 para fontes rasterizadas 1:1!)
	painel_tela = Control.new()
	painel_tela.name = "TelaVeredasOS"
	painel_tela.clip_contents = true
	container_celular.add_child(painel_tela)

	_construir_barra_status()
	_construir_area_meio()
	_construir_barra_notificacao()

	# 3) Moldura 9-patch externa estilo iPhone 4 (aço escovado e vidro escuro)
	moldura_frame = UITheme.make_nine_patch_rect(&"device_frame", true)
	moldura_frame.name = "CarcacaModularIPhone4"
	moldura_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container_celular.add_child(moldura_frame)

	# 4) Detalhes de hardware reposicionáveis na borda (alto-falante/câmera e botão Home físico)
	hardware_speaker_cam = TextureRect.new()
	hardware_speaker_cam.name = "HardwareSpeakerCam"
	_configurar_icone_pixel(hardware_speaker_cam, UITheme.get_texture(&"device_speaker_cam"), Vector2(49, 17))
	hardware_speaker_cam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container_celular.add_child(hardware_speaker_cam)

	btn_home_fisico = Button.new()
	btn_home_fisico.name = "BotaoHomeFisico"
	btn_home_fisico.tooltip_text = "Voltar para a Tela Inicial (Home)"
	btn_home_fisico.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_estilizar_botao_home_hardware(btn_home_fisico)
	btn_home_fisico.pressed.connect(func() -> void: abrir_app("home"))
	container_celular.add_child(btn_home_fisico)

func _construir_barra_status() -> void:
	barra_status = PanelContainer.new()
	barra_status.name = "BarraStatus"
	UITheme.style_panel(barra_status, &"header", _iv(16, 12, 16, 12))
	painel_tela.add_child(barra_status)

	hbox_status = HBoxContainer.new()
	hbox_status.add_theme_constant_override("separation", _sz_int(10))
	barra_status.add_child(hbox_status)

	var hbox_sinal := HBoxContainer.new()
	hbox_sinal.add_theme_constant_override("separation", _sz_int(5))
	hbox_sinal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_status.add_child(hbox_sinal)

	icon_status_sinal = TextureRect.new()
	_configurar_icone_pixel(icon_status_sinal, UITheme.get_texture(&"icon_signal"), Vector2(_sz(18.0), _sz(18.0)))
	icon_status_sinal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_sinal.add_child(icon_status_sinal)

	label_status_sinal = UITheme.create_label("VEREDAS-4G", _fs(13), UITheme.COLOR_WATER, 2, UITheme.COLOR_INK, false)
	label_status_sinal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_sinal.add_child(label_status_sinal)

	label_status_modo = UITheme.create_label("• TABLET", _fs(12), UITheme.COLOR_TEXT_MUTED, 2, UITheme.COLOR_INK, false)
	label_status_modo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_sinal.add_child(label_status_modo)

	espacador_status = Control.new()
	espacador_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	espacador_status.visible = false
	hbox_status.add_child(espacador_status)

	label_status_clima = UITheme.create_label("Dia 1 • Estação Seca", _fs(13), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false)
	label_status_clima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_status_clima.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label_status_clima.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_status_clima.clip_text = true
	hbox_status.add_child(label_status_clima)

	label_status_hora = UITheme.create_label("06:00", _fs(16), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false)
	label_status_hora.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_status.add_child(label_status_hora)

	var hbox_saldo_top := HBoxContainer.new()
	hbox_saldo_top.add_theme_constant_override("separation", _sz_int(5))
	hbox_saldo_top.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_status.add_child(hbox_saldo_top)

	icon_status_moeda = TextureRect.new()
	_configurar_icone_pixel(icon_status_moeda, UITheme.get_texture(&"icon_coin"), Vector2(_sz(18.0), _sz(18.0)))
	icon_status_moeda.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_saldo_top.add_child(icon_status_moeda)

	label_status_saldo = UITheme.create_label("R$ 500,00", _fs(16), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, false)
	label_status_saldo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_saldo_top.add_child(label_status_saldo)

func _construir_area_meio() -> void:
	area_meio = Control.new()
	area_meio.name = "AreaMeioApps"
	area_meio.clip_contents = true
	painel_tela.add_child(area_meio)

	hbox_workspace = HBoxContainer.new()
	hbox_workspace.name = "WorkspaceSplit"
	hbox_workspace.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox_workspace.add_theme_constant_override("separation", _sz_int(10))
	area_meio.add_child(hbox_workspace)

	# Barra de navegação lateral exclusiva do Modo Tablet
	painel_nav_lateral = PanelContainer.new()
	painel_nav_lateral.name = "BarraNavegacaoTablet"
	painel_nav_lateral.custom_minimum_size = Vector2(_sz(194.0), 0)
	painel_nav_lateral.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.style_panel(painel_nav_lateral, &"card", Vector4i(10, 10, 10, 10))
	hbox_workspace.add_child(painel_nav_lateral)

	var vbox_rail_wrap := VBoxContainer.new()
	vbox_rail_wrap.add_theme_constant_override("separation", 6)
	painel_nav_lateral.add_child(vbox_rail_wrap)

	label_nav_titulo = UITheme.create_label("VEREDAS OS", _fs(13), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
	label_nav_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox_rail_wrap.add_child(label_nav_titulo)

	var scroll_nav := ScrollContainer.new()
	scroll_nav.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_nav.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox_rail_wrap.add_child(scroll_nav)

	vbox_nav_botoes = VBoxContainer.new()
	vbox_nav_botoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_nav_botoes.add_theme_constant_override("separation", 5)
	scroll_nav.add_child(vbox_nav_botoes)

	_popular_navegacao_tablet()

	btn_fechar_rail = UITheme.create_button(
		"Fechar [C]",
		&"wood",
		_fs(13),
		UITheme.get_texture(&"icon_close"),
		Color.WHITE,
		_sz_int(16),
		false
	)
	UITheme.apply_button_theme(btn_fechar_rail, &"wood", _fs(13), Vector4i(12, 8, 12, 8), Color.WHITE, _sz_int(16), false)
	btn_fechar_rail.custom_minimum_size = Vector2(0, _sz(38.0))
	btn_fechar_rail.pressed.connect(func() -> void: _definir_celular_visivel(false))
	vbox_rail_wrap.add_child(btn_fechar_rail)

	container_tela_interna = VBoxContainer.new()
	container_tela_interna.name = "ConteudoApp"
	container_tela_interna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container_tela_interna.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_theme_constant_override("separation", _sz_int(8))
	hbox_workspace.add_child(container_tela_interna)

func _construir_barra_notificacao() -> void:
	barra_notif = Panel.new()
	barra_notif.name = "BarraNotif"
	UITheme.style_panel(barra_notif, &"plaque", Vector4i(14, 6, 14, 6))
	painel_tela.add_child(barra_notif)

	label_banner_notificacao = UITheme.create_label(
		_mensagem_notificacao_atual,
		_fs(13),
		UITheme.COLOR_LEAF,
		2,
		UITheme.COLOR_INK,
		false
	)
	label_banner_notificacao.set_anchors_preset(Control.PRESET_FULL_RECT)
	label_banner_notificacao.offset_left = 16.0
	label_banner_notificacao.offset_top = 4.0
	label_banner_notificacao.offset_right = -16.0
	label_banner_notificacao.offset_bottom = -4.0
	label_banner_notificacao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_banner_notificacao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_banner_notificacao.clip_text = true
	label_banner_notificacao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	barra_notif.add_child(label_banner_notificacao)

func _popular_navegacao_tablet() -> void:
	if vbox_nav_botoes == null:
		return
	for ch in vbox_nav_botoes.get_children():
		vbox_nav_botoes.remove_child(ch)
		ch.queue_free()
	nav_botoes_por_app.clear()

	var itens_nav: Array[Dictionary] = [
		{"id": "home", "rotulo": "Início", "icone": &"icon_home"},
		{"id": "inventario", "rotulo": "Mochila", "icone": &"app_inventario"},
		{"id": "financas", "rotulo": "Finanças", "icone": &"app_financas"},
		{"id": "mercado", "rotulo": "AgroShop", "icone": &"app_mercado"},
		{"id": "encomendas", "rotulo": "Entregas", "icone": &"app_encomendas"},
		{"id": "artesanal", "rotulo": "Artesanal", "icone": &"app_artesanal"},
		{"id": "clima", "rotulo": "Cerrado", "icone": &"app_clima"}
	]

	for item in itens_nav:
		var id_app: String = item["id"]
		var icone_tex := UITheme.get_texture(item["icone"])
		var btn := UITheme.create_button(item["rotulo"], &"wood", _fs(13), icone_tex, Color.WHITE, _sz_int(20), false)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: abrir_app(id_app))
		vbox_nav_botoes.add_child(btn)
		nav_botoes_por_app[id_app] = btn

	_atualizar_estado_nav_tablet()

func _atualizar_estado_nav_tablet() -> void:
	for id_app: String in nav_botoes_por_app.keys():
		var btn: Button = nav_botoes_por_app[id_app]
		if not is_instance_valid(btn):
			continue
		var ativo := (id_app == app_atual)
		var variante := &"buriti" if ativo else &"wood"
		var margens := Vector4i(14, 10, 14, 10) if ativo else Vector4i(12, 8, 12, 8)
		UITheme.apply_button_theme(btn, variante, _fs(13), margens, Color.WHITE, _sz_int(20), ativo)
		btn.custom_minimum_size.y = _sz(44.0) if ativo else _sz(38.0)

func _atualizar_estilos_barra_status_e_notif() -> void:
	if barra_status != null:
		UITheme.style_panel(barra_status, &"header", _iv(16, 10, 16, 10))
	if hbox_status != null:
		hbox_status.add_theme_constant_override("separation", _sz_int(10))
	if icon_status_sinal != null:
		icon_status_sinal.custom_minimum_size = Vector2(_sz(18.0), _sz(18.0))
	if icon_status_moeda != null:
		icon_status_moeda.custom_minimum_size = Vector2(_sz(18.0), _sz(18.0))
	if label_status_sinal != null:
		UITheme.style_label(label_status_sinal, _fs(13), UITheme.COLOR_WATER, 2, UITheme.COLOR_INK, false)
	if label_status_modo != null:
		UITheme.style_label(label_status_modo, _fs(12), UITheme.COLOR_TEXT_MUTED, 2, UITheme.COLOR_INK, false)
	if label_status_clima != null:
		UITheme.style_label(label_status_clima, _fs(13), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false)
	if label_status_hora != null:
		UITheme.style_label(label_status_hora, _fs(16), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false)
	if label_status_saldo != null:
		UITheme.style_label(label_status_saldo, _fs(16), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, false)
	if label_banner_notificacao != null:
		UITheme.style_label(label_banner_notificacao, _fs(12), UITheme.COLOR_LEAF, 2, UITheme.COLOR_INK, false)
		label_banner_notificacao.offset_left = _sz(16.0)
		label_banner_notificacao.offset_right = -_sz(16.0)
	if container_tela_interna != null:
		container_tela_interna.add_theme_constant_override("separation", _sz_int(8))

# ==========================================
# 3. MOTOR DE ESCALA & LAYOUT RESPONSIVO
# ==========================================
func _on_viewport_size_changed() -> void:
	_ajustar_escala_responsiva()

func _obter_escala_fisica(vp_size: Vector2) -> float:
	var win_size := Vector2(DisplayServer.window_get_size())
	if win_size.x > 0.0 and win_size.y > 0.0 and vp_size.x > 0.0 and vp_size.y > 0.0:
		return minf(win_size.x / vp_size.x, win_size.y / vp_size.y)
	return 1.0

func _resolver_modo_e_multiplicadores(vp_size: Vector2) -> Dictionary:
	var win_size := Vector2(DisplayServer.window_get_size())
	var ref_w: float = win_size.x if win_size.x > 0.0 else vp_size.x
	var ref_h: float = win_size.y if win_size.y > 0.0 else vp_size.y
	var aspect_vp: float = vp_size.x / maxf(vp_size.y, 1.0)
	var aspect_win: float = ref_w / maxf(ref_h, 1.0)
	var aspect: float = minf(aspect_vp, aspect_win)

	var compact: bool = UITheme.is_compact_viewport(vp_size)
	var portrait: bool = compact and aspect < 1.15
	var modo: String = "tablet"
	if portrait:
		modo = "handheld_portrait"
	elif compact:
		modo = "handheld_landscape"

	var phys_scale := _obter_escala_fisica(vp_size)
	var ui_mult := 1.0
	var frame_mult := 1.0
	var hud_mult := 1.0
	if modo == "handheld_portrait":
		# Mantém fontes rasterizadas em múltiplos exatos (ex: 16px na tela física 500x760)
		ui_mult = clampf(1.0 / maxf(phys_scale, 0.35), 1.45, 2.56)
		frame_mult = 2.0
		hud_mult = clampf(1.0 / maxf(phys_scale, 0.40), 1.35, 2.28)
	elif modo == "handheld_landscape":
		ui_mult = clampf(1.0 / maxf(phys_scale, 0.55), 1.15, 1.50)
		frame_mult = 1.0
		hud_mult = clampf(1.0 / maxf(phys_scale, 0.60), 1.10, 1.40)

	return {
		"modo": modo,
		"ui_mult": ui_mult,
		"frame_mult": frame_mult,
		"hud_mult": hud_mult
	}

func _snap_tile_dim(alvo: float, corner_sum: float, tile_step: float, min_tiles: int, max_tiles: int) -> float:
	var tiles: int = clampi(int(floorf((alvo - corner_sum) / tile_step)), min_tiles, max_tiles)
	return corner_sum + float(tiles) * tile_step

func _ajustar_escala_responsiva() -> void:
	if container_celular == null or painel_tela == null:
		return
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)
	_ultimo_vp_size = vp_size
	_ultimo_win_size = DisplayServer.window_get_size()

	var cfg := _resolver_modo_e_multiplicadores(vp_size)
	var modo: String = cfg["modo"]
	var novo_ui_mult: float = cfg["ui_mult"]
	var novo_frame_mult: float = cfg["frame_mult"]
	var novo_hud_mult: float = cfg["hud_mult"]

	var mult_mudou := (absf(novo_ui_mult - _ui_mult) > 0.05)
	_ui_mult = novo_ui_mult
	_frame_mult = novo_frame_mult
	_hud_mult = novo_hud_mult

	# Reconstrói HUD superior esquerdo apenas se o fator de escala mudar
	if absf(_hud_mult - _hud_mult_aplicado) > 0.05:
		_construir_hud_superior()

	var hud_h: float = painel_hud.get_combined_minimum_size().y if painel_hud != null else 96.0
	var local_frame_w: float
	var local_frame_h: float
	var top_clearance: float
	var bottom_clearance: float

	if modo == "tablet":
		top_clearance = 20.0
		bottom_clearance = 112.0
		var alvo_w: float = minf(vp_size.x * 0.86, 1128.0)
		var alvo_h: float = minf((vp_size.y - top_clearance - bottom_clearance), 590.0)
		local_frame_w = _snap_tile_dim(alvo_w, FRAME_CORNER_SUM, FRAME_TILE_W, 38, 64)
		local_frame_h = _snap_tile_dim(alvo_h, FRAME_CORNER_SUM, FRAME_TILE_H, 22, 27)
	elif modo == "handheld_portrait":
		top_clearance = 14.0 + hud_h + 12.0
		bottom_clearance = 132.0
		var alvo_w_p: float = (vp_size.x * 0.94) / _frame_mult
		var alvo_h_p: float = ((vp_size.y - top_clearance - bottom_clearance) * 0.97) / _frame_mult
		local_frame_w = _snap_tile_dim(alvo_w_p, FRAME_CORNER_SUM, FRAME_TILE_W, 20, 36)
		local_frame_h = _snap_tile_dim(alvo_h_p, FRAME_CORNER_SUM, FRAME_TILE_H, 24, 44)
	else:
		top_clearance = 18.0
		bottom_clearance = 104.0
		var alvo_w_l: float = (vp_size.x * 0.92) / _frame_mult
		var alvo_h_l: float = ((vp_size.y - top_clearance - bottom_clearance) * 0.95) / _frame_mult
		local_frame_w = _snap_tile_dim(alvo_w_l, FRAME_CORNER_SUM, FRAME_TILE_W, 36, 70)
		local_frame_h = _snap_tile_dim(alvo_h_l, FRAME_CORNER_SUM, FRAME_TILE_H, 20, 44)

	var virt_w: float = roundf(local_frame_w * _frame_mult)
	var virt_h: float = roundf(local_frame_h * _frame_mult)
	var pos_x: float = roundf((vp_size.x - virt_w) * 0.5)
	var area_disp_y: float = vp_size.y - top_clearance - bottom_clearance
	var pos_y: float = roundf(top_clearance + maxf(0.0, (area_disp_y - virt_h) * 0.5))

	# O container_celular fica em scale=1.0 (coordenadas virtuais puras -> texto 100% nítido!)
	container_celular.scale = Vector2.ONE
	container_celular.custom_minimum_size = Vector2(virt_w, virt_h)
	container_celular.size = Vector2(virt_w, virt_h)
	container_celular.position = Vector2(pos_x, pos_y)

	# Moldura 9-patch externa e fundo recuado escalam por _frame_mult inteiro (1x ou 2x)
	if moldura_frame != null:
		moldura_frame.scale = Vector2(_frame_mult, _frame_mult)
		moldura_frame.position = Vector2.ZERO
		moldura_frame.size = Vector2(local_frame_w, local_frame_h)

	if moldura_bg_tela != null:
		moldura_bg_tela.scale = Vector2(_frame_mult, _frame_mult)
		moldura_bg_tela.position = Vector2(SCREEN_BG_INSET.x * _frame_mult, SCREEN_BG_INSET.y * _frame_mult)
		moldura_bg_tela.size = Vector2(
			local_frame_w - SCREEN_BG_INSET.x - SCREEN_BG_INSET.z,
			local_frame_h - SCREEN_BG_INSET.y - SCREEN_BG_INSET.w
		)

	# Tela interna VeredasOS em coordenadas virtuais puras (scale=1.0)
	var inset_l: float = SCREEN_CONTENT_INSET.x * _frame_mult
	var inset_t: float = SCREEN_CONTENT_INSET.y * _frame_mult
	var inset_r: float = SCREEN_CONTENT_INSET.z * _frame_mult
	var inset_b: float = SCREEN_CONTENT_INSET.w * _frame_mult
	var scr_w: float = maxf(240.0, virt_w - inset_l - inset_r)
	var scr_h: float = maxf(240.0, virt_h - inset_t - inset_b)

	painel_tela.scale = Vector2.ONE
	painel_tela.position = Vector2(inset_l, inset_t)
	painel_tela.size = Vector2(scr_w, scr_h)
	painel_tela.custom_minimum_size = Vector2(scr_w, scr_h)

	# Hardware overlays posicionados de acordo com a orientação (Tablet vs Portátil)
	var _bezel_t: float = FRAME_BEZEL_TOP * _frame_mult
	var bezel_r: float = FRAME_BEZEL_RIGHT * _frame_mult
	var bezel_b: float = FRAME_BEZEL_BOTTOM * _frame_mult

	if hardware_speaker_cam != null:
		var spk_w: float = 49.0 * _frame_mult
		var spk_h: float = 17.0 * _frame_mult
		hardware_speaker_cam.size = Vector2(spk_w, spk_h)
		hardware_speaker_cam.position = Vector2(
			roundf((virt_w - spk_w) * 0.5),
			roundf(21.0 * _frame_mult)
		)

	if btn_home_fisico != null:
		var home_dim: float = 34.0 * _frame_mult
		btn_home_fisico.size = Vector2(home_dim, home_dim)
		if modo == "handheld_portrait":
			btn_home_fisico.position = Vector2(
				roundf((virt_w - home_dim) * 0.5),
				roundf(virt_h - (bezel_b + home_dim) * 0.5 - 3.0 * _frame_mult)
			)
		else:
			btn_home_fisico.position = Vector2(
				roundf(virt_w - (bezel_r + home_dim) * 0.5 - 3.0 * _frame_mult),
				roundf((virt_h - home_dim) * 0.5)
			)

	# Adapta barra de status, área de trabalho e barra de notificações
	var eh_tablet := (modo == "tablet")
	var eh_retrato := (modo == "handheld_portrait")
	if painel_nav_lateral != null:
		painel_nav_lateral.visible = eh_tablet
	if label_status_modo != null:
		label_status_modo.visible = not eh_retrato
		label_status_modo.text = "• TABLET" if eh_tablet else "• PORTÁTIL"
	if espacador_status != null:
		espacador_status.visible = eh_retrato
	if label_status_clima != null:
		label_status_clima.visible = not eh_retrato

	_atualizar_estilos_barra_status_e_notif()

	var alt_topo: float = _sz(48.0 if eh_tablet else 46.0)
	var alt_rodape: float = _sz(48.0 if eh_retrato else 38.0)
	var pad_x: float = _sz(10.0 if eh_tablet else 8.0)
	var pad_y: float = _sz(6.0)
	var alt_meio: float = maxf(120.0, scr_h - alt_topo - alt_rodape - pad_y * 2.0)

	if label_banner_notificacao != null:
		if eh_retrato:
			label_banner_notificacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label_banner_notificacao.clip_text = false
			label_banner_notificacao.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		else:
			label_banner_notificacao.autowrap_mode = TextServer.AUTOWRAP_OFF
			label_banner_notificacao.clip_text = true
			label_banner_notificacao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	if barra_status != null:
		barra_status.position = Vector2.ZERO
		barra_status.size = Vector2(scr_w, alt_topo)
	if barra_notif != null:
		barra_notif.position = Vector2(0.0, scr_h - alt_rodape)
		barra_notif.size = Vector2(scr_w, alt_rodape)
	if area_meio != null:
		area_meio.position = Vector2(pad_x, alt_topo + pad_y)
		area_meio.size = Vector2(scr_w - pad_x * 2.0, alt_meio)

	var novas_cols_home := 2 if eh_retrato else 3
	var novas_cols_mercado := 1 if eh_retrato else 2
	var precisa_reconstruir := (
		modo != _modo_layout_atual
		or novas_cols_home != _colunas_home_atual
		or novas_cols_mercado != _colunas_mercado_atual
		or mult_mudou
	)
	_modo_layout_atual = modo
	_colunas_home_atual = novas_cols_home
	_colunas_mercado_atual = novas_cols_mercado

	if precisa_reconstruir and celular_aberto:
		_renderizar_tela_atual()

func abrir_app(nome_app: String) -> void:
	app_atual = nome_app
	_atualizar_estado_nav_tablet()
	_renderizar_tela_atual()

func _limpar_tela_interna() -> void:
	if container_tela_interna == null:
		return
	for child in container_tela_interna.get_children():
		container_tela_interna.remove_child(child)
		child.queue_free()

func _renderizar_tela_atual() -> void:
	_limpar_tela_interna()
	if container_tela_interna == null:
		return

	_atualizar_estado_nav_tablet()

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
# TELA HOME DO VEREDAS OS
# ==========================================
func _construir_tela_home() -> void:
	var eh_retrato := (_modo_layout_atual == "handheld_portrait")
	var eh_tablet := (_modo_layout_atual == "tablet")
	var saldo := int(GameManager.get_player_money()) if GameManager else 0
	var dia = GameManager.current_day if GameManager else 1
	var mes = GameManager.current_month if GameManager else 1

	var card_resumo := PanelContainer.new()
	UITheme.style_panel(card_resumo, &"card", _iv(14, 10, 14, 10))
	container_tela_interna.add_child(card_resumo)

	var hbox_res: BoxContainer = (VBoxContainer.new() as BoxContainer) if eh_retrato else (HBoxContainer.new() as BoxContainer)
	hbox_res.add_theme_constant_override("separation", _sz_int(10 if eh_retrato else 14))
	card_resumo.add_child(hbox_res)

	var hbox_info := HBoxContainer.new()
	hbox_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_info.add_theme_constant_override("separation", _sz_int(12))
	hbox_res.add_child(hbox_info)

	var ic_coin := TextureRect.new()
	_configurar_icone_pixel(ic_coin, UITheme.get_texture(&"icon_coin"), Vector2(_sz(30.0), _sz(30.0)))
	ic_coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_info.add_child(ic_coin)

	var vb_caixa := VBoxContainer.new()
	vb_caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_caixa.add_theme_constant_override("separation", _sz_int(2))
	hbox_info.add_child(vb_caixa)

	var lbl_saldo_hero := UITheme.create_label(
		"CAIXA DA FAZENDA: R$ %d,00" % saldo,
		_fs(16 if eh_retrato else 18),
		UITheme.COLOR_GOLD,
		2,
		UITheme.COLOR_INK,
		false
	)
	lbl_saldo_hero.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_caixa.add_child(lbl_saldo_hero)

	var lbl_meta := UITheme.create_label(
		"Dia %d / Mês %d  •  %s  •  %s" % [dia, mes, _obter_nome_estacao(), _obter_texto_clima()],
		_fs(12 if eh_retrato else 13),
		UITheme.COLOR_TEXT_SUB,
		2,
		UITheme.COLOR_INK,
		false
	)
	lbl_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_caixa.add_child(lbl_meta)

	var btn_fechar := UITheme.create_button(
		"Fechar [C / Esc]",
		&"buriti",
		_fs(13),
		UITheme.get_texture(&"icon_close"),
		Color.WHITE,
		_sz_int(16),
		false
	)
	UITheme.apply_button_theme(btn_fechar, &"buriti", _fs(13), _iv(18, 12, 18, 12), Color.WHITE, _sz_int(16), false)
	if eh_retrato:
		btn_fechar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_fechar.custom_minimum_size = Vector2(0, _sz(44.0))
	else:
		btn_fechar.custom_minimum_size = Vector2(_sz(184.0), maxf(48.0, _sz(48.0)))
		btn_fechar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_fechar.pressed.connect(func() -> void: _definir_celular_visivel(false))
	hbox_res.add_child(btn_fechar)

	var scroll_home := ScrollContainer.new()
	scroll_home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_home.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_home.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container_tela_interna.add_child(scroll_home)

	var grid := GridContainer.new()
	grid.columns = _colunas_home_atual
	grid.add_theme_constant_override("h_separation", _sz_int(10))
	grid.add_theme_constant_override("v_separation", _sz_int(10))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_home.add_child(grid)

	var definicoes_apps: Array[Dictionary] = [
		{"id": "inventario", "nome": "MOCHILA", "sub": "Inventário & Venda", "cor": UITheme.COLOR_LEAF},
		{"id": "financas", "nome": "FINANÇAS", "sub": "Caixa, Pronaf & Crédito", "cor": UITheme.COLOR_WATER},
		{"id": "mercado", "nome": "AGROSHOP", "sub": "Sementes & Insumos", "cor": UITheme.COLOR_BURITI_EMBER},
		{"id": "encomendas", "nome": "ENTREGAS", "sub": "Contratos & Safra", "cor": UITheme.COLOR_TEXT_SUB},
		{"id": "artesanal", "nome": "ARTESANAL", "sub": "Agroindústria Caipira", "cor": UITheme.COLOR_GOLD},
		{"id": "clima", "nome": "CERRADO", "sub": "Clima Embrapa & Dormir", "cor": UITheme.COLOR_LEAF}
	]

	for app_info in definicoes_apps:
		var id_alvo: String = app_info["id"]
		var btn_card := Button.new()
		btn_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn_card.custom_minimum_size = Vector2(_sz(160.0), _sz(88.0 if eh_tablet else (82.0 if eh_retrato else 76.0)))
		UITheme.apply_button_theme(btn_card, &"wood", _fs(14), _iv(12, 10, 12, 10), Color.WHITE, 0, false)
		btn_card.text = ""
		btn_card.pressed.connect(func() -> void: abrir_app(id_alvo))

		var hbox_btn := HBoxContainer.new()
		hbox_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		hbox_btn.offset_left = _sz(12.0 if eh_retrato else 14.0)
		hbox_btn.offset_top = _sz(8.0 if eh_retrato else 10.0)
		hbox_btn.offset_right = -_sz(12.0 if eh_retrato else 14.0)
		hbox_btn.offset_bottom = -_sz(8.0 if eh_retrato else 10.0)
		hbox_btn.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox_btn.add_theme_constant_override("separation", _sz_int(10 if eh_retrato else 12))
		btn_card.add_child(hbox_btn)

		var tex_rect := TextureRect.new()
		_configurar_icone_pixel(
			tex_rect,
			UITheme.get_texture(StringName("app_" + id_alvo)),
			Vector2(_sz(38.0), _sz(38.0)) if eh_retrato else Vector2(_sz(48.0), _sz(48.0))
		)
		tex_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox_btn.add_child(tex_rect)

		var vbox_txt := VBoxContainer.new()
		vbox_txt.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox_txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vbox_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox_txt.add_theme_constant_override("separation", _sz_int(3))
		hbox_btn.add_child(vbox_txt)

		var lbl_nome := UITheme.create_label(app_info["nome"], _fs(14 if eh_retrato else 15), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, true)
		vbox_txt.add_child(lbl_nome)

		var lbl_s := UITheme.create_label(app_info["sub"], _fs(11 if eh_retrato else 12), app_info["cor"], 2, UITheme.COLOR_INK, false)
		lbl_s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox_txt.add_child(lbl_s)

		grid.add_child(btn_card)

# ==========================================
# CABEÇALHO PADRÃO DOS APPS INTERNOS
# ==========================================
func _adicionar_cabecalho_app(titulo: String, id_app_icone: String = "") -> void:
	var eh_tablet := (_modo_layout_atual == "tablet")
	var eh_retrato := (_modo_layout_atual == "handheld_portrait")

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", _sz_int(8))
	container_tela_interna.add_child(hbox)

	if not eh_tablet:
		var btn_voltar := UITheme.create_button(
			"Voltar" if eh_retrato else "Home",
			&"wood",
			_fs(13),
			UITheme.get_texture(&"icon_back"),
			Color.WHITE,
			_sz_int(16),
			false
		)
		UITheme.apply_button_theme(btn_voltar, &"wood", _fs(13), _iv(14, 10, 14, 10), Color.WHITE, _sz_int(16), false)
		btn_voltar.custom_minimum_size = Vector2(_sz(96.0 if eh_retrato else 108.0), maxf(40.0, _sz(40.0)))
		btn_voltar.pressed.connect(func() -> void: abrir_app("home"))
		hbox.add_child(btn_voltar)

	var painel_t := PanelContainer.new()
	painel_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	painel_t.custom_minimum_size.y = maxf(48.0, _sz(46.0))
	UITheme.style_panel(painel_t, &"header", _iv(14 if eh_retrato else 18, 12, 14 if eh_retrato else 18, 12))
	hbox.add_child(painel_t)

	var hb_titulo := HBoxContainer.new()
	hb_titulo.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_titulo.add_theme_constant_override("separation", _sz_int(8))
	painel_t.add_child(hb_titulo)

	if id_app_icone != "":
		var tex_app := UITheme.get_texture(StringName("app_" + id_app_icone))
		if tex_app != null:
			var ic := TextureRect.new()
			_configurar_icone_pixel(ic, tex_app, Vector2(_sz(20.0), _sz(20.0)) if eh_retrato else Vector2(_sz(22.0), _sz(22.0)))
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hb_titulo.add_child(ic)

	var lbl := UITheme.create_label(titulo, _fs(13 if eh_retrato else 15), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, true)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if eh_retrato:
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hb_titulo.add_child(lbl)

	if not eh_tablet:
		var btn_fechar := UITheme.create_button(
			"" if eh_retrato else "[Esc]",
			&"buriti",
			_fs(13),
			UITheme.get_texture(&"icon_close"),
			Color.WHITE,
			_sz_int(16),
			false
		)
		UITheme.apply_button_theme(btn_fechar, &"buriti", _fs(13), _iv(16 if eh_retrato else 20, 12, 16 if eh_retrato else 20, 12), Color.WHITE, _sz_int(16), false)
		btn_fechar.custom_minimum_size = Vector2(_sz(52.0 if eh_retrato else 96.0), maxf(48.0, _sz(46.0)))
		btn_fechar.pressed.connect(func() -> void: _definir_celular_visivel(false))
		hbox.add_child(btn_fechar)

# ==========================================
# APP 1: MOCHILA / INVENTÁRIO (InventoryManager)
# ==========================================
func _construir_app_inventario() -> void:
	_adicionar_cabecalho_app("MOCHILA PESSOAL & ITENS" if _modo_layout_atual != "handheld_portrait" else "MOCHILA & ITENS", "inventario")
	var eh_retrato := (_modo_layout_atual == "handheld_portrait")

	var itens := _obter_itens_inventario()
	if itens.is_empty():
		var card_vazio := PanelContainer.new()
		card_vazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(card_vazio, &"card", _iv(16, 16, 16, 16))
		container_tela_interna.add_child(card_vazio)

		var lbl_vazio := UITheme.create_label("Sua mochila está vazia no momento.", _fs(15), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false)
		lbl_vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_vazio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_vazio.add_child(lbl_vazio)
		return

	var split_box: BoxContainer = (VBoxContainer.new() as BoxContainer) if eh_retrato else (HBoxContainer.new() as BoxContainer)
	split_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split_box.add_theme_constant_override("separation", _sz_int(12))
	container_tela_interna.add_child(split_box)

	var card_grade := PanelContainer.new()
	card_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_grade.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_grade.size_flags_stretch_ratio = 1.0 if eh_retrato else 1.15
	UITheme.style_panel(card_grade, &"card", _iv(10, 10, 10, 10))
	split_box.add_child(card_grade)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_grade.add_child(scroll)

	var grid_mochila := GridContainer.new()
	grid_mochila.columns = 5 if _modo_layout_atual == "tablet" else 4
	grid_mochila.add_theme_constant_override("h_separation", _sz_int(8))
	grid_mochila.add_theme_constant_override("v_separation", _sz_int(8))
	grid_mochila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid_mochila)

	var selecionado_entry: Dictionary = {}
	for i in range(itens.size()):
		var entry := itens[i]
		if item_selecionado_id == &"" or _contar_item_inventario(item_selecionado_id) <= 0:
			item_selecionado_id = entry["id"]
		if entry["id"] == item_selecionado_id and selecionado_entry.is_empty():
			selecionado_entry = entry
		grid_mochila.add_child(_criar_botao_slot_celular(entry, int(entry.get("slot_idx", i))))

	if not selecionado_entry.is_empty():
		var res = selecionado_entry["resource"]
		var nome_item: String = res.display_name if (res and "display_name" in res and res.display_name != "") else (res.name if (res and "name" in res) else str(selecionado_entry["id"]))
		var desc_item: String = res.description if (res and "description" in res and res.description != "") else "Item coletado ou adquirido na fazenda."
		var icone_item: Texture2D = res.icon if (res and "icon" in res) else null

		var card_det := PanelContainer.new()
		card_det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_det.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card_det.size_flags_stretch_ratio = 1.0
		UITheme.style_panel(card_det, &"card", _iv(14, 12, 14, 12))
		split_box.add_child(card_det)

		var scroll_det := ScrollContainer.new()
		scroll_det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll_det.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll_det.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		card_det.add_child(scroll_det)

		var vbox_d := VBoxContainer.new()
		vbox_d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox_d.add_theme_constant_override("separation", _sz_int(10))
		scroll_det.add_child(vbox_d)

		var hb_item_top := HBoxContainer.new()
		hb_item_top.add_theme_constant_override("separation", _sz_int(12))
		vbox_d.add_child(hb_item_top)

		if icone_item != null:
			var moldura_ic := PanelContainer.new()
			moldura_ic.custom_minimum_size = Vector2(_sz(58.0), _sz(58.0))
			UITheme.style_slot(moldura_ic, true, Vector4i(8, 8, 8, 8))
			hb_item_top.add_child(moldura_ic)

			var ic_grande := TextureRect.new()
			_configurar_icone_pixel(ic_grande, icone_item, Vector2(_sz(40.0), _sz(40.0)))
			ic_grande.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			ic_grande.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			moldura_ic.add_child(ic_grande)

		var vb_tit := VBoxContainer.new()
		vb_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_tit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb_tit.add_theme_constant_override("separation", _sz_int(4))
		hb_item_top.add_child(vb_tit)

		var lbl_nome_item := UITheme.create_label(nome_item, _fs(16), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
		lbl_nome_item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_tit.add_child(lbl_nome_item)

		vb_tit.add_child(UITheme.create_label(
			"Quantidade na Mochila: %d" % _contar_item_inventario(item_selecionado_id),
			_fs(13),
			UITheme.COLOR_TEXT_SUB,
			2,
			UITheme.COLOR_INK,
			false
		))

		var lbl_desc := UITheme.create_label(desc_item, _fs(13), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false)
		lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox_d.add_child(lbl_desc)

		# Informações específicas por tipo de item (Ferramenta, Consumível, Valor de Venda)
		var atributos := _obter_linhas_atributos_item(res)
		if not atributos.is_empty():
			var card_attr := PanelContainer.new()
			UITheme.style_panel(card_attr, &"plaque", _iv(10, 8, 10, 8))
			vbox_d.add_child(card_attr)

			var vb_attr := VBoxContainer.new()
			vb_attr.add_theme_constant_override("separation", _sz_int(4))
			card_attr.add_child(vb_attr)

			for info: Dictionary in atributos:
				var lbl_attr := UITheme.create_label(
					info["texto"],
					_fs(12),
					info["cor"],
					2,
					UITheme.COLOR_INK,
					false
				)
				lbl_attr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				vb_attr.add_child(lbl_attr)

func _obter_linhas_atributos_item(res: Resource) -> Array[Dictionary]:
	var linhas: Array[Dictionary] = []
	if res == null:
		return linhas

	# 1. Ferramenta (ToolResource)
	if res is ToolResource:
		var tool_res := res as ToolResource
		var desc_acao := _obter_descricao_acao_ferramenta(tool_res.action_type)
		if desc_acao != "":
			linhas.append({
				"texto": "Função: %s (Nível %d)" % [desc_acao, tool_res.power_level],
				"cor": UITheme.COLOR_WATER
			})
		linhas.append({
			"texto": "Custo de Uso: -%.0f Energia" % tool_res.energy_cost,
			"cor": UITheme.COLOR_BURITI_EMBER
		})

	# 2. Consumível (ConsumableResource)
	if res is ConsumableResource:
		var cons_res := res as ConsumableResource
		linhas.append({
			"texto": "Consumível: Recupera +%.0f de Energia" % cons_res.energy_restored,
			"cor": UITheme.COLOR_LEAF
		})

	# 3. Vendável (ItemResource com categoria SELLABLE)
	if res is ItemResource:
		var item_res := res as ItemResource
		if item_res.has_category(GameEnums.CategoriesType.SELLABLE) and item_res.base_sell_price > 0.0:
			linhas.append({
				"texto": "Valor de Venda (Carreta): R$ %.2f / un." % item_res.base_sell_price,
				"cor": UITheme.COLOR_GOLD
			})

	return linhas

func _obter_descricao_acao_ferramenta(action_type: GameEnums.ToolActionType) -> String:
	match action_type:
		GameEnums.ToolActionType.HOE:
			return "Ara a terra para plantio"
		GameEnums.ToolActionType.WATERING_CAN:
			return "Irriga o solo arado"
		GameEnums.ToolActionType.AXE:
			return "Corta árvores e madeira"
		GameEnums.ToolActionType.PICKAXE:
			return "Quebra pedras e rochas"
		GameEnums.ToolActionType.SCYTHE:
			return "Limpa o mato"
		GameEnums.ToolActionType.MACHETE:
			return "Limpa o mato e colhe cana-de-açúcar"
		GameEnums.ToolActionType.HAND:
			return "Manuseio manual"
		_:
			return ""
			
func _criar_botao_slot_celular(entry: Dictionary, indice: int) -> Button:
	var id_item: StringName = entry["id"]
	var qtd: int = entry["qtd"]
	var res = entry["resource"]
	var selecionado: bool = (id_item == item_selecionado_id)

	var btn_slot := Button.new()
	btn_slot.custom_minimum_size = Vector2(_sz(56.0), _sz(56.0))
	btn_slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_slot.add_theme_stylebox_override("normal", UITheme.make_slot_style(selecionado, false, Vector4i(4, 4, 4, 4)))
	btn_slot.add_theme_stylebox_override("hover", UITheme.make_slot_style(selecionado, true, Vector4i(4, 4, 4, 4)))
	btn_slot.add_theme_stylebox_override("pressed", UITheme.make_slot_style(true, false, Vector4i(4, 4, 4, 4)))
	btn_slot.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UITheme.set_pixel_crisp(btn_slot)

	btn_slot.pressed.connect(func() -> void:
		item_selecionado_id = id_item
		if is_instance_valid(GameManager.inventory_manager) and GameManager.inventory_manager.has_method("select_slot"):
			GameManager.inventory_manager.select_slot(indice)
		_renderizar_tela_atual()
	)

	if res != null and "icon" in res and res.icon != null:
		var tex_r := TextureRect.new()
		_configurar_icone_pixel(tex_r, res.icon, Vector2(_sz(34.0), _sz(34.0)))
		tex_r.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_r.offset_left = _sz(8.0)
		tex_r.offset_top = _sz(6.0)
		tex_r.offset_right = -_sz(8.0)
		tex_r.offset_bottom = -_sz(12.0)
		tex_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_slot.add_child(tex_r)

	var lbl_q := UITheme.create_label("x%d" % qtd, _fs(12), Color.WHITE, 2, UITheme.COLOR_INK, false)
	lbl_q.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lbl_q.offset_left = -_sz(46.0)
	lbl_q.offset_top = -_sz(24.0)
	lbl_q.offset_right = -_sz(9.0)
	lbl_q.offset_bottom = -_sz(8.0)
	lbl_q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_slot.add_child(lbl_q)

	return btn_slot

# ==========================================
# APP 2: FINANÇAS & CRÉDITO RURAL (GameManager)
# ==========================================
func _construir_app_financas() -> void:
	_adicionar_cabecalho_app("FINANÇAS, CAIXA & CRÉDITO RURAL" if _modo_layout_atual != "handheld_portrait" else "FINANÇAS & CRÉDITO", "financas")
	var eh_retrato := (_modo_layout_atual == "handheld_portrait")
	var saldo := int(GameManager.get_player_money()) if GameManager else 0

	var vb_esq := VBoxContainer.new()
	vb_esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_esq.add_theme_constant_override("separation", _sz_int(8))

	var scroll_retrato: ScrollContainer = null
	var vb_retrato: VBoxContainer = null
	var split_fin: HBoxContainer = null

	if eh_retrato:
		scroll_retrato = ScrollContainer.new()
		scroll_retrato.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll_retrato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll_retrato.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		container_tela_interna.add_child(scroll_retrato)

		vb_retrato = VBoxContainer.new()
		vb_retrato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_retrato.add_theme_constant_override("separation", _sz_int(8))
		scroll_retrato.add_child(vb_retrato)
		vb_retrato.add_child(vb_esq)
	else:
		split_fin = HBoxContainer.new()
		split_fin.size_flags_vertical = Control.SIZE_EXPAND_FILL
		split_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split_fin.add_theme_constant_override("separation", _sz_int(12))
		container_tela_interna.add_child(split_fin)

		var scroll_esq := ScrollContainer.new()
		scroll_esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll_esq.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll_esq.size_flags_stretch_ratio = 1.05
		scroll_esq.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		split_fin.add_child(scroll_esq)
		scroll_esq.add_child(vb_esq)

	# Card Saldo & Dívidas
	var card_caixa := PanelContainer.new()
	UITheme.style_panel(card_caixa, &"card", _iv(12, 10, 12, 10))
	vb_esq.add_child(card_caixa)

	var vbox_c := VBoxContainer.new()
	vbox_c.add_theme_constant_override("separation", _sz_int(4))
	card_caixa.add_child(vbox_c)

	var hb_saldo := HBoxContainer.new()
	hb_saldo.add_theme_constant_override("separation", _sz_int(8))
	vbox_c.add_child(hb_saldo)

	var ic_c := TextureRect.new()
	_configurar_icone_pixel(ic_c, UITheme.get_texture(&"icon_coin"), Vector2(_sz(22.0), _sz(22.0)))
	ic_c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb_saldo.add_child(ic_c)

	var lbl_s_fin := UITheme.create_label("SALDO EM CONTA: R$ %d,00" % saldo, _fs(16), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, false)
	lbl_s_fin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_s_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb_saldo.add_child(lbl_s_fin)

	vbox_c.add_child(UITheme.create_label("Dívida Cooperativa: R$ %d,00" % divida_cooperativa, _fs(13), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false))
	vbox_c.add_child(UITheme.create_label("Dívida Pronaf: R$ %d,00" % divida_pronaf, _fs(13), UITheme.COLOR_WATER, 2, UITheme.COLOR_INK, false))

	# Cooperativa Regional
	var card_coop := PanelContainer.new()
	UITheme.style_panel(card_coop, &"card", _iv(12, 10, 12, 10))
	vb_esq.add_child(card_coop)

	var vb_coop := VBoxContainer.new()
	vb_coop.add_theme_constant_override("separation", _sz_int(6))
	card_coop.add_child(vb_coop)

	var lbl_coop := UITheme.create_label("Cooperativa Regional (Juros 15%)", _fs(13), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
	lbl_coop.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_coop.add_child(lbl_coop)

	if divida_cooperativa == 0:
		var b_c := UITheme.create_button("Tomar Crédito R$ 1.000", &"wood", _fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(b_c, &"wood", _fs(13), _iv(16, 10, 16, 10), Color.WHITE, 0, false)
		b_c.custom_minimum_size.y = maxf(40.0, _sz(40.0))
		b_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_c.pressed.connect(func() -> void:
			GameManager.add_money(1000.0)
			divida_cooperativa = 1150
			_registrar_transacao("Crédito Cooperativa +R$ 1.000 (Dívida R$ 1.150)")
			_mostrar_notificacao("Crédito de R$ 1.000 liberado!")
			_renderizar_tela_atual()
		)
		vb_coop.add_child(b_c)
	else:
		var b_q := UITheme.create_button("Quitar Cooperativa (R$ %d)" % divida_cooperativa, &"buriti", _fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(b_q, &"buriti", _fs(13), _iv(20, 12, 20, 12), Color.WHITE, 0, false)
		b_q.custom_minimum_size.y = maxf(48.0, _sz(46.0))
		b_q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_q.pressed.connect(func() -> void:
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
	var card_pro := PanelContainer.new()
	UITheme.style_panel(card_pro, &"card", _iv(12, 10, 12, 10))
	vb_esq.add_child(card_pro)

	var vb_pro := VBoxContainer.new()
	vb_pro.add_theme_constant_override("separation", _sz_int(6))
	card_pro.add_child(vb_pro)

	var lbl_pro := UITheme.create_label("Pronaf Agricultura Familiar (Juros 4%)", _fs(13), UITheme.COLOR_WATER, 2, UITheme.COLOR_INK, true)
	lbl_pro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_pro.add_child(lbl_pro)

	if divida_pronaf == 0:
		var b_p := UITheme.create_button("Financiar R$ 500 Subsidiado", &"wood", _fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(b_p, &"wood", _fs(13), _iv(16, 10, 16, 10), Color.WHITE, 0, false)
		b_p.custom_minimum_size.y = maxf(40.0, _sz(40.0))
		b_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_p.pressed.connect(func() -> void:
			GameManager.add_money(500.0)
			divida_pronaf = 520
			_registrar_transacao("Pronaf liberado +R$ 500 (Dívida R$ 520)")
			_mostrar_notificacao("Pronaf de R$ 500 liberado!")
			_renderizar_tela_atual()
		)
		vb_pro.add_child(b_p)
	else:
		var b_qp := UITheme.create_button("Quitar Pronaf (R$ %d)" % divida_pronaf, &"buriti", _fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(b_qp, &"buriti", _fs(13), _iv(20, 12, 20, 12), Color.WHITE, 0, false)
		b_qp.custom_minimum_size.y = maxf(48.0, _sz(46.0))
		b_qp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_qp.pressed.connect(func() -> void:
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
	var card_ext := PanelContainer.new()
	card_ext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_panel(card_ext, &"card", _iv(14, 12, 14, 12))
	if eh_retrato:
		card_ext.custom_minimum_size.y = _sz(170.0)
		vb_retrato.add_child(card_ext)
	else:
		card_ext.size_flags_vertical = Control.SIZE_EXPAND_FILL
		split_fin.add_child(card_ext)

	var vb_dir := VBoxContainer.new()
	vb_dir.add_theme_constant_override("separation", _sz_int(8))
	card_ext.add_child(vb_dir)

	vb_dir.add_child(UITheme.create_label("HISTÓRICO & EXTRATO BANCÁRIO:", _fs(14), UITheme.COLOR_WOOD_TRIM, 2, UITheme.COLOR_INK, true))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb_dir.add_child(scroll)

	var vb_ext := VBoxContainer.new()
	vb_ext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_ext.add_theme_constant_override("separation", _sz_int(6))
	scroll.add_child(vb_ext)

	for linha in historico_transacoes:
		var l := UITheme.create_label("• " + linha, _fs(13), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_ext.add_child(l)

# ==========================================
# APP 3: AGROSHOP (Catálogo + GameManager)
# ==========================================
func _construir_app_mercado() -> void:
	_adicionar_cabecalho_app("AGROSHOP — INSUMOS & SEMENTES" if _modo_layout_atual != "handheld_portrait" else "AGROSHOP — SEMENTES", "mercado")

	var catalogo := _obter_todos_itens_compraveis()
	if catalogo.is_empty():
		var card_vazio := PanelContainer.new()
		card_vazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(card_vazio, &"card", _iv(16, 16, 16, 16))
		container_tela_interna.add_child(card_vazio)

		var lbl_vazio := UITheme.create_label("Nenhum item disponível no catálogo do AgroShop.", _fs(15), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false)
		lbl_vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_vazio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_vazio.add_child(lbl_vazio)
		return

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container_tela_interna.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = _colunas_mercado_atual
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", _sz_int(10))
	grid.add_theme_constant_override("v_separation", _sz_int(10))
	scroll.add_child(grid)

	for item_res: ItemResource in catalogo:
		var preco: int = int(item_res.base_buy_price)
		var id_item: StringName = item_res.id
		var nome_item: String = item_res.display_name if ("display_name" in item_res and item_res.display_name != "") else str(id_item)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(card, &"card", _iv(10, 8, 10, 8))
		grid.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", _sz_int(10))
		card.add_child(hb)

		if item_res.icon != null:
			var slot_ic := PanelContainer.new()
			slot_ic.custom_minimum_size = Vector2(_sz(46.0), _sz(46.0))
			slot_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			UITheme.style_slot(slot_ic, false, Vector4i(6, 6, 6, 6))
			hb.add_child(slot_ic)

			var tra := TextureRect.new()
			_configurar_icone_pixel(tra, item_res.icon, Vector2(_sz(32.0), _sz(32.0)))
			tra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slot_ic.add_child(tra)

		var vb_txt := VBoxContainer.new()
		vb_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb_txt.add_theme_constant_override("separation", _sz_int(3))
		hb.add_child(vb_txt)

		var lbl_n := UITheme.create_label(nome_item, _fs(14), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, true)
		lbl_n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_n)

		var lbl_p := UITheme.create_label(
			"Mochila: %d  |  R$ %d,00" % [_contar_item_inventario(id_item), preco],
			_fs(12),
			UITheme.COLOR_LEAF,
			2,
			UITheme.COLOR_INK,
			false
		)
		lbl_p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_p)

		var btn_c := UITheme.create_button("Comprar", &"buriti", _fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(btn_c, &"buriti", _fs(13), _iv(18, 12, 18, 12), Color.WHITE, 0, false)
		btn_c.custom_minimum_size = Vector2(_sz(118.0), maxf(48.0, _sz(46.0)))
		btn_c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn_c.pressed.connect(func() -> void:
			if not is_instance_valid(GameManager.inventory_manager):
				return
			if GameManager.spend_money(item_res.base_buy_price):
				GameManager.inventory_manager.add_item(item_res, 1)
				_registrar_transacao("Compra AgroShop: 1x %s (-R$ %d)" % [nome_item, preco])
				_mostrar_notificacao("Comprou 1x %s por R$ %d,00!" % [nome_item, preco])
				lbl_p.text = "Mochila: %d  |  R$ %d,00" % [_contar_item_inventario(id_item), preco]
			else:
				_mostrar_notificacao("Saldo insuficiente para comprar %s." % nome_item)
		)
		hb.add_child(btn_c)

# ==========================================
# APP 4: ENCOMENDAS & VAREJO
# ==========================================
func _construir_app_encomendas() -> void:
	_adicionar_cabecalho_app("CONTRATOS DE ENCOMENDAS & EXPORTAÇÃO" if _modo_layout_atual != "handheld_portrait" else "CONTRATOS & ENCOMENDAS", "encomendas")

	if contratos_ativos.is_empty():
		_construir_cartao_informativo(
			"encomendas",
			"Nenhum Contrato Ativo Hoje",
			"As cooperativas e empórios não publicaram novas encomendas para hoje.",
			"Avance os dias na fazenda para receber novas propostas de entrega com prazo limitado."
		)
		return

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container_tela_interna.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = _colunas_mercado_atual
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", _sz_int(10))
	grid.add_theme_constant_override("v_separation", _sz_int(10))
	scroll.add_child(grid)

	for i in range(contratos_ativos.size()):
		var contrato: Dictionary = contratos_ativos[i]
		var titulo: String = str(contrato.get("titulo", "Encomenda Regional"))
		var item_id: StringName = StringName(contrato.get("item_id", &""))
		var qtd_nec: int = int(contrato.get("qtd", 1))
		var recompensa: int = int(contrato.get("recompensa", 100))
		var dias_restantes: int = int(contrato.get("dias_restantes", 1))

		var item_res: ItemResource = ResourceRegistry.get_item(item_id) if ResourceRegistry != null else null
		var nome_item: String = item_res.display_name if (item_res != null and item_res.display_name != "") else str(item_id)
		var qtd_mochila: int = _contar_item_inventario(item_id)
		var pode_entregar: bool = (qtd_mochila >= qtd_nec)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(card, &"card", _iv(10, 8, 10, 8))
		grid.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", _sz_int(10))
		card.add_child(hb)

		var icone_exibir: Texture2D = item_res.icon if (item_res != null and item_res.icon != null) else UITheme.get_texture(&"app_encomendas")
		if icone_exibir != null:
			var slot_ic := PanelContainer.new()
			slot_ic.custom_minimum_size = Vector2(_sz(46.0), _sz(46.0))
			slot_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			UITheme.style_slot(slot_ic, pode_entregar, Vector4i(6, 6, 6, 6))
			hb.add_child(slot_ic)

			var tra := TextureRect.new()
			_configurar_icone_pixel(tra, icone_exibir, Vector2(_sz(32.0), _sz(32.0)))
			tra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slot_ic.add_child(tra)

		var vb_txt := VBoxContainer.new()
		vb_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb_txt.add_theme_constant_override("separation", _sz_int(2))
		hb.add_child(vb_txt)

		var lbl_tit := UITheme.create_label(titulo, _fs(14), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
		lbl_tit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_tit)

		var cor_prazo: Color = UITheme.COLOR_BURITI_EMBER if dias_restantes <= 1 else UITheme.COLOR_WATER
		var txt_prazo := "Último dia!" if dias_restantes <= 1 else "Prazo: %d dias" % dias_restantes
		var lbl_prazo := UITheme.create_label(
			"%s  •  Prêmio: R$ %d,00" % [txt_prazo, recompensa],
			_fs(11),
			cor_prazo,
			2,
			UITheme.COLOR_INK,
			false
		)
		lbl_prazo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_prazo)

		var cor_qtd: Color = UITheme.COLOR_LEAF if pode_entregar else UITheme.COLOR_TEXT_SUB
		var lbl_req := UITheme.create_label(
			"Entrega: %s (%d/%d)" % [nome_item, qtd_mochila, qtd_nec],
			_fs(12),
			cor_qtd,
			2,
			UITheme.COLOR_INK,
			false
		)
		lbl_req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_req)

		var variante_btn: StringName = &"buriti" if pode_entregar else &"wood"
		var btn_entregar := UITheme.create_button("Entregar", variante_btn, _fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(btn_entregar, variante_btn, _fs(13), _iv(16, 12, 16, 12), Color.WHITE, 0, false)
		btn_entregar.custom_minimum_size = Vector2(_sz(112.0), maxf(48.0, _sz(46.0)))
		btn_entregar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn_entregar.disabled = not pode_entregar
		var idx_contrato := i
		btn_entregar.pressed.connect(func() -> void:
			_entregar_contrato(idx_contrato, item_res, nome_item)
		)
		hb.add_child(btn_entregar)

func _atualizar_contratos_diarios(inicial: bool = false) -> void:
	if ResourceRegistry == null or not ("contratos_encomendas" in ResourceRegistry):
		return

	var catalogo: Array[Dictionary] = ResourceRegistry.contratos_encomendas
	if catalogo.is_empty():
		return

	# 1. Decrementa prazo dos contratos ativos e remove os vencidos
	if not inicial:
		for i in range(contratos_ativos.size() - 1, -1, -1):
			var dias_rest: int = int(contratos_ativos[i].get("dias_restantes", 1)) - 1
			if dias_rest <= 0:
				contratos_ativos.remove_at(i)
			else:
				contratos_ativos[i]["dias_restantes"] = dias_rest

	# 2. Sorteia novos contratos disponíveis (máximo de 3 ativos simultaneamente)
	var max_ativos := 3
	if contratos_ativos.size() >= max_ativos:
		return

	var ids_ativos: Dictionary = {}
	for c in contratos_ativos:
		ids_ativos[c.get("id", &"")] = true

	var candidatos: Array[Dictionary] = []
	for modelo in catalogo:
		var cid: StringName = StringName(modelo.get("id", &""))
		if not ids_ativos.has(cid):
			candidatos.append(modelo)

	candidatos.shuffle()

	if inicial and not candidatos.is_empty():
		var escolhido: Dictionary = candidatos.pop_front().duplicate(true)
		escolhido["dias_restantes"] = int(escolhido.get("prazo_dias", 5))
		contratos_ativos.append(escolhido)

	var chance_diaria := 0.45
	for cand in candidatos:
		if contratos_ativos.size() >= max_ativos:
			break
		if randf() <= chance_diaria:
			var novo_contrato: Dictionary = cand.duplicate(true)
			novo_contrato["dias_restantes"] = int(novo_contrato.get("prazo_dias", 5))
			contratos_ativos.append(novo_contrato)

func _entregar_contrato(indice: int, item_res: ItemResource, nome_item: String) -> void:
	if indice < 0 or indice >= contratos_ativos.size():
		return
	if GameManager == null or not is_instance_valid(GameManager.inventory_manager):
		return

	var contrato: Dictionary = contratos_ativos[indice]
	var item_id: StringName = StringName(contrato.get("item_id", &""))
	var qtd_nec: int = int(contrato.get("qtd", 1))
	var recompensa: int = int(contrato.get("recompensa", 100))
	var titulo: String = str(contrato.get("titulo", "Contrato"))

	if _contar_item_inventario(item_id) < qtd_nec:
		_mostrar_notificacao("Falta %s para concluir %s." % [nome_item, titulo])
		return

	var inv: InventoryManager = GameManager.inventory_manager
	var removido := false
	if item_res != null and inv.has_method("remove_item"):
		removido = inv.remove_item(item_res, qtd_nec)
	elif inv.has_method("remove_item_by_id"):
		removido = inv.remove_item_by_id(item_id, qtd_nec)

	if not removido:
		_mostrar_notificacao("Não foi possível entregar %s da mochila." % nome_item)
		return

	GameManager.add_money(float(recompensa))
	contratos_ativos.remove_at(indice)
	_registrar_transacao("Contrato concluído: %s (+R$ %d)" % [titulo, recompensa])
	_mostrar_notificacao("Encomenda entregue! Recebeu R$ %d,00." % recompensa)
	_renderizar_tela_atual()

# ==========================================
# APP 5: AGROINDÚSTRIA CAIPIRA / ARTESANAL
# ==========================================
func _construir_app_artesanal() -> void:
	_adicionar_cabecalho_app("AGROINDÚSTRIA CAIPIRA & MANUFATURA" if _modo_layout_atual != "handheld_portrait" else "AGROINDÚSTRIA ARTESANAL", "artesanal")

	var receitas: Array[Dictionary] = []
	if ResourceRegistry != null and "receitas_craft" in ResourceRegistry:
		receitas = ResourceRegistry.receitas_craft

	if receitas.is_empty():
		_construir_cartao_informativo(
			"artesanal",
			"Bancada Artesanal do Cerrado",
			"Nenhuma receita cadastrada na bancada artesanal no momento.",
			"Transforme matérias-primas da roça em produtos artesanais de maior valor comercial."
		)
		return

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container_tela_interna.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = _colunas_mercado_atual
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", _sz_int(10))
	grid.add_theme_constant_override("v_separation", _sz_int(10))
	scroll.add_child(grid)

	var energia_atual: float = 0.0
	if GameManager != null and is_instance_valid(GameManager.player) and "current_energy" in GameManager.player:
		energia_atual = float(GameManager.player.current_energy)

	for receita: Dictionary in receitas:
		var estacao: String = str(receita.get("estacao", "Bancada Artesanal"))
		var ing_id: StringName = StringName(receita.get("ingrediente_id", &""))
		var ing_qtd_nec: int = int(receita.get("ingrediente_qtd", 1))
		var prod_id: StringName = StringName(receita.get("produto_id", &""))
		var prod_qtd: int = int(receita.get("produto_qtd", 1))
		var energia_custo: float = float(receita.get("energia_custo", 5.0))

		var ing_res: ItemResource = ResourceRegistry.get_item(ing_id) if ResourceRegistry != null else null
		var prod_res: ItemResource = ResourceRegistry.get_item(prod_id) if ResourceRegistry != null else null

		var nome_ing: String = ing_res.display_name if (ing_res != null and ing_res.display_name != "") else str(ing_id)
		var nome_prod: String = prod_res.display_name if (prod_res != null and prod_res.display_name != "") else str(prod_id)

		var qtd_na_mochila: int = _contar_item_inventario(ing_id)
		var tem_ingrediente: bool = (qtd_na_mochila >= ing_qtd_nec)
		var tem_energia: bool = (energia_atual >= energia_custo)
		var pode_produzir: bool = (prod_res != null and tem_ingrediente and tem_energia)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(card, &"card", _iv(10, 8, 10, 8))
		grid.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", _sz_int(10))
		card.add_child(hb)

		var icone_exibir: Texture2D = prod_res.icon if (prod_res != null and prod_res.icon != null) else UITheme.get_texture(&"app_artesanal")
		if icone_exibir != null:
			var slot_ic := PanelContainer.new()
			slot_ic.custom_minimum_size = Vector2(_sz(46.0), _sz(46.0))
			slot_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			UITheme.style_slot(slot_ic, tem_ingrediente, Vector4i(6, 6, 6, 6))
			hb.add_child(slot_ic)

			var tra := TextureRect.new()
			_configurar_icone_pixel(tra, icone_exibir, Vector2(_sz(32.0), _sz(32.0)))
			tra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slot_ic.add_child(tra)

		var vb_txt := VBoxContainer.new()
		vb_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb_txt.add_theme_constant_override("separation", _sz_int(2))
		hb.add_child(vb_txt)

		var titulo_prod := "%s (x%d)" % [nome_prod, prod_qtd] if prod_qtd > 1 else nome_prod
		var lbl_n := UITheme.create_label(titulo_prod, _fs(14), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
		lbl_n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_n)

		var lbl_est := UITheme.create_label(estacao, _fs(11), UITheme.COLOR_TEXT_MUTED, 2, UITheme.COLOR_INK, false)
		lbl_est.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_est)

		var cor_req: Color = UITheme.COLOR_LEAF if tem_ingrediente else UITheme.COLOR_BURITI_EMBER
		var lbl_req := UITheme.create_label(
			"Req: %s (%d/%d)  |  -%d Energia" % [nome_ing, qtd_na_mochila, ing_qtd_nec, int(energia_custo)],
			_fs(12),
			cor_req,
			2,
			UITheme.COLOR_INK,
			false
		)
		lbl_req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_txt.add_child(lbl_req)

		var variante_btn: StringName = &"buriti" if pode_produzir else &"wood"
		var btn_craft := UITheme.create_button("Produzir", variante_btn, _fs(13), null, Color.WHITE, 0, false)
		UITheme.apply_button_theme(btn_craft, variante_btn, _fs(13), _iv(16, 12, 16, 12), Color.WHITE, 0, false)
		btn_craft.custom_minimum_size = Vector2(_sz(112.0), maxf(48.0, _sz(46.0)))
		btn_craft.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn_craft.disabled = not pode_produzir
		btn_craft.pressed.connect(func() -> void:
			_executar_craft_artesanal(receita, ing_res, prod_res, nome_ing, nome_prod)
		)
		hb.add_child(btn_craft)

func _executar_craft_artesanal(
	receita: Dictionary,
	ing_res: ItemResource,
	prod_res: ItemResource,
	nome_ing: String,
	nome_prod: String
) -> void:
	if GameManager == null or not is_instance_valid(GameManager.inventory_manager):
		return
	if prod_res == null:
		_mostrar_notificacao("Erro: produto artesanal não encontrado no catálogo.")
		return

	var ing_id: StringName = StringName(receita.get("ingrediente_id", &""))
	var ing_qtd_nec: int = int(receita.get("ingrediente_qtd", 1))
	var prod_qtd: int = int(receita.get("produto_qtd", 1))
	var energia_custo: float = float(receita.get("energia_custo", 5.0))

	if _contar_item_inventario(ing_id) < ing_qtd_nec:
		_mostrar_notificacao("Falta %s para produzir %s." % [nome_ing, nome_prod])
		return

	var player = GameManager.player
	if is_instance_valid(player) and "current_energy" in player:
		if float(player.current_energy) < energia_custo:
			_mostrar_notificacao("Energia insuficiente! Descanse ou coma algo antes.")
			return

	var inv: InventoryManager = GameManager.inventory_manager
	var removido := false
	if ing_res != null and inv.has_method("remove_item"):
		removido = inv.remove_item(ing_res, ing_qtd_nec)
	elif inv.has_method("remove_item_by_id"):
		removido = inv.remove_item_by_id(ing_id, ing_qtd_nec)

	if not removido:
		_mostrar_notificacao("Não foi possível consumir %s da mochila." % nome_ing)
		return

	if is_instance_valid(player):
		if player.has_method("consume_energy"):
			player.consume_energy(energia_custo)
		elif "current_energy" in player:
			player.current_energy = maxf(0.0, float(player.current_energy) - energia_custo)

	inv.add_item(prod_res, prod_qtd)
	_mostrar_notificacao("Produziu %dx %s na bancada artesanal!" % [prod_qtd, nome_prod])
	_renderizar_tela_atual()
	
func _construir_cartao_informativo(id_app: String, subtitulo: String, mensagem_principal: String, detalhe: String) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container_tela_interna.add_child(scroll)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.style_panel(card, &"card", _iv(18, 18, 18, 18))
	scroll.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", _sz_int(12))
	card.add_child(vb)

	var ic := TextureRect.new()
	_configurar_icone_pixel(ic, UITheme.get_texture(StringName("app_" + id_app)), Vector2(_sz(56.0), _sz(56.0)))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(ic)

	var lbl_sub := UITheme.create_label(subtitulo, _fs(17), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(lbl_sub)

	var lbl_msg := UITheme.create_label(mensagem_principal, _fs(14), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false)
	lbl_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(lbl_msg)

	var lbl_det := UITheme.create_label(detalhe, _fs(13), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false)
	lbl_det.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(lbl_det)

# ==========================================
# APP 6: BIOMA CERRADO, CLIMA EMBRAPA & DORMIR/SALVAR
# ==========================================
func _construir_app_clima() -> void:
	_adicionar_cabecalho_app("BIOMA CERRADO, CLIMA EMBRAPA & ROTINA" if _modo_layout_atual != "handheld_portrait" else "BIOMA CERRADO & CLIMA", "clima")
	var eh_retrato := (_modo_layout_atual == "handheld_portrait")

	var dia = GameManager.current_day if GameManager else 1
	var mes = GameManager.current_month if GameManager else 1
	var estacao := _obter_nome_estacao()
	var clima := _obter_texto_clima()

	var scroll_root := ScrollContainer.new()
	scroll_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_root.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container_tela_interna.add_child(scroll_root)

	var box_clima: BoxContainer = (VBoxContainer.new() as BoxContainer) if eh_retrato else (HBoxContainer.new() as BoxContainer)
	box_clima.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box_clima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box_clima.add_theme_constant_override("separation", _sz_int(8 if eh_retrato else 12))
	scroll_root.add_child(box_clima)

	var card_clima := PanelContainer.new()
	card_clima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_clima.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if eh_retrato else Control.SIZE_EXPAND_FILL
	UITheme.style_panel(card_clima, &"card", _iv(12, 10, 12, 10) if eh_retrato else _iv(14, 14, 14, 14))
	box_clima.add_child(card_clima)

	var vb_c := VBoxContainer.new()
	vb_c.add_theme_constant_override("separation", _sz_int(6 if eh_retrato else 10))
	card_clima.add_child(vb_c)

	var lbl_b := UITheme.create_label("BOLETIM AGROMETEOROLÓGICO EMBRAPA", _fs(13 if eh_retrato else 14), UITheme.COLOR_WATER, 2, UITheme.COLOR_INK, true)
	lbl_b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_c.add_child(lbl_b)

	vb_c.add_child(UITheme.create_label("Calendário Rural: Dia %d (Mês %d)" % [dia, mes], _fs(13 if eh_retrato else 14), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false))
	vb_c.add_child(UITheme.create_label("Estação Sazonal: %s" % estacao, _fs(13 if eh_retrato else 14), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, false))
	var lbl_cond := UITheme.create_label("Condição Climática: %s" % clima, _fs(13 if eh_retrato else 14), UITheme.COLOR_LEAF, 2, UITheme.COLOR_INK, false)
	lbl_cond.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_c.add_child(lbl_cond)

	if GameManager != null and is_instance_valid(GameManager.weather_system):
		var ws = GameManager.weather_system
		if ws.has_method("get_current_temperature"):
			vb_c.add_child(UITheme.create_label(
				"Temperatura Média: %.1f °C" % ws.get_current_temperature(),
				_fs(12 if eh_retrato else 13),
				UITheme.COLOR_TEXT_SUB,
				2,
				UITheme.COLOR_INK,
				false
			))
		var solo_txt := "Solo irrigado naturalmente pela chuva." if ws.is_raining() else "Solo seco — recomenda-se regar as lavouras."
		var lbl_solo := UITheme.create_label("Umidade do Solo: " + solo_txt, _fs(12 if eh_retrato else 13), UITheme.COLOR_TEXT_MUTED, 2, UITheme.COLOR_INK, false)
		lbl_solo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_c.add_child(lbl_solo)

	var vb_dir := VBoxContainer.new()
	vb_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_dir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb_dir.add_theme_constant_override("separation", _sz_int(8 if eh_retrato else 10))
	box_clima.add_child(vb_dir)

	var card_eco := PanelContainer.new()
	card_eco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.style_panel(card_eco, &"card", _iv(12, 10, 12, 10) if eh_retrato else _iv(14, 12, 14, 12))
	vb_dir.add_child(card_eco)

	var vb_e := VBoxContainer.new()
	vb_e.add_theme_constant_override("separation", _sz_int(5 if eh_retrato else 6))
	card_eco.add_child(vb_e)

	vb_e.add_child(UITheme.create_label("MANEJO ECOLÓGICO DO CERRADO:", _fs(13 if eh_retrato else 14), UITheme.COLOR_LEAF, 2, UITheme.COLOR_INK, true))
	var lbl_eco := UITheme.create_label(
		"• Pequizeiros preservados atraem o Lobo-guará, cujo território afasta manadas de javalis.\n• Uso de Biofertilizante preserva abelhas nativas e eleva a produtividade.\n• Pressione [F11] a qualquer momento para alternar Tela Cheia.",
		_fs(12 if eh_retrato else 13),
		UITheme.COLOR_TEXT,
		2,
		UITheme.COLOR_INK,
		false
	)
	lbl_eco.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_e.add_child(lbl_eco)

	#var texto_dormir := "DORMIR & SALVAR (100% ENERGIA)" if eh_retrato else "DORMIR & SALVAR PROGRESSO (100% ENERGIA)"
	#var btn_dormir := UITheme.create_button(
		#texto_dormir,
		#&"buriti",
		#_fs(13),
		#UITheme.get_texture(&"icon_sleep"),
		#Color.WHITE,
		#_sz_int(18),
		#false
	#)
	#UITheme.apply_button_theme(btn_dormir, &"buriti", _fs(13), _iv(18, 12, 18, 12), Color.WHITE, _sz_int(18), false)
	#btn_dormir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#btn_dormir.custom_minimum_size = Vector2(0, maxf(50.0, _sz(48.0)))
	#btn_dormir.pressed.connect(func() -> void:
		#if GameManager != null:
			#GameManager.advance_day()
			#_mostrar_notificacao("Você dormiu! Novo dia iniciado e jogo salvo com sucesso.")
			#_renderizar_tela_atual()
	#)
	#vb_dir.add_child(btn_dormir)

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

func _mostrar_notificacao(msg: String) -> void:
	if msg != "":
		_mensagem_notificacao_atual = msg
		if label_banner_notificacao != null:
			label_banner_notificacao.text = msg

func _on_money_changed(_new_balance: float) -> void:
	_atualizar_hud()

func _on_trailer_payout_received(total_value: float) -> void:
	var valor_fmt := "R$ %.2f" % total_value
	_registrar_transacao("Venda a varejo (Carreta): +%s" % valor_fmt)
	_mostrar_notificacao("Pagamento da carreta recebido: +%s!" % valor_fmt)
	if celular_aberto and app_atual == "financas":
		_renderizar_tela_atual()
		
func _on_day_passed(_day: int, _month: int, _season: GameEnums.SeasonType) -> void:
	_atualizar_contratos_diarios(false)
	_atualizar_hud()
	if celular_aberto and app_atual == "encomendas":
		_renderizar_tela_atual()

func _on_season_changed(_new_season: GameEnums.SeasonType) -> void:
	_atualizar_hud()

func _on_inventory_changed() -> void:
	if celular_aberto and app_atual == "inventario":
		_renderizar_tela_atual()

func _configurar_icone_pixel(tra: TextureRect, tex: Texture2D, min_size: Vector2) -> void:
	tra.texture = tex
	UITheme.set_pixel_crisp(tra)
	tra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tra.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tra.custom_minimum_size = min_size

func _estilizar_botao_home_hardware(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", UITheme.make_nine_patch_style(&"device_home_normal", Vector4i(0, 0, 0, 0)))
	btn.add_theme_stylebox_override("hover", UITheme.make_nine_patch_style(&"device_home_hover", Vector4i(0, 0, 0, 0)))
	btn.add_theme_stylebox_override("pressed", UITheme.make_nine_patch_style(&"device_home_pressed", Vector4i(0, 0, 0, 0)))
	btn.add_theme_stylebox_override("disabled", UITheme.make_nine_patch_style(&"device_home_disabled", Vector4i(0, 0, 0, 0)))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UITheme.set_pixel_crisp(btn)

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

# ==========================================
# UTILITÁRIOS DE PERSISTÊNCIA DE DADOS
# ==========================================
	
func to_save_data() -> Dictionary:
	return {
		"divida_cooperativa": divida_cooperativa,
		"divida_pronaf": divida_pronaf,
		"historico_transacoes": historico_transacoes.duplicate()
	}

func load_save_data(data: Dictionary) -> void:
	divida_cooperativa = int(data.get("divida_cooperativa", 0))
	divida_pronaf = int(data.get("divida_pronaf", 0))
	var hist: Array = data.get("historico_transacoes", [])
	if not hist.is_empty():
		historico_transacoes.clear()
		for item in hist:
			historico_transacoes.append(str(item))
