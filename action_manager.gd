extends Node

func execute_action(item_name: String, map: TileMapLayer, grid_position: Vector2i, player, dir: String) -> bool:
	if not ItemDatabase.DATA.has(item_name):
		print ("Não foi encontrado na database o item: ", item_name)
		return false
		
	var info = ItemDatabase.DATA[item_name]
	
	match info["action_type"]:
		ItemDatabase.ActionType.TILE_ALTER:
			return await _on_alter_soil(info, map, grid_position, player, dir)
	
	print ("Sem implementação para este tipo de item")
	return false

func _on_alter_soil(info: Dictionary, map: TileMapLayer, grid_position: Vector2i, player, dir: String) -> bool:
	if player.energy < info["energy_cost"]:
		return false
		
	var current_tile = map.get_cell_atlas_coords(grid_position)
	player.energy -= info["energy_cost"]
	player._animated_sprite.play(info["prefix"] + dir)
	await _lock_player(player)
	if current_tile == info["input_tile"]:
		map.set_cell(grid_position, 1, info["output_tile"])
		return true
	
	return false

func _lock_player(player) -> void:
	player.is_using_tool = true
	await player._animated_sprite.animation_finished
	player.is_using_tool = false
