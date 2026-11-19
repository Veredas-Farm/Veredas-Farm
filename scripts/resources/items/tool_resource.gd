class_name ToolResource
extends ItemResource

@export_group("Tool Config")
@export var action_type: GameEnums.ToolActionType = GameEnums.ToolActionType.NONE
@export var energy_cost: float = 2.0
@export_range(1, 5) var power_level: int = 1

func can_affect(required_tool: GameEnums.ToolActionType, min_power: int) -> bool:
	return action_type == required_tool and power_level >= min_power
