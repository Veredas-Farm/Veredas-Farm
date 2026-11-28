class_name ItemResource
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
var max_stack: int = 99
@export var base_sell_price: float = 8.0
@export var base_buy_price: float = 10.0
@export var categories: Array[GameEnums.CategoriesType] = []

func has_category(category: GameEnums.CategoriesType) -> bool:
	return category in categories
