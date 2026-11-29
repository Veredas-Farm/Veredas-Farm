class_name FloraEntity
extends WorldNodeEntity

const DROPPED_ITEM_SCENE: PackedScene = preload("res://scenes/itens/item_coletavel.tscn")
const MAX_NEARBY_FRUITS: int = 3

@export var stage_animations: Array[StringName] = [&"default", &"flowering", &"green_fruit", &"fruit", &"dry", &"sprouting"]

var current_stage: int = 1

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	super._ready()
	add_to_group("flora")
	_update_visual()

func _get_flora_data() -> FloraResource:
	return node_data as FloraResource

func _get_foraging_container() -> Node:
	var container := get_tree().get_first_node_in_group("foraging_container")
	if container != null:
		return container
	if get_tree().current_scene != null:
		container = get_tree().current_scene.find_child("Foraging", true, false)
		if container != null:
			return container
	return get_parent()

func update_season_stage(current_month: int) -> void:
	var flora_data := _get_flora_data()
	if flora_data and not flora_data.stage_by_month.is_empty():
		current_stage = flora_data.stage_by_month.get(current_month, 1)
	else:
		current_stage = 1
	_update_visual()

func new_day(current_month: int) -> void:
	update_season_stage(current_month)
	
	var flora_data := _get_flora_data()
	if flora_data and flora_data.drop_item != null and current_stage == flora_data.drop_stage:
		if randf() <= flora_data.drop_chance_per_day:
			_try_drop_fruit()

func _try_drop_fruit() -> void:
	var flora_data := _get_flora_data()
	if flora_data == null or flora_data.drop_item == null or DROPPED_ITEM_SCENE == null:
		return

	var container := _get_foraging_container()
	if container == null:
		return

	if _count_nearby_same_fruits(container, flora_data.drop_item) >= MAX_NEARBY_FRUITS:
		return

	var drop := DROPPED_ITEM_SCENE.instantiate() as DroppedItem
	if drop == null:
		return

	var angle := randf() * TAU
	var dist := randf_range(18.0, 42.0)
	var drop_pos := global_position + Vector2(cos(angle), sin(angle)) * dist

	drop.global_position = drop_pos
	drop.setup(flora_data.drop_item, 1)
	
	container.add_child(drop)

func _count_nearby_same_fruits(container: Node, target_item: ItemResource) -> int:
	var count := 0
	for child in container.get_children():
		if child is DroppedItem and child.item_data == target_item:
			if child.global_position.distance_to(global_position) <= 64.0:
				count += 1
	return count

func _update_visual() -> void:
	if not sprite or not sprite.sprite_frames or stage_animations.is_empty():
		return
	var index := clampi(current_stage - 1, 0, stage_animations.size() - 1)
	var anim_name: StringName = stage_animations[index]
	if sprite.sprite_frames.has_animation(anim_name):
		sprite.play(anim_name)
	elif sprite.sprite_frames.has_animation(&"default"):
		sprite.play(&"default")

func to_save_data() -> Dictionary:
	var data := super.to_save_data()
	data["scene"] = scene_file_path
	data["stage"] = current_stage
	return data

func load_save_data(data: Dictionary) -> void:
	super.load_save_data(data)
	current_stage = data.get("stage", 1)
	_update_visual()
