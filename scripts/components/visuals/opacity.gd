class_name OpacityArea
extends Area2D

@export var target_sprite: CanvasItem
@export_range(0.0, 1.0, 0.05) var hidden_alpha: float = 0.7
@export var fade_duration: float = 0.2

var _tween: Tween

func _ready() -> void:
	# Se não foi atribuído manualmente no Inspetor, tenta buscar o Sprite2D do nó pai
	if target_sprite == null and get_parent() != null:
		target_sprite = get_parent().get_node_or_null("Sprite2D") as CanvasItem
		if target_sprite == null:
			target_sprite = get_parent().get_node_or_null("AnimatedSprite2D") as CanvasItem

	if target_sprite == null:
		push_warning("OpacityArea (%s): Nenhum 'target_sprite' atribuído ou encontrado no nó pai '%s'." % [name, get_parent().name if get_parent() else "null"])
		return

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D or body.is_in_group("player"):
		set_opacity(hidden_alpha)

func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D or body.is_in_group("player"):
		set_opacity(1.0)

func set_opacity(target_alpha: float) -> void:
	if target_sprite == null:
		push_error("OpacityArea (%s): Tentativa de alterar opacidade com 'target_sprite' nulo." % name)
		return

	if _tween != null and _tween.is_valid():
		_tween.kill()

	_tween = create_tween()
	_tween.tween_property(target_sprite, "modulate:a", target_alpha, fade_duration)
