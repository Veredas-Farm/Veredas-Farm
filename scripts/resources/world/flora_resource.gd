class_name FloraResource
extends WorldNodeResource

@export_group("Seasonal Stages")
@export var stage_by_month: Dictionary[int, int] = {}

@export_group("Passive Ground Drops")
@export var drop_item: ItemResource = null
@export var drop_stage: int = 4
@export_range(0.0, 1.0, 0.01) var drop_chance_per_day: float = 0.25
@export var drop_radius_min: float = 20.0
@export var drop_radius_max: float = 48.0
@export var max_drops_around: int = 3
