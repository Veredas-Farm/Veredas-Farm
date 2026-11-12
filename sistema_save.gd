extends Node

const CAMINHO_SAVE: String = "user://save_veredas.json"

# Guarda o estado persistente dos objetos da fazenda
var estado_fazenda: Dictionary = {
	"arvores_removidas": [], # Lista de IDs ou posições das árvores derrubadas
	"arvores_ativas": [],    # Lista de {id, tipo, x, y}
	"solo_cultivado": {}     # Ex: {"10,12": {"estado": "arado", "planta": "milho", "dias": 1}}
}

func existe_save() -> bool:
	return FileAccess.file_exists(CAMINHO_SAVE)

func salvar_jogo() -> bool:
	var pacote_save: Dictionary = {
		"versao": 1,
		"dados_jogador": {
			"energia": DadosJogo.energia,
			"sono": DadosJogo.sono,
			"dia_atual": DadosJogo.dia_atual,
			"mes_atual": DadosJogo.mes_atual,
			"estacao_atual": DadosJogo.estacao_atual,
			"evento_climatico": DadosJogo.evento_climatico,
			"fator_mercado_diario": DadosJogo.fator_mercado_diario,
			"saldo_reais": DadosJogo.saldo_reais,
			"divida_cooperativa": DadosJogo.divida_cooperativa,
			"divida_pronaf": DadosJogo.divida_pronaf,
			"receita_varejo_pendente": DadosJogo.receita_varejo_pendente,
			"entregas_correio_pendentes": DadosJogo.entregas_correio_pendentes,
			"historico_transacoes": DadosJogo.historico_transacoes,
			"slots": DadosJogo.slots,
			"armazem_slots": DadosJogo.armazem_slots,
			"slot_ativo": DadosJogo.slot_ativo,
			"contratos_encomendas": DadosJogo.contratos_encomendas
		},
		"fazenda": estado_fazenda
	}

	var arquivo := FileAccess.open(CAMINHO_SAVE, FileAccess.WRITE)
	if arquivo == null:
		push_error("Erro ao abrir arquivo para salvar: " + str(FileAccess.get_open_error()))
		return false

	var json_texto: String = JSON.stringify(pacote_save, "\t")
	arquivo.store_string(json_texto)
	arquivo.close()
	print("Jogo salvo com sucesso em: ", ProjectSettings.globalize_path(CAMINHO_SAVE))
	return true

func carregar_jogo() -> bool:
	if not existe_save():
		return false

	var arquivo := FileAccess.open(CAMINHO_SAVE, FileAccess.READ)
	if arquivo == null:
		return false

	var json_texto: String = arquivo.get_as_text()
	arquivo.close()

	var json := JSON.new()
	var erro: Error = json.parse(json_texto)
	if erro != OK:
		push_error("Arquivo de save corrompido na linha " + str(json.get_error_line()))
		return false

	var dados: Dictionary = json.data
	if not dados.has("dados_jogador"):
		return false

	# 1. Restaura DadosJogo
	var dj: Dictionary = dados["dados_jogador"]
	DadosJogo.energia = float(dj.get("energia", 100.0))
	DadosJogo.sono = float(dj.get("sono", 100.0))
	DadosJogo.dia_atual = int(dj.get("dia_atual", 1))
	DadosJogo.mes_atual = int(dj.get("mes_atual", 1))
	DadosJogo.estacao_atual = str(dj.get("estacao_atual", "Estação Seca"))
	DadosJogo.evento_climatico = str(dj.get("evento_climatico", "Sol do Cerrado"))
	DadosJogo.fator_mercado_diario = float(dj.get("fator_mercado_diario", 1.0))
	DadosJogo.saldo_reais = int(dj.get("saldo_reais", 650))
	DadosJogo.divida_cooperativa = int(dj.get("divida_cooperativa", 0))
	DadosJogo.divida_pronaf = int(dj.get("divida_pronaf", 0))
	DadosJogo.receita_varejo_pendente = int(dj.get("receita_varejo_pendente", 0))
	DadosJogo.entregas_correio_pendentes = dj.get("entregas_correio_pendentes", [])
	DadosJogo.historico_transacoes = dj.get("historico_transacoes", [])
	DadosJogo.slots = dj.get("slots", [])
	DadosJogo.armazem_slots = dj.get("armazem_slots", [])
	DadosJogo.slot_ativo = int(dj.get("slot_ativo", 0))
	if dj.has("contratos_encomendas"):
		DadosJogo.contratos_encomendas = dj["contratos_encomendas"]

	# 2. Restaura estado da fazenda
	if dados.has("fazenda"):
		estado_fazenda = dados["fazenda"]

	# 3. Notifica a HUD e o resto do jogo para atualizarem a tela
	DadosJogo.inventario_atualizado.emit()
	DadosJogo.slot_ativo_alterado.emit(DadosJogo.slot_ativo)
	DadosJogo.saldo_alterado.emit(DadosJogo.saldo_reais)
	DadosJogo.atributos_alterados.emit(DadosJogo.energia, DadosJogo.sono)
	#DadosJogo.dia_avancou.emit(DadosJogo.dia_atual, DadosJogo.estacao_atual, DadosJogo.evento_climatico)

	return true

func apagar_save() -> void:
	if existe_save():
		DirAccess.remove_absolute(CAMINHO_SAVE)
