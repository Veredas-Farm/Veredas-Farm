class_name WeatherSystem
extends Node

signal weather_changed(new_weather: WeatherEventResource)

@export var default_weather: WeatherEventResource

var active_weather: WeatherEventResource = null
var _remaining_weather_days: int = 0
var _current_season: SeasonResource = null

func roll_daily_weather(season: SeasonResource) -> void:
	_current_season = season
	
	if active_weather != null and _remaining_weather_days > 1:
		_remaining_weather_days -= 1
		_apply_environmental_effects()
		return

	if season != null:
		var picked := season.pick_weighted_weather()
		active_weather = picked if picked != null else default_weather
	else:
		active_weather = default_weather

	_remaining_weather_days = active_weather.roll_duration() if active_weather != null else 1
	weather_changed.emit(active_weather)
	_apply_environmental_effects()

func get_current_temperature() -> float:
	var base_temp := 25.0
	if _current_season != null:
		base_temp = (_current_season.base_high_temperature + _current_season.base_low_temperature) * 0.5
		
	var modifier := active_weather.temperature_modifier if active_weather != null else 0.0
	return base_temp + modifier

func is_raining() -> bool:
	return active_weather != null and active_weather.is_rainy()

func _apply_environmental_effects() -> void:
	if is_raining():
		get_tree().call_group("farming_soil", "water_all_tilled_soil")

func to_save_data() -> Dictionary:
	return {
		"weather_id": String(active_weather.id) if active_weather != null else "",
		"remaining_days": _remaining_weather_days
	}

func load_save_data(data: Dictionary, season: SeasonResource) -> void:
	_current_season = season
	var weather_id := StringName(data.get("weather_id", ""))
	_remaining_weather_days = data.get("remaining_days", 0)
	
	if weather_id != &"" and ResourceRegistry.has_method("get_weather_event"):
		active_weather = ResourceRegistry.get_weather_event(weather_id)
	else:
		active_weather = default_weather
		
	weather_changed.emit(active_weather)
