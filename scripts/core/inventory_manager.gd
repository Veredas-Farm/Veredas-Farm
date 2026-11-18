class_name InventoryManager
extends Node

signal inventory_updated
signal slot_selected(index: int)

@export var max_slots: int = 10

var slots: Array[ItemStackResource] = []
var selected_slot_index: int = 0

func _ready() -> void:
	slots.resize(max_slots)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# Teclas numéricas superiores (1 a 9 e 0)
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			select_slot(event.keycode - KEY_1)
			return
		elif event.keycode == KEY_0:
			select_slot(9)
			return
			
		# Teclado numérico lateral / Numpad (KP 1 a 9 e KP 0)
		if event.keycode >= KEY_KP_1 and event.keycode <= KEY_KP_9:
			select_slot(event.keycode - KEY_KP_1)
			return
		elif event.keycode == KEY_KP_0:
			select_slot(9)
			return

func select_slot(index: int) -> void:
	if index >= 0 and index < max_slots:
		selected_slot_index = index
		slot_selected.emit(selected_slot_index)

func get_equipped_item() -> ItemResource:
	var stack := slots[selected_slot_index]
	return stack.item if stack != null else null

func add_item(item: ItemResource, amount: int = 1) -> bool:
	if item == null or amount <= 0:
		return false

	var remaining := amount

	if item.is_stackable():
		for stack in slots:
			if stack != null and stack.item == item and not stack.is_full():
				var space := stack.get_remaining_space()
				var to_add := mini(remaining, space)
				stack.amount += to_add
				remaining -= to_add
				if remaining == 0:
					inventory_updated.emit()
					return true

	for i in range(max_slots):
		if slots[i] == null:
			var to_add := mini(remaining, item.max_stack)
			slots[i] = ItemStackResource.new(item, to_add)
			remaining -= to_add
			if remaining == 0:
				inventory_updated.emit()
				return true

	inventory_updated.emit()
	return remaining == 0

func remove_item(item: ItemResource, amount: int = 1) -> bool:
	if not has_item(item, amount):
		return false

	var remaining := amount
	for i in range(max_slots - 1, -1, -1):
		var stack := slots[i]
		if stack != null and stack.item == item:
			var to_remove := mini(remaining, stack.amount)
			stack.amount -= to_remove
			remaining -= to_remove
			if stack.amount <= 0:
				slots[i] = null
			if remaining == 0:
				break

	inventory_updated.emit()
	return true

func has_item(item: ItemResource, amount: int = 1) -> bool:
	var total := 0
	for stack in slots:
		if stack != null and stack.item == item:
			total += stack.amount
			if total >= amount:
				return true
	return false
