class_name FloraEntity
extends WorldNodeEntity

@export var stage_animations: Array[StringName] = [&"default", &"flowering", &"green_fruit", &"fruit"]

var current_stage: int = 1

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	super._ready()
	add_to_group("flora")
	_update_visual()

func _get_flora_data() -> FloraResource:
	return node_data as FloraResource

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
	# Ainda não implementado
	pass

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
