class_name PlayerController
extends CharacterBody2D

signal energy_changed(current: float, maximum: float)

@export_group("Energia e Movimento")
@export var max_energy: float = 100.0
@export var normal_speed: float = 120.0
@export var exhaust_speed: float = 20.0
@export var low_energy_threshold: float = 5.0
@export var walk_energy_cost_per_sec: float = 0.8
@export var default_tool_energy_cost: float = 3.0

@export_group("Áudio de Passos")
@export var grass_sounds: Array[AudioStream] = []
@export var dirt_sounds: Array[AudioStream] = []
@export var wood_sounds: Array[AudioStream] = []

enum Estado {
	LIVRE,
	ACAO,
	DESMAIADO
}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detector: RayCast2D = $RayCast2D
@onready var footsteps: AudioStreamPlayer2D = $AudioStreamPlayer2D
@onready var inventory: InventoryManager = $InventoryManager

const ALCANCE: float = 24.0
const TEMPO_DESMAIO: float = 1.5
const STEP_INTERVAL: float = 0.35

var current_energy: float = 100.0
var estado: Estado = Estado.LIVRE
var vel: float = 120.0
var dir: Vector2 = Vector2.DOWN
var pos_inicial: Vector2 = Vector2.ZERO
var terrain_layer: TileMapLayer = null
var _step_timer: float = 0.0

func _ready() -> void:
	add_to_group("player")
	pos_inicial = global_position
	current_energy = max_energy
	vel = normal_speed
	_atualizar_detector()
	terrain_layer = get_tree().current_scene.find_child("TerrainLayer", true, false) as TileMapLayer

func _physics_process(delta: float) -> void:
	if estado != Estado.LIVRE:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	# Velocidade cai para 20 se a energia estiver abaixo de 5
	vel = exhaust_speed if current_energy < low_energy_threshold else normal_speed

	var entrada: Vector2 = Input.get_vector(
		"move_left", "move_right", "move_up", "move_down"
	)

	if entrada != Vector2.ZERO:
		if entrada.x != 0 and entrada.y != 0:
			dir = Vector2(entrada.x * 2.0, entrada.y).normalized()
		else:
			dir = entrada

		velocity = dir * vel
		_atualizar_detector()
		animar("walk")
		
		# Gasta energia ao andar
		consume_energy(walk_energy_cost_per_sec * delta)
	else:
		velocity = Vector2.ZERO
		animar("idle")

	move_and_slide()
		
	if velocity.length() > 10.0:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_play_footstep_sound()
			_step_timer = STEP_INTERVAL
	else:
		_step_timer = 0.05
		if footsteps and footsteps.playing:
			footsteps.stop()

func consume_energy(amount: float) -> void:
	if amount <= 0.0:
		return
	current_energy = maxf(0.0, current_energy - amount)
	vel = exhaust_speed if current_energy < low_energy_threshold else normal_speed
	energy_changed.emit(current_energy, max_energy)
	
	if current_energy <= 0.0 and estado == Estado.LIVRE:
		desmaiar()

func restore_energy(amount: float) -> void:
	if amount <= 0.0:
		return
	current_energy = minf(max_energy, current_energy + amount)
	vel = exhaust_speed if current_energy < low_energy_threshold else normal_speed
	energy_changed.emit(current_energy, max_energy)

func _play_footstep_sound() -> void:
	var floor_type: String = _get_floor_type()
	var sound_list: Array[AudioStream] = []
	
	match floor_type:
		"water":
			sound_list = wood_sounds
		"grass":
			sound_list = grass_sounds
		"dirt", "earth":
			sound_list = dirt_sounds
		_:
			sound_list = grass_sounds

	if sound_list.is_empty() or not footsteps:
		return

	footsteps.stream = sound_list.pick_random()
	footsteps.pitch_scale = randf_range(0.9, 1.1)
	footsteps.play()
	
func _get_floor_type() -> String:
	if not terrain_layer:
		return ""
	
	var feet_pos: Vector2 = global_position + Vector2(0, 5)
	var local_pos: Vector2 = terrain_layer.to_local(feet_pos)
	var map_coords: Vector2i = terrain_layer.local_to_map(local_pos)
	
	var tile_data: TileData = terrain_layer.get_cell_tile_data(map_coords)
	if tile_data:
		var value: Variant = tile_data.get_custom_data("type")
		if value != null:
			return str(value).to_lower().strip_edges()
			
	return ""

func _atualizar_detector() -> void:
	if detector == null:
		return
	detector.target_position = dir * ALCANCE

const ALCANCE_FERRAMENTA: float = 36.0 # Raio em pixels ao redor do player onde o mouse alcança

func detectar_alvo() -> Dictionary:
	var mouse_pos: Vector2 = get_global_mouse_position()
	var vetor_para_mouse: Vector2 = mouse_pos - global_position
	var distancia: float = vetor_para_mouse.length()
	
	var pos_alvo: Vector2
	var delta_iso := Vector2(vetor_para_mouse.x * 0.5, vetor_para_mouse.y)
	var dentro_do_alcance: bool = delta_iso.length() <= 24.0
	
	if dentro_do_alcance:
		pos_alvo = mouse_pos
	else:
		pos_alvo = global_position + vetor_para_mouse.normalized() * ALCANCE_FERRAMENTA

	var alvo: Object = null
	if detector != null:
		detector.target_position = pos_alvo - global_position
		detector.force_raycast_update()

		if detector.is_colliding():
			alvo = detector.get_collider()
			pos_alvo = detector.get_collision_point()
	
	print ("[PlayerController] Alvo da interação: ", alvo)
	return {
		"alvo": alvo,
		"pos": pos_alvo,
		"dentro_do_alcance": dentro_do_alcance,
		"direcao": vetor_para_mouse.normalized() if distancia > 0.1 else dir
	}
	
func _unhandled_input(event: InputEvent) -> void:
	if estado != Estado.LIVRE:
		return

	if event.is_action_pressed("use_tool"):
		_usar_item_equipado()

	elif event.is_action_pressed("interact"):
		print ("[PlayerController] Tentando interagir")
		var info: Dictionary = detectar_alvo()
		var alvo: Object = info["alvo"]
		
		if alvo != null:
			_tentar_interagir(alvo)

func _usar_item_equipado() -> void:
	if inventory == null:
		return

	var item := inventory.get_equipped_item()
	if item == null:
		return
	
	var info: Dictionary = detectar_alvo()
	var alvo: Object = info["alvo"]
	var pos_alvo: Vector2 = info["pos"]
	var dentro_do_alcance: bool = info["dentro_do_alcance"]

	if item is ToolResource:
		dir = info["direcao"]
		
		var custo: float = float(item.energy_cost) if "energy_cost" in item else default_tool_energy_cost
		if current_energy < custo:
			return
		
		consume_energy(custo)
		animar(item.id)
		
		var delay_impacto: float = _get_duracao_animacao_acao(item.id) * 0.8
		if delay_impacto > 0.0:
			await get_tree().create_timer(delay_impacto).timeout

		var eh_regador = item.action_type == GameEnums.ToolActionType.WATERING_CAN

		if not eh_regador and alvo != null:
			if alvo.has_method("use_tool"):
				alvo.use_tool(item, self)
			elif alvo.get_parent() != null and alvo.get_parent().has_method("use_tool"):
				alvo.get_parent().use_tool(item, self)
		elif dentro_do_alcance and terrain_layer != null and terrain_layer.has_method("use_tool"):
			terrain_layer.use_tool(item, self, pos_alvo)

	elif item is ConsumableResource:
		if inventory.consume_selected_item(1):
			restore_energy(item.energy_restored)
			
	elif item is SeedResource:
		if dentro_do_alcance and terrain_layer != null:
			if terrain_layer.has_method("pode_plantar") and terrain_layer.pode_plantar(pos_alvo):
				var cell: Vector2i = terrain_layer.local_to_map(terrain_layer.to_local(pos_alvo))
				var crop := item.crop_data.crop_scene.instantiate() as CropEntity
				if crop == null:
					return
				crop.global_position = terrain_layer.to_global(terrain_layer.map_to_local(cell))
				terrain_layer.get_parent().add_child(crop)
				crop.setup(item.crop_data, cell, terrain_layer)
				
				inventory.remove_item(item, 1)
				dir = info["direcao"]

func _get_duracao_animacao_acao(nome: String) -> float:
	if sprite == null or sprite.sprite_frames == null:
		return 0.0

	var sufixo: String
	if absf(dir.y) > absf(dir.x):
		sufixo = "down" if dir.y > 0.0 else "up"
	elif absf(dir.x) > 0.01:
		sufixo = "side"
	else:
		sufixo = "down"

	var anim: String = nome + "_" + sufixo
	if not sprite.sprite_frames.has_animation(anim):
		return 0.0

	var frame_count: int = sprite.sprite_frames.get_frame_count(anim)
	var fps: float = sprite.sprite_frames.get_animation_speed(anim)
	var eff_fps: float = fps * absf(sprite.get_playing_speed())

	if frame_count <= 0 or eff_fps <= 0.0:
		return 0.0

	return float(frame_count) / eff_fps

func _tentar_interagir(alvo: Object) -> void:
	if alvo.has_method("interact"):
		alvo.interact(self)
		return
		
	if alvo is Node:
		for filho in alvo.get_children():
			if filho.has_method("interact"):
				filho.interact(self)
				return
		if alvo.get_parent() != null and alvo.get_parent().has_method("interact"):
			alvo.get_parent().interact(self)

func animar(nome: String) -> void:
	if sprite == null or sprite.sprite_frames == null or estado != Estado.LIVRE:
		return

	var movimento: bool = nome == "idle" or nome == "walk"
	var anim: String

	if nome == "desmaiar":
		anim = nome
	else:
		var sufixo: String
		var eh_diagonal: bool = movimento and absf(dir.x) > 0.25 and absf(dir.y) > 0.25

		if eh_diagonal:
			var diag_sufixo: String = "down_diag" if dir.y > 0.0 else "up_diag"
			if sprite.sprite_frames.has_animation(nome + "_" + diag_sufixo):
				sufixo = diag_sufixo
				sprite.flip_h = dir.x < 0.0
			else:
				sufixo = "down" if dir.y > 0.0 else "up"
				sprite.flip_h = false
		elif absf(dir.y) > absf(dir.x):
			sufixo = "down" if dir.y > 0.0 else "up"
			sprite.flip_h = false
		elif absf(dir.x) > 0.01:
			sufixo = "side"
			sprite.flip_h = dir.x < 0.0
		else:
			sufixo = "down"
			sprite.flip_h = false

		anim = nome + "_" + sufixo

	if not sprite.sprite_frames.has_animation(anim):
		push_warning("Animação não encontrada: " + anim)
		return

	if movimento:
		sprite.play(anim)
		return

	if sprite.sprite_frames.get_animation_loop(anim):
		push_error("Animação de ação com loop: " + anim)
		return

	estado = Estado.DESMAIADO if nome == "desmaiar" else Estado.ACAO
	velocity = Vector2.ZERO

	sprite.play(anim)
	await sprite.animation_finished

	if nome != "desmaiar":
		estado = Estado.LIVRE

func desmaiar() -> void:
	if estado != Estado.LIVRE:
		return

	await animar("desmaiar")

	if estado == Estado.DESMAIADO:
		await get_tree().create_timer(TEMPO_DESMAIO).timeout
		GameManager.advance_day(true)
		acordar()

func acordar() -> void:
	sprite.stop()
	global_position = pos_inicial
	velocity = Vector2.ZERO
	estado = Estado.LIVRE
	restore_energy(max_energy)

	dir = Vector2.DOWN
	_atualizar_detector()

	animar("idle")

func reset_for_new_day() -> void:
	estado = Estado.LIVRE
	velocity = Vector2.ZERO
	restore_energy(max_energy)
