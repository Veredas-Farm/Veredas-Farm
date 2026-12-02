extends Area2D

#const UITheme = preload("res://scripts/components/visuals/ui_theme.gd")

@onready var dica_label: Label = $DicaInteracao

const DOOR_ANCHOR_POS := Vector2(-151.0, -432.0)
const PROMPT_WORLD_SCALE := Vector2(0.36, 0.36)

var jogador_proximo: bool = false
var popup_panel: PanelContainer = null
var overlay_bg: ColorRect = null
var canvas_layer: CanvasLayer = null

var _lbl_titulo: Label = null
var _lbl_subtitulo: Label = null
var _btn_salvar: Button = null
var _btn_cancelar: Button = null

func _ready() -> void:
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)

	if dica_label:
		dica_label.text = "[Ação] Dormir / Salvar Dia"
		_style_prompt_label()
		dica_label.visible = false

	_criar_popup_confirmacao()

func refresh_theme() -> void:
	if dica_label:
		_style_prompt_label()
	if overlay_bg != null:
		overlay_bg.color = UITheme.COLOR_OVERLAY
	if popup_panel != null:
		UITheme.style_panel(popup_panel, &"wood", Vector4i(30, 24, 30, 24))
	if _lbl_titulo != null:
		UITheme.style_label(_lbl_titulo, 18, UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	if _lbl_subtitulo != null:
		UITheme.style_label(_lbl_subtitulo, 16, UITheme.COLOR_TEXT_SUB, 1, UITheme.COLOR_INK, false)
	if _btn_salvar != null:
		_btn_salvar.icon = UITheme.get_texture(&"icon_sleep")
		UITheme.apply_button_theme(_btn_salvar, &"buriti", 15, Vector4i(22, 15, 22, 15), Color.WHITE, 16, true)
	if _btn_cancelar != null:
		_btn_cancelar.icon = UITheme.get_texture(&"icon_close")
		UITheme.apply_button_theme(_btn_cancelar, &"wood", 15, Vector4i(16, 11, 16, 11), Color.WHITE, 16, false)

func _style_prompt_label() -> void:
	UITheme.style_world_prompt_label(dica_label, 16)
	dica_label.z_index = 50
	dica_label.scale = PROMPT_WORLD_SCALE
	dica_label.reset_size()
	var min_sz := dica_label.get_combined_minimum_size()
	dica_label.position = Vector2(
		DOOR_ANCHOR_POS.x - (min_sz.x * PROMPT_WORLD_SCALE.x * 0.5),
		DOOR_ANCHOR_POS.y - (min_sz.y * PROMPT_WORLD_SCALE.y)
	)

func _ao_entrar(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		jogador_proximo = true
		if dica_label:
			dica_label.visible = true

func _ao_sair(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "Player":
		jogador_proximo = false
		if dica_label:
			dica_label.visible = false
		_fechar_popup()

func _unhandled_input(event: InputEvent) -> void:
	if popup_panel != null and popup_panel.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			_fechar_popup()
			get_viewport().set_input_as_handled()
		return

	if not jogador_proximo:
		return

	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_abrir_popup()

func interagir(_jogador: Node) -> void:
	if popup_panel != null and not popup_panel.visible:
		_abrir_popup()

func _abrir_popup() -> void:
	if canvas_layer != null:
		canvas_layer.visible = true
	if popup_panel != null:
		popup_panel.visible = true

func _fechar_popup() -> void:
	if popup_panel != null:
		popup_panel.visible = false
	if canvas_layer != null:
		canvas_layer.visible = false

func _confirmar_salvar_dia() -> void:
	_fechar_popup()
	GameManager.advance_day(true)

func _criar_popup_confirmacao() -> void:
	canvas_layer = CanvasLayer.new()
	canvas_layer.layer = 20
	canvas_layer.visible = false
	add_child(canvas_layer)

	overlay_bg = ColorRect.new()
	overlay_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_bg.color = UITheme.COLOR_OVERLAY
	overlay_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_bg.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_fechar_popup()
	)
	canvas_layer.add_child(overlay_bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(center)

	popup_panel = PanelContainer.new()
	popup_panel.visible = false
	popup_panel.custom_minimum_size = Vector2(440, 200)
	UITheme.style_panel(popup_panel, &"wood", Vector4i(36, 28, 36, 28))
	center.add_child(popup_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	popup_panel.add_child(vbox)

	_lbl_titulo = UITheme.create_label("Deseja encerrar o dia e descansar?", 18, UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	_lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_lbl_titulo)

	_lbl_subtitulo = UITheme.create_label("O dia avançará para a manhã e o progresso será salvo.", 16, UITheme.COLOR_TEXT_SUB, 1, UITheme.COLOR_INK, false)
	_lbl_subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_lbl_subtitulo)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 16)
	vbox.add_child(hbox)

	_btn_salvar = UITheme.create_button("Salvar Dia", &"buriti", 15, UITheme.get_texture(&"icon_sleep"), Color.WHITE, 16, true)
	_btn_salvar.custom_minimum_size = Vector2(154, 48)
	_btn_salvar.pressed.connect(_confirmar_salvar_dia)
	hbox.add_child(_btn_salvar)

	_btn_cancelar = UITheme.create_button("Cancelar", &"wood", 15, UITheme.get_texture(&"icon_close"), Color.WHITE, 16, false)
	_btn_cancelar.custom_minimum_size = Vector2(134, 48)
	_btn_cancelar.pressed.connect(_fechar_popup)
	hbox.add_child(_btn_cancelar)
