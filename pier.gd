extends Area2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if  body.name == "Player":
		body.set_collision_mask_value(2, false)

func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		body.set_collision_mask_value(2, true)
