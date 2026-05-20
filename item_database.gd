extends Node

enum ActionType { TILE_ALTER }

const DATA = {
	"hoe": {
		"action_type": ActionType.TILE_ALTER,
		"prefix": "hoe",
		"input_tile": Vector2i(5, 3),   # Grama
		"output_tile": Vector2i(3, 2),  # Terra Seca
		"energy_cost": 10
	},
	"watering_can": {
		"action_type": ActionType.TILE_ALTER,
		"prefix": "watering_can",
		"input_tile": Vector2i(3, 2),   # Terra Seca
		"output_tile": Vector2i(10, 1),  # Terra Molhada
		"energy_cost": 2
	},
	"knife": {
		"action_type": ActionType.TILE_ALTER,
		"prefix": "knife",
		"input_tile": Vector2i(3,3),     # Mato
		"output_tile": Vector2i(5, 3),   # Grama
		"energy_cost": 2
	}
}
