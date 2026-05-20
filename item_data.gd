extends Resource
class_name ItemData

enum Type { FERRAMENTA, SEMENTE }

@export var nome: String = ""
@export var icone: Texture2D
@export var tipo: Type
@export var custo_energia: int = 0
@export var atlas_da_planta: Vector2i

func usar(mapa: TileMap, posicao_grid: Vector2i, jogador) -> bool:
	return false
