class_name DroppedItem
extends Area2D

@export var item_data: ItemResource
@export var amount: int = 1
@export var pickup_delay: float = 0.4

@onready var sprite: Sprite2D = $Sprite2D

var _float_time: float = 0.0
var _base_y: float = -8.0
var _can_pickup: bool = false
var _collected: bool = false
var _is_collecting: bool = false

func _ready() -> void:
	y_sort_enabled = true
	body_entered.connect(_on_body_entered)
	input_event.connect(_on_input_event)
	
	if sprite:
		_base_y = sprite.position.y
	
	_update_visual()
	
	await get_tree().create_timer(pickup_delay).timeout
	_can_pickup = true

func setup(p_item: ItemResource, p_amount: int = 1) -> void:
	item_data = p_item
	amount = p_amount
	if is_inside_tree():
		_update_visual()

func _update_visual() -> void:
	if item_data and item_data.icon and sprite:
		sprite.texture = item_data.icon

func _process(delta: float) -> void:
	if _collected or sprite == null:
		return
	_float_time += delta * 3.0
	sprite.position.y = _base_y + sin(_float_time) * 1.5

func _on_body_entered(body: Node) -> void:
	if not _can_pickup or _collected or _is_collecting:
		return
	if body is PlayerController or body.is_in_group("player"):
		_collect(body)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if not _can_pickup or _collected or _is_collecting:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if GameManager.player != null:
			_collect(GameManager.player)

func _collect(collector: Node) -> void:
	if _collected or _is_collecting or item_data == null or collector == null or amount <= 0:
		return
	_is_collecting = true

	var added: int = _try_add_to_inventory(collector)
	if added >= amount:
		_collected = true
		queue_free()
	elif added > 0:
		amount -= added
		_is_collecting = false
	else:
		# Inventário cheio: mantém o item no chão sem remover
		_is_collecting = false

func _try_add_to_inventory(collector: Node) -> int:
	if collector.has_method("add_item"):
		return int(collector.add_item(item_data, amount))
	if "inventory" in collector and collector.inventory != null and collector.inventory.has_method("add_item"):
		return int(collector.inventory.add_item(item_data, amount))
	if GameManager.has_method("add_item"):
		return int(GameManager.add_item(item_data, amount))
	return 0
