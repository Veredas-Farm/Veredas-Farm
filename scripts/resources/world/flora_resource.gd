class_name FloraResource
extends WorldNodeResource

@export_group("Seasonal Stages")
@export var stage_by_month: Dictionary[GameEnums.Month, GameEnums.FloraStage] = {
	GameEnums.Month.MONTH_1: GameEnums.FloraStage.DEFAULT,
	GameEnums.Month.MONTH_2: GameEnums.FloraStage.FLOWERING,
	GameEnums.Month.MONTH_3: GameEnums.FloraStage.GREEN_FRUIT,
	GameEnums.Month.MONTH_4: GameEnums.FloraStage.FRUIT,
	GameEnums.Month.MONTH_5: GameEnums.FloraStage.DRY,
	GameEnums.Month.MONTH_6: GameEnums.FloraStage.SPROUTING,
}

@export_group("Passive Ground Drops")
@export var drop_item: ItemResource = null
@export var drop_stage: GameEnums.FloraStage = GameEnums.FloraStage.FRUIT
@export_range(0.0, 1.0, 0.01) var drop_chance_per_day: float = 0.35
@export var drop_radius_min: float = 15.0
@export var drop_radius_max: float = 40.0
@export var max_drops_around: int = 3
