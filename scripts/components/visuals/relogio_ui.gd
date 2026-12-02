class_name RelogioUI
extends Control

#const UITheme = preload("res://scripts/components/visuals/ui_theme.gd")

## Mostrador do horário em placa de madeira do Cerrado no canto superior direito.

@export var tamanho_fonte: int = 18
## Mantido oculto na tela principal (horário exibido apenas dentro do VeredasOS/Celular).
@export var mostrar_na_tela: bool = false

var painel_relogio: PanelContainer
var label_hora: Label
var label_periodo: Label
var label_debug: Label
var ciclo: CicloDiaNoite

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = mostrar_na_tela
	_criar_interface()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_update_responsive_layout):
		get_viewport().size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()
	call_deferred("_conectar_ciclo")

func refresh_theme() -> void:
	_update_responsive_layout()

func _update_responsive_layout() -> void:
	var vp_size := get_viewport_rect().size
	var boost := minf(UITheme.get_compact_boost(vp_size), 1.45)
	var h_size := int(roundf(float(tamanho_fonte) * boost))
	var p_size := int(roundf(float(max(14, tamanho_fonte - 2)) * boost))
	var d_size := int(roundf(float(max(14, tamanho_fonte - 4)) * boost))
	if painel_relogio != null:
		UITheme.style_panel(painel_relogio, &"plaque", Vector4i(16, 10, 16, 10))
	if label_debug != null:
		UITheme.style_label(label_debug, d_size, UITheme.COLOR_BURITI_AMBER, 1, UITheme.COLOR_INK, true)
	if label_periodo != null:
		UITheme.style_label(label_periodo, p_size, UITheme.COLOR_TEXT_SUB, 1, UITheme.COLOR_INK, false)
	if label_hora != null:
		UITheme.style_label(label_hora, h_size, UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)

func _criar_interface() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

	painel_relogio = PanelContainer.new()
	painel_relogio.name = "PainelRelogio"
	painel_relogio.visible = mostrar_na_tela
	painel_relogio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel_relogio.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	painel_relogio.grow_vertical = Control.GROW_DIRECTION_END
	UITheme.style_panel(painel_relogio, &"plaque", Vector4i(16, 10, 16, 10))
	add_child(painel_relogio)

	var container_topo := HBoxContainer.new()
	container_topo.name = "ContainerHorario"
	container_topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container_topo.alignment = BoxContainer.ALIGNMENT_END
	container_topo.add_theme_constant_override("separation", 10)
	painel_relogio.add_child(container_topo)

	label_debug = UITheme.create_label("", max(14, tamanho_fonte - 4), UITheme.COLOR_BURITI_AMBER, 1, UITheme.COLOR_INK, true)
	label_debug.name = "LabelDebug"
	label_debug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_debug.visible = false
	container_topo.add_child(label_debug)

	label_periodo = UITheme.create_label("Amanhecer", max(14, tamanho_fonte - 2), UITheme.COLOR_TEXT_SUB, 1, UITheme.COLOR_INK, false)
	label_periodo.name = "LabelPeriodo"
	label_periodo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container_topo.add_child(label_periodo)

	label_hora = UITheme.create_label("06:00", tamanho_fonte, UITheme.COLOR_GOLD, 1, UITheme.COLOR_INK, true)
	label_hora.name = "LabelHora"
	label_hora.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container_topo.add_child(label_hora)

	painel_relogio.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)

func _conectar_ciclo() -> void:
	if CicloDiaNoite.instancia != null:
		ciclo = CicloDiaNoite.instancia
	else:
		ciclo = get_tree().root.find_child("CicloDiaNoite", true, false) as CicloDiaNoite

	if ciclo != null:
		ciclo.minuto_passou.connect(_on_minuto_passou)
		ciclo.periodo_alterado.connect(_on_periodo_alterado)
		ciclo.velocidade_alterada.connect(_on_velocidade_alterada)
		ciclo.tempo_pausado_alterado.connect(_on_tempo_pausado_alterado)

		label_hora.text = ciclo.obter_horario_formatado()
		label_periodo.text = ciclo.obter_periodo_formatado()
		_atualizar_indicador_debug()

func _on_minuto_passou(_hora: int, _minuto: int) -> void:
	if ciclo != null:
		label_hora.text = ciclo.obter_horario_formatado()

func _on_periodo_alterado(novo_periodo: String) -> void:
	if label_periodo != null:
		label_periodo.text = novo_periodo

func _on_velocidade_alterada(_nova_velocidade: float) -> void:
	_atualizar_indicador_debug()

func _on_tempo_pausado_alterado(_esta_pausado: bool) -> void:
	_atualizar_indicador_debug()

func _atualizar_indicador_debug() -> void:
	if ciclo == null:
		label_debug.text = ""
		label_debug.visible = false
		return

	if ciclo.pausado:
		label_debug.text = "[PAUSA]"
		label_debug.visible = true
	elif ciclo.escala_velocidade > 1.0:
		label_debug.text = "[%dx]" % int(ciclo.escala_velocidade)
		label_debug.visible = true
	else:
		label_debug.text = ""
		label_debug.visible = false
