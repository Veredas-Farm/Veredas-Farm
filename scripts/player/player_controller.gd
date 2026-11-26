extends CharacterBody2D

@export var grass_sounds: Array[AudioStream] = []
@export var dirt_sounds: Array[AudioStream] = []
@export var wood_sounds: Array[AudioStream] = []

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
@onready var footsteps: AudioStreamPlayer2D = $AudioStreamPlayer2D

const ALCANCE: float = 24.0
const TEMPO_DESMAIO: float = 1.5

var estado: Estado = Estado.LIVRE
var vel: float = 120.0
var dir: Vector2 = Vector2.DOWN
var pos_inicial: Vector2 = Vector2.ZERO
var terrain_layer: TileMapLayer = null
var _step_timer: float = 0.0
const STEP_INTERVAL: float = 0.35

func _ready() -> void:
	pos_inicial = global_position
	ControladorMundo.registrar_jogador(self)
	_atualizar_detector()
	terrain_layer = get_tree().current_scene.find_child("TerrainLayer", true, false) as TileMapLayer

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
		
	if velocity.length() > 10.0:
		_step_timer -= _delta
		if _step_timer <= 0.0:
			_play_footstep_sound()
			_step_timer = STEP_INTERVAL
	else:
		_step_timer = 0.05
		if footsteps.playing:
			footsteps.stop()

func _play_footstep_sound() -> void:
	var floor_type := _get_floor_type()
	var sound_list: Array[AudioStream] = []
	
	# Match the exact values you typed into the "type" Custom Data layer
	match floor_type:
		"water":
			sound_list = wood_sounds # pq o pier fica em cima da água
		"grass":
			sound_list = grass_sounds
		"dirt", "earth":
			sound_list = dirt_sounds
		_:
			sound_list = grass_sounds # Default fallback

	if sound_list.is_empty() or not footsteps:
		return

	footsteps.stream = sound_list.pick_random()
	footsteps.pitch_scale = randf_range(0.9, 1.1)
	footsteps.play()
	
func _get_floor_type() -> String:
	if not terrain_layer:
		return ""
	
	# Position at the player's feet (offset by +5 on the Y-axis)
	var feet_pos := global_position + Vector2(0, 5)
	var local_pos := terrain_layer.to_local(feet_pos)
	var map_coords := terrain_layer.local_to_map(local_pos)
	
	var tile_data: TileData = terrain_layer.get_cell_tile_data(map_coords)
	if tile_data:
		var value = tile_data.get_custom_data("type")
		if value != null:
			return str(value).to_lower().strip_edges()
			
	return ""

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
