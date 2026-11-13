extends Node2D

@export_category("Cenas de Árvores")
@export var cena_arvore_5: PackedScene = preload("res://scenes/natureza/arvore_5.tscn")
@export var cena_arvore_6: PackedScene = preload("res://scenes/natureza/arvore_6.tscn")
@export var cena_arvore_seca_caida: PackedScene = preload("res://scenes/natureza/arvore_seca_caida.tscn")

@export_category("Cenas de Troncos e Pedras")
@export var cena_pedra: PackedScene = preload("res://scenes/natureza/pedra.tscn")
@export var cena_tronco_caido: PackedScene = preload("res://scenes/natureza/tronco_caido.tscn")
@export var cena_tronco_caido2: PackedScene = preload("res://scenes/natureza/tronco_caido2.tscn")
@export var cena_tronco_caido3: PackedScene = preload("res://scenes/natureza/tronco_caido3.tscn")
@export var cena_tronco_caido4: PackedScene = preload("res://scenes/natureza/tronco_caido4.tscn")

@export_category("Cenas de Arbustos")
@export var cena_arbusto: PackedScene = preload("res://scenes/natureza/arbusto.tscn")
@export var cena_arbusto_flor: PackedScene = preload("res://scenes/natureza/arbusto_flor.tscn")

@export_category("Configuracoes de Spawn")
@export var limite_min: Vector2 = Vector2(-3000, -3000)
@export var limite_max: Vector2 = Vector2(3000, 3000)
@export var raio_distancia_estruturas: float = 150.0
@export var raio_distancia_buriti: float = 100.0
@export var raio_distancia_cerca: float = 50.0
@export var distancia_minima: float = 24.0

@onready var terrain_layer: TileMapLayer = $MapLayers/TerrainLayer
@onready var fence_layer: TileMapLayer = $MapLayers/FenceLayer
@onready var buritis_layer: TileMapLayer = $MapLayers/Buritis
@onready var flora_container: Node2D = $Flora
@onready var structures_container: Node2D = $Structures

var posicoes_estruturas: Array[Vector2] = []
var posicoes_buritis: Array[Vector2] = []
var posicoes_cercas: Array[Vector2] = []
var posicoes_ocupadas: Array[Vector2] = []

func _ready() -> void:
	# Salva automaticamente sempre que o jogador dormir ou desmaiar
	DadosJogo.dia_avancou.connect(_ao_avancar_dia)
	
	if SistemaSave.existe_save():
		print("Save encontrado! Restaurando fazenda...")
		SistemaSave.carregar_jogo()
		_restaurar_flora_do_save()
	else:
		print("Novo jogo! Gerando vegetação do Cerrado...")
		_gerar_novo_mundo()
		_salvar_estado_atual()

# ==============================================================================
# GERAÇÃO DE NOVO MUNDO E RESTAURAÇÃO DO SAVE
# ==============================================================================
func _gerar_novo_mundo() -> void:
	coletar_posicoes_existentes()
	
	# 1. Geração de árvores em clusters
	if cena_arvore_5: gerar_clusters(cena_arvore_5, 20, 10)
	if cena_arvore_6: gerar_clusters(cena_arvore_6, 20, 10)
	if cena_arvore_seca_caida: gerar_clusters(cena_arvore_seca_caida, 10, 3)
	
	# 2. Pedras e Troncos Caídos espalhados
	if cena_pedra: gerar_elementos_aleatorios(cena_pedra, 30)
	if cena_tronco_caido: gerar_elementos_aleatorios(cena_tronco_caido, 15)
	if cena_tronco_caido2: gerar_elementos_aleatorios(cena_tronco_caido2, 15)
	if cena_tronco_caido3: gerar_elementos_aleatorios(cena_tronco_caido3, 15)
	if cena_tronco_caido4: gerar_elementos_aleatorios(cena_tronco_caido4, 15)
	
	# 3. Arbustos espalhados
	if cena_arbusto: gerar_elementos_aleatorios(cena_arbusto, 500)
	if cena_arbusto_flor: gerar_elementos_aleatorios(cena_arbusto_flor, 300)

func _restaurar_flora_do_save() -> void:
	var itens_salvos: Array = SistemaSave.estado_fazenda.get("flora_ativa", [])
	var cache_cenas: Dictionary = {}
	
	for item in itens_salvos:
		var caminho: String = item.get("cena", "")
		if caminho == "" or not ResourceLoader.exists(caminho):
			continue
			
		# Usa cache para carregar os ~900 objetos instantaneamente sem travar
		if not cache_cenas.has(caminho):
			cache_cenas[caminho] = load(caminho)
			
		var cena: PackedScene = cache_cenas[caminho]
		var objeto = cena.instantiate()
		if objeto is Node2D:
			objeto.global_position = Vector2(float(item["x"]), float(item["y"]))
		flora_container.add_child(objeto)

func _ao_avancar_dia(_dia: int, _estacao: String, _clima: String) -> void:
	_salvar_estado_atual()

func _salvar_estado_atual() -> void:
	print("Salvando o dia")
	var lista_flora: Array = []
	for filho in flora_container.get_children():
		if filho is Node2D and not filho.is_queued_for_deletion() and filho.scene_file_path != "":
			lista_flora.append({
				"cena": filho.scene_file_path,
				"x": filho.global_position.x,
				"y": filho.global_position.y
			})
			
	SistemaSave.estado_fazenda["flora_ativa"] = lista_flora
	SistemaSave.salvar_jogo()

# ==============================================================================
# LÓGICA ORIGINAL DE SPAWN PROCEDURAL
# ==============================================================================
func coletar_posicoes_existentes() -> void:
	posicoes_estruturas.clear()
	posicoes_buritis.clear()
	posicoes_cercas.clear()

	if structures_container:
		for struct in structures_container.get_children():
			if struct is Node2D:
				posicoes_estruturas.append(struct.global_position)
				
	if buritis_layer:
		for b_cell in buritis_layer.get_used_cells():
			posicoes_buritis.append(buritis_layer.to_global(buritis_layer.map_to_local(b_cell)))

	if fence_layer:
		for f_cell in fence_layer.get_used_cells():
			posicoes_cercas.append(fence_layer.to_global(fence_layer.map_to_local(f_cell)))

func gerar_clusters(cena: PackedScene, qtd_clusters: int, itens_por_cluster: int) -> void:
	for c in range(qtd_clusters):
		var centro = obter_posicao_valida()
		if centro == Vector2.ZERO:
			continue
			
		for i in range(itens_por_cluster):
			var offset = Vector2(randf_range(-64, 64), randf_range(-64, 64))
			var pos_candidata = centro + offset
			
			if eh_posicao_valida(pos_candidata):
				instanciar_objeto(cena, pos_candidata)

func gerar_elementos_aleatorios(cena: PackedScene, quantidade: int) -> void:
	var gerados = 0
	var tentativas = 0
	
	# Corrigido: quantidade * 10 (estava sem o * antes)
	while gerados < quantidade and tentativas < quantidade * 10:
		tentativas += 1
		var pos = Vector2(
			randf_range(limite_min.x, limite_max.x),
			randf_range(limite_min.y, limite_max.y)
		)
		
		if eh_posicao_valida(pos):
			instanciar_objeto(cena, pos)
			gerados += 1

func instanciar_objeto(cena: PackedScene, pos: Vector2) -> void:
	var objeto = cena.instantiate()
	
	if objeto is Node2D:
		objeto.global_position = pos
		
	flora_container.add_child(objeto)
	posicoes_ocupadas.append(pos)

func obter_posicao_valida() -> Vector2:
	for t in range(100):
		var pos = Vector2(
			randf_range(limite_min.x, limite_max.x),
			randf_range(limite_min.y, limite_max.y)
		)
		if eh_posicao_valida(pos):
			return pos
	return Vector2.ZERO

func eh_posicao_valida(pos: Vector2) -> bool:
	if pos.x < limite_min.x or pos.x > limite_max.x or pos.y < limite_min.y or pos.y > limite_max.y:
		return false
		
	if terrain_layer:
		var cell_coords = terrain_layer.local_to_map(terrain_layer.to_local(pos))
		var tile_data: TileData = terrain_layer.get_cell_tile_data(cell_coords)
		
		if tile_data == null or tile_data.get_custom_data("a") != "grama":
			return false

	for pos_cerca in posicoes_cercas:
		if pos.distance_to(pos_cerca) < raio_distancia_cerca:
			return false

	for pos_buriti in posicoes_buritis:
		if pos.distance_to(pos_buriti) < raio_distancia_buriti:
			return false

	for pos_struct in posicoes_estruturas:
		if pos.distance_to(pos_struct) < raio_distancia_estruturas:
			return false
				
	for pos_ocupada in posicoes_ocupadas:
		if pos.distance_to(pos_ocupada) < distancia_minima:
			return false
			
	return true
