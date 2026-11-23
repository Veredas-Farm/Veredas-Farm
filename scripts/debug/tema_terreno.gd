extends Node
## Depuração: F6 alterna o tema do terreno (troca só as texturas dos atlas).
## Todos os temas têm o mesmo layout de atlas (mesmo kit-*.json de estrutura).

const PASTA := "res://old_assets/terreno/temas/"
const TEMAS := ["moss_cores_folhas", "moss_cores_jogo", "sdxl", "folha_nativa", "folha_nativa_calma"]

@export var terreno: TileMapLayer
@export var decoracao: TileMapLayer

var _i := 0
var _aviso: Label


func _ready() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 100
	add_child(camada)
	_aviso = Label.new()
	_aviso.position = Vector2(8, 8)
	_aviso.visible = false
	camada.add_child(_aviso)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6:
		for _k in TEMAS.size():
			_i = (_i + 1) % TEMAS.size()
			if ResourceLoader.exists(PASTA + TEMAS[_i] + "_terreno.png"):
				break
		_aplicar(TEMAS[_i])


func _aplicar(tema: String) -> void:
	for par in [[terreno, "_terreno.png"], [decoracao, "_decor.png"]]:
		var layer: TileMapLayer = par[0]
		if layer and layer.tile_set:
			var src := layer.tile_set.get_source(layer.tile_set.get_source_id(0)) as TileSetAtlasSource
			src.texture = load(PASTA + tema + par[1])
	_aviso.text = "terreno: " + tema + " (F6)"
	_aviso.visible = true
	await get_tree().create_timer(2.5).timeout
	_aviso.visible = false
