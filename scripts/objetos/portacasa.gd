extends Area2D

@onready var dica_label: Label = $DicaInteracao

var jogador_proximo: bool = false
var popup_panel: PanelContainer = null
var canvas_layer: CanvasLayer = null

func _ready() -> void:
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)
	
	if dica_label:
		dica_label.text = "[Ação] Dormir / Salvar Dia"
		dica_label.visible = false
		
	_criar_popup_confirmacao()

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
	if not jogador_proximo:
		return
		
	if event.is_action_pressed("acaoPrimaria") and not popup_panel.visible:
		get_viewport().set_input_as_handled()
		_abrir_popup()

func interagir(_jogador: Node) -> void:
	if not popup_panel.visible:
		_abrir_popup()

func _abrir_popup() -> void:
	popup_panel.visible = true

func _fechar_popup() -> void:
	popup_panel.visible = false

func _confirmar_salvar_dia() -> void:
	_fechar_popup()
	DadosJogo.dormir_e_salvar()

func _criar_popup_confirmacao() -> void:
	# Cria uma CanvasLayer para o popup aparecer centralizado na tela (UI)
	canvas_layer = CanvasLayer.new()
	canvas_layer.layer = 20
	add_child(canvas_layer)
	
	popup_panel = PanelContainer.new()
	popup_panel.visible = false
	popup_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	popup_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	popup_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	popup_panel.custom_minimum_size = Vector2(260, 120)
	
	# Estilo visual na mesma paleta do seu inventory_ui.gd
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#151d28f2")
	estilo.border_width_left = 2
	estilo.border_width_top = 2
	estilo.border_width_right = 2
	estilo.border_width_bottom = 2
	estilo.border_color = Color("#e8c170")
	estilo.corner_radius_top_left = 6
	estilo.corner_radius_top_right = 6
	estilo.corner_radius_bottom_left = 6
	estilo.corner_radius_bottom_right = 6
	estilo.content_margin_left = 16
	estilo.content_margin_right = 16
	estilo.content_margin_top = 14
	estilo.content_margin_bottom = 14
	popup_panel.add_theme_stylebox_override("panel", estilo)
	canvas_layer.add_child(popup_panel)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	popup_panel.add_child(vbox)
	
	var titulo := Label.new()
	titulo.text = "Deseja encerrar o dia e descansar?"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_color_override("font_color", Color("#e8c170"))
	vbox.add_child(titulo)
	
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 16)
	vbox.add_child(hbox)
	
	var btn_salvar := Button.new()
	btn_salvar.text = "Salvar Dia"
	btn_salvar.custom_minimum_size = Vector2(105, 32)
	btn_salvar.pressed.connect(_confirmar_salvar_dia)
	hbox.add_child(btn_salvar)
	
	var btn_cancelar := Button.new()
	btn_cancelar.text = "Cancelar"
	btn_cancelar.custom_minimum_size = Vector2(95, 32)
	btn_cancelar.pressed.connect(_fechar_popup)
	hbox.add_child(btn_cancelar)
