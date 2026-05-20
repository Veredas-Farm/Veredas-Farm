extends CharacterBody2D

@onready var _animated_sprite = $"AnimatedSprite2D"
@onready var _tilemap = $"../BaseInicial"
@onready var _inventario = $"../HUD/InventoryUI"

const vel = 40.0

var ultima_direcao = Vector2.DOWN
var energy: int = 1000
var is_using_tool: bool = false

func _physics_process(_delta: float) -> void:
	if is_using_tool:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	var direcao = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	if direcao:
		velocity = direcao * vel
		ultima_direcao = direcao
		
		if direcao.y > 0:
			_animated_sprite.play("walk_down")
		elif direcao.y < 0:
			_animated_sprite.play("walk_up")
		elif direcao.x != 0:
			_animated_sprite.play("walk_side")
			_animated_sprite.flip_h = direcao.x < 0
	else:
		velocity = velocity.move_toward(Vector2.ZERO, vel)
		
		if ultima_direcao.y > 0:
			_animated_sprite.play("idle_down")
		elif ultima_direcao.y < 0:
			_animated_sprite.play("idle_up")
		elif ultima_direcao.x != 0:
			_animated_sprite.play("idle_side")
			_animated_sprite.flip_h = ultima_direcao.x < 0

	move_and_slide()

func _unhandled_input(_event: InputEvent) -> void:
	if Input.is_action_just_pressed("usarItem") and not is_using_tool:
		usar()
		
	# if apertar tecla de abrir menu etc etc

func usar() -> void:
	if not _inventario or not _tilemap: return
	
	var item_name = _inventario.get_active_item_name()
	if item_name == "": return
	
	var posicao_frente = global_position + (ultima_direcao * 12)
	var coordenada_grid = _tilemap.local_to_map(_tilemap.to_local(posicao_frente))
	
	var direcao_texto = "_down"
	if ultima_direcao.y < 0: direcao_texto = "_up"
	elif ultima_direcao.x != 0: direcao_texto = "_side"
	
	var sucesso = await ActionManager.execute_action(item_name, _tilemap, coordenada_grid, self, direcao_texto)
	
	if sucesso and direcao_texto == "_side":
		_animated_sprite.flip_h = ultima_direcao.x < 0
