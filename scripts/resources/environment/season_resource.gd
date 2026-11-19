class_name SeasonResource
extends Resource

@export_group("Season Settings")
@export var base_high_temperature: float = 40.0
@export var base_low_temperature: float = 20.0
@export var season_type: GameEnums.SeasonType = GameEnums.SeasonType.DRY
@export var possible_weathers: Dictionary[WeatherEventResource, float] = {}


func pick_weighted_weather() -> WeatherEventResource:
	if possible_weathers.is_empty():
		return null

	var total_weight: float = 0.0
	for weather: WeatherEventResource in possible_weathers.keys():
		var weight: float = possible_weathers[weather]
		if weather != null and weight > 0.0:
			total_weight += weight

	if total_weight <= 0.0:
		return possible_weathers.keys()[0]

	var roll: float = randf() * total_weight
	var cumulative_weight: float = 0.0

	for weather: WeatherEventResource in possible_weathers.keys():
		var weight: float = possible_weathers[weather]
		if weather == null or weight <= 0.0:
			continue
		cumulative_weight += weight
		if roll <= cumulative_weight:
			return weather

	return possible_weathers.keys().back()
