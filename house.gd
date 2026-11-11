extends StaticBody2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var opacity_area: Area2D = $OpacityArea

@export var hidden_alpha: float = 0.4 
@export var fade_duration: float = 0.2

var tween: Tween

func _ready() -> void:
	# Conecta os sinais de entrada e saída da área
	opacity_area.body_entered.connect(_on_body_entered)
	opacity_area.body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		_set_opacity(hidden_alpha)

func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		_set_opacity(1.0)

func _set_opacity(target_alpha: float) -> void:
	if tween:
		tween.kill()
	
	tween = create_tween()
	tween.tween_property(sprite, "modulate:a", target_alpha, fade_duration)
