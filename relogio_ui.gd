class_name RelogioUI
extends Control

## Widget de HUD elegante e temático de fazenda que exibe o dia, a hora e o período do dia.
## Integra-se automaticamente ao CicloDiaNoite.

var painel_fundo: PanelContainer
var label_dia: Label
var label_hora: Label
var label_periodo: Label
var label_debug: Label
var barra_progresso: ProgressBar

var ciclo: CicloDiaNoite

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_criar_interface()
	call_deferred("_conectar_ciclo")

func _criar_interface() -> void:
	# Ajusta o Control para cobrir a viewport inteira como container transparente
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	
	# Painel container com estilo rústico / madeira
	painel_fundo = PanelContainer.new()
	painel_fundo.name = "PainelRelogio"
	painel_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel_fundo.custom_minimum_size = Vector2(104, 60)
	
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = Color(0.18, 0.12, 0.08, 0.85) # Fundo translúcido escuro de madeira
	style_box.border_width_left = 2
	style_box.border_width_top = 2
	style_box.border_width_right = 2
	style_box.border_width_bottom = 2
	style_box.border_color = Color(0.42, 0.28, 0.16, 0.95) # Marrom madeira
	style_box.corner_radius_top_left = 4
	style_box.corner_radius_top_right = 4
	style_box.corner_radius_bottom_left = 4
	style_box.corner_radius_bottom_right = 4
	painel_fundo.add_theme_stylebox_override("panel", style_box)
	
	add_child(painel_fundo)
	
	# Posicionamento no canto superior direito com margem de 16px
	painel_fundo.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	painel_fundo.grow_vertical = Control.GROW_DIRECTION_END
	painel_fundo.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 6)
	painel_fundo.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	margin.add_child(vbox)
	
	# Linha superior: Dia
	var hbox_topo = HBoxContainer.new()
	vbox.add_child(hbox_topo)
	
	label_dia = Label.new()
	label_dia.text = "Dia 1"
	label_dia.add_theme_font_size_override("font_size", 10)
	label_dia.add_theme_color_override("font_color", Color(0.96, 0.84, 0.46)) # Dourado
	label_dia.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label_dia.add_theme_constant_override("outline_size", 2)
	hbox_topo.add_child(label_dia)
	
	label_debug = Label.new()
	label_debug.text = ""
	label_debug.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_debug.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label_debug.add_theme_font_size_override("font_size", 9)
	label_debug.add_theme_color_override("font_color", Color(1.0, 0.6, 0.4))
	label_debug.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label_debug.add_theme_constant_override("outline_size", 2)
	hbox_topo.add_child(label_debug)
	
	# Linha central: Horário principal grande
	label_hora = Label.new()
	label_hora.text = "06:00"
	label_hora.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_hora.add_theme_font_size_override("font_size", 15)
	label_hora.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94)) # Marfim
	label_hora.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	label_hora.add_theme_constant_override("outline_size", 3)
	vbox.add_child(label_hora)
	
	# Linha inferior: Período do dia (ex: ☀️ Manhã)
	label_periodo = Label.new()
	label_periodo.text = "☀️ Manhã"
	label_periodo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_periodo.add_theme_font_size_override("font_size", 9)
	label_periodo.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92))
	label_periodo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label_periodo.add_theme_constant_override("outline_size", 2)
	vbox.add_child(label_periodo)

func _conectar_ciclo() -> void:
	if CicloDiaNoite.instancia != null:
		ciclo = CicloDiaNoite.instancia
	else:
		ciclo = get_tree().root.find_child("CicloDiaNoite", true, false) as CicloDiaNoite
	
	if ciclo != null:
		ciclo.minuto_passou.connect(_on_minuto_passou)
		ciclo.dia_passou.connect(_on_dia_passou)
		ciclo.periodo_alterado.connect(_on_periodo_alterado)
		ciclo.velocidade_alterada.connect(_on_velocidade_alterada)
		ciclo.tempo_pausado_alterado.connect(_on_tempo_pausado_alterado)
		
		# Atualiza com valores iniciais
		label_dia.text = ciclo.obter_dia_formatado()
		label_hora.text = ciclo.obter_horario_formatado()
		label_periodo.text = ciclo.obter_periodo_formatado()
		_atualizar_indicador_debug()

func _on_minuto_passou(_hora: int, _minuto: int) -> void:
	if ciclo != null:
		label_hora.text = ciclo.obter_horario_formatado()

func _on_dia_passou(_dia: int) -> void:
	if ciclo != null:
		label_dia.text = ciclo.obter_dia_formatado()

func _on_periodo_alterado(_novo_periodo: String) -> void:
	if ciclo != null:
		label_periodo.text = ciclo.obter_periodo_formatado()

func _on_velocidade_alterada(_nova_velocidade: float) -> void:
	_atualizar_indicador_debug()

func _on_tempo_pausado_alterado(_esta_pausado: bool) -> void:
	_atualizar_indicador_debug()

func _atualizar_indicador_debug() -> void:
	if ciclo == null:
		label_debug.text = ""
		return
	
	if ciclo.pausado:
		label_debug.text = "⏸️"
	elif ciclo.escala_velocidade > 1.0:
		label_debug.text = "%dx" % int(ciclo.escala_velocidade)
	else:
		label_debug.text = ""
