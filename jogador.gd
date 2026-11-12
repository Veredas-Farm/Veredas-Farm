extends CharacterBody2D

@onready var _animated_sprite = $"AnimatedSprite2D"
#@onready var _tilemap = get_node_or_null("../BaseInicial")

const VEL_NORMAL = 45.0
const VEL_EXAUSTO = 20.0

var ultima_direcao = Vector2.DOWN

func _physics_process(delta: float) -> void:
	var direcao = Input.get_vector("ui_A", "ui_D", "ui_W", "ui_S")
	var vel_atual = VEL_NORMAL
	if DadosJogo.instancia != null and DadosJogo.instancia.energia <= 0.5:
		vel_atual = VEL_EXAUSTO
	
	if direcao != Vector2.ZERO:
		var iso_x = direcao.x - direcao.y
		var iso_y = (direcao.x + direcao.y) * 0.5
		
		var screen_direction = Vector2(iso_x, iso_y).normalized()
		velocity = screen_direction * vel_atual
		ultima_direcao = direcao
		
		# Consome uma fração leve de energia ao caminhar (A.3.1)
		if DadosJogo.instancia != null and DadosJogo.instancia.energia > 0.0:
			DadosJogo.instancia.consumir_energia(delta * 0.35)
		
		if direcao.y > 0:
			_animated_sprite.play("walk_down")
		elif direcao.y < 0:
			_animated_sprite.play("walk_up")
		elif direcao.x != 0:
			_animated_sprite.play("walk_side")
			_animated_sprite.flip_h = direcao.x < 0
	else:
		velocity = velocity.move_toward(Vector2.ZERO, vel_atual)
		
		if ultima_direcao.y > 0:
			_animated_sprite.play("idle_down")
		elif ultima_direcao.y < 0:
			_animated_sprite.play("idle_up")
		elif ultima_direcao.x != 0:
			_animated_sprite.play("idle_side")
			_animated_sprite.flip_h = ultima_direcao.x < 0

	move_and_slide()
