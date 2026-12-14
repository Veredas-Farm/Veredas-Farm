class_name WorldNodeEntity
extends Node2D

@export var node_id: StringName = &""
var node_data: WorldNodeResource
var current_hp: float = 100.0
const DRESTROYED_ITEM_SCENE: PackedScene = preload("res://scenes/itens/item_coletavel.tscn")

func _ready() -> void:
	add_to_group("world_nodes")
	node_data = ResourceRegistry.get_world_node(node_id)
	if node_data:
		current_hp = node_data.max_hp

func use_tool(item: Resource, _player: Node = null) -> void:
	print("[WorldNodeEntity] node_id: ", node_id, " | node_data: ", ResourceRegistry.get_world_node(node_id))

	if not (item is ToolResource):
		return

	var tool_res := item as ToolResource
	var power: int = int(tool_res.power_level) if "power_level" in tool_res else 5

	take_damage(tool_res.action_type, power)

func take_damage(tool: GameEnums.ToolActionType, power: int) -> void:
	if not node_data or not node_data.is_destructible:
		return
	if node_data.required_tool != GameEnums.ToolActionType.HAND and tool != node_data.required_tool:
		return
	if power < node_data.min_tool_power:
		return

	current_hp = maxf(0.0, current_hp - power)
	_on_hit()
	if current_hp <= 0.0:
		_destroy_and_drop_loot()

func _on_hit() -> void:
	var tween := create_tween()
	modulate = Color(1.5, 1.5, 1.5, 1.0)
	tween.tween_property(self, "modulate", Color.WHITE, 0.08)

func _destroy_and_drop_loot() -> void:
	if node_data == null or node_data.destroy_loot == null or DRESTROYED_ITEM_SCENE == null:
		return
		
	var container := _get_foraging_container()
	if container == null:
		return

	for item_res: ItemResource in node_data.destroy_loot.keys():
		if item_res == null:
			continue
		var amount: int = node_data.destroy_loot[item_res]
		var drop := DRESTROYED_ITEM_SCENE.instantiate() as DroppedItem
		if drop == null:
			continue

		var angle := randf() * TAU
		var dist := randf_range(0.0, 5.0)
		drop.global_position = global_position + Vector2(cos(angle), sin(angle)) #* 1dist
		drop.setup(item_res, amount)
		container.add_child(drop)	
	
	queue_free()

func _get_foraging_container() -> Node:
	var container := get_tree().get_first_node_in_group("foraging_container")
	if container != null:
		return container
	if get_tree().current_scene != null:
		container = get_tree().current_scene.find_child("Foraging", true, false)
		if container != null:
			return container
	return get_parent()

func to_save_data() -> Dictionary:
	return {
		"id": String(node_data.id) if node_data else String(node_id),
		"x": global_position.x,
		"y": global_position.y,
		"hp": current_hp
	}

func load_save_data(data: Dictionary) -> void:
	global_position = Vector2(data.get("x", 0.0), data.get("y", 0.0))
	if not node_data and node_id != &"":
		node_data = ResourceRegistry.get_world_node(node_id)
	current_hp = data.get("hp", node_data.max_hp if node_data else 100.0)
	if current_hp <= 0.0 and node_data and node_data.is_destructible:
		queue_free()
