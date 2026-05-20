extends ItemData
class_name RegadorItem

var id_terra_arada = Vector2i(3, 2)
var id_terra_molhada = Vector2i(10, 1)

func usar(mapa: TileMap, posicao_grid: Vector2i, jogador) -> bool:
	if jogador.energia < custo_energia:
		return false
		
	if mapa.get_cell_atlas_coords(0, posicao_grid) == id_terra_arada:
		mapa.set_cell(0, posicao_grid, 1, id_terra_molhada)
		jogador.energia -= custo_energia
		return true
	return false
