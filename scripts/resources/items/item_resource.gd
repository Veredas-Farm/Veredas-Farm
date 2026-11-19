class_name ItemResource
extends Resource

@export_group("Item Config")
@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D

@export_group("Item Stats")
@export var max_stack: int = 99
@export var base_sell_price: float = 10.0
@export var base_buy_price: float = 10.0

@export_group("Item Categories")
@export var categories: Array[GameEnums.CategoriesType] = []

func is_stackable() -> bool:
	return max_stack > 1

func is_sellable() -> bool:
	return base_sell_price > 0.0

func is_buyable() -> bool:
	return base_buy_price > 0.0

func has_category(category: GameEnums.CategoriesType) -> bool:
	if category == GameEnums.CategoriesType.SELLABLE:
		return is_sellable()
	if category == GameEnums.CategoriesType.BUYABLE:
		return is_buyable()
	return category in categories
