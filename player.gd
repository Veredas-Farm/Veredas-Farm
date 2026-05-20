extends CharacterBody2D

@onready var _animated_sprite = $"AnimatedSprite2D"
@onready var _tilemap = $"../BaseInicial"
@onready var _inventory = $"../HUD/InventoryUI"

const SPEED = 40.0

var last_direction = Vector2.DOWN
var energy: int = 1000
var is_using_tool: bool = false

func _physics_process(_delta: float) -> void:
	if is_using_tool:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	var dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	if dir:
		velocity = dir * SPEED
		last_direction = dir
		
		if dir.y > 0:
			_animated_sprite.play("walk_down")
		elif dir.y < 0:
			_animated_sprite.play("walk_up")
		elif dir.x != 0:
			_animated_sprite.play("walk_side")
			_animated_sprite.flip_h = dir.x < 0
	else:
		velocity = velocity.move_toward(Vector2.ZERO, SPEED)
		
		if last_direction.y > 0:
			_animated_sprite.play("idle_down")
		elif last_direction.y < 0:
			_animated_sprite.play("idle_up")
		elif last_direction.x != 0:
			_animated_sprite.play("idle_side")
			_animated_sprite.flip_h = last_direction.x < 0

	move_and_slide()

func _unhandled_input(_event: InputEvent) -> void:
	if Input.is_action_just_pressed("usarItem") and not is_using_tool:
		use()
		
	# if apertar tecla de abrir menu etc etc

func use() -> void:
	if not _inventory or not _tilemap: return
	
	var item_name = _inventory.get_active_item_name()
	if item_name == "": return
	
	var front_position = global_position + (last_direction * 12)
	var grid_coordinate = _tilemap.local_to_map(_tilemap.to_local(front_position))
	
	var dir_text = "_down"
	if last_direction.y < 0: dir_text = "_up"
	elif last_direction.x != 0: dir_text = "_side"
	
	var success = await ActionManager.execute_action(item_name, _tilemap, grid_coordinate, self, dir_text)
	
	if success and dir_text == "_side":
		_animated_sprite.flip_h = last_direction.x < 0
