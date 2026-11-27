class_name WorldNodeResource
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export var scene: PackedScene

@export_group("Destruction & Drops")
@export var is_destructible: bool = true
@export var max_hp: float = 100.0
@export var required_tool: GameEnums.ToolActionType
@export var min_tool_power: int = 1
@export var destroy_loot: Dictionary[ItemResource, int] = {}

@export_group("Procedural Spawn")
@export var spawns_in_cluster: bool = false
@export var spawn_count: int = 15
@export var items_per_cluster: int = 8
