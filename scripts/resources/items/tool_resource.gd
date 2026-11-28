class_name ToolResource
extends ItemResource

@export var action_type: GameEnums.ToolActionType
@export var energy_cost: float = 2.0
@export_range(1, 5) var power_level: int = 1

func _init() -> void:
	max_stack = 1
	base_buy_price = 0.0
	base_sell_price = 0.0

func can_affect(required_tool: GameEnums.ToolActionType, min_power: int) -> bool:
	return action_type == required_tool and power_level >= min_power
