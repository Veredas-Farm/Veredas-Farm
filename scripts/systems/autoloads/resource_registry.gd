extends Node

var _items: Dictionary[StringName, ItemResource] = {}
var _crops: Dictionary[StringName, CropResource] = {}
var _world_nodes: Dictionary[StringName, WorldNodeResource] = {}
var _seasons: Dictionary[GameEnums.SeasonType, SeasonResource] = {}
var _weathers: Dictionary[StringName, WeatherEventResource] = {}

# Dados estáticos auxiliares (Agroindústria e Contratos)
var receitas_craft: Array[Dictionary] = [
	{
		"estacao": "Moinho & Casa de Farinha",
		"ingrediente_id": &"cassava",
		"ingrediente_qtd": 1,
		"produto_id": &"farinha_mandioca",
		"produto_qtd": 1,
		"energia_custo": 5.0
	},
	{
		"estacao": "Engenho de Cana",
		"ingrediente_id": &"sugarcane",
		"ingrediente_qtd": 1,
		"produto_id": &"rapadura",
		"produto_qtd": 1,
		"energia_custo": 6.0
	},
	{
		"estacao": "Alambique do Engenho",
		"ingrediente_id": &"sugarcane",
		"ingrediente_qtd": 2,
		"produto_id": &"cachaca",
		"produto_qtd": 1,
		"energia_custo": 8.0
	},
	{
		"estacao": "Queijaria Caipira",
		"ingrediente_id": &"leite",
		"ingrediente_qtd": 2,
		"produto_id": &"queijo_curado",
		"produto_qtd": 1,
		"energia_custo": 6.0
	},
	{
		"estacao": "Tacho & Fogão a Lenha",
		"ingrediente_id": &"pequi",
		"ingrediente_qtd": 2,
		"produto_id": &"doce_compota",
		"produto_qtd": 1,
		"energia_custo": 5.0
	},
	{
		"estacao": "Tacho & Fogão a Lenha",
		"ingrediente_id": &"buriti",
		"ingrediente_qtd": 1,
		"produto_id": &"doce_compota",
		"produto_qtd": 1,
		"energia_custo": 5.0
	},
	{
		"estacao": "Tacho & Fogão a Lenha",
		"ingrediente_id": &"cagaita",
		"ingrediente_qtd": 1,
		"produto_id": &"doce_compota",
		"produto_qtd": 1,
		"energia_custo": 5.0
	},
	{
		"estacao": "Composteira Orgânica",
		"ingrediente_id": &"grass",
		"ingrediente_qtd": 2,
		"produto_id": &"biofertilizante",
		"produto_qtd": 1,
		"energia_custo": 4.0
	}
]

var contratos_encomendas: Array[Dictionary] = [
	{
		"id": &"contrato_feijao",
		"titulo": "Cooperativa Central: Feijão",
		"item_id": &"feijao",
		"qtd": 3,
		"recompensa": 115,
		"prazo_dias": 5
	},
	{
		"id": &"contrato_cerrado",
		"titulo": "Festival Gastronômico: Pequi",
		"item_id": &"pequi",
		"qtd": 3,
		"recompensa": 135,
		"prazo_dias": 4
	},
	{
		"id": &"contrato_queijo",
		"titulo": "Empório de Goiânia: Queijo Curado",
		"item_id": &"queijo_curado",
		"qtd": 2,
		"recompensa": 240,
		"prazo_dias": 6
	},
	{
		"id": &"contrato_rapadura",
		"titulo": "Feira da Roça: Rapadura",
		"item_id": &"rapadura",
		"qtd": 2,
		"recompensa": 195,
		"prazo_dias": 5
	},
	{
		"id": &"contrato_soja",
		"titulo": "Lote Exportação: Soja",
		"item_id": &"soja",
		"qtd": 4,
		"recompensa": 310,
		"prazo_dias": 8
	}
]

func _ready() -> void:
	_load_resources_from_dir("res://data")
	_build_fallback_catalog()

func _load_resources_from_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		push_warning("ResourceRegistry: Folder not found: " + path)
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()

	while file_name != "":
		if not file_name.begins_with("."):
			if dir.current_is_dir():
				_load_resources_from_dir(path.path_join(file_name))
			else:
				var clean_name := file_name.trim_suffix(".remap")
				if clean_name.ends_with(".tres") or clean_name.ends_with(".res"):
					var full_path := path.path_join(clean_name)
					var res := load(full_path)
					_register_resource(res)
		file_name = dir.get_next()

	dir.list_dir_end()

func _register_resource(res: Resource) -> void:
	if res == null:
		return

	if res is ItemResource and res.id != &"":
		_items[res.id] = res
	elif res is CropResource and res.id != &"":
		_crops[res.id] = res
	elif res is WorldNodeResource and res.id != &"":
		_world_nodes[res.id] = res
	elif res is WeatherEventResource and res.id != &"":
		_weathers[res.id] = res
	elif res is SeasonResource:
		_seasons[res.season_type] = res

func _build_fallback_catalog() -> void:
	# 4. Pecuária & Agroindústria (A.5.2)
	#_add_item(&"ovos", "Ovos Caipiras", "Ovos frescos de galinha caipira e galinha-d'angola.", "res://old_assets/Items/ovos.png", 22.0, 50.0, 0.0, [GameEnums.CategoriesType.LIVESTOCK, GameEnums.CategoriesType.SELLABLE, GameEnums.CategoriesType.BUYABLE])
	_add_item(&"leite", "Leite Fresco", "Leite puro ordenhado pela manhã, base para queijos e manteiga.", "res://old_assets/Items/leite.png", 50.0, 45.0, 12.0, [GameEnums.CategoriesType.LIVESTOCK, GameEnums.CategoriesType.SELLABLE, GameEnums.CategoriesType.BUYABLE])
	_add_item(&"queijo_curado", "Queijo Minas Curado", "Queijo artesanal curado na tábua de madeira. Alto valor no mercado!", "res://old_assets/Items/queijo_curado.png", 280.0, 252.0, 30.0, [GameEnums.CategoriesType.ARTISAN, GameEnums.CategoriesType.SELLABLE, GameEnums.CategoriesType.BUYABLE])
	_add_item(&"rapadura", "Rapadura do Engenho", "Tijolo doce de cana fervida no tacho. Restaura muito fôlego no campo!", "res://old_assets/Items/rapadura.png", 300.0, 270.0, 50.0, [GameEnums.CategoriesType.ARTISAN, GameEnums.CategoriesType.SELLABLE, GameEnums.CategoriesType.BUYABLE])
	_add_item(&"cachaca", "Cachaça da Vereda", "Destilada no engenho da fazenda e descansada em barril de amburana.", "res://old_assets/Items/cachaca.png", 500.0, 450.0, 3.0, [GameEnums.CategoriesType.ARTISAN, GameEnums.CategoriesType.SELLABLE, GameEnums.CategoriesType.BUYABLE])
	#_add_item(&"mel_silvestre", "Mel de Abelha Nativa", "Mel puro de florada do Cerrado, produzido sem agrotóxicos.", "res://old_assets/Items/mel_silvestre.png", 90.0, 0.0, 35.0, [GameEnums.CategoriesType.ARTISAN, GameEnums.CategoriesType.SELLABLE, GameEnums.CategoriesType.BUYABLE])
	#_add_item(&"linguica_curada", "Linguiça Caipira Curada", "Charcutaria artesanal defumada no fogão a lenha.", "res://old_assets/Items/linguica_curada.png", 95.0, 0.0, 40.0, [GameEnums.CategoriesType.ARTISAN, GameEnums.CategoriesType.SELLABLE, GameEnums.CategoriesType.BUYABLE])
	_add_item(&"doce_compota", "Doce em Compota", "Compota artesanal preparada no tacho de cobre com frutas nativas.", "res://old_assets/Items/doce_compota.png", 700.0, 640.0, 44.0, [GameEnums.CategoriesType.ARTISAN, GameEnums.CategoriesType.SELLABLE, GameEnums.CategoriesType.BUYABLE])
	_add_item(&"farinha_mandioca", "Farinha de Mandioca", "Farinha torrada crocante produzida na casa de farinha.", "res://old_assets/Items/farinha_mandioca.png", 245.0, 220.0, 30.0, [GameEnums.CategoriesType.ARTISAN, GameEnums.CategoriesType.SELLABLE, GameEnums.CategoriesType.BUYABLE])
	_add_item(&"biofertilizante", "Biofertilizante Orgânico", "Adubo da composteira que nutre o solo sem prejudicar as abelhas nativas.", "res://old_assets/Items/biofertilizante.png", 120.0, 108.0, 0.0, [GameEnums.CategoriesType.ARTISAN, GameEnums.CategoriesType.SUPPLY, GameEnums.CategoriesType.SELLABLE, GameEnums.CategoriesType.BUYABLE])

func _add_item(
	id: StringName,
	nome: String,
	desc: String,
	icone: String,
	compra: float,
	venda: float,
	energia_rec: float,
	cats: Array[GameEnums.CategoriesType]
) -> ItemResource:
	if _items.has(id):
		return _items[id]
	var item: ItemResource = (ConsumableResource.new() as ItemResource) if energia_rec > 0.0 else ItemResource.new()
	if item is ConsumableResource:
		(item as ConsumableResource).energy_restored = energia_rec
	item.id = id
	item.display_name = nome
	item.description = desc
	item.icon = load(icone) if ResourceLoader.exists(icone) else null
	item.base_sell_price = venda
	item.base_buy_price = compra
	item.categories = cats
	_items[id] = item
	return item

# =========================================================================
# PUBLIC QUERIES
# =========================================================================

func get_starting_items() -> Dictionary[StringName, int]:
	return {
		&"enxada": 1,
		&"regador": 1,
		&"machado": 1,
		&"picareta": 1,
		#&"foice": 1, # sem animação para o jogador
		&"facao": 1
	}

func get_item(id: StringName) -> ItemResource:
	return _items.get(id, null)

func get_all_items() -> Array[ItemResource]:
	var list: Array[ItemResource] = []
	for item in _items.values():
		list.append(item)
	return list

func get_crop(id: StringName) -> CropResource:
	return _crops.get(id, null)

func get_world_node(id: StringName) -> WorldNodeResource:
	return _world_nodes.get(id, null)

func get_all_world_nodes() -> Array[WorldNodeResource]:
	var list: Array[WorldNodeResource] = []
	for node_res in _world_nodes.values():
		list.append(node_res)
	return list

func get_season(type: GameEnums.SeasonType) -> SeasonResource:
	return _seasons.get(type, null)

func get_weather(id: StringName) -> WeatherEventResource:
	return _weathers.get(id, null)

func get_all_seasons() -> Dictionary[GameEnums.SeasonType, SeasonResource]:
	return _seasons
