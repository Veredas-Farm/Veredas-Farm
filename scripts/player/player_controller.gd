
extends CharacterBody2D

signal acao_primaria(alvo: Object, pos: Vector2)
signal acao_secundaria(alvo: Object, pos: Vector2)
signal acao_concluida(nome: String)
signal acao_cancelada(nome: String)
signal andou(delta: float)

enum Estado {
	LIVRE,
	ACAO,
	DESMAIADO
}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detector: RayCast2D = $RayCast2D

const ALCANCE: float = 24.0
const TEMPO_DESMAIO: float = 1.5

var estado: Estado = Estado.LIVRE
var vel: float = 120.0
var dir: Vector2 = Vector2.DOWN
var pos_inicial: Vector2 = Vector2.ZERO

func _ready() -> void:
	pos_inicial = global_position
	ControladorMundo.registrar_jogador(self)
	_atualizar_detector()

func _physics_process(_delta: float) -> void:
	if estado != Estado.LIVRE:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var entrada: Vector2 = Input.get_vector(
		"move_left", "move_right", "move_up", "move_down"
	)

	var pos_antiga: Vector2 = global_position

	if entrada != Vector2.ZERO:
		if entrada.x != 0 and entrada.y != 0:
			dir = Vector2(entrada.x * 2.0, entrada.y).normalized()
		else:
			dir = entrada

		velocity = dir * vel
		_atualizar_detector()
		animar("walk")
	else:
		velocity = Vector2.ZERO
		animar("idle")

	move_and_slide()

	if not global_position.is_equal_approx(pos_antiga):
		andou.emit()

func _atualizar_detector() -> void:
	if detector == null:
		return

	detector.target_position = dir * ALCANCE

func detectar_alvo() -> Dictionary:
	var alvo: Object = null
	var pos: Vector2 = global_position + dir * ALCANCE

	if detector != null:
		detector.force_raycast_update()

		if detector.is_colliding():
			alvo = detector.get_collider()
			pos = detector.get_collision_point()

	return {
		"alvo": alvo,
		"pos": pos
	}

func _unhandled_input(event: InputEvent) -> void:
	if estado != Estado.LIVRE:
		return

	if event.is_action_pressed("use_tool"):
		var info: Dictionary = detectar_alvo()
		acao_primaria.emit(info["alvo"], info["pos"])

	elif event.is_action_pressed("interact"):
		var info: Dictionary = detectar_alvo()
		var alvo: Object = info["alvo"]
		
		if alvo != null:
			if alvo.has_method("interact"):
				alvo.interact(self)
			elif alvo is Node:
				for filho in alvo.get_children():
					if filho.has_method("interact"):
						filho.interact(self)
						break
			elif alvo.get_parent() != null and alvo.get_parent().has_method("interact"):
				alvo.get_parent().interact(self)
				
		acao_secundaria.emit(alvo, info["pos"])

func animar(nome: String) -> void:
	if sprite == null or sprite.sprite_frames == null or estado != Estado.LIVRE:
		return

	var movimento: bool = nome == "idle" or nome == "walk"
	var anim: String

	if nome == "desmaiar":
		anim = nome
	else:
		var sufixo: String

		if dir.y > 0:
			sufixo = "down"
			sprite.flip_h = false
		elif dir.y < 0:
			sufixo = "up"
			sprite.flip_h = false
		else:
			sufixo = "side"
			sprite.flip_h = dir.x < 0

		anim = nome + "_" + sufixo

	if not sprite.sprite_frames.has_animation(anim):
		push_warning("Animação não encontrada: " + anim)

		if not movimento:
			acao_cancelada.emit(nome)
		return

	if movimento:
		sprite.play(anim)
		return

	if sprite.sprite_frames.get_animation_loop(anim):
		push_error("Animação de ação com loop: " + anim)
		acao_cancelada.emit(nome)
		return

	estado = Estado.DESMAIADO if nome == "desmaiar" else Estado.ACAO
	velocity = Vector2.ZERO

	sprite.play(anim)
	await sprite.animation_finished

	if nome != "desmaiar":
		estado = Estado.LIVRE

	acao_concluida.emit(nome)

func desmaiar() -> void:
	if estado != Estado.LIVRE:
		return

	estado = Estado.LIVRE
	await animar("desmaiar")

	if estado == Estado.DESMAIADO:
		await get_tree().create_timer(TEMPO_DESMAIO).timeout

func acordar() -> void:
	sprite.stop()
	global_position = pos_inicial
	velocity = Vector2.ZERO
	estado = Estado.LIVRE

	dir = Vector2.DOWN
	_atualizar_detector()

	animar("idle")

func _exit_tree() -> void:
	if ControladorMundo.jogador_atual == self:
		ControladorMundo.jogador_atual = null
