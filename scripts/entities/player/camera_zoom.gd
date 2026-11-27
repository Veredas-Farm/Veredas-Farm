extends Camera2D

@export_group("Zoom")
@export var zoom_speed: float = 0.15
@export var min_zoom: float = 1.8
@export var max_zoom: float = 3.5

@export_group("Mapa Isométrico")
@export var terrain_layer_name: String = "TerrainLayer"
@export var margem_extra_tiles: float = 1.0

var _terrain: TileMapLayer = null
var _used_rect: Rect2i = Rect2i()
var _mapa_valido: bool = false

func _ready() -> void:
	limit_enabled = false
	top_level = true
	
	await get_tree().process_frame
	_encontrar_mapa()
	_validar_zoom()

func _encontrar_mapa() -> void:
	var root := get_tree().current_scene
	if root == null:
		return

	_terrain = root.find_child(terrain_layer_name, true, false) as TileMapLayer
	if _terrain == null:
		var layers := root.find_children("*", "TileMapLayer", true, false)
		if not layers.is_empty():
			_terrain = layers[0] as TileMapLayer

	if _terrain == null or _terrain.tile_set == null:
		return

	_used_rect = _terrain.get_used_rect()
	if _used_rect.size != Vector2i.ZERO:
		_mapa_valido = true

func _process(_delta: float) -> void:
	var alvo := get_parent() as Node2D
	if alvo == null:
		return

	var pos_desejada := alvo.global_position

	if _mapa_valido and _terrain != null:
		var tile_size := Vector2(_terrain.tile_set.tile_size)
		var half_view := (get_viewport_rect().size / zoom) * 0.5
		
		# Calcula quantos tiles a câmera enxerga do centro até as bordas da tela
		# Em isométrico, mover 1 tile no eixo X ou Y desloca (tile_w/2, tile_h/2) na tela
		var margem_x := (half_view.x / (tile_size.x * 0.5)) + (half_view.y / (tile_size.y * 0.5))
		var margem_tiles := (margem_x * 0.5) + margem_extra_tiles

		var min_x := float(_used_rect.position.x) + margem_tiles
		var max_x := float(_used_rect.end.x - 1) - margem_tiles
		var min_y := float(_used_rect.position.y) + margem_tiles
		var max_y := float(_used_rect.end.y - 1) - margem_tiles

		if min_x > max_x:
			var mid_x := (_used_rect.position.x + _used_rect.end.x - 1) * 0.5
			min_x = mid_x
			max_x = mid_x
		if min_y > max_y:
			var mid_y := (_used_rect.position.y + _used_rect.end.y - 1) * 0.5
			min_y = mid_y
			max_y = mid_y

		# Converte a posição do jogador para coordenadas contínuas de tile isométrico
		var local_pos := _terrain.to_local(pos_desejada)
		var half_t := tile_size * 0.5
		var cell_f := Vector2(
			(local_pos.x / half_t.x + local_pos.y / half_t.y) * 0.5,
			(local_pos.y / half_t.y - local_pos.x / half_t.x) * 0.5
		)

		cell_f.x = clampf(cell_f.x, min_x, max_x)
		cell_f.y = clampf(cell_f.y, min_y, max_y)

		# Reconverte de volta para posição mundial sem arredondar (movimento suave)
		var clamped_local := Vector2(
			(cell_f.x - cell_f.y) * half_t.x,
			(cell_f.x + cell_f.y) * half_t.y
		)
		pos_desejada = _terrain.to_global(clamped_local)

	global_position = global_position.lerp(pos_desejada, 0.2)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom += Vector2(zoom_speed, zoom_speed)
			_validar_zoom()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom -= Vector2(zoom_speed, zoom_speed)
			_validar_zoom()

func _validar_zoom() -> void:
	var z := clampf(zoom.x, min_zoom, max_zoom)
	zoom = Vector2(z, z)
