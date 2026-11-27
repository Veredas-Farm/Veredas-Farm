extends Path2D

@onready var path_follow: PathFollow2D = $PathFollow2D
var player: Node2D = null

func _ready() -> void:
	_buscar_player()

func _buscar_player() -> void:
	# 1. Tenta por grupo (caso o Player esteja no grupo "player")
	player = get_tree().get_first_node_in_group("player") as Node2D
	if player:
		return
	
	# 2. Procura em qualquer lugar da cena atual por um nó chamado "Player"
	if get_tree().current_scene:
		player = get_tree().current_scene.find_child("Player", true, false) as Node2D

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		_buscar_player()
		return
	if not curve:
		return
		
	var local_pos := to_local(player.global_position)
	path_follow.progress = curve.get_closest_offset(local_pos)
