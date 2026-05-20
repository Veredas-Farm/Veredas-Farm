extends Node2D

@onready var _tilemap = %BaseInicial

var original_tiles: Dictionary = {}

var tree_5_scene = preload("res://arvore_5.tscn")
var tree_6_scene = preload("res://arvore_6.tscn")

var map_width = 16
var map_height = 13

var id_grass  = Vector2i(5, 3)
var id_shadow = Vector2i(4, 2)
var id_bush = Vector2i(3,3)

var max_tree_seeds = 4
var cur_tree_seeds = 0

var world_seed: int = 0
var _rng = RandomNumberGenerator.new()

func _ready():
	pass

func generate_base_world():
	original_tiles.clear()
	_rng.seed = world_seed
	for child in get_children():
		child.queue_free()
		
	generate_base_floor()
	generate_organic_vegetation()
		
func generate_base_floor():
	for x in range(-1 * map_width, map_width):
		for y in range(-1 * map_height, map_height):
			var coords = Vector2i(x, y)
			if _tilemap.get_cell_source_id(coords) == -1:
				_tilemap.set_cell(coords, 1, id_grass)

func generate_organic_vegetation():
	for x in range(-1 * map_width, map_width, 2):
		for y in range(-1 * map_height, map_height, 2):
			var coords = Vector2i(x, y)
			if not tile_can_have_vegetation(coords):
				continue
			
			var roll = _rng.randf()
			if roll < 0.05:
				_try_create_tree_group(coords)
				cur_tree_seeds += 1
			elif roll < 0.45:
				_try_create_bush_group(coords)

func tile_can_have_vegetation(coords: Vector2i) -> bool:
	return _tilemap.get_cell_atlas_coords(coords) == id_grass

func _try_create_tree_group (coords: Vector2i):
	var type = 5 if _rng.randf() < 0.5 else 6
	
	_instance_tree(coords, type)
	
	if _rng.randf() < 0.4:
		var neighbor = coords + Vector2i(_rng.randi_range(-2, 2), _rng.randi_range(-2, 0))
		if tile_can_have_vegetation(neighbor):
			_instance_tree(neighbor, type)

func _try_create_bush_group(coords: Vector2i):
	if _tile_has_shadow_nearby(coords):
		return
	
	_tilemap.set_cell(coords, 1, id_bush)
	original_tiles[coords] = id_bush
	
	if _rng.randf() < 0.40:
		var neighbor = coords + Vector2i(_rng.randi_range(-1, 1), _rng.randi_range(-1, 1))
		if tile_can_have_vegetation(neighbor) and not _tile_has_shadow_nearby(neighbor):
			_tilemap.set_cell(neighbor, 1, id_bush)
			original_tiles[neighbor] = id_bush

func _tile_has_shadow_nearby(coords: Vector2i) -> bool:
	for x in range(-1, 2):
		for y in range(-1, 2):
			var data = _tilemap.get_cell_tile_data(coords + Vector2i(x, y))
			if data and data.get_custom_data("tipo_chao") == "sombra":
				return true
	return false

func _instance_tree(coords: Vector2i, tipo: int):
	var pos_global = _tilemap.to_global(_tilemap.map_to_local(coords))
	
	var tree = (tree_5_scene if tipo == 5 else tree_6_scene).instantiate()
	add_child(tree)
	
	tree.global_position = pos_global
	
	for x in range(-1, 2):
		for y in range(-1, 2):
			var shadow_coords = coords + Vector2i(x, y)
			var data = _tilemap.get_cell_tile_data(shadow_coords)
			if data:
				var tipo_c = data.get_custom_data("tipo_chao")
				if tipo_c == "grama" or tipo_c == "mato":
					_tilemap.set_cell(shadow_coords, 1, id_shadow)
					original_tiles[shadow_coords] = id_shadow

func get_original_tile_coords(coords: Vector2i) -> Vector2i:
	if original_tiles.has(coords):
		return original_tiles[coords]
	else: return id_grass
