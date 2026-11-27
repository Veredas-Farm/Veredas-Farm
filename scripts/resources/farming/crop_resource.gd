class_name CropResource
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""

@export_group("Visual & Spritesheet")
@export var spritesheet: Texture2D
@export var hframes: int = 6
@export var sprite_position: Vector2 = Vector2.ZERO
@export var stage_frames: Dictionary[GameEnums.GrowthStage, int] = {
	GameEnums.GrowthStage.SEED: 0,
	GameEnums.GrowthStage.SPROUT: 1,
	GameEnums.GrowthStage.GROWING: 2,
	GameEnums.GrowthStage.MATURE: 3,
	GameEnums.GrowthStage.HARVESTABLE: 4,
	GameEnums.GrowthStage.WILTED: 5
}

@export_group("Growth Stages")
@export var days_per_stage: Dictionary[GameEnums.GrowthStage, int] = {
	GameEnums.GrowthStage.SEED: 1,
	GameEnums.GrowthStage.SPROUT: 2,
	GameEnums.GrowthStage.GROWING: 2,
	GameEnums.GrowthStage.MATURE: 1,
	GameEnums.GrowthStage.HARVESTABLE: 0
}

@export_group("Environmental Needs")
@export var daily_water_requirement: float = 1.0
@export var min_temperature: float = 10.0
@export var max_temperature: float = 40.0
@export var max_days_without_water: int = 2

@export_group("Harvest")
@export var is_perennial: bool = false
@export var harvest_tool: GameEnums.ToolActionType = GameEnums.ToolActionType.HAND
@export var harvest_outputs: Dictionary[ItemResource, int] = {}

func get_harvest_results() -> Dictionary[ItemResource, int]:
	return harvest_outputs.duplicate()

func get_growth_sequence() -> Array[GameEnums.GrowthStage]:
	var sequence: Array[GameEnums.GrowthStage] = []
	for stage: GameEnums.GrowthStage in days_per_stage.keys():
		if stage == GameEnums.GrowthStage.WILTED:
			continue
		if days_per_stage[stage] > 0 or stage == GameEnums.GrowthStage.HARVESTABLE:
			sequence.append(stage)
	sequence.sort()
	return sequence

func get_stage_duration(stage: GameEnums.GrowthStage) -> int:
	return days_per_stage.get(stage, 0)

func get_initial_stage() -> GameEnums.GrowthStage:
	var seq := get_growth_sequence()
	return GameEnums.GrowthStage.SEED if seq.is_empty() else seq[0]

func get_next_stage(current_stage: GameEnums.GrowthStage) -> GameEnums.GrowthStage:
	var seq := get_growth_sequence()
	var idx := seq.find(current_stage)
	if idx == -1 or idx + 1 >= seq.size():
		return current_stage
	return seq[idx + 1]

func get_regrow_stage(current_stage: GameEnums.GrowthStage) -> GameEnums.GrowthStage:
	var seq := get_growth_sequence()
	var idx := seq.find(current_stage)
	return get_initial_stage() if idx <= 0 else seq[idx - 1]

func get_total_growth_days() -> int:
	var total: int = 0
	for days: int in days_per_stage.values():
		if days > 0:
			total += days
	return total

func can_grow_today(current_temp: float, water_received: float) -> bool:
	return current_temp >= min_temperature and current_temp <= max_temperature and water_received >= daily_water_requirement
