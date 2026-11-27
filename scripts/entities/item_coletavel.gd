extends Area2D

#@export var item_id: String = "pequi"
#@export var quantidade: int = 1
#
#@onready var sprite: Sprite2D = $Sprite2D
#var coletado_hoje: bool = false
#var tempo_flutuacao: float = 0.0
#var y_base: float = -8.0
#
#func _ready() -> void:
	#y_sort_enabled = true
	#body_entered.connect(_on_body_entered)
	#input_event.connect(_on_input_event)
	#call_deferred("_configurar_item")
#
#func _configurar_item() -> void:
	#if DadosJogo.instancia != null:
		#var tex = DadosJogo.instancia.obter_textura_item(item_id)
		#if tex != null and sprite != null:
			#sprite.texture = tex
		#if not DadosJogo.instancia.dia_avancou.is_connected(_on_dia_avancou):
			#DadosJogo.instancia.dia_avancou.connect(_on_dia_avancou)
#
#func _process(delta: float) -> void:
	#if coletado_hoje or sprite == null:
		#return
	#tempo_flutuacao += delta * 3.0
	#sprite.position.y = y_base + sin(tempo_flutuacao) * 1.5
#
#func _on_body_entered(body: Node) -> void:
	#if coletado_hoje:
		#return
	#if body is CharacterBody2D:
		#_coletar()
#
#func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	#if coletado_hoje:
		#return
	#if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		#_coletar()
#
#func _coletar() -> void:
	#if coletado_hoje or DadosJogo.instancia == null:
		#return
	#if DadosJogo.instancia.adicionar_item(item_id, quantidade):
		#coletado_hoje = true
		#visible = false
		#var info = DadosJogo.instancia.obter_dados_item(item_id)
		#DadosJogo.instancia.notificacao_celular.emit("Coletou +%d %s!" % [quantidade, info.get("nome", item_id)])
#
#func _on_dia_avancou(_dia: int, _estacao: String, _clima: String) -> void:
	#coletado_hoje = false
	#visible = true
