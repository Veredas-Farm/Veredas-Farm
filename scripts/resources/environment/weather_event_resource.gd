class_name WeatherEventResource
extends Resource

@export_group("Identification")
@export var id: StringName = ""
@export var display_name: String = ""
@export var weather_type: GameEnums.WeatherEventType = GameEnums.WeatherEventType.CLEAR_SKY

@export_group("Duration & Modifiers")
@export var min_duration_days: int = 1
@export var max_duration_days: int = 2
@export var temperature_modifier: float = 0.0
@export var soil_moisture_modifier: float = 0.0
@export var crop_growth_modifier: float = 1.0

func roll_duration() -> int:
	return randi_range(min_duration_days, max_duration_days)
	
func is_rainy() -> bool:
	return soil_moisture_modifier > 0.0
