class_name CelularUI
extends Control

const FRAME_CORNER_SUM: float = 104.0
const FRAME_TILE_W: float = 16.0
const FRAME_TILE_H: float = 18.0
const FRAME_BEZEL_LEFT: float = 44.0
const FRAME_BEZEL_TOP: float = 44.0
const FRAME_BEZEL_RIGHT: float = 44.0
const FRAME_BEZEL_BOTTOM: float = 44.0
const SCREEN_BG_INSET := Vector4(38.0, 38.0, 38.0, 38.0)
const SCREEN_CONTENT_INSET := Vector4(46.0, 46.0, 46.0, 46.0)

var celular_aberto: bool = false
var app_atual: String = "home"
var item_selecionado_id: StringName = &""

var divida_cooperativa: int = 0
var divida_pronaf: int = 0
var historico_transacoes: Array[String] = ["Conta rural aberta no VeredasOS."]
var contratos_ativos: Array[Dictionary] = []

var layout := CelularLayoutHelper.new()

var painel_hud: PanelContainer
var label_hud_saldo: Label
var barra_energia: ProgressBar
var label_energia: Label
var btn_abrir_celular: Button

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

var _modo_layout_atual: String = ""
var _colunas_home_atual: int = 3
var _colunas_mercado_atual: int = 2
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

	if get_viewport() != null and not get_viewport().size_changed.is_connected(_ajustar_escala_responsiva):
		get_viewport().size_changed.connect(_ajustar_escala_responsiva)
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

# ==========================================
# API PÚBLICA PARA OS APPS MODULARES
# ==========================================
func alternar_celular() -> void:
	_definir_celular_visivel(not celular_aberto)

func fechar_celular() -> void:
	_definir_celular_visivel(false)

func abrir_app(nome_app: String) -> void:
	app_atual = nome_app
	_atualizar_estado_nav_tablet()
	atualizar_tela_atual()

func atualizar_tela_atual() -> void:
	_limpar_tela_interna()
	if container_tela_interna == null:
		return

	_atualizar_estado_nav_tablet()

	match app_atual:
		"home":
			_construir_tela_home()
		"inventario":
			CelularAppInventario.construir(self, container_tela_interna, layout)
		"financas":
			CelularAppFinancas.construir(self, container_tela_interna, layout)
		"mercado":
			CelularAppMercado.construir(self, container_tela_interna, layout)
		"encomendas":
			CelularAppEncomendas.construir(self, container_tela_interna, layout)
		"artesanal":
			CelularAppArtesanal.construir(self, container_tela_interna, layout)
		"clima":
			CelularAppClima.construir(self, container_tela_interna, layout)

func obter_nome_estacao() -> String:
	if GameManager == null:
		return "Estação Seca"
	match GameManager.current_season:
		GameEnums.SeasonType.DRY:
			return "Estação Seca"
		GameEnums.SeasonType.RAINY:
			return "Estação Chuvosa"
		_:
			return "Estação Seca"

func obter_texto_clima() -> String:
	if GameManager != null and is_instance_valid(GameManager.weather_system):
		var ws = GameManager.weather_system
		if ws.has_method("get_weather_name"):
			return ws.get_weather_name()
		if "active_weather" in ws and ws.active_weather != null and ws.active_weather.display_name != "":
			return ws.active_weather.display_name
		if ws.is_raining():
			return "Chuva no Cerrado"
	return "Sol do Cerrado"

func obter_itens_inventario() -> Array[Dictionary]:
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

func contar_item_inventario(item_id: StringName) -> int:
	var total := 0
	for entry in obter_itens_inventario():
		if entry["id"] == item_id:
			total += entry["qtd"]
	return total

func registrar_transacao(texto: String) -> void:
	historico_transacoes.push_front("Dia %d: %s" % [GameManager.current_day if GameManager else 1, texto])
	if historico_transacoes.size() > 30:
		historico_transacoes.resize(30)

func mostrar_notificacao(msg: String) -> void:
	if msg != "":
		_mensagem_notificacao_atual = msg
		if label_banner_notificacao != null:
			label_banner_notificacao.text = msg

func construir_cartao_informativo(id_app: String, subtitulo: String, mensagem_principal: String, detalhe: String) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container_tela_interna.add_child(scroll)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.style_panel(card, &"card", layout.iv(18, 18, 18, 18))
	scroll.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", layout.sz_int(12))
	card.add_child(vb)

	var ic := TextureRect.new()
	layout.configurar_icone_pixel(ic, UITheme.get_texture(StringName("app_" + id_app)), Vector2(layout.sz(56.0), layout.sz(56.0)))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(ic)

	var lbl_sub := UITheme.create_label(subtitulo, layout.fs(17), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(lbl_sub)

	var lbl_msg := UITheme.create_label(mensagem_principal, layout.fs(14), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false)
	lbl_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(lbl_msg)

	var lbl_det := UITheme.create_label(detalhe, layout.fs(13), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false)
	lbl_det.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(lbl_det)

# ==========================================
# CONSTRUÇÃO DO HUD, MOLDURA E HOME
# ==========================================
func _definir_celular_visivel(visivel: bool) -> void:
	celular_aberto = visivel
	if overlay_fundo != null:
		overlay_fundo.visible = visivel
	if container_celular != null:
		container_celular.visible = visivel
	if visivel:
		_ajustar_escala_responsiva()
		_atualizar_hud()
		atualizar_tela_atual()

func _construir_hud_superior() -> void:
	if painel_hud != null and is_instance_valid(painel_hud):
		remove_child(painel_hud)
		painel_hud.queue_free()

	painel_hud = PanelContainer.new()
	painel_hud.name = "PainelHUD"
	painel_hud.position = Vector2(16, 14)
	var hm := int(roundf(14.0 * layout.hud_mult))
	var vm := int(roundf(8.0 * layout.hud_mult))
	UITheme.style_panel(painel_hud, &"card", Vector4i(hm, vm, hm, vm))
	add_child(painel_hud)
	if overlay_fundo != null and is_instance_valid(overlay_fundo):
		move_child(painel_hud, 0)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", int(roundf(5.0 * layout.hud_mult)))
	painel_hud.add_child(vbox)

	var hbox_topo := HBoxContainer.new()
	hbox_topo.add_theme_constant_override("separation", int(roundf(10.0 * layout.hud_mult)))
	vbox.add_child(hbox_topo)

	var icon_coin := TextureRect.new()
	layout.configurar_icone_pixel(icon_coin, UITheme.get_texture(&"icon_coin"), Vector2(layout.hsz(24.0), layout.hsz(24.0)))
	icon_coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_topo.add_child(icon_coin)

	label_hud_saldo = UITheme.create_label("R$ 500", layout.hfs(18), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, false)
	label_hud_saldo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_topo.add_child(label_hud_saldo)

	var espacador := Control.new()
	espacador.custom_minimum_size = Vector2(layout.hsz(8.0), 0)
	espacador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_topo.add_child(espacador)

	var tex_device := UITheme.get_texture(&"icon_device")
	btn_abrir_celular = UITheme.create_button("VeredasOS [C]", &"buriti", layout.hfs(14), tex_device, Color.WHITE, int(roundf(18.0 * layout.hud_mult)), false)
	UITheme.apply_button_theme(
		btn_abrir_celular, &"buriti", layout.hfs(14),
		Vector4i(int(roundf(20.0 * layout.hud_mult)), int(roundf(12.0 * layout.hud_mult)), int(roundf(20.0 * layout.hud_mult)), int(roundf(12.0 * layout.hud_mult))),
		Color.WHITE, int(roundf(18.0 * layout.hud_mult)), false
	)
	btn_abrir_celular.custom_minimum_size = Vector2(layout.hsz(174.0), maxf(48.0, layout.hsz(48.0)))
	btn_abrir_celular.pressed.connect(alternar_celular)
	hbox_topo.add_child(btn_abrir_celular)

	var hbox_energia := HBoxContainer.new()
	hbox_energia.add_theme_constant_override("separation", int(roundf(6.0 * layout.hud_mult)))
	vbox.add_child(hbox_energia)

	var tex_energy := UITheme.get_texture(&"icon_energy")
	if tex_energy != null:
		var ic_energy := TextureRect.new()
		layout.configurar_icone_pixel(ic_energy, tex_energy, Vector2(layout.hsz(18.0), layout.hsz(18.0)))
		ic_energy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hbox_energia.add_child(ic_energy)

	var lbl_e_titulo := UITheme.create_label("ENERGIA:", layout.hfs(13), UITheme.COLOR_LEAF, 2, UITheme.COLOR_INK, true)
	lbl_e_titulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_energia.add_child(lbl_e_titulo)

	barra_energia = ProgressBar.new()
	barra_energia.custom_minimum_size = Vector2(layout.hsz(142.0), maxf(24.0, layout.hsz(24.0)))
	barra_energia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra_energia.max_value = 100.0
	barra_energia.value = 100.0
	barra_energia.show_percentage = false
	UITheme.style_progress_bar(barra_energia)
	hbox_energia.add_child(barra_energia)

	label_energia = UITheme.create_label("100/100", layout.hfs(13), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false)
	label_energia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_energia.add_child(label_energia)

	_hud_mult_aplicado = layout.hud_mult
	_atualizar_hud()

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

	moldura_bg_tela = UITheme.make_nine_patch_rect(&"screen", true)
	moldura_bg_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container_celular.add_child(moldura_bg_tela)

	painel_tela = Control.new()
	painel_tela.clip_contents = true
	container_celular.add_child(painel_tela)

	_construir_barra_status()
	_construir_area_meio()
	_construir_barra_notificacao()

	moldura_frame = UITheme.make_nine_patch_rect(&"device_frame", true)
	moldura_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container_celular.add_child(moldura_frame)

	hardware_speaker_cam = TextureRect.new()
	layout.configurar_icone_pixel(hardware_speaker_cam, UITheme.get_texture(&"device_speaker_cam"), Vector2(49, 17))
	hardware_speaker_cam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container_celular.add_child(hardware_speaker_cam)

	btn_home_fisico = Button.new()
	btn_home_fisico.tooltip_text = "Voltar para a Tela Inicial (Home)"
	btn_home_fisico.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_home_fisico.add_theme_stylebox_override("normal", UITheme.make_nine_patch_style(&"device_home_normal", Vector4i.ZERO))
	btn_home_fisico.add_theme_stylebox_override("hover", UITheme.make_nine_patch_style(&"device_home_hover", Vector4i.ZERO))
	btn_home_fisico.add_theme_stylebox_override("pressed", UITheme.make_nine_patch_style(&"device_home_pressed", Vector4i.ZERO))
	btn_home_fisico.add_theme_stylebox_override("disabled", UITheme.make_nine_patch_style(&"device_home_disabled", Vector4i.ZERO))
	btn_home_fisico.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UITheme.set_pixel_crisp(btn_home_fisico)
	btn_home_fisico.pressed.connect(func() -> void: abrir_app("home"))
	container_celular.add_child(btn_home_fisico)

func _construir_barra_status() -> void:
	barra_status = PanelContainer.new()
	UITheme.style_panel(barra_status, &"header", layout.iv(16, 12, 16, 12))
	painel_tela.add_child(barra_status)

	hbox_status = HBoxContainer.new()
	hbox_status.add_theme_constant_override("separation", layout.sz_int(10))
	barra_status.add_child(hbox_status)

	var hbox_sinal := HBoxContainer.new()
	hbox_sinal.add_theme_constant_override("separation", layout.sz_int(5))
	hbox_sinal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_status.add_child(hbox_sinal)

	icon_status_sinal = TextureRect.new()
	layout.configurar_icone_pixel(icon_status_sinal, UITheme.get_texture(&"icon_signal"), Vector2(layout.sz(18.0), layout.sz(18.0)))
	icon_status_sinal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_sinal.add_child(icon_status_sinal)

	label_status_sinal = UITheme.create_label("VEREDAS-4G", layout.fs(13), UITheme.COLOR_WATER, 2, UITheme.COLOR_INK, false)
	label_status_sinal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_sinal.add_child(label_status_sinal)

	label_status_modo = UITheme.create_label("• TABLET", layout.fs(12), UITheme.COLOR_TEXT_MUTED, 2, UITheme.COLOR_INK, false)
	label_status_modo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_sinal.add_child(label_status_modo)

	espacador_status = Control.new()
	espacador_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	espacador_status.visible = false
	hbox_status.add_child(espacador_status)

	label_status_clima = UITheme.create_label("Dia 1 • Estação Seca", layout.fs(13), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false)
	label_status_clima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_status_clima.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label_status_clima.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_status_clima.clip_text = true
	hbox_status.add_child(label_status_clima)

	label_status_hora = UITheme.create_label("06:00", layout.fs(16), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, false)
	label_status_hora.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_status.add_child(label_status_hora)

	var hbox_saldo_top := HBoxContainer.new()
	hbox_saldo_top.add_theme_constant_override("separation", layout.sz_int(5))
	hbox_saldo_top.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_status.add_child(hbox_saldo_top)

	icon_status_moeda = TextureRect.new()
	layout.configurar_icone_pixel(icon_status_moeda, UITheme.get_texture(&"icon_coin"), Vector2(layout.sz(18.0), layout.sz(18.0)))
	icon_status_moeda.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_saldo_top.add_child(icon_status_moeda)

	label_status_saldo = UITheme.create_label("R$ 500,00", layout.fs(16), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, false)
	label_status_saldo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_saldo_top.add_child(label_status_saldo)

func _construir_area_meio() -> void:
	area_meio = Control.new()
	area_meio.clip_contents = true
	painel_tela.add_child(area_meio)

	hbox_workspace = HBoxContainer.new()
	hbox_workspace.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox_workspace.add_theme_constant_override("separation", layout.sz_int(10))
	area_meio.add_child(hbox_workspace)

	painel_nav_lateral = PanelContainer.new()
	painel_nav_lateral.custom_minimum_size = Vector2(layout.sz(194.0), 0)
	painel_nav_lateral.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.style_panel(painel_nav_lateral, &"card", Vector4i(10, 10, 10, 10))
	hbox_workspace.add_child(painel_nav_lateral)

	var vbox_rail_wrap := VBoxContainer.new()
	vbox_rail_wrap.add_theme_constant_override("separation", 6)
	painel_nav_lateral.add_child(vbox_rail_wrap)

	label_nav_titulo = UITheme.create_label("VEREDAS OS", layout.fs(13), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, true)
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

	btn_fechar_rail = UITheme.create_button("Fechar [C]", &"wood", layout.fs(13), UITheme.get_texture(&"icon_close"), Color.WHITE, layout.sz_int(16), false)
	UITheme.apply_button_theme(btn_fechar_rail, &"wood", layout.fs(13), Vector4i(12, 8, 12, 8), Color.WHITE, layout.sz_int(16), false)
	btn_fechar_rail.custom_minimum_size = Vector2(0, layout.sz(38.0))
	btn_fechar_rail.pressed.connect(func() -> void: _definir_celular_visivel(false))
	vbox_rail_wrap.add_child(btn_fechar_rail)

	container_tela_interna = VBoxContainer.new()
	container_tela_interna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container_tela_interna.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container_tela_interna.add_theme_constant_override("separation", layout.sz_int(8))
	hbox_workspace.add_child(container_tela_interna)

func _construir_barra_notificacao() -> void:
	barra_notif = Panel.new()
	UITheme.style_panel(barra_notif, &"plaque", Vector4i(14, 6, 14, 6))
	painel_tela.add_child(barra_notif)

	label_banner_notificacao = UITheme.create_label(_mensagem_notificacao_atual, layout.fs(13), UITheme.COLOR_LEAF, 2, UITheme.COLOR_INK, false)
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
		var btn := UITheme.create_button(item["rotulo"], &"wood", layout.fs(13), UITheme.get_texture(item["icone"]), Color.WHITE, layout.sz_int(20), false)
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
		UITheme.apply_button_theme(btn, variante, layout.fs(13), margens, Color.WHITE, layout.sz_int(20), ativo)
		btn.custom_minimum_size.y = layout.sz(44.0) if ativo else layout.sz(38.0)

func _construir_tela_home() -> void:
	var eh_retrato := (_modo_layout_atual == "handheld_portrait")
	var eh_tablet := (_modo_layout_atual == "tablet")
	var saldo := int(GameManager.get_player_money()) if GameManager else 0
	var dia = GameManager.current_day if GameManager else 1
	var mes = GameManager.current_month if GameManager else 1

	var card_resumo := PanelContainer.new()
	UITheme.style_panel(card_resumo, &"card", layout.iv(14, 10, 14, 10))
	container_tela_interna.add_child(card_resumo)

	var hbox_res: BoxContainer = (VBoxContainer.new() as BoxContainer) if eh_retrato else (HBoxContainer.new() as BoxContainer)
	hbox_res.add_theme_constant_override("separation", layout.sz_int(10 if eh_retrato else 14))
	card_resumo.add_child(hbox_res)

	var hbox_info := HBoxContainer.new()
	hbox_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_info.add_theme_constant_override("separation", layout.sz_int(12))
	hbox_res.add_child(hbox_info)

	var ic_coin := TextureRect.new()
	layout.configurar_icone_pixel(ic_coin, UITheme.get_texture(&"icon_coin"), Vector2(layout.sz(30.0), layout.sz(30.0)))
	ic_coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox_info.add_child(ic_coin)

	var vb_caixa := VBoxContainer.new()
	vb_caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_caixa.add_theme_constant_override("separation", layout.sz_int(2))
	hbox_info.add_child(vb_caixa)

	var lbl_saldo_hero := UITheme.create_label("CAIXA DA FAZENDA: R$ %d,00" % saldo, layout.fs(16 if eh_retrato else 18), UITheme.COLOR_GOLD, 2, UITheme.COLOR_INK, false)
	lbl_saldo_hero.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_caixa.add_child(lbl_saldo_hero)

	var lbl_meta := UITheme.create_label(
		"Dia %d / Mês %d  •  %s  •  %s" % [dia, mes, obter_nome_estacao(), obter_texto_clima()],
		layout.fs(12 if eh_retrato else 13), UITheme.COLOR_TEXT_SUB, 2, UITheme.COLOR_INK, false
	)
	lbl_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb_caixa.add_child(lbl_meta)

	var btn_fechar := UITheme.create_button("Fechar [C / Esc]", &"buriti", layout.fs(13), UITheme.get_texture(&"icon_close"), Color.WHITE, layout.sz_int(16), false)
	UITheme.apply_button_theme(btn_fechar, &"buriti", layout.fs(13), layout.iv(18, 12, 18, 12), Color.WHITE, layout.sz_int(16), false)
	if eh_retrato:
		btn_fechar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_fechar.custom_minimum_size = Vector2(0, layout.sz(44.0))
	else:
		btn_fechar.custom_minimum_size = Vector2(layout.sz(184.0), maxf(48.0, layout.sz(48.0)))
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
	grid.add_theme_constant_override("h_separation", layout.sz_int(10))
	grid.add_theme_constant_override("v_separation", layout.sz_int(10))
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
		btn_card.custom_minimum_size = Vector2(layout.sz(160.0), layout.sz(88.0 if eh_tablet else (82.0 if eh_retrato else 76.0)))
		UITheme.apply_button_theme(btn_card, &"wood", layout.fs(14), layout.iv(12, 10, 12, 10), Color.WHITE, 0, false)
		btn_card.text = ""
		btn_card.pressed.connect(func() -> void: abrir_app(id_alvo))

		var hbox_btn := HBoxContainer.new()
		hbox_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		hbox_btn.offset_left = layout.sz(12.0 if eh_retrato else 14.0)
		hbox_btn.offset_top = layout.sz(8.0 if eh_retrato else 10.0)
		hbox_btn.offset_right = -layout.sz(12.0 if eh_retrato else 14.0)
		hbox_btn.offset_bottom = -layout.sz(8.0 if eh_retrato else 10.0)
		hbox_btn.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox_btn.add_theme_constant_override("separation", layout.sz_int(10 if eh_retrato else 12))
		btn_card.add_child(hbox_btn)

		var tex_rect := TextureRect.new()
		layout.configurar_icone_pixel(
			tex_rect, UITheme.get_texture(StringName("app_" + id_alvo)),
			Vector2(layout.sz(38.0), layout.sz(38.0)) if eh_retrato else Vector2(layout.sz(48.0), layout.sz(48.0))
		)
		tex_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox_btn.add_child(tex_rect)

		var vbox_txt := VBoxContainer.new()
		vbox_txt.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox_txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vbox_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox_txt.add_theme_constant_override("separation", layout.sz_int(3))
		hbox_btn.add_child(vbox_txt)

		vbox_txt.add_child(UITheme.create_label(app_info["nome"], layout.fs(14 if eh_retrato else 15), UITheme.COLOR_TEXT, 2, UITheme.COLOR_INK, true))

		var lbl_s := UITheme.create_label(app_info["sub"], layout.fs(11 if eh_retrato else 12), app_info["cor"], 2, UITheme.COLOR_INK, false)
		lbl_s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox_txt.add_child(lbl_s)

		grid.add_child(btn_card)

# ==========================================
# RESPONSIVIDADE, SINAIS E SAVE/LOAD
# ==========================================
func _ajustar_escala_responsiva() -> void:
	if container_celular == null or painel_tela == null:
		return
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)
	_ultimo_vp_size = vp_size
	_ultimo_win_size = DisplayServer.window_get_size()

	var win_size := Vector2(_ultimo_win_size)
	var ref_w: float = win_size.x if win_size.x > 0.0 else vp_size.x
	var ref_h: float = win_size.y if win_size.y > 0.0 else vp_size.y
	var aspect: float = minf(vp_size.x / maxf(vp_size.y, 1.0), ref_w / maxf(ref_h, 1.0))
	var compact: bool = UITheme.is_compact_viewport(vp_size)
	var portrait: bool = compact and aspect < 1.15
	var modo: String = "handheld_portrait" if portrait else ("handheld_landscape" if compact else "tablet")
	var phys_scale: float = minf(win_size.x / vp_size.x, win_size.y / vp_size.y) if (win_size.x > 0.0 and win_size.y > 0.0) else 1.0

	var novo_ui_mult := 1.0
	var novo_frame_mult := 1.0
	var novo_hud_mult := 1.0
	if modo == "handheld_portrait":
		novo_ui_mult = clampf(1.0 / maxf(phys_scale, 0.35), 1.45, 2.56)
		novo_frame_mult = 2.0
		novo_hud_mult = clampf(1.0 / maxf(phys_scale, 0.40), 1.35, 2.28)
	elif modo == "handheld_landscape":
		novo_ui_mult = clampf(1.0 / maxf(phys_scale, 0.55), 1.15, 1.50)
		novo_hud_mult = clampf(1.0 / maxf(phys_scale, 0.60), 1.10, 1.40)

	var mult_mudou := (absf(novo_ui_mult - layout.ui_mult) > 0.05)
	layout.modo_layout = modo
	layout.ui_mult = novo_ui_mult
	layout.frame_mult = novo_frame_mult
	layout.hud_mult = novo_hud_mult

	if absf(layout.hud_mult - _hud_mult_aplicado) > 0.05:
		_construir_hud_superior()

	var hud_h: float = painel_hud.get_combined_minimum_size().y if painel_hud != null else 96.0
	var local_frame_w: float
	var local_frame_h: float
	var top_clearance: float
	var bottom_clearance: float

	if modo == "tablet":
		top_clearance = 20.0
		bottom_clearance = 112.0
		local_frame_w = _snap_tile_dim(minf(vp_size.x * 0.86, 1128.0), FRAME_CORNER_SUM, FRAME_TILE_W, 38, 64)
		local_frame_h = _snap_tile_dim(minf((vp_size.y - top_clearance - bottom_clearance), 590.0), FRAME_CORNER_SUM, FRAME_TILE_H, 22, 27)
	elif modo == "handheld_portrait":
		top_clearance = 14.0 + hud_h + 12.0
		bottom_clearance = 132.0
		local_frame_w = _snap_tile_dim((vp_size.x * 0.94) / layout.frame_mult, FRAME_CORNER_SUM, FRAME_TILE_W, 20, 36)
		local_frame_h = _snap_tile_dim(((vp_size.y - top_clearance - bottom_clearance) * 0.97) / layout.frame_mult, FRAME_CORNER_SUM, FRAME_TILE_H, 24, 44)
	else:
		top_clearance = 18.0
		bottom_clearance = 104.0
		local_frame_w = _snap_tile_dim((vp_size.x * 0.92) / layout.frame_mult, FRAME_CORNER_SUM, FRAME_TILE_W, 36, 70)
		local_frame_h = _snap_tile_dim(((vp_size.y - top_clearance - bottom_clearance) * 0.95) / layout.frame_mult, FRAME_CORNER_SUM, FRAME_TILE_H, 20, 44)

	var virt_w: float = roundf(local_frame_w * layout.frame_mult)
	var virt_h: float = roundf(local_frame_h * layout.frame_mult)
	container_celular.size = Vector2(virt_w, virt_h)
	container_celular.position = Vector2(
		roundf((vp_size.x - virt_w) * 0.5),
		roundf(top_clearance + maxf(0.0, (vp_size.y - top_clearance - bottom_clearance - virt_h) * 0.5))
	)

	if moldura_frame != null:
		moldura_frame.scale = Vector2(layout.frame_mult, layout.frame_mult)
		moldura_frame.size = Vector2(local_frame_w, local_frame_h)

	if moldura_bg_tela != null:
		moldura_bg_tela.scale = Vector2(layout.frame_mult, layout.frame_mult)
		moldura_bg_tela.position = Vector2(SCREEN_BG_INSET.x * layout.frame_mult, SCREEN_BG_INSET.y * layout.frame_mult)
		moldura_bg_tela.size = Vector2(local_frame_w - SCREEN_BG_INSET.x - SCREEN_BG_INSET.z, local_frame_h - SCREEN_BG_INSET.y - SCREEN_BG_INSET.w)

	var scr_w: float = maxf(240.0, virt_w - (SCREEN_CONTENT_INSET.x + SCREEN_CONTENT_INSET.z) * layout.frame_mult)
	var scr_h: float = maxf(240.0, virt_h - (SCREEN_CONTENT_INSET.y + SCREEN_CONTENT_INSET.w) * layout.frame_mult)
	painel_tela.position = Vector2(SCREEN_CONTENT_INSET.x * layout.frame_mult, SCREEN_CONTENT_INSET.y * layout.frame_mult)
	painel_tela.size = Vector2(scr_w, scr_h)

	if hardware_speaker_cam != null:
		var spk_w: float = 49.0 * layout.frame_mult
		hardware_speaker_cam.size = Vector2(spk_w, 17.0 * layout.frame_mult)
		hardware_speaker_cam.position = Vector2(roundf((virt_w - spk_w) * 0.5), roundf(21.0 * layout.frame_mult))

	if btn_home_fisico != null:
		var home_dim: float = 34.0 * layout.frame_mult
		btn_home_fisico.size = Vector2(home_dim, home_dim)
		if modo == "handheld_portrait":
			btn_home_fisico.position = Vector2(roundf((virt_w - home_dim) * 0.5), roundf(virt_h - (FRAME_BEZEL_BOTTOM * layout.frame_mult + home_dim) * 0.5 - 3.0 * layout.frame_mult))
		else:
			btn_home_fisico.position = Vector2(roundf(virt_w - (FRAME_BEZEL_RIGHT * layout.frame_mult + home_dim) * 0.5 - 3.0 * layout.frame_mult), roundf((virt_h - home_dim) * 0.5))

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

	var alt_topo: float = layout.sz(48.0 if eh_tablet else 46.0)
	var alt_rodape: float = layout.sz(48.0 if eh_retrato else 38.0)
	var pad_x: float = layout.sz(10.0 if eh_tablet else 8.0)
	var pad_y: float = layout.sz(6.0)

	if barra_status != null:
		barra_status.size = Vector2(scr_w, alt_topo)
	if barra_notif != null:
		barra_notif.position = Vector2(0.0, scr_h - alt_rodape)
		barra_notif.size = Vector2(scr_w, alt_rodape)
	if area_meio != null:
		area_meio.position = Vector2(pad_x, alt_topo + pad_y)
		area_meio.size = Vector2(scr_w - pad_x * 2.0, maxf(120.0, scr_h - alt_topo - alt_rodape - pad_y * 2.0))

	var novas_cols_home := 2 if eh_retrato else 3
	var novas_cols_mercado := 1 if eh_retrato else 2
	layout.colunas_home = novas_cols_home
	layout.colunas_mercado = novas_cols_mercado

	var precisa_reconstruir := (modo != _modo_layout_atual or novas_cols_home != _colunas_home_atual or novas_cols_mercado != _colunas_mercado_atual or mult_mudou)
	_modo_layout_atual = modo
	_colunas_home_atual = novas_cols_home
	_colunas_mercado_atual = novas_cols_mercado

	if precisa_reconstruir and celular_aberto:
		atualizar_tela_atual()

func _snap_tile_dim(alvo: float, corner_sum: float, tile_step: float, min_tiles: int, max_tiles: int) -> float:
	var tiles: int = clampi(int(floorf((alvo - corner_sum) / tile_step)), min_tiles, max_tiles)
	return corner_sum + float(tiles) * tile_step

func _limpar_tela_interna() -> void:
	if container_tela_interna == null:
		return
	for child in container_tela_interna.get_children():
		container_tela_interna.remove_child(child)
		child.queue_free()

func _atualizar_hud() -> void:
	if GameManager == null:
		return
	var saldo := int(GameManager.get_player_money())
	if label_hud_saldo != null:
		label_hud_saldo.text = "R$ %d" % saldo
	if label_status_saldo != null:
		label_status_saldo.text = "R$ %d,00" % saldo
	if label_status_clima != null:
		label_status_clima.text = "Dia %d • %s • %s" % [GameManager.current_day, obter_nome_estacao(), obter_texto_clima()]

func _atualizar_contratos_diarios(inicial: bool = false) -> void:
	if ResourceRegistry == null or not ("contratos_encomendas" in ResourceRegistry):
		return
	var catalogo: Array[Dictionary] = ResourceRegistry.contratos_encomendas
	if catalogo.is_empty():
		return

	if not inicial:
		for i in range(contratos_ativos.size() - 1, -1, -1):
			var dias_rest: int = int(contratos_ativos[i].get("dias_restantes", 1)) - 1
			if dias_rest <= 0:
				contratos_ativos.remove_at(i)
			else:
				contratos_ativos[i]["dias_restantes"] = dias_rest

	if contratos_ativos.size() >= 3:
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

	for cand in candidatos:
		if contratos_ativos.size() >= 3:
			break
		if randf() <= 0.45:
			var novo_contrato: Dictionary = cand.duplicate(true)
			novo_contrato["dias_restantes"] = int(novo_contrato.get("prazo_dias", 5))
			contratos_ativos.append(novo_contrato)

func _on_money_changed(_new_balance: float) -> void:
	_atualizar_hud()

func _on_trailer_payout_received(retail_value: float, refund_value: float) -> void:
	var total := retail_value + refund_value
	var valor_fmt := "R$ %.2f" % total
	registrar_transacao("Pagamento Carreta (Vendas/Devoluções): +%s" % valor_fmt)
	mostrar_notificacao("Pagamento da carreta recebido: +%s!" % valor_fmt)
	if celular_aberto and app_atual == "financas":
		atualizar_tela_atual()

func _on_day_passed(_day: int, _month: int, _season: GameEnums.SeasonType) -> void:
	_atualizar_contratos_diarios(false)
	_atualizar_hud()
	if celular_aberto and (app_atual == "encomendas" or app_atual == "mercado"):
		atualizar_tela_atual()

func _on_season_changed(_new_season: GameEnums.SeasonType) -> void:
	_atualizar_hud()

func _on_inventory_changed() -> void:
	if celular_aberto and app_atual == "inventario":
		atualizar_tela_atual()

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
