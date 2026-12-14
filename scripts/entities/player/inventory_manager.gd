class_name InventoryManager
extends Node

signal inventory_updated
signal slot_selected(index: int)

@export var max_slots: int = 10
@export var is_hotbar: bool = false

var slots: Array[ItemStackResource] = []
var selected_slot_index: int = 0

func _ready() -> void:
	slots.resize(max_slots)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and is_hotbar:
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

func add_item(item: ItemResource, amount: int = 1) -> int:
	if item == null or amount <= 0:
		return 0

	var remaining := amount
	var added_total: int = 0

	if item.max_stack > 1:
		for stack in slots:
			if stack != null and stack.item == item and not stack.is_full():
				var space := stack.get_remaining_space()
				var to_add := mini(remaining, space)
				stack.amount += to_add
				remaining -= to_add
				added_total += to_add
				if remaining == 0:
					inventory_updated.emit()
					return added_total

	for i in range(max_slots):
		if slots[i] == null:
			var to_add := mini(remaining, item.max_stack)
			slots[i] = ItemStackResource.new(item, to_add)
			remaining -= to_add
			added_total += to_add
			if remaining == 0:
				inventory_updated.emit()
				return added_total

	if added_total > 0:
		inventory_updated.emit()
	return added_total

func consume_selected_item(amount: int = 1) -> bool:
	var stack := slots[selected_slot_index]
	if stack == null or stack.item == null or stack.amount < amount:
		return false

	stack.amount -= amount
	if stack.amount <= 0:
		slots[selected_slot_index] = null

	inventory_updated.emit()
	return true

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
	
func transfer_slot_to(slot_index: int, target_inventory: InventoryManager, amount: int = -1) -> bool:
	if target_inventory == null or slot_index < 0 or slot_index >= max_slots:
		return false
		
	var stack := slots[slot_index]
	if stack == null or stack.item == null or stack.amount <= 0:
		return false
		
	var qty_to_move := stack.amount if amount < 0 else mini(amount, stack.amount)
	if qty_to_move <= 0:
		return false
		
	var added: int = target_inventory.add_item(stack.item, qty_to_move)
	if added > 0:
		stack.amount -= added
		if stack.amount <= 0:
			slots[slot_index] = null
		inventory_updated.emit()
		return true
		
	return false
	
func clear() -> void:
	slots.clear()
	slots.resize(max_slots)
	selected_slot_index = 0
	inventory_updated.emit()
	slot_selected.emit(selected_slot_index)

func to_save_data() -> Array[Dictionary]:
	var saved_slots: Array[Dictionary] = []
	for i in range(max_slots):
		var stack := slots[i]
		if stack != null and stack.item != null and stack.amount > 0:
			saved_slots.append({
				"slot": i,
				"item_id": String(stack.item.id),
				"amount": stack.amount
			})
	return saved_slots

func load_save_data(data: Array) -> void:
	slots.clear()
	slots.resize(max_slots)

	for entry in data:
		if entry is Dictionary:
			var slot_idx: int = entry.get("slot", -1)
			var item_id := StringName(entry.get("item_id", ""))
			var amount: int = entry.get("amount", 0)

			if slot_idx >= 0 and slot_idx < max_slots and amount > 0:
				var item_res := ResourceRegistry.get_item(item_id)
				if item_res != null:
					slots[slot_idx] = ItemStackResource.new(item_res, amount)

	inventory_updated.emit()
