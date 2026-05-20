extends ItemData
class_name EnxadaItem

var id_grama_pura = Vector2i(5, 3)
var id_terra_arada = Vector2i(3, 2)

func usar(mapa: TileMap, posicao_grid: Vector2i, jogador) -> bool:
	if jogador.energia < custo_energia:
		return false
		
	if mapa.get_cell_atlas_coords(0, posicao_grid) == id_grama_pura:
		mapa.set_cell(0, posicao_grid, 1, id_terra_arada)
		jogador.energia -= custo_energia
		return true
	return false
