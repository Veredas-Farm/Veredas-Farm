extends CharacterBody2D

@onready var _animated_sprite = $"AnimatedSprite2D"
@onready var _tilemap = $"../BaseInicial"

const vel = 40.0

var last_dir = Vector2.DOWN

func _physics_process(_delta: float) -> void:
	var input_dir = Input.get_vector("ui_A", "ui_D", "ui_W", "ui_S")
	
	if input_dir != Vector2.ZERO:
		var iso_x = input_dir.x - input_dir.y
		var iso_y = (input_dir.x + input_dir.y) * 0.5
		
		var screen_direction = Vector2(iso_x, iso_y).normalized()
		velocity = screen_direction * vel
		last_dir = input_dir
		
		if input_dir.y > 0:
			_animated_sprite.play("walk_down")
		elif input_dir.y < 0:
			_animated_sprite.play("walk_up")
		elif input_dir.x != 0:
			_animated_sprite.play("walk_side")
			_animated_sprite.flip_h = input_dir.x < 0
	else:
		velocity = velocity.move_toward(Vector2.ZERO, vel)
		
		if last_dir.y > 0:
			_animated_sprite.play("idle_down")
		elif last_dir.y < 0:
			_animated_sprite.play("idle_up")
		elif last_dir.x != 0:
			_animated_sprite.play("idle_side")
			_animated_sprite.flip_h = last_dir.x < 0

	move_and_slide()