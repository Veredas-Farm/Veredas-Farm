class_name PauseMenuUI
extends Control

## Menu de pausa (Esc / P) no estilo madeira e buriti com acesso a Opções e retorno ao Menu Principal.

#const UITheme = preload("res://scripts/components/visuals/ui_theme.gd")
#const UserSettings = preload("res://scripts/core/user_settings.gd")
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"

var _overlay: ColorRect
var _center: CenterContainer
var _main_panel: PanelContainer
var _options_panel: PanelContainer
var _btn_continuar: Button
var _btn_opcoes: Button
var _btn_menu: Button
var _btn_sair: Button

var _slider_master: HSlider
var _slider_music: HSlider
var _slider_sfx: HSlider
var _lbl_master_val: Label
var _lbl_music_val: Label
var _lbl_sfx_val: Label
var _chk_fullscreen: CheckButton
var _chk_skip_intro: CheckButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_construir_ui()
	if GlobalInputController.has_signal("pause_toggled") and not GlobalInputController.pause_toggled.is_connected(_on_pause_toggled):
		GlobalInputController.pause_toggled.connect(_on_pause_toggled)
	get_viewport().size_changed.connect(_atualizar_layout)

func _exit_tree() -> void:
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false

func _on_pause_toggled(is_paused: bool) -> void:
	visible = is_paused
	if is_paused:
		_mostrar_principal()
		_sincronizar_opcoes()
		_atualizar_layout()
		if _btn_continuar != null:
			_btn_continuar.grab_focus()

func _construir_ui() -> void:
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.color = UITheme.COLOR_OVERLAY
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	_center = CenterContainer.new()
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_center)

	# Painel Principal de Pausa
	_main_panel = PanelContainer.new()
	_main_panel.custom_minimum_size = Vector2(360, 0)
	UITheme.style_panel(_main_panel, &"wood", Vector4i(28, 24, 28, 24))
	_center.add_child(_main_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_main_panel.add_child(vbox)

	var header := PanelContainer.new()
	UITheme.style_panel(header, &"header", Vector4i(16, 10, 16, 10))
	vbox.add_child(header)

	var lbl_titulo := UITheme.create_label("JOGO PAUSADO", 20, UITheme.COLOR_GOLD, 1)
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(lbl_titulo)

	var sep := Control.new()
	sep.custom_minimum_size = Vector2(0, 4)
	vbox.add_child(sep)

	_btn_continuar = UITheme.create_button("Continuar", &"buriti", 16)
	_btn_continuar.custom_minimum_size = Vector2(0, 46)
	_btn_continuar.pressed.connect(_on_continuar_pressed)
	vbox.add_child(_btn_continuar)

	_btn_opcoes = UITheme.create_button("Opções", &"wood", 16)
	_btn_opcoes.custom_minimum_size = Vector2(0, 44)
	_btn_opcoes.pressed.connect(_mostrar_opcoes)
	vbox.add_child(_btn_opcoes)

	_btn_menu = UITheme.create_button("Salvar e Voltar ao Menu", &"wood", 16)
	_btn_menu.custom_minimum_size = Vector2(0, 44)
	_btn_menu.pressed.connect(_on_voltar_menu_pressed)
	vbox.add_child(_btn_menu)

	_btn_sair = UITheme.create_button("Sair do Jogo", &"wood", 16)
	_btn_sair.custom_minimum_size = Vector2(0, 44)
	_btn_sair.visible = not OS.has_feature("web")
	_btn_sair.pressed.connect(func() -> void: get_tree().quit())
	vbox.add_child(_btn_sair)

	# Painel de Opções
	_options_panel = PanelContainer.new()
	_options_panel.custom_minimum_size = Vector2(440, 0)
	_options_panel.visible = false
	UITheme.style_panel(_options_panel, &"wood", Vector4i(28, 24, 28, 24))
	_center.add_child(_options_panel)

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 12)
	_options_panel.add_child(ov)

	var oheader := PanelContainer.new()
	UITheme.style_panel(oheader, &"header", Vector4i(16, 10, 16, 10))
	ov.add_child(oheader)

	var otitulo := UITheme.create_label("OPÇÕES", 20, UITheme.COLOR_GOLD, 1)
	otitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	oheader.add_child(otitulo)

	var card := PanelContainer.new()
	UITheme.style_panel(card, &"card", Vector4i(16, 14, 16, 14))
	ov.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	card.add_child(cv)

	var row_m := _criar_linha_volume("Volume Geral", func(val: float) -> void:
		UserSettings.master_volume = val
		UserSettings.apply_audio()
		UserSettings.save_settings()
		_lbl_master_val.text = "%d%%" % int(round(val * 100.0))
	)
	_slider_master = row_m.slider
	_lbl_master_val = row_m.label
	cv.add_child(row_m.container)

	var row_mu := _criar_linha_volume("Música", func(val: float) -> void:
		UserSettings.music_volume = val
		UserSettings.apply_audio()
		UserSettings.save_settings()
		_lbl_music_val.text = "%d%%" % int(round(val * 100.0))
	)
	_slider_music = row_mu.slider
	_lbl_music_val = row_mu.label
	cv.add_child(row_mu.container)

	var row_s := _criar_linha_volume("Efeitos", func(val: float) -> void:
		UserSettings.sfx_volume = val
		UserSettings.apply_audio()
		UserSettings.save_settings()
		_lbl_sfx_val.text = "%d%%" % int(round(val * 100.0))
	)
	_slider_sfx = row_s.slider
	_lbl_sfx_val = row_s.label
	cv.add_child(row_s.container)

	_chk_fullscreen = _criar_toggle("Tela Cheia", func(pressed: bool) -> void:
		UserSettings.fullscreen = pressed
		UserSettings.has_fullscreen_override = true
		UserSettings.apply_video(true)
		UserSettings.save_settings()
	)
	cv.add_child(_chk_fullscreen)

	_chk_skip_intro = _criar_toggle("Pular Animação Inicial", func(pressed: bool) -> void:
		UserSettings.skip_intro = pressed
		UserSettings.save_settings()
	)
	cv.add_child(_chk_skip_intro)

	var btn_voltar := UITheme.create_button("Voltar", &"buriti", 16, UITheme.get_texture(&"icon_back"), Color.WHITE, 20)
	btn_voltar.custom_minimum_size = Vector2(0, 46)
	btn_voltar.pressed.connect(_mostrar_principal)
	ov.add_child(btn_voltar)

func _criar_linha_volume(titulo: String, on_change: Callable) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)

	var top := HBoxContainer.new()
	box.add_child(top)
	var lbl := UITheme.create_label(titulo, 15, UITheme.COLOR_TEXT, 1)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(lbl)

	var val_lbl := UITheme.create_label("100%", 15, UITheme.COLOR_GOLD, 1)
	top.add_child(val_lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value_changed.connect(on_change)
	box.add_child(slider)

	return {"container": box, "slider": slider, "label": val_lbl}

func _criar_toggle(texto: String, on_toggled: Callable) -> CheckButton:
	var chk := CheckButton.new()
	chk.text = texto
	chk.add_theme_font_override("font", UITheme.get_font())
	chk.add_theme_font_size_override("font_size", 15)
	chk.add_theme_color_override("font_color", UITheme.COLOR_TEXT)
	chk.add_theme_color_override("font_hover_color", UITheme.COLOR_GOLD)
	chk.add_theme_color_override("font_focus_color", UITheme.COLOR_GOLD)
	chk.toggled.connect(on_toggled)
	return chk

func _sincronizar_opcoes() -> void:
	UserSettings.ensure_loaded()
	if _slider_master != null:
		_slider_master.set_value_no_signal(UserSettings.master_volume)
		_lbl_master_val.text = "%d%%" % int(round(UserSettings.master_volume * 100.0))
	if _slider_music != null:
		_slider_music.set_value_no_signal(UserSettings.music_volume)
		_lbl_music_val.text = "%d%%" % int(round(UserSettings.music_volume * 100.0))
	if _slider_sfx != null:
		_slider_sfx.set_value_no_signal(UserSettings.sfx_volume)
		_lbl_sfx_val.text = "%d%%" % int(round(UserSettings.sfx_volume * 100.0))
	if _chk_fullscreen != null:
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.get_name() != "headless" else UserSettings.fullscreen
		_chk_fullscreen.set_pressed_no_signal(is_fs)
	if _chk_skip_intro != null:
		_chk_skip_intro.set_pressed_no_signal(UserSettings.skip_intro)

func _mostrar_principal() -> void:
	if _main_panel != null:
		_main_panel.visible = true
	if _options_panel != null:
		_options_panel.visible = false

func _mostrar_opcoes() -> void:
	_sincronizar_opcoes()
	if _main_panel != null:
		_main_panel.visible = false
	if _options_panel != null:
		_options_panel.visible = true

func _on_continuar_pressed() -> void:
	get_tree().paused = false
	visible = false
	if GlobalInputController.has_signal("pause_toggled"):
		GlobalInputController.pause_toggled.emit(false)

func _on_voltar_menu_pressed() -> void:
	GameManager.save_current_game()
	get_tree().paused = false
	visible = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

func _atualizar_layout() -> void:
	if _main_panel == null or _options_panel == null:
		return
	var vp := get_viewport_rect().size
	var w_main := clampf(vp.x * 0.34, 300.0, 420.0)
	var w_opt := clampf(vp.x * 0.44, 340.0, 500.0)
	if UITheme.is_portrait_viewport(vp):
		w_main = clampf(vp.x * 0.82, 300.0, 520.0)
		w_opt = clampf(vp.x * 0.88, 320.0, 560.0)
	_main_panel.custom_minimum_size.x = w_main
	_options_panel.custom_minimum_size.x = w_opt
