class_name CropResource
extends ItemResource

@export_group("Growth Stages & Visuals")
@export var stage_textures: Dictionary[GameEnums.GrowthStage, Texture2D] = {}
@export var days_per_stage: Dictionary[GameEnums.GrowthStage, int] = {
	GameEnums.GrowthStage.SEED: 2,
	GameEnums.GrowthStage.SPROUT: 3,
	GameEnums.GrowthStage.GROWING: 3,
	GameEnums.GrowthStage.MATURE: 0,
	GameEnums.GrowthStage.HARVESTABLE: 0
}

@export_group("Environmental Needs")
@export var daily_water_requirement: float = 1.0
@export var min_temperature: float = 10.0
@export var max_temperature: float = 40.0
@export var max_days_without_water: int = 2

@export_group("Harvest")
@export var is_perennial: bool = false
@export var harvest_tool: GameEnums.ToolActionType = GameEnums.ToolActionType.NONE
@export var self_harvest_yield: int = 0
@export var harvest_outputs: Dictionary[ItemResource, int] = {}

func get_harvest_results() -> Dictionary[ItemResource, int]:
	var results: Dictionary[ItemResource, int] = harvest_outputs.duplicate()
	if self_harvest_yield > 0:
		var self_item := self as ItemResource
		results[self_item] = results.get(self_item, 0) + self_harvest_yield
	return results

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
	if seq.is_empty():
		return GameEnums.GrowthStage.SEED
	return seq[0]

func get_next_stage(current_stage: GameEnums.GrowthStage) -> GameEnums.GrowthStage:
	var seq := get_growth_sequence()
	var idx := seq.find(current_stage)
	if idx == -1 or idx + 1 >= seq.size():
		return current_stage
	return seq[idx + 1]

func get_regrow_stage(current_stage: GameEnums.GrowthStage) -> GameEnums.GrowthStage:
	var seq := get_growth_sequence()
	var idx := seq.find(current_stage)
	if idx <= 0:
		return get_initial_stage()
	return seq[idx - 1]

func get_total_growth_days() -> int:
	var total: int = 0
	for days: int in days_per_stage.values():
		if days > 0:
			total += days
	return total

func can_grow_today(current_temp: float, water_received: float) -> bool:
	return current_temp >= min_temperature and current_temp <= max_temperature and water_received >= daily_water_requirement
