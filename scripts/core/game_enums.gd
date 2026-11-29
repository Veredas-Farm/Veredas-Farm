class_name GameEnums
extends RefCounted

enum SeasonType {
	RAINY,           # 3 meses (ex: Meses 1 a 3)
	DRY              # 3 meses (ex: Meses 4 a 6)
}

enum Month {
	MONTH_1 = 1,
	MONTH_2 = 2,
	MONTH_3 = 3,
	MONTH_4 = 4,
	MONTH_5 = 5,
	MONTH_6 = 6
}

enum FloraStage {
	DEFAULT = 1,
	FLOWERING = 2,
	GREEN_FRUIT = 3,
	FRUIT = 4,
	DRY = 5,
	SPROUTING = 6
}

enum GrowthStage {
	SEED        = 0, # Semente recém-plantada no solo
	SPROUT      = 1, # Broto / planta pequena
	GROWING     = 2, # Em crescimento / vegetativo (planta grande)
	HARVESTABLE = 3, # Pronta para colheita (ou frutificando)
	WILTED      = 4  # Murcha
}

enum ToolActionType {
	HAND,
	HOE,           # Enxada: ara a grama
	WATERING_CAN,  # Regador: irriga solo arado
	AXE,           # Machado: corta árvores (MVP2)
	PICKAXE,       # Picareta: quebra pedras (MVP2)
	SCYTHE,        # Foice: limpa o mato
	MACHETE        # Facão: pode limpar o mato e algumas plantações como cana-de-açúcar
}

enum WeatherEventType {
	CLEAR_SKY,     # Sol / Céu Limpo (padrão na Seca)
	CLOUDY,        # Nublado / Amenizado
	REGULAR_RAIN,  # Chuva Regular (padrão nas Águas)
	STORM,         # Tempestade / Chuva Forte
	MANGO_RAIN,    # Micro-evento (Seca): Chuva de Manga isolada
	VERANICO,      # Micro-evento (Chuvosa): Estiagem repentina
	COLD_FRONT     # Micro-evento: Frente Fria / Bruma da Manhã
}

enum CategoriesType {
	SELLABLE,
	BUYABLE,
	TOOL,       # Ferramentas (Enxada, Regador, Machado, Picareta, Foice, Facão)
	SEED,       # Sementes
	SUPPLY,     # Insumos (Sementes, Biofertilizante, Ração)
	CROP,       # Lavouras / Colheitas (Milho, Feijão, Mandioca, Soja, etc.)
	FORAGE,     # Extrativismo do Cerrado (Pequi, Castanha de Baru, Cagaita, Buriti)
	LIVESTOCK,  # Pecuária (Ovos, Leite)
	ARTISAN,    # Agroindústria / Artesanal (Queijo, Rapadura, Cachaça, Mel, Compota, Farinha)
	MATERIAL    # Recursos brutos / Construção (Madeira, Pedra)
}
