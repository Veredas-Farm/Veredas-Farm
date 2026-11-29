class_name WorldNodeEntity
extends Node2D

@export var node_id: StringName = &""
var node_data: WorldNodeResource
var current_hp: float = 100.0

func _ready() -> void:
	add_to_group("world_nodes")
	node_data = ResourceRegistry.get_world_node(node_id)
	if node_data:
		current_hp = node_data.max_hp

func take_damage(amount: float, tool: GameEnums.ToolActionType, power: int) -> void:
	if not node_data or not node_data.is_destructible:
		return
	if node_data.required_tool != GameEnums.ToolActionType.HAND and tool != node_data.required_tool:
		return
	if power < node_data.min_tool_power:
		return

	current_hp -= amount
	if current_hp <= 0.0:
		_destroy_and_drop_loot()

func _destroy_and_drop_loot() -> void:
	queue_free()

func to_save_data() -> Dictionary:
	return {
		"id": String(node_data.id) if node_data else "",
		"x": global_position.x,
		"y": global_position.y,
		"hp": current_hp
	}

func load_save_data(data: Dictionary) -> void:
	global_position = Vector2(data.get("x", 0.0), data.get("y", 0.0))
	current_hp = data.get("hp", node_data.max_hp if node_data else 100.0)
