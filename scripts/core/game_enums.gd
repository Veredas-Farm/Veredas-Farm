class_name GameEnums
extends RefCounted

enum SeasonType {
	RAINY,           # 3 meses (ex: Meses 1 a 3)
	DRY              # 3 meses (ex: Meses 4 a 6)
}

enum GrowthStage {
	SEED        = 0, # Semente recém-plantada no solo
	SPROUT      = 1, # Broto / planta pequena
	GROWING     = 2, # Em crescimento / vegetativo (planta grande)
	MATURE      = 3, # Adulta
	HARVESTABLE = 4, # Pronta para colheita (ou frutificando)
	WILTED      = 5  # Murcha
}

enum ToolActionType {
	NONE,
	HOE,           # Enxada: ara a grama
	WATERING_CAN,  # Regador: irriga solo arado
	AXE,           # Machado: corta árvores (MVP2)
	PICKAXE,       # Picareta: quebra pedras (MVP2)
	SCYTHE         # Facão: limpa o mato e colhe algumas plantações como cana-de-açúcar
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
	NONE,
	TOOL,
	FORAGING,
	CROP,
	SELLABLE,
	BUYABLE
}
