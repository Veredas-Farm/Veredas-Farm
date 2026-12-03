class_name TrailerEntity
extends Node2D

enum TrailerState {
	AWAY,
	ARRIVING,
	PARKED,
	DEPARTING
}

@export var speed: float = 95.0
@export var arrival_hour: int = 8
@export var departure_hour: int = 17

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_front: CollisionPolygon2D = $TrailerBody/CollisionFront
@onready var collision_back: CollisionPolygon2D = $TrailerBody/CollisionBack
@onready var player_detector: Area2D = $PlayerDetector
@onready var detector_front: CollisionShape2D = $PlayerDetector/DetectorFront
@onready var detector_back: CollisionShape2D = $PlayerDetector/DetectorBack

var current_state: TrailerState = TrailerState.AWAY
var _path_follow: PathFollow2D
var _last_pos_y: float = 0.0
var _arrived_today: bool = false
var _departed_today: bool = false
var _last_logged_hour: int = -1
var _is_blocked_by_player: bool = false

func _ready() -> void:
	_path_follow = get_parent() as PathFollow2D
	if _path_follow != null:
		_path_follow.loop = false
		_path_follow.rotates = false
		_path_follow.progress_ratio = 0.0
	else:
		push_warning("[TrailerEntity] ERROR: Parent node is not a PathFollow2D!")
	
	if sprite == null:
		push_warning("[TrailerEntity] ERROR: Child $AnimatedSprite2D not found!")
	
	if player_detector != null:
		player_detector.body_entered.connect(_on_detector_body_entered)
		player_detector.body_exited.connect(_on_detector_body_exited)
	
	visible = false
	_update_collision_shape(&"")
	_update_detector_shape(&"")
	_last_pos_y = global_position.y
	
	if GameManager != null and GameManager.has_signal("day_passed"):
		GameManager.day_passed.connect(_on_day_passed)
	
	call_deferred("_connect_time_cycle")

func _connect_time_cycle() -> void:
	var time_cycle := _get_time_cycle()
	if time_cycle != null:
		if not time_cycle.hora_passou.is_connected(_on_hour_passed):
			time_cycle.hora_passou.connect(_on_hour_passed)
		_evaluate_schedule(time_cycle.hora_atual)
	else:
		push_warning("[TrailerEntity] ERROR: CicloDiaNoite not found!")

func _get_time_cycle() -> CicloDiaNoite:
	if CicloDiaNoite.instancia != null:
		return CicloDiaNoite.instancia
	if GameManager != null and is_instance_valid(GameManager.time_manager):
		return GameManager.time_manager
	return null

func _process(delta: float) -> void:
	var time_cycle := _get_time_cycle()
	if time_cycle != null:
		_evaluate_schedule(time_cycle.hora_atual)
	_process_movement(delta)

func _on_hour_passed(new_hour: int) -> void:
	_evaluate_schedule(new_hour)

func _evaluate_schedule(current_hour: int) -> void:
	if current_hour != _last_logged_hour:
		_last_logged_hour = current_hour
	
	if current_hour >= arrival_hour and current_hour < departure_hour and not _arrived_today:
		start_arrival()
	elif current_hour >= departure_hour and not _departed_today and current_state != TrailerState.AWAY:
		start_departure()

func start_arrival() -> void:
	_arrived_today = true
	_is_blocked_by_player = false
	current_state = TrailerState.ARRIVING
	visible = true
	if _path_follow != null:
		_path_follow.progress_ratio = 0.0
	_last_pos_y = global_position.y
	if sprite != null:
		_update_collision_shape(sprite.animation)
		_update_detector_shape(sprite.animation)
	_refresh_player_block_state()

func start_departure() -> void:
	_departed_today = true
	_is_blocked_by_player = false
	current_state = TrailerState.DEPARTING
	visible = true
	_last_pos_y = global_position.y
	if sprite != null:
		_update_detector_shape(sprite.animation)
	_refresh_player_block_state()

func _process_movement(delta: float) -> void:
	if _path_follow == null:
		return
	
	match current_state:
		TrailerState.ARRIVING:
			if _is_blocked_by_player:
				_pause_for_obstacle()
				return
			
			_path_follow.progress += speed * delta
			_update_movement_animation(true)
			
			if _path_follow.progress_ratio >= 1.0:
				_path_follow.progress_ratio = 1.0
				current_state = TrailerState.PARKED
				_update_movement_animation(false)
				_update_detector_shape(&"")
		
		TrailerState.DEPARTING:
			if _is_blocked_by_player:
				_pause_for_obstacle()
				return
			
			_path_follow.progress -= speed * delta
			_update_movement_animation(true)
			
			if _path_follow.progress_ratio <= 0.0:
				_path_follow.progress_ratio = 0.0
				current_state = TrailerState.AWAY
				visible = false
				_update_collision_shape(&"")
				_update_detector_shape(&"")

func _pause_for_obstacle() -> void:
	_last_pos_y = global_position.y
	if sprite != null and sprite.is_playing():
		sprite.pause()

func _update_movement_animation(is_moving: bool) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	
	if is_moving:
		var delta_y: float = global_position.y - _last_pos_y
		_last_pos_y = global_position.y
		
		if absf(delta_y) > 0.05:
			var target_anim: StringName = &"back" if delta_y > 0.0 else &"front"
			if sprite.sprite_frames.has_animation(target_anim) and sprite.animation != target_anim:
				sprite.animation = target_anim
				_update_collision_shape(target_anim)
				_update_detector_shape(target_anim)
		
		if not sprite.is_playing():
			sprite.play()
	else:
		if sprite.sprite_frames.has_animation(&"idle"):
			if sprite.animation != &"idle" or not sprite.is_playing():
				sprite.play(&"idle")
			_update_collision_shape(&"idle")
		else:
			sprite.stop()
			sprite.frame = 0
			_update_collision_shape(sprite.animation)

func _update_collision_shape(anim_name: StringName) -> void:
	var is_away: bool = (current_state == TrailerState.AWAY)
	var use_front: bool = (anim_name == &"front" or anim_name == &"idle")
	if collision_front != null:
		collision_front.set_deferred("disabled", is_away or not use_front)
	if collision_back != null:
		collision_back.set_deferred("disabled", is_away or anim_name != &"back")

func _update_detector_shape(anim_name: StringName) -> void:
	var is_moving_state: bool = (current_state == TrailerState.ARRIVING or current_state == TrailerState.DEPARTING)
	if detector_front != null:
		detector_front.set_deferred("disabled", not is_moving_state or anim_name != &"front")
	if detector_back != null:
		detector_back.set_deferred("disabled", not is_moving_state or anim_name != &"back")

func _on_detector_body_entered(body: Node2D) -> void:
	if _is_player_node(body):
		_is_blocked_by_player = true

func _on_detector_body_exited(_body: Node2D) -> void:
	_refresh_player_block_state()

func _refresh_player_block_state() -> void:
	if player_detector == null:
		_is_blocked_by_player = false
		return
	for body in player_detector.get_overlapping_bodies():
		if _is_player_node(body):
			_is_blocked_by_player = true
			return
	_is_blocked_by_player = false

func _is_player_node(body: Node2D) -> bool:
	return body is PlayerController or body.is_in_group("player") or body.name == "Player"

func _on_day_passed(_day: int, _month: int, _season: GameEnums.SeasonType) -> void:
	_arrived_today = false
	_departed_today = false
	_is_blocked_by_player = false
	_last_logged_hour = -1
	current_state = TrailerState.AWAY
	visible = false
	_update_collision_shape(&"")
	_update_detector_shape(&"")
	if _path_follow != null:
		_path_follow.progress_ratio = 0.0
