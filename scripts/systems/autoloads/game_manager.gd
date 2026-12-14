extends Node

signal day_passed(day: int, month: int, season: GameEnums.SeasonType)
signal season_changed(new_season: GameEnums.SeasonType)
signal money_changed(new_balance: float)
signal contracts_changed

const DAYS_PER_MONTH: int = 10
const MONTHS_PER_YEAR: int = 6
const MAX_ACTIVE_CONTRACTS: int = 3

@export var season_configs: Dictionary[GameEnums.SeasonType, SeasonResource] = {}
@export var starting_money: float = 500.0

var current_season: GameEnums.SeasonType = GameEnums.SeasonType.DRY
var current_month: int = 1
var current_day: int = 1
var _player_money: float = 10000.0
var contratos_ativos: Array[Dictionary] = []

var time_manager: CicloDiaNoite = null
var weather_system: WeatherSystem = null
var player: PlayerController = null
var inventory_manager: InventoryManager = null
var world_generator: WorldGenerator = null

#const UserSettings = preload("res://scripts/core/user_settings.gd")

func _ready() -> void:
	UserSettings.ensure_loaded()
	_player_money = starting_money
	if season_configs.is_empty():
		season_configs = ResourceRegistry.get_all_seasons()

func register_world_systems(
	p_time: CicloDiaNoite,
	p_weather: WeatherSystem,
	p_player: PlayerController,
	p_generator: WorldGenerator
) -> void:
	time_manager = p_time
	weather_system = p_weather
	player = p_player
	world_generator = p_generator
	
	if player:
		inventory_manager = player.get_node_or_null("InventoryManager")

	if SaveManager.existe_save():
		load_saved_game()
	else:
		start_new_game()

func start_new_game() -> void:
	current_day = 1
	current_month = 1
	current_season = _resolve_season_for_month(current_month)
	_player_money = starting_money

	_clear_foraging_items()

	if inventory_manager:
		inventory_manager.clear()
		var starting_items = ResourceRegistry.get_starting_items()
		for item_id: StringName in starting_items:
			var item_res = ResourceRegistry.get_item(item_id)
			if item_res:
				inventory_manager.add_item(item_res, starting_items[item_id])

	contratos_ativos.clear()
	atualizar_contratos_diarios(true)

	world_generator.generate_new_world()
	weather_system.roll_daily_weather(season_configs.get(current_season))
	money_changed.emit(_player_money)

func advance_day(pular_para_manha: bool = false) -> void:
	if pular_para_manha:
		var trailer_node := get_tree().get_first_node_in_group("trailer")
		if trailer_node != null and trailer_node.has_method("process_overnight_shipment"):
			trailer_node.process_overnight_shipment()

	current_day += 1
	if current_day > DAYS_PER_MONTH:
		current_day = 1
		current_month += 1
		if current_month > MONTHS_PER_YEAR:
			current_month = 1
		_clear_foraging_items()
		_check_season_change()

	_on_day_passed(pular_para_manha)

func _clear_foraging_items() -> void:
	var container := get_tree().get_first_node_in_group("foraging_container")
	if container == null and get_tree().current_scene != null:
		container = get_tree().current_scene.find_child("Foraging", true, false)
	if container != null:
		for child in container.get_children():
			child.queue_free()

func add_money(amount: float) -> void:
	if amount <= 0.0:
		return
	_player_money += amount
	money_changed.emit(_player_money)

func spend_money(amount: float) -> bool:
	if amount < 0.0 or _player_money < amount:
		return false
	_player_money -= amount
	money_changed.emit(_player_money)
	return true

func get_player_money() -> float:
	return _player_money

# ==========================================
# CONTRATOS DE ENCOMENDAS
# ==========================================
func atualizar_contratos_diarios(inicial: bool = false) -> void:
	if ResourceRegistry == null or not ("contratos_encomendas" in ResourceRegistry):
		return
	var catalogo: Array[Dictionary] = ResourceRegistry.contratos_encomendas
	if catalogo.is_empty():
		return

	if not inicial:
		for i in range(contratos_ativos.size() - 1, -1, -1):
			var dias_rest: int = int(contratos_ativos[i].get("dias_restantes", 1)) - 1
			if dias_rest <= 0:
				contratos_ativos.remove_at(i)
			else:
				contratos_ativos[i]["dias_restantes"] = dias_rest

	if contratos_ativos.size() >= MAX_ACTIVE_CONTRACTS:
		contracts_changed.emit()
		return

	var ids_ativos: Dictionary = {}
	for c in contratos_ativos:
		ids_ativos[c.get("id", &"")] = true

	var candidatos: Array[Dictionary] = []
	for modelo in catalogo:
		var cid: StringName = StringName(modelo.get("id", &""))
		if not ids_ativos.has(cid):
			candidatos.append(modelo)
	candidatos.shuffle()

	if inicial and not candidatos.is_empty():
		var escolhido: Dictionary = candidatos.pop_front().duplicate(true)
		escolhido["dias_restantes"] = int(escolhido.get("prazo_dias", 5))
		contratos_ativos.append(escolhido)

	for cand in candidatos:
		if contratos_ativos.size() >= MAX_ACTIVE_CONTRACTS:
			break
		if randf() <= 0.45:
			var novo_contrato: Dictionary = cand.duplicate(true)
			novo_contrato["dias_restantes"] = int(novo_contrato.get("prazo_dias", 5))
			contratos_ativos.append(novo_contrato)

	contracts_changed.emit()

func remove_contract_at(index: int) -> bool:
	if index < 0 or index >= contratos_ativos.size():
		return false
	contratos_ativos.remove_at(index)
	contracts_changed.emit()
	return true

func _serialize_contracts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in contratos_ativos:
		out.append(c.duplicate(true))
	return out

func _deserialize_contracts(raw_list: Array) -> void:
	contratos_ativos.clear()
	for raw in raw_list:
		if raw is Dictionary:
			contratos_ativos.append(raw.duplicate(true))
	if contratos_ativos.is_empty():
		atualizar_contratos_diarios(true)
	else:
		contracts_changed.emit()

func save_current_game() -> void:
	var terrain := world_generator.terrain_layer if world_generator else null
	var storage_node := get_tree().get_first_node_in_group("storage")
	var trailer_node := get_tree().get_first_node_in_group("trailer")
	var celular_node := get_tree().get_first_node_in_group("celular")
	
	var save_data := {
		"day": current_day,
		"month": current_month,
		"season": current_season,
		"money": _player_money,
		"contracts": _serialize_contracts(),
		"inventory": inventory_manager.to_save_data() if inventory_manager else [],
		"storage": storage_node.to_save_data() if (storage_node and storage_node.has_method("to_save_data")) else {},
		"weather": weather_system.to_save_data() if weather_system else {},
		"world_nodes": world_generator.collect_save_data() if world_generator else [],
		"soil": terrain.collect_save_data() if (terrain and terrain.has_method("collect_save_data")) else [],
		"crops": terrain.collect_crops_save_data() if (terrain and terrain.has_method("collect_crops_save_data")) else [],
		"trailer": trailer_node.to_save_data() if (trailer_node and trailer_node.has_method("to_save_data")) else {},
		"financas": celular_node.to_save_data() if (celular_node and celular_node.has_method("to_save_data")) else {}
	}
	SaveManager.salvar_jogo(save_data)

func load_saved_game() -> void:
	var data = SaveManager.carregar_jogo()
	if data.is_empty():
		start_new_game()
		return
	
	current_day = data.get("day", 1)
	current_month = data.get("month", 1)
	current_season = data.get("season", _resolve_season_for_month(current_month))
	_player_money = data.get("money", starting_money)
	_deserialize_contracts(data.get("contracts", []))
	
	if inventory_manager:
		inventory_manager.load_save_data(data.get("inventory", []))
		
	var storage_node := get_tree().get_first_node_in_group("storage")
	if storage_node and storage_node.has_method("load_save_data"):
		storage_node.load_save_data(data.get("storage", {}))
	
	if weather_system:
		weather_system.load_save_data(data.get("weather", {}), season_configs.get(current_season))
			
	if world_generator:
		world_generator.restore_world(data.get("world_nodes", []))
		var terrain := world_generator.terrain_layer
		if terrain != null:
			if terrain.has_method("restore_soil"):
				terrain.restore_soil(data.get("soil", []))
			if terrain.has_method("restore_crops"):
				terrain.restore_crops(data.get("crops", []))
	var trailer_node := get_tree().get_first_node_in_group("trailer")
	if trailer_node and trailer_node.has_method("load_save_data"):
		trailer_node.load_save_data(data.get("trailer", {}))
		
	var celular_node := get_tree().get_first_node_in_group("celular")
	if celular_node and celular_node.has_method("load_save_data"):
		celular_node.load_save_data(data.get("financas", {}))
		
	money_changed.emit(_player_money)

func _on_day_passed(pular_para_manha: bool = false) -> void:
	atualizar_contratos_diarios(false)

	var season_res: SeasonResource = season_configs.get(current_season)
	if weather_system:
		weather_system.roll_daily_weather(season_res)

	var is_raining := weather_system.is_raining() if weather_system else false
	var current_temp := weather_system.get_current_temperature() if weather_system else 25.0

	# 1. Primeiro as lavouras crescem verificando se o solo estava molhado
	get_tree().call_group("crops", "advance_growth_day", is_raining, current_temp)
	get_tree().call_group("flora", "new_day", current_month)

	if pular_para_manha and time_manager:
		time_manager.advance_to_morning()

	if player:
		player.reset_for_new_day()

	day_passed.emit(current_day, current_month, current_season)
	
	save_current_game()

func _check_season_change() -> void:
	var resolved := _resolve_season_for_month(current_month)
	if resolved != current_season:
		current_season = resolved
		season_changed.emit(current_season)

func _resolve_season_for_month(month: int) -> GameEnums.SeasonType:
	match month:
		1, 2, 3:
			return GameEnums.SeasonType.DRY
		4, 5, 6:
			return GameEnums.SeasonType.RAINY
		_:
			return GameEnums.SeasonType.DRY
