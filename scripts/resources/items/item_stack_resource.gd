class_name ItemStackResource
extends Resource

@export_group("Item Stack Config")
@export var item: ItemResource
@export var amount: int = 1

func _init(p_item: ItemResource = null, p_amount: int = 1) -> void:
	item = p_item
	amount = p_amount

func get_stack_value() -> float:
	if item == null:
		return 0.0
	return item.base_value * amount

func is_full() -> bool:
	if item == null:
		return true
	return amount >= item.max_stack

func get_remaining_space() -> int:
	if item == null:
		return 0
	return max(0, item.max_stack - amount)

func clone(custom_amount: int = -1) -> ItemStackResource:
	var final_amount := amount if custom_amount < 0 else custom_amount
	return ItemStackResource.new(item, final_amount)
