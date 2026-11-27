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
		"ingrediente_id": &"mandioca",
		"ingrediente_qtd": 1,
		"produto_id": &"farinha_mandioca",
		"produto_qtd": 1,
		"energia_custo": 5.0
	},
	{
		"estacao": "Engenho de Cana",
		"ingrediente_id": &"cana",
		"ingrediente_qtd": 1,
		"produto_id": &"rapadura",
		"produto_qtd": 1,
		"energia_custo": 6.0
	},
	{
		"estacao": "Alambique do Engenho",
		"ingrediente_id": &"cana",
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
		"ingrediente_id": &"abobora",
		"ingrediente_qtd": 1,
		"produto_id": &"doce_compota",
		"produto_qtd": 1,
		"energia_custo": 5.0
	},
	{
		"estacao": "Composteira Orgânica",
		"ingrediente_id": &"capim",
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
	_construir_catalogo()

# =========================================================================
# CONSULTAS PÚBLICAS
# =========================================================================

func get_item(id: StringName) -> ItemResource:
	return _items.get(id, null)
	
func get_all_items() -> Array[ItemResource]:
	var lista: Array[ItemResource] = []
	for items in _items.values():
		lista.append(items)
	return lista

func get_crop(id: StringName) -> CropResource:
	return _crops.get(id, null)

func get_world_node(id: StringName) -> WorldNodeResource:
	return _world_nodes.get(id, null)

func get_all_world_nodes() -> Array[WorldNodeResource]:
	var lista: Array[WorldNodeResource] = []
	for node_res in _world_nodes.values():
		lista.append(node_res)
	return lista

func get_season(type: GameEnums.SeasonType) -> SeasonResource:
	return _seasons.get(type, null)

func get_weather(id: StringName) -> WeatherEventResource:
	return _weathers.get(id, null)

func get_all_seasons() -> Dictionary[GameEnums.SeasonType, SeasonResource]:
	return _seasons

func get_starting_items() -> Dictionary[StringName, int]:
	return {
		&"enxada": 1,
		&"regador": 1,
		&"machado": 1,
		&"picareta": 1,
		#&"foice": 1, # sem animação
		&"facao": 1,
		&"semente_milho": 5,
		&"pequi": 3,
		&"castanha_baru": 2
	}

# =========================================================================
# CONSTRUÇÃO DO CATÁLOGO
# =========================================================================

func _construir_catalogo() -> void:
	# 1. Ferramentas (A.3.1)
	_add_tool(&"enxada", "Enxada de Ferro", "Prepara a terra bruta do Cerrado para o plantio agrícola.", "res://old_assets/Items/enxada.png", 80.0, GameEnums.ToolActionType.HOE, 4.0, 1)
	_add_tool(&"regador", "Regador de Zinco", "Essencial para irrigar as lavouras durante a Estação Seca e Veranicos.", "res://old_assets/Items/regador.png", 75.0, GameEnums.ToolActionType.WATERING_CAN, 3.0, 1)
	_add_tool(&"machado", "Machado Caipira", "Corta lenha seca e limpa galhos mantendo árvores nativas em pé.", "res://old_assets/Items/machado.png", 95.0, GameEnums.ToolActionType.AXE, 5.0, 1)
	_add_tool(&"picareta", "Picareta de Aço", "Quebra rochas para abrir área de cultivo e obter pedra de construção.", "res://old_assets/Items/picareta.png", 95.0, GameEnums.ToolActionType.PICKAXE, 5.0, 1)
	_add_tool(&"foice", "Foice de Roçar", "Colhe capim forrageiro e grãos para abastecer os silos de ração.", "res://old_assets/Items/foice.png", 70.0, GameEnums.ToolActionType.SCYTHE, 3.0, 1)
	_add_tool(&"facao", "Facão", "Corta cana-de-açúcar, limpa arbustos e abre caminho no mato fechado.", "res://assets/ensaio/entrega/objetos/icons/facao.png", 65.0, GameEnums.ToolActionType.MACHETE, 3.0, 1)

	# 2. Extrativismo do Cerrado (A.4.1) & Materiais
	var pequi := _add_item(&"pequi", "Pequi do Cerrado", "Ouro do Cerrado (Estação Seca). Atrai o Lobo-guará, que afasta os javalis!", "res://assets/ensaio/specs/sweep/orig/icone_pequi.png", 50, 28.0, 0.0, 20.0, [GameEnums.CategoriesType.FORAGE])
	var baru := _add_item(&"castanha_baru", "Castanha de Baru", "Amêndoa nativa super nutritiva coletada na Estação Seca.", "res://old_assets/Items/castanha_baru.png", 50, 36.0, 0.0, 26.0, [GameEnums.CategoriesType.FORAGE])
	var cagaita := _add_item(&"cagaita", "Cagaita Silvestre", "Fruta nativa da Estação Chuvosa, excelente para geleias e sucos.", "res://old_assets/Items/cagaita.png", 50, 22.0, 0.0, 16.0, [GameEnums.CategoriesType.FORAGE])
	_add_item(&"buriti", "Fruto de Buriti", "Colhido nas palmeiras das veredas d'água na Estação Chuvosa.", "res://old_assets/Items/buriti.png", 50, 30.0, 0.0, 22.0, [GameEnums.CategoriesType.FORAGE])
	var madeira := _add_item(&"madeira", "Madeira do Cerrado", "Madeira rústica para construções e fogão a lenha.", "", 99, 5.0, 0.0, 0.0, [GameEnums.CategoriesType.MATERIAL])
	var pedra := _add_item(&"pedra", "Pedra do Cerrado", "Pedra bruta extraída das rochas da propriedade.", "", 99, 4.0, 0.0, 0.0, [GameEnums.CategoriesType.MATERIAL])

	# 3. Lavouras + Sementes (A.5.1)
	var _milho := _add_item(&"milho", "Espiga de Milho", "Cresce rápido. Base para ração animal e farinha no moinho.", "res://old_assets/Items/milho.png", 99, 18.0, 8.0, 14.0, [GameEnums.CategoriesType.CROP])
	var _feijao := _add_item(&"feijao", "Feijão da Roça", "Cultura rápida e essencial para os contratos de encomendas.", "res://old_assets/Items/feijao.png", 99, 24.0, 10.0, 15.0, [GameEnums.CategoriesType.CROP])
	var _mandioca := _add_item(&"mandioca", "Raiz de Mandioca", "Muito lucrativa e crucial para produzir farinha torrada e polvilho.", "res://old_assets/Items/mandioca.png", 99, 32.0, 12.0, 18.0, [GameEnums.CategoriesType.CROP])
	var _arroz := _add_item(&"arroz", "Feixe de Arroz", "Exige bastante umidade, ideal para o auge da Estação Chuvosa.", "res://old_assets/Items/arroz.png", 99, 26.0, 11.0, 14.0, [GameEnums.CategoriesType.CROP])
	var _cana := _add_item(&"cana", "Cana-de-Açúcar", "Usada no engenho para produzir melaço, rapadura e cachaça artesanal.", "res://old_assets/Items/cana.png", 99, 28.0, 12.0, 12.0, [GameEnums.CategoriesType.CROP])
	var _abobora := _add_item(&"abobora", "Abóbora Cabotiá", "Cultura rasteira perfeita para doces em compota no fogão a lenha.", "res://old_assets/Items/abobora.png", 99, 34.0, 14.0, 22.0, [GameEnums.CategoriesType.CROP])
	var _melancia := _add_item(&"melancia", "Melancia de Verão", "Fruta da Estação Chuvosa; recupera muita energia de uma só vez!", "res://old_assets/Items/melancia.png", 50, 42.0, 16.0, 45.0, [GameEnums.CategoriesType.CROP])
	var _soja := _add_item(&"soja", "Soja em Grãos", "Alto valor comercial para grandes contratos de exportação pelo celular.", "res://old_assets/Items/soja.png", 99, 50.0, 20.0, 10.0, [GameEnums.CategoriesType.CROP])
	var _capim := _add_item(&"capim", "Capim Forrageiro", "Colhido com a foice para alimentar o gado e abastecer os silos.", "res://old_assets/Items/capim.png", 99, 12.0, 5.0, 0.0, [GameEnums.CategoriesType.CROP])

	_add_crop_and_seed(
		&"milho", "Milho", _milho, 2, [1, 2, 2, 1], GameEnums.ToolActionType.HAND,
		&"semente_milho", "Semente de Milho", "Grãos selecionados de milho para plantio.", "res://old_assets/Items/sementes.png", 15.0, 10.0,
		"res://data/items/crops/corn.tres"
	)
	#_add_crop_and_seed(
		#&"feijao", "Feijão", feijao, 2, [1, 2, 2], GameEnums.ToolActionType.HAND,
		#&"semente_feijao", "Semente de Feijão", "Sementes selecionadas de feijão da roça.", "res://old_assets/Items/sementes.png", 15.0, 10.0
	#)
	#_add_crop_and_seed(
		#&"mandioca", "Mandioca", mandioca, 2, [2, 3, 3], GameEnums.ToolActionType.HOE,
		#&"muda_mandioca", "Maniva de Mandioca", "Rama cortada da mandioca pronta para brotar na terra.", "res://old_assets/Items/sementes.png", 18.0, 12.0
	#)
	#_add_crop_and_seed(
		#&"arroz", "Arroz", arroz, 3, [2, 3, 2], GameEnums.ToolActionType.SCYTHE,
		#&"semente_arroz", "Semente de Arroz", "Sementes de arroz adaptadas ao solo úmido.", "res://old_assets/Items/sementes.png", 16.0, 11.0
	#)
	#_add_crop_and_seed(
		#&"cana", "Cana-de-Açúcar", cana, 2, [2, 3, 3], GameEnums.ToolActionType.MACHETE,
		#&"muda_cana", "Tolete de Cana", "Gomo de cana-de-açúcar usado para brotação no sulco.", "res://old_assets/Items/sementes.png", 18.0, 12.0, true
	#)
	#_add_crop_and_seed(
		#&"abobora", "Abóbora Cabotiá", abobora, 1, [2, 3, 3], GameEnums.ToolActionType.HAND,
		#&"semente_abobora", "Semente de Abóbora", "Sementes de abóbora cabotiá.", "res://old_assets/Items/sementes.png", 20.0, 14.0
	#)
	#_add_crop_and_seed(
		#&"melancia", "Melancia", melancia, 1, [2, 3, 4], GameEnums.ToolActionType.HAND,
		#&"semente_melancia", "Semente de Melancia", "Sementes de melancia doce de verão.", "res://old_assets/Items/sementes.png", 22.0, 16.0
	#)
	#_add_crop_and_seed(
		#&"soja", "Soja", soja, 3, [2, 3, 3], GameEnums.ToolActionType.SCYTHE,
		#&"semente_soja", "Semente de Soja", "Grãos selecionados de soja para cultivo.", "res://old_assets/Items/sementes.png", 25.0, 20.0
	#)
	#_add_crop_and_seed(
		#&"capim", "Capim Forrageiro", capim, 3, [1, 2, 2], GameEnums.ToolActionType.SCYTHE,
		#&"muda_capim", "Muda de Capim", "Touceira de capim forrageiro para formar pasto.", "res://old_assets/Items/sementes.png", 10.0, 5.0, true
	#)
	
	# 4. Pecuária & Agroindústria (A.5.2)
	_add_item(&"ovos", "Ovos Caipiras", "Ovos frescos de galinha caipira e galinha-d'angola.", "res://old_assets/Items/ovos.png", 50, 22.0, 0.0, 18.0, [GameEnums.CategoriesType.LIVESTOCK])
	_add_item(&"leite", "Leite Fresco", "Leite puro ordenhado pela manhã, base para queijos e manteiga.", "res://old_assets/Items/leite.png", 50, 26.0, 0.0, 20.0, [GameEnums.CategoriesType.LIVESTOCK])
	_add_item(&"queijo_curado", "Queijo Minas Curado", "Queijo artesanal curado na tábua de madeira. Alto valor no mercado!", "res://old_assets/Items/queijo_curado.png", 50, 80.0, 0.0, 38.0, [GameEnums.CategoriesType.ARTISAN])
	_add_item(&"rapadura", "Rapadura do Engenho", "Tijolo doce de cana fervida no tacho. Restaura muito fôlego no campo!", "res://old_assets/Items/rapadura.png", 50, 65.0, 0.0, 42.0, [GameEnums.CategoriesType.ARTISAN])
	_add_item(&"cachaca", "Cachaça da Vereda", "Destilada no engenho da fazenda e descansada em barril de amburana.", "res://old_assets/Items/cachaca.png", 50, 115.0, 0.0, 25.0, [GameEnums.CategoriesType.ARTISAN])
	_add_item(&"mel_silvestre", "Mel de Abelha Nativa", "Mel puro de florada do Cerrado, produzido sem agrotóxicos.", "res://old_assets/Items/mel_silvestre.png", 50, 90.0, 0.0, 35.0, [GameEnums.CategoriesType.ARTISAN])
	_add_item(&"linguica_curada", "Linguiça Caipira Curada", "Charcutaria artesanal defumada no fogão a lenha.", "res://old_assets/Items/linguica_curada.png", 50, 95.0, 0.0, 40.0, [GameEnums.CategoriesType.ARTISAN])
	_add_item(&"doce_compota", "Doce em Compota", "Compota artesanal preparada no tacho de cobre com frutas nativas.", "res://old_assets/Items/doce_compota.png", 50, 85.0, 0.0, 44.0, [GameEnums.CategoriesType.ARTISAN])
	_add_item(&"farinha_mandioca", "Farinha de Mandioca", "Farinha torrada crocante produzida na casa de farinha.", "res://old_assets/Items/farinha_mandioca.png", 50, 60.0, 0.0, 25.0, [GameEnums.CategoriesType.ARTISAN])
	_add_item(&"biofertilizante", "Biofertilizante Orgânico", "Adubo da composteira que nutre o solo sem prejudicar as abelhas nativas.", "res://old_assets/Items/biofertilizante.png", 99, 40.0, 25.0, 0.0, [GameEnums.CategoriesType.ARTISAN, GameEnums.CategoriesType.SUPPLY])

	# 5. Nós do Mundo (Árvores e Rochas para o WorldGenerator)
	_add_flora(&"baruzeiro", "Baruzeiro", "res://scenes/natureza/tree_baru.tscn", { madeira: 5 }, { 1: 2, 2: 3 }, baru, 0.30, 3)
	_add_flora(&"pequizeiro", "Pequizeiro", "res://scenes/natureza/tree_pequi.tscn", { madeira: 5 }, { 1: 2, 2: 3, 3: 4 }, pequi, 0.35, 4)
	_add_flora(&"cagaiteira", "Cagaiteira", "res://scenes/natureza/tree_cagaita.tscn", { madeira: 5 }, { 4: 2, 5: 3, 6: 4 }, cagaita, 0.35, 4)
	_add_flora(&"ipe_amarelo", "Ipê Amarelo", "res://scenes/natureza/tree_ipe_amaleo.tscn", { madeira: 5 }, { 4: 2, 5: 3, 6: 4 })
	_add_flora(&"ipe_roxo", "Ipê Roxo", "res://scenes/natureza/tree_ipe_roxo.tscn", { madeira: 5 }, { 4: 2, 5: 3, 6: 4 })

	_add_world_node(&"arbusto", "Mato Verde", "res://scenes/natureza/arbusto.tscn", 1.0, GameEnums.ToolActionType.SCYTHE, { _capim: 3 })
	_add_world_node(&"arbusto_florido", "Mato Florido", "res://scenes/natureza/arbusto_flor.tscn", 1.0, GameEnums.ToolActionType.SCYTHE, { _capim: 3 })
	_add_world_node(&"rocha", "Rocha do Cerrado", "res://scenes/natureza/pedra.tscn", 60.0, GameEnums.ToolActionType.PICKAXE, { pedra: 3 })
	_add_world_node(&"arvore_caida", "Árvore Seca Caída", "res://scenes/natureza/arvore_seca_caida.tscn", 60.0, GameEnums.ToolActionType.AXE, { madeira: 3 })

	# 6. Eventos Climáticos & Estações do Cerrado (Seca e Chuvosa - A.2.2 e A.4.3)
	var sol_cerrado := _add_weather(
		&"sol_cerrado", "Sol Forte do Cerrado",
		GameEnums.WeatherEventType.CLEAR_SKY, 2, 5,
		2.5, -0.35, 1.0
	)
	var nublado := _add_weather(
		&"nublado", "Céu Nublado",
		GameEnums.WeatherEventType.CLOUDY, 1, 3,
		-1.0, -0.10, 1.0
	)
	var chuva_manga := _add_weather(
		&"chuva_manga", "Chuva de Manga",
		GameEnums.WeatherEventType.MANGO_RAIN, 1, 2,
		-1.5, 0.80, 1.15
	)
	var bruma_manha := _add_weather(
		&"bruma_manha", "Bruma da Manhã (Frente Fria)",
		GameEnums.WeatherEventType.COLD_FRONT, 1, 2,
		-4.0, 0.10, 0.95
	)
	var chuva_plantio := _add_weather(
		&"chuva_plantio", "Chuva Boa de Plantio",
		GameEnums.WeatherEventType.REGULAR_RAIN, 2, 4,
		-2.0, 1.0, 1.25
	)
	var tempestade := _add_weather(
		&"tempestade", "Tempestade de Verão",
		GameEnums.WeatherEventType.STORM, 1, 2,
		-3.0, 1.25, 1.10
	)
	var veranico := _add_weather(
		&"veranico", "Veranico (Estiagem)",
		GameEnums.WeatherEventType.VERANICO, 2, 5,
		4.0, -0.50, 0.80
	)

	# Estação Seca (Meses 1 a 6): Predomínio de céu limpo, com frente fria e chuva de manga isolada
	_add_season(GameEnums.SeasonType.DRY, 31.0, 15.0, {
		sol_cerrado: 0.60,
		nublado: 0.15,
		bruma_manha: 0.15,
		chuva_manga: 0.10
	})

	# Estação Chuvosa (Meses 7 a 12): Predomínio de chuvas regulares, tempestades e veranico
	_add_season(GameEnums.SeasonType.RAINY, 30.0, 20.0, {
		chuva_plantio: 0.55,
		tempestade: 0.15,
		nublado: 0.15,
		veranico: 0.15
	})

# =========================================================================
# FUNÇÕES AUXILIARES DE REGISTRO
# =========================================================================

func _add_tool(
	id: StringName,
	nome: String,
	desc: String,
	icone: String,
	compra: float,
	acao: GameEnums.ToolActionType,
	energia: float,
	poder: int
) -> ToolResource:
	var t := ToolResource.new()
	t.id = id
	t.display_name = nome
	t.description = desc
	t.icon = load(icone) if ResourceLoader.exists(icone) else null
	t.max_stack = 1
	t.base_buy_price = compra
	t.base_sell_price = 0.0
	t.action_type = acao
	t.energy_cost = energia
	t.power_level = poder
	t.categories = [GameEnums.CategoriesType.TOOL]
	_items[id] = t
	return t

func _add_item(
	id: StringName,
	nome: String,
	desc: String,
	icone: String,
	stack: int,
	venda: float,
	compra: float,
	energia_rec: float,
	cats: Array[GameEnums.CategoriesType]
) -> ItemResource:
	var item: ItemResource = ConsumableResource.new() if energia_rec > 0.0 else ItemResource.new()
	if item is ConsumableResource:
		item.energy_restored = energia_rec
	item.id = id
	item.display_name = nome
	item.description = desc
	item.icon = load(icone) if ResourceLoader.exists(icone) else null
	item.max_stack = stack
	item.base_sell_price = venda
	item.base_buy_price = compra
	item.categories = cats
	_items[id] = item
	return item

func _add_crop_and_seed(
	id: StringName,
	nome: String,
	colheita: ItemResource,
	qtd: int,
	dias: Array[int],
	ferramenta: GameEnums.ToolActionType,
	seed_id: StringName,
	seed_nome: String,
	seed_desc: String,
	seed_icone: String,
	compra_sem: float,
	venda_sem: float,
	crop_tres_path: String = "",
	perene: bool = false
) -> void:
	var crop: CropResource = null
	
	if crop_tres_path != "" and ResourceLoader.exists(crop_tres_path):
		crop = load(crop_tres_path) as CropResource
	
	if crop == null:
		print("nao tem milho")
		crop = CropResource.new()
		crop.id = StringName("crop_" + String(id))
		crop.display_name = nome
		crop.days_per_stage = {
			GameEnums.GrowthStage.SEED: dias[0],
			GameEnums.GrowthStage.SPROUT: dias[1],
			GameEnums.GrowthStage.GROWING: dias[2],
			GameEnums.GrowthStage.MATURE: dias[3] if dias.size() > 3 else 0,
			GameEnums.GrowthStage.HARVESTABLE: 0
		}
		crop.harvest_tool = ferramenta
		crop.is_perennial = perene
	else:
		print ("milho existe")
	
	if crop.harvest_outputs.is_empty():
		crop.harvest_outputs = { colheita: qtd }
	
	_crops[crop.id] = crop

	var seed_item := SeedResource.new()
	seed_item.id = seed_id
	seed_item.display_name = seed_nome
	seed_item.description = seed_desc
	seed_item.icon = load(seed_icone) if ResourceLoader.exists(seed_icone) else null
	seed_item.max_stack = 99
	seed_item.base_buy_price = compra_sem
	seed_item.base_sell_price = venda_sem
	seed_item.crop_data = crop
	seed_item.categories = [GameEnums.CategoriesType.SEED, GameEnums.CategoriesType.SUPPLY]
	_items[seed_item.id] = seed_item

func _add_flora(
	id: StringName,
	nome: String,
	cena_path: String,
	loot: Dictionary[ItemResource, int],
	meses_estagios: Dictionary[int, int],
	fruto: ItemResource = null,
	chance_drop: float = 0.0,
	estagio_drop: int = 4,
	em_cluster: bool = true,
	qtd_spawn: int = 15,
	itens_cluster: int = 8,
	hp: float = 100.0,
	ferramenta: GameEnums.ToolActionType = GameEnums.ToolActionType.AXE
) -> FloraResource:
	var f := FloraResource.new()
	f.id = id
	f.display_name = nome
	f.scene = load(cena_path)
	f.max_hp = hp
	f.required_tool = ferramenta
	f.destroy_loot = loot
	f.stage_by_month = meses_estagios
	f.drop_item = fruto
	f.drop_chance_per_day = chance_drop
	f.drop_stage = estagio_drop
	f.spawns_in_cluster = em_cluster
	f.spawn_count = qtd_spawn
	f.items_per_cluster = itens_cluster
	_world_nodes[id] = f
	return f

func _add_world_node(
	id: StringName,
	nome: String,
	cena_path: String,
	hp: float,
	ferramenta: GameEnums.ToolActionType,
	loot: Dictionary[ItemResource, int],
	em_cluster: bool = false,
	qtd_spawn: int = 50
) -> WorldNodeResource:
	var n := WorldNodeResource.new()
	n.id = id
	n.display_name = nome
	n.scene = load(cena_path)
	n.max_hp = hp
	n.required_tool = ferramenta
	n.destroy_loot = loot
	n.spawns_in_cluster = em_cluster
	n.spawn_count = qtd_spawn
	_world_nodes[id] = n
	return n

func _add_weather(
	id: StringName,
	nome: String,
	tipo: GameEnums.WeatherEventType,
	min_dias: int,
	max_dias: int,
	mod_temp: float,
	mod_umidade: float,
	mod_crescimento: float
) -> WeatherEventResource:
	var w := WeatherEventResource.new()
	w.id = id
	w.display_name = nome
	w.weather_type = tipo
	w.min_duration_days = min_dias
	w.max_duration_days = max_dias
	w.temperature_modifier = mod_temp
	w.soil_moisture_modifier = mod_umidade
	w.crop_growth_modifier = mod_crescimento
	_weathers[id] = w
	return w

func _add_season(
	tipo: GameEnums.SeasonType,
	temp_max: float,
	temp_min: float,
	climas_possiveis: Dictionary[WeatherEventResource, float]
) -> SeasonResource:
	var s := SeasonResource.new()
	s.season_type = tipo
	s.base_high_temperature = temp_max
	s.base_low_temperature = temp_min
	s.possible_weathers = climas_possiveis
	_seasons[tipo] = s
	return s
