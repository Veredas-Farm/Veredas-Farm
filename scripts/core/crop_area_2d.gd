extends Area2D

@onready var crop_entity: CropEntity = get_parent() as CropEntity

func interact(player: PlayerController) -> void:
	if crop_entity != null:
		crop_entity.interact(player)

func use_tool(tool: ToolResource, player: PlayerController) -> void:
	if crop_entity != null:
		crop_entity.use_tool(tool, player)
