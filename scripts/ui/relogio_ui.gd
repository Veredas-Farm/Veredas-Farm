class_name RelogioUI
extends Control

## Mostrador minimalista do horário na tela (sem fundo e sem indicadores extras).
## Exibe apenas o horário em fonte light de pixel art.

@export var fonte_pixel: Font = preload("res://old_assets/Fonts/Silkscreen-Regular.ttf")
@export var tamanho_fonte: int = 14

var label_hora: Label
var label_debug: Label
var ciclo: CicloDiaNoite

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_configurar_fonte_pixel()
	_criar_interface()
	call_deferred("_conectar_ciclo")

func _configurar_fonte_pixel() -> void:
	if fonte_pixel is FontFile:
		var ff: FontFile = fonte_pixel as FontFile
		ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		ff.generate_mipmaps = false
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

func _criar_interface() -> void:
	# Container transparente em tela cheia para posicionamento relativo à viewport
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
	
	# Container direto no canto superior direito (sem fundo, sem moldura)
	var container_topo = HBoxContainer.new()
	container_topo.name = "ContainerHorario"
	container_topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container_topo.alignment = BoxContainer.ALIGNMENT_END
	container_topo.add_theme_constant_override("separation", 6)
	add_child(container_topo)
	
	container_topo.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	container_topo.grow_vertical = Control.GROW_DIRECTION_END
	container_topo.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	
	# Indicador sutil de depuração (ex: velocidade acelerada ou pausa)
	label_debug = Label.new()
	label_debug.name = "LabelDebug"
	label_debug.text = ""
	_aplicar_estilo_label(label_debug, max(8, tamanho_fonte - 4), Color(1.0, 0.65, 0.4, 0.9))
	container_topo.add_child(label_debug)
	
	# Apenas o horário a mostra em fonte light
	label_hora = Label.new()
	label_hora.name = "LabelHora"
	label_hora.text = "06:00"
	_aplicar_estilo_label(label_hora, tamanho_fonte, Color(1.0, 1.0, 1.0, 0.95))
	container_topo.add_child(label_hora)

func _aplicar_estilo_label(label: Label, tamanho: int, cor: Color) -> void:
	if fonte_pixel != null:
		label.add_theme_font_override("font", fonte_pixel)
	label.add_theme_font_size_override("font_size", tamanho)
	label.add_theme_color_override("font_color", cor)
	# Contorno fino de 1px suave para contraste perfeito em qualquer horário
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.75))
	label.add_theme_constant_override("outline_size", 1)

func _conectar_ciclo() -> void:
	if CicloDiaNoite.instancia != null:
		ciclo = CicloDiaNoite.instancia
	else:
		ciclo = get_tree().root.find_child("CicloDiaNoite", true, false) as CicloDiaNoite
	
	if ciclo != null:
		ciclo.minuto_passou.connect(_on_minuto_passou)
		ciclo.velocidade_alterada.connect(_on_velocidade_alterada)
		ciclo.tempo_pausado_alterado.connect(_on_tempo_pausado_alterado)
		
		label_hora.text = ciclo.obter_horario_formatado()
		_atualizar_indicador_debug()

func _on_minuto_passou(_hora: int, _minuto: int) -> void:
	if ciclo != null:
		label_hora.text = ciclo.obter_horario_formatado()

func _on_velocidade_alterada(_nova_velocidade: float) -> void:
	_atualizar_indicador_debug()

func _on_tempo_pausado_alterado(_esta_pausado: bool) -> void:
	_atualizar_indicador_debug()

func _atualizar_indicador_debug() -> void:
	if ciclo == null:
		label_debug.text = ""
		return
	
	if ciclo.pausado:
		label_debug.text = "[PAUSA]"
	elif ciclo.escala_velocidade > 1.0:
		label_debug.text = "[%dx]" % int(ciclo.escala_velocidade)
	else:
		label_debug.text = ""
