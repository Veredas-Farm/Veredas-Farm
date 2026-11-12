extends Node

var jogador_atual: CharacterBody2D = null
var _acao_pendente: Dictionary = {}

func _ready() -> void:
	# Escuta as mudanças de energia/sono do DadosJogo em qualquer cena
	DadosJogo.atributos_alterados.connect(_verificar_desmaio)
	DadosJogo.dia_avancou.connect(_ao_avancar_dia)

func registrar_jogador(jogador: CharacterBody2D) -> void:
	jogador_atual = jogador
	
	if not jogador_atual.acao_primaria.is_connected(_processar_acao_primaria):
		jogador_atual.acao_primaria.connect(_processar_acao_primaria)
		jogador_atual.acao_secundaria.connect(_processar_acao_secundaria)
		jogador_atual.acao_concluida.connect(_ao_concluir_acao)
		jogador_atual.acao_cancelada.connect(_ao_cancelar_acao)
		jogador_atual.andou.connect(_processar_caminhada)

func _processar_acao_primaria(alvo: Object, pos: Vector2) -> void:
	if jogador_atual == null:
		return

	if alvo != null and alvo.has_method("interagir"):
		alvo.interagir(jogador_atual)
		return

	var slot: Dictionary = DadosJogo.slots[DadosJogo.slot_ativo]
	var item_id: String = slot["id"]
	if item_id == "":
		return

	var info: Dictionary = DadosJogo.obter_dados_item(item_id)
	var categoria: String = info.get("categoria", "")

	# 3. Ferramentas ou Insumos (sementes, biofertilizante)
	if categoria == "Ferramenta" or categoria == "Insumo":
		var custo: float = float(info.get("energia_uso", 3.0))
		if DadosJogo.energia < custo:
			DadosJogo.notificacao_celular.emit("Sem energia para usar %s!" % info["nome"])
			return

		# Guarda o que deve acontecer assim que a animação terminar
		_acao_pendente = {
			"item_id": item_id,
			"alvo": alvo,
			"pos": pos
		}

		# Manda o jogador tocar a animação (ex: "enxada", "regador", "sementes")
		jogador_atual.animar(item_id)

func _ao_concluir_acao(nome_animacao: String) -> void:
	if _acao_pendente.is_empty():
		return

	var item_id: String = _acao_pendente["item_id"]
	var alvo: Object = _acao_pendente["alvo"]
	var pos: Vector2 = _acao_pendente["pos"]
	_acao_pendente.clear()

	# Desconta energia / consome insumo no DadosJogo
	var resultado: String = DadosJogo.usar_item_por_id(item_id)
	if resultado != "":
		DadosJogo.notificacao_celular.emit(resultado)

	# Aplica o efeito no objeto atingido (ex: árvore, pedra, solo)
	if alvo != null and alvo.has_method("receber_acao"):
		alvo.receber_acao(item_id, pos)

func _ao_cancelar_acao(nome_animacao: String) -> void:
	# Se a animação não existir no AnimatedSprite2D, ainda assim aplica o efeito para não travar o jogo
	if not _acao_pendente.is_empty():
		_ao_concluir_acao(nome_animacao)

func _processar_acao_secundaria(alvo: Object, pos: Vector2) -> void:
	var slot: Dictionary = DadosJogo.slots[DadosJogo.slot_ativo]
	var item_id: String = slot["id"]
	if item_id == "":
		return

	var info: Dictionary = DadosJogo.obter_dados_item(item_id)
	# Come o item selecionado se ele recuperar energia
	if int(info.get("energia_recupera", 0)) > 0:
		DadosJogo.usar_item_por_id(item_id)

func _processar_caminhada(delta: float) -> void:
	DadosJogo.consumir_energia(0.01)

func _verificar_desmaio(energia: float, sono: float) -> void:
	if jogador_atual == null or jogador_atual.estado == jogador_atual.Estado.DESMAIADO:
		return

	if energia <= 0.0 or sono <= 0.0:
		var por_sono: bool = sono <= 0.00
		var por_energia: bool = energia <= 0.0

		await jogador_atual.desmaiar()
		DadosJogo.processar_desmaio(por_sono, por_energia)
		jogador_atual.acordar()

func _ao_avancar_dia(_dia: int, _estacao: String, _clima: String) -> void:
	if jogador_atual != null and jogador_atual.estado != jogador_atual.Estado.DESMAIADO:
		jogador_atual.acordar()
