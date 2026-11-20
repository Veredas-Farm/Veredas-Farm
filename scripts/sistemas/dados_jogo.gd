extends Node

## Sistema Central de Itens, Inventário, Atributos (Energia/Sono),
## Calendário Sazonal do Cerrado e Economia Dinâmica (Veredas Farm).

signal inventario_atualizado
signal slot_ativo_alterado(indice: int)
signal saldo_alterado(novo_saldo: int)
signal atributos_alterados(energia: float, sono: float)
signal notificacao_celular(mensagem: String)
signal dia_avancou(dia: int, estacao: String, clima: String)

static var instancia: DadosJogo

# Atributos do Personagem (A.3.1)
var energia_maxima: float = 100.0
var energia: float = 100.0
var sono_maximo: float = 100.0
var sono: float = 100.0 # 100 = descansado, 0 = exausto

# Calendário Sazonal e Clima (A.2.2 e A.4.3)
var dia_atual: int = 1
var mes_atual: int = 1 # 10 dias por mês
var estacao_atual: String = "Estação Seca" # Estação Seca ou Estação Chuvosa
var evento_climatico: String = "Sol do Cerrado"
var fator_mercado_diario: float = 1.0

# Sistema Monetário e Financiamento (A.6)
var saldo_reais: int = 650
var divida_cooperativa: int = 0
var divida_pronaf: int = 0
var receita_varejo_pendente: int = 0
var entregas_correio_pendentes: Array = [] # Array de {id, qtd, nome}
var historico_transacoes: Array = [] # Array de Strings

# Inventário (50 slots no armazem, 10 Hotbar 1..0)
const TOTAL_SLOTS_INVENTARIO: int = 10
const TOTAL_SLOTS_ARMAZEM: int = 50
var armazem_slots: Array = [] # Array de {id: String, qtd: int} (24 slots do armazém)
var slots: Array = [] # Array de {id: String, qtd: int}
var slot_ativo: int = 0

# Catálogo Completo de Itens com Pixel Art (Gerados via PixelLab seguindo spritesheet.png)
var catalogo_itens: Dictionary = {
	# Ferramentas (A.3.1)
	"enxada": {
		"nome": "Enxada de Ferro",
		"categoria": "Ferramenta",
		"icone": "res://old_assets/Items/enxada.png",
		"preco_venda": 0,
		"preco_compra": 80,
		"energia_uso": 4.0,
		"energia_recupera": 0,
		"descricao": "Prepara a terra bruta do Cerrado para o plantio agrícola."
	},
	"regador": {
		"nome": "Regador de Zinco",
		"categoria": "Ferramenta",
		"icone": "res://old_assets/Items/regador.png",
		"preco_venda": 0,
		"preco_compra": 75,
		"energia_uso": 3.0,
		"energia_recupera": 0,
		"descricao": "Essencial para irrigar as lavouras durante a Estação Seca e Veranicos."
	},
	"machado": {
		"nome": "Machado Caipira",
		"categoria": "Ferramenta",
		"icone": "res://old_assets/Items/machado.png",
		"preco_venda": 0,
		"preco_compra": 95,
		"energia_uso": 5.0,
		"energia_recupera": 0,
		"descricao": "Corta lenha seca e limpa galhos mantendo árvores nativas em pé."
	},
	"picareta": {
		"nome": "Picareta de Aço",
		"categoria": "Ferramenta",
		"icone": "res://old_assets/Items/picareta.png",
		"preco_venda": 0,
		"preco_compra": 95,
		"energia_uso": 5.0,
		"energia_recupera": 0,
		"descricao": "Quebra rochas para abrir área de cultivo e obter pedra de construção."
	},
	"foice": {
		"nome": "Foice de Roçar",
		"categoria": "Ferramenta",
		"icone": "res://old_assets/Items/foice.png",
		"preco_venda": 0,
		"preco_compra": 70,
		"energia_uso": 3.0,
		"energia_recupera": 0,
		"descricao": "Colhe capim forrageiro e grãos para abastecer os silos de ração."
	},
	# Extrativismo do Cerrado (A.4.1)
	"pequi": {
		"nome": "Pequi do Cerrado",
		"categoria": "Extrativismo",
		"icone": "res://old_assets/Items/pequi.png",
		"preco_venda": 28,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 20,
		"descricao": "Ouro do Cerrado (Estação Seca). Atrai o Lobo-guará, que afasta os javalis!"
	},
	"castanha_baru": {
		"nome": "Castanha de Baru",
		"categoria": "Extrativismo",
		"icone": "res://old_assets/Items/castanha_baru.png",
		"preco_venda": 36,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 26,
		"descricao": "Amêndoa nativa super nutritiva coletada na Estação Seca."
	},
	"cagaita": {
		"nome": "Cagaita Silvestre",
		"categoria": "Extrativismo",
		"icone": "res://old_assets/Items/cagaita.png",
		"preco_venda": 22,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 16,
		"descricao": "Fruta nativa da Estação Chuvosa, excelente para geleias e sucos."
	},
	"buriti": {
		"nome": "Fruto de Buriti",
		"categoria": "Extrativismo",
		"icone": "res://old_assets/Items/buriti.png",
		"preco_venda": 30,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 22,
		"descricao": "Colhido nas palmeiras das veredas d'água na Estação Chuvosa."
	},
	# Culturas Oficiais da Fazenda (A.5.1)
	"milho": {
		"nome": "Espiga de Milho",
		"categoria": "Lavoura",
		"icone": "res://old_assets/Items/milho.png",
		"preco_venda": 18,
		"preco_compra": 8,
		"energia_uso": 0.0,
		"energia_recupera": 14,
		"descricao": "Cresce rápido. Base para ração animal e farinha no moinho."
	},
	"feijao": {
		"nome": "Feijão da Roça",
		"categoria": "Lavoura",
		"icone": "res://old_assets/Items/feijao.png",
		"preco_venda": 24,
		"preco_compra": 10,
		"energia_uso": 0.0,
		"energia_recupera": 15,
		"descricao": "Cultura rápida e essencial para os contratos de encomendas."
	},
	"mandioca": {
		"nome": "Raiz de Mandioca",
		"categoria": "Lavoura",
		"icone": "res://old_assets/Items/mandioca.png",
		"preco_venda": 32,
		"preco_compra": 12,
		"energia_uso": 0.0,
		"energia_recupera": 18,
		"descricao": "Muito lucrativa e crucial para produzir farinha torrada e polvilho."
	},
	"arroz": {
		"nome": "Feixe de Arroz",
		"categoria": "Lavoura",
		"icone": "res://old_assets/Items/arroz.png",
		"preco_venda": 26,
		"preco_compra": 11,
		"energia_uso": 0.0,
		"energia_recupera": 14,
		"descricao": "Exige bastante umidade, ideal para o auge da Estação Chuvosa."
	},
	"cana": {
		"nome": "Cana-de-Açúcar",
		"categoria": "Lavoura",
		"icone": "res://old_assets/Items/cana.png",
		"preco_venda": 28,
		"preco_compra": 12,
		"energia_uso": 0.0,
		"energia_recupera": 12,
		"descricao": "Usada no engenho para produzir melaço, rapadura e cachaça artesanal."
	},
	"abobora": {
		"nome": "Abóbora Cabotiá",
		"categoria": "Lavoura",
		"icone": "res://old_assets/Items/abobora.png",
		"preco_venda": 34,
		"preco_compra": 14,
		"energia_uso": 0.0,
		"energia_recupera": 22,
		"descricao": "Cultura rasteira perfeita para doces em compota no fogão a lenha."
	},
	"melancia": {
		"nome": "Melancia de Verão",
		"categoria": "Lavoura",
		"icone": "res://old_assets/Items/melancia.png",
		"preco_venda": 42,
		"preco_compra": 16,
		"energia_uso": 0.0,
		"energia_recupera": 45,
		"descricao": "Fruta da Estação Chuvosa; recupera muita energia de uma só vez!"
	},
	"soja": {
		"nome": "Soja em Grãos",
		"categoria": "Lavoura",
		"icone": "res://old_assets/Items/soja.png",
		"preco_venda": 50,
		"preco_compra": 20,
		"energia_uso": 0.0,
		"energia_recupera": 10,
		"descricao": "Alto valor comercial para grandes contratos de exportação pelo celular."
	},
	"capim": {
		"nome": "Capim Forrageiro",
		"categoria": "Lavoura",
		"icone": "res://old_assets/Items/capim.png",
		"preco_venda": 12,
		"preco_compra": 5,
		"energia_uso": 0.0,
		"energia_recupera": 0,
		"descricao": "Colhido com a foice para alimentar o gado e abastecer os silos."
	},
	"sementes": {
		"nome": "Sementes da Cooperativa",
		"categoria": "Insumo",
		"icone": "res://old_assets/Items/sementes.png",
		"preco_venda": 10,
		"preco_compra": 15,
		"energia_uso": 2.0,
		"energia_recupera": 0,
		"descricao": "Pacote de sementes selecionadas adaptadas ao solo do Cerrado."
	},
	# Pecuária & Agroindústria Caipira (A.5.2 - Tabela A.1)
	"ovos": {
		"nome": "Ovos Caipiras",
		"categoria": "Pecuária",
		"icone": "res://old_assets/Items/ovos.png",
		"preco_venda": 22,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 18,
		"descricao": "Ovos frescos de galinha caipira e galinha-d'angola."
	},
	"leite": {
		"nome": "Leite Fresco",
		"categoria": "Pecuária",
		"icone": "res://old_assets/Items/leite.png",
		"preco_venda": 26,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 20,
		"descricao": "Leite puro ordenhado pela manhã, base para queijos e manteiga."
	},
	"queijo_curado": {
		"nome": "Queijo Minas Curado",
		"categoria": "Agroindústria",
		"icone": "res://old_assets/Items/queijo_curado.png",
		"preco_venda": 80,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 38,
		"descricao": "Queijo artesanal curado na tábua de madeira. Alto valor no mercado!"
	},
	"rapadura": {
		"nome": "Rapadura do Engenho",
		"categoria": "Agroindústria",
		"icone": "res://old_assets/Items/rapadura.png",
		"preco_venda": 65,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 42,
		"descricao": "Tijolo doce de cana fervida no tacho. Restaura muito fôlego no campo!"
	},
	"cachaca": {
		"nome": "Cachaça da Vereda",
		"categoria": "Agroindústria",
		"icone": "res://old_assets/Items/cachaca.png",
		"preco_venda": 115,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 25,
		"descricao": "Destilada no engenho da fazenda e descansada em barril de amburana."
	},
	"mel_silvestre": {
		"nome": "Mel de Abelha Nativa",
		"categoria": "Agroindústria",
		"icone": "res://old_assets/Items/mel_silvestre.png",
		"preco_venda": 90,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 35,
		"descricao": "Mel puro de florada do Cerrado, produzido sem agrotóxicos."
	},
	"linguica_curada": {
		"nome": "Linguiça Caipira Curada",
		"categoria": "Agroindústria",
		"icone": "res://old_assets/Items/linguica_curada.png",
		"preco_venda": 95,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 40,
		"descricao": "Charcutaria artesanal defumada no fogão a lenha."
	},
	"doce_compota": {
		"nome": "Doce em Compota",
		"categoria": "Agroindústria",
		"icone": "res://old_assets/Items/doce_compota.png",
		"preco_venda": 85,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 44,
		"descricao": "Compota artesanal preparada no tacho de cobre com frutas nativas."
	},
	"farinha_mandioca": {
		"nome": "Farinha de Mandioca",
		"categoria": "Agroindústria",
		"icone": "res://old_assets/Items/farinha_mandioca.png",
		"preco_venda": 60,
		"preco_compra": 0,
		"energia_uso": 0.0,
		"energia_recupera": 25,
		"descricao": "Farinha torrada crocante produzida na casa de farinha."
	},
	"biofertilizante": {
		"nome": "Biofertilizante Orgânico",
		"categoria": "Agroindústria",
		"icone": "res://old_assets/Items/biofertilizante.png",
		"preco_venda": 40,
		"preco_compra": 25,
		"energia_uso": 2.0,
		"energia_recupera": 0,
		"descricao": "Adubo da composteira que nutre o solo sem prejudicar as abelhas nativas."
	}
}

# Receitas da Agroindústria Caipira (Tabela A.1)
var receitas_craft: Array = [
	{
		"estacao": "Moinho & Casa de Farinha",
		"ingrediente_id": "mandioca",
		"ingrediente_qtd": 1,
		"produto_id": "farinha_mandioca",
		"produto_qtd": 1,
		"energia_custo": 5.0
	},
	{
		"estacao": "Engenho de Cana",
		"ingrediente_id": "cana",
		"ingrediente_qtd": 1,
		"produto_id": "rapadura",
		"produto_qtd": 1,
		"energia_custo": 6.0
	},
	{
		"estacao": "Alambique do Engenho",
		"ingrediente_id": "cana",
		"ingrediente_qtd": 2,
		"produto_id": "cachaca",
		"produto_qtd": 1,
		"energia_custo": 8.0
	},
	{
		"estacao": "Queijaria Caipira",
		"ingrediente_id": "leite",
		"ingrediente_qtd": 2,
		"produto_id": "queijo_curado",
		"produto_qtd": 1,
		"energia_custo": 6.0
	},
	{
		"estacao": "Tacho & Fogão a Lenha",
		"ingrediente_id": "pequi",
		"ingrediente_qtd": 2,
		"produto_id": "doce_compota",
		"produto_qtd": 1,
		"energia_custo": 5.0
	},
	{
		"estacao": "Tacho & Fogão a Lenha",
		"ingrediente_id": "abobora",
		"ingrediente_qtd": 1,
		"produto_id": "doce_compota",
		"produto_qtd": 1,
		"energia_custo": 5.0
	},
	{
		"estacao": "Composteira Orgânica",
		"ingrediente_id": "capim",
		"ingrediente_qtd": 2,
		"produto_id": "biofertilizante",
		"produto_qtd": 1,
		"energia_custo": 4.0
	}
]

# Contratos do Painel de Encomendas (A.6.2)
var contratos_encomendas: Array = [
	{
		"id": "contrato_feijao",
		"titulo": "Cooperativa Central: Feijão",
		"item_id": "feijao",
		"qtd": 3,
		"recompensa": 115,
		"prazo_dias": 5,
		"concluido": false
	},
	{
		"id": "contrato_cerrado",
		"titulo": "Festival Gastronômico: Pequi",
		"item_id": "pequi",
		"qtd": 3,
		"recompensa": 135,
		"prazo_dias": 4,
		"concluido": false
	},
	{
		"id": "contrato_queijo",
		"titulo": "Empório de Goiânia: Queijo Curado",
		"item_id": "queijo_curado",
		"qtd": 2,
		"recompensa": 240,
		"prazo_dias": 6,
		"concluido": false
	},
	{
		"id": "contrato_rapadura",
		"titulo": "Feira da Roça: Rapadura",
		"item_id": "rapadura",
		"qtd": 2,
		"recompensa": 195,
		"prazo_dias": 5,
		"concluido": false
	},
	{
		"id": "contrato_soja",
		"titulo": "Lote Exportação: Soja",
		"item_id": "soja",
		"qtd": 4,
		"recompensa": 310,
		"prazo_dias": 8,
		"concluido": false
	}
]

var _cache_texturas: Dictionary = {}

func _ready() -> void:
	_criar_slots_vazios()
	
	if not SistemaSave.existe_save():
		_inicializar_inventario()
		registrar_transacao("Saldo inicial da propriedade: R$ %d" % saldo_reais)

func _criar_slots_vazios() -> void:
	slots.clear()
	for i in range(TOTAL_SLOTS_INVENTARIO):
		slots.append({"id": "", "qtd": 0})
		
	armazem_slots.clear()
	for i in range(TOTAL_SLOTS_ARMAZEM):
		armazem_slots.append({"id": "", "qtd": 0})
	
func _inicializar_inventario() -> void:
	# Primeiros 10 itens vão para o Inventário Pessoal (Hotbar 1..0)	adicionar_item("enxada", 1)
	adicionar_item("regador", 1)
	adicionar_item("machado", 1)
	adicionar_item("picareta", 1)
	adicionar_item("foice", 1)
	adicionar_item("sementes", 5)
	adicionar_item("pequi", 3)
	adicionar_item("castanha_baru", 2)
	adicionar_item("milho", 3)
	adicionar_item("feijao", 3)
	
	# Itens excedentes vão automaticamente para o Armazém da Casa!
	adicionar_item("mandioca", 2)
	adicionar_item("cana", 2)
	adicionar_item("leite", 2)
	adicionar_item("ovos", 3)
	adicionar_item("queijo_curado", 1)
	adicionar_item("rapadura", 1)
	adicionar_item("mel_silvestre", 1)
	adicionar_item("cagaita", 2)
	adicionar_item("buriti", 2)
	adicionar_item("abobora", 2)
	adicionar_item("melancia", 1)

func obter_textura_item(item_id: String) -> Texture2D:
	if item_id == "" or not catalogo_itens.has(item_id):
		return null
	if _cache_texturas.has(item_id):
		return _cache_texturas[item_id]
	var caminho: String = catalogo_itens[item_id]["icone"]
	if ResourceLoader.exists(caminho):
		var tex: Texture2D = load(caminho)
		_cache_texturas[item_id] = tex
		return tex
	return null

func obter_dados_item(item_id: String) -> Dictionary:
	return catalogo_itens.get(item_id, {})

func adicionar_item(item_id: String, qtd: int = 1, apenas_inventario: bool = false) -> bool:
	if qtd <= 0 or not catalogo_itens.has(item_id):
		return false
	# Primeiro tenta empilhar se já existir
	for slot in slots:
		if slot["id"] == item_id:
			slot["qtd"] += qtd
			inventario_atualizado.emit()
			return true
	# Senão procura slot vazio
	for slot in slots:
		if slot["id"] == "" or slot["qtd"] <= 0:
			slot["id"] = item_id
			slot["qtd"] = qtd
			inventario_atualizado.emit()
			return true
			
	if apenas_inventario:
		return false
		
	# 3. Se o inventário pessoal (10 slots) estiver cheio, guarda no Armazém
	return adicionar_item_armazem(item_id, qtd)

func adicionar_item_armazem(item_id: String, qtd: int = 1) -> bool:
	if qtd <= 0 or not catalogo_itens.has(item_id):
		return false
	for slot in armazem_slots:
		if slot["id"] == item_id:
			slot["qtd"] += qtd
			inventario_atualizado.emit()
			return true
	for slot in armazem_slots:
		if slot["id"] == "" or slot["qtd"] <= 0:
			slot["id"] = item_id
			slot["qtd"] = qtd
			inventario_atualizado.emit()
			return true
	return false
	
func remover_item(item_id: String, qtd: int = 1) -> bool:
	if contar_item(item_id) < qtd:
		return false
	var restante: int = qtd
	for slot in slots:
		if slot["id"] == item_id and slot["qtd"] > 0:
			var retirar: int = min(slot["qtd"], restante)
			slot["qtd"] -= retirar
			restante -= retirar
			if slot["qtd"] <= 0:
				slot["id"] = ""
				slot["qtd"] = 0
			if restante <= 0:
				break
	inventario_atualizado.emit()
	return true

func contar_item(item_id: String, incluir_armazem: bool = true) -> int:
	var total: int = 0
	for slot in slots:
		if slot["id"] == item_id:
			total += slot["qtd"]
	if incluir_armazem:
		for slot in armazem_slots:
			if slot["id"] == item_id:
				total += slot["qtd"]
	return total
	
# Transfere itens entre Inventário Pessoal ("inventario") e Armazém ("armazem")
func transferir_item(origem: String, indice_slot: int, quantidade: int) -> bool:
	var lista_origem: Array = slots if origem == "inventario" else armazem_slots
	var lista_destino: Array = armazem_slots if origem == "inventario" else slots
	
	if indice_slot < 0 or indice_slot >= lista_origem.size():
		return false
		
	var slot_orig: Dictionary = lista_origem[indice_slot]
	var item_id: String = slot_orig["id"]
	var qtd_disponivel: int = int(slot_orig["qtd"])
	
	if item_id == "" or qtd_disponivel <= 0:
		return false
		
	var mover: int = clampi(quantidade, 1, qtd_disponivel)
	var movido_com_sucesso: bool = false
	
	# 1. Tenta empilhar no destino
	for slot_dest in lista_destino:
		if slot_dest["id"] == item_id:
			slot_dest["qtd"] += mover
			movido_com_sucesso = true
			break
			
	# 2. Senão procura espaço vazio no destino
	if not movido_com_sucesso:
		for slot_dest in lista_destino:
			if slot_dest["id"] == "" or slot_dest["qtd"] <= 0:
				slot_dest["id"] = item_id
				slot_dest["qtd"] = mover
				movido_com_sucesso = true
				break
				
	if not movido_com_sucesso:
		return false # Destino completamente cheio!
		
	slot_orig["qtd"] -= mover
	if slot_orig["qtd"] <= 0:
		slot_orig["id"] = ""
		slot_orig["qtd"] = 0
		
	inventario_atualizado.emit()
	return true

func selecionar_slot(indice: int) -> void:
	if indice < 0 or indice >= 10:
		return
	slot_ativo = indice
	slot_ativo_alterado.emit(slot_ativo)

func usar_item_slot_ativo() -> String:
	var slot = slots[slot_ativo]
	if slot["id"] == "" or slot["qtd"] <= 0:
		return "Mãos vazias."
	return usar_item_por_id(slot["id"])

func usar_item_por_id(item_id: String) -> String:
	if not catalogo_itens.has(item_id):
		return ""
	var info: Dictionary = catalogo_itens[item_id]
	var categoria: String = info["categoria"]
	
	if categoria == "Ferramenta" or categoria == "Insumo":
		var custo: float = float(info.get("energia_uso", 3.0))
		if energia < custo:
			notificacao_celular.emit("Sem energia! Coma algo ou durma.")
			return "Energia insuficiente para usar %s!" % info["nome"]
		consumir_energia(custo)
		if item_id == "sementes":
			remover_item("sementes", 1)
			adicionar_item("milho", 2)
			return "Plantio realizado! (+2 Milho colhido)"
		return "Usou %s (-%d Energia)" % [info["nome"], int(custo)]
	
	var recupera: int = int(info.get("energia_recupera", 0))
	if recupera > 0:
		if remover_item(item_id, 1):
			recuperar_energia(float(recupera))
			var msg = "Consumiu %s (+%d Energia)" % [info["nome"], recupera]
			notificacao_celular.emit(msg)
			return msg
	return "Item selecionado: %s" % info["nome"]

func consumir_energia(qtd: float) -> void:
	energia = clampf(energia - qtd, 0.0, energia_maxima)
	sono = clampf(sono - qtd * 0.35, 0.0, sono_maximo)
	atributos_alterados.emit(energia, sono)

func recuperar_energia(qtd: float) -> void:
	energia = clampf(energia + qtd, 0.0, energia_maxima)
	atributos_alterados.emit(energia, sono)

func obter_preco_mercado(item_id: String, para_compra: bool = false) -> int:
	if not catalogo_itens.has(item_id):
		return 0
	var base: int = int(catalogo_itens[item_id]["preco_compra" if para_compra else "preco_venda"])
	return max(1, int(round(float(base) * fator_mercado_diario)))

func comprar_insumo_celular(item_id: String, qtd: int = 1) -> String:
	if not catalogo_itens.has(item_id):
		return "Item inválido."
	var preco_unit: int = obter_preco_mercado(item_id, true)
	var total: int = preco_unit * qtd
	if saldo_reais < total:
		return "Saldo insuficiente! (Necessário: R$ %d)" % total
	
	saldo_reais -= total
	var nome_item: String = catalogo_itens[item_id]["nome"]
	entregas_correio_pendentes.append({
		"id": item_id,
		"qtd": qtd,
		"nome": nome_item
	})
	registrar_transacao("-R$ %d | Compra AgroShop: %dx %s (Chega amanhã)" % [total, qtd, nome_item])
	saldo_alterado.emit(saldo_reais)
	notificacao_celular.emit("Pedido agendado p/ Caixa de Correio!")
	return "Pedido confirmado! %dx %s chega amanhã no correio." % [qtd, nome_item]

func enviar_varejo_carreta(item_id: String, qtd: int = 1) -> String:
	if not catalogo_itens.has(item_id):
		return "Item inválido."
	var info = catalogo_itens[item_id]
	if int(info["preco_venda"]) <= 0:
		return "Ferramentas não podem ser vendidas."
	if not remover_item(item_id, qtd):
		return "Quantidade insuficiente na mochila."
	
	var valor: int = obter_preco_mercado(item_id, false) * qtd
	receita_varejo_pendente += valor
	registrar_transacao("+R$ %d (Pendente) | Carreta Varejo: %dx %s" % [valor, qtd, info["nome"]])
	notificacao_celular.emit("Enviado à Carreta (+R$ %d amanhã)" % valor)
	return "Enviado à Carreta! R$ %d cairá na conta amanhã." % valor

func cumprir_contrato(indice: int) -> String:
	if indice < 0 or indice >= contratos_encomendas.size():
		return "Contrato inválido."
	var c: Dictionary = contratos_encomendas[indice]
	if c["concluido"]:
		return "Contrato já concluído!"
	var item_id: String = c["item_id"]
	var qtd_req: int = int(c["qtd"])
	if contar_item(item_id) < qtd_req:
		var nome_req: String = catalogo_itens[item_id]["nome"]
		return "Faltam itens: precisa de %dx %s." % [qtd_req, nome_req]
	
	remover_item(item_id, qtd_req)
	c["concluido"] = true
	var valor: int = int(c["recompensa"])
	saldo_reais += valor
	registrar_transacao("+R$ %d | Contrato concluído: %s" % [valor, c["titulo"]])
	saldo_alterado.emit(saldo_reais)
	notificacao_celular.emit("Contrato pago: +R$ %d!" % valor)
	return "Contrato cumprido! +R$ %d depositados na hora!" % valor

func contratar_credito(tipo: String) -> String:
	if tipo == "cooperativa":
		if divida_cooperativa > 0:
			return "Você já possui crédito ativo na Cooperativa."
		var valor: int = 1000
		divida_cooperativa = int(round(valor * 1.15)) # 15% juros
		saldo_reais += valor
		registrar_transacao("+R$ %d | Crédito Cooperativa Regional (Quitar: R$ %d)" % [valor, divida_cooperativa])
		saldo_alterado.emit(saldo_reais)
		return "Crédito Cooperativa liberado (+R$ 1.000)!"
	elif tipo == "pronaf":
		if divida_pronaf > 0:
			return "Você já possui linha Pronaf ativa."
		var valor: int = 500
		divida_pronaf = int(round(valor * 1.04)) # 4% juros subsidiados
		saldo_reais += valor
		registrar_transacao("+R$ %d | Linha Gov. Pronaf Cerrado (Quitar: R$ %d)" % [valor, divida_pronaf])
		saldo_alterado.emit(saldo_reais)
		return "Crédito Pronaf subsidiado liberado (+R$ 500)!"
	return ""

func quitar_divida(tipo: String) -> String:
	if tipo == "cooperativa" and divida_cooperativa > 0:
		if saldo_reais < divida_cooperativa:
			return "Saldo insuficiente para quitar R$ %d." % divida_cooperativa
		saldo_reais -= divida_cooperativa
		registrar_transacao("-R$ %d | Quitação Crédito Cooperativa" % divida_cooperativa)
		divida_cooperativa = 0
		saldo_alterado.emit(saldo_reais)
		return "Dívida com a Cooperativa quitada!"
	elif tipo == "pronaf" and divida_pronaf > 0:
		if saldo_reais < divida_pronaf:
			return "Saldo insuficiente para quitar R$ %d." % divida_pronaf
		saldo_reais -= divida_pronaf
		registrar_transacao("-R$ %d | Quitação Linha Pronaf" % divida_pronaf)
		divida_pronaf = 0
		saldo_alterado.emit(saldo_reais)
		return "Financiamento Pronaf quitado!"
	return "Nenhuma dívida ativa nesta modalidade."

func produzir_receita(indice: int) -> String:
	if indice < 0 or indice >= receitas_craft.size():
		return "Receita inválida."
	var r: Dictionary = receitas_craft[indice]
	var ing_id: String = r["ingrediente_id"]
	var ing_qtd: int = int(r["ingrediente_qtd"])
	var prod_id: String = r["produto_id"]
	var prod_qtd: int = int(r["produto_qtd"])
	var custo_e: float = float(r["energia_custo"])
	
	if energia < custo_e:
		return "Energia insuficiente para operar %s!" % r["estacao"]
	if contar_item(ing_id) < ing_qtd:
		return "Matéria-prima insuficiente (%dx %s)." % [ing_qtd, catalogo_itens[ing_id]["nome"]]
	
	remover_item(ing_id, ing_qtd)
	consumir_energia(custo_e)
	adicionar_item(prod_id, prod_qtd)
	var nome_prod: String = catalogo_itens[prod_id]["nome"]
	notificacao_celular.emit("Produzido: %dx %s!" % [prod_qtd, nome_prod])
	return "%s produziu %dx %s!" % [r["estacao"], prod_qtd, nome_prod]

func dormir_e_salvar() -> String:
	dia_atual += 1
	mes_atual = ((dia_atual - 1) / 10) % 12 + 1
	if mes_atual <= 6:
		estacao_atual = "Estação Seca"
	else:
		estacao_atual = "Estação Chuvosa"
	
	# Sorteia evento climático dinâmico (Base Embrapa - A.4.3)
	var roleta: int = dia_atual % 5
	if estacao_atual == "Estação Seca":
		if roleta == 2:
			evento_climatico = "Chuva de Manga (Irrigação natural!)"
			fator_mercado_diario = 1.10
		elif roleta == 4:
			evento_climatico = "Bruma da Manhã (Frente Fria)"
			fator_mercado_diario = 1.15
		else:
			evento_climatico = "Sol Forte do Cerrado (Seca)"
			fator_mercado_diario = 1.0
	else:
		if roleta == 3:
			evento_climatico = "Veranico (Estiagem na Chuva!)"
			fator_mercado_diario = 1.20
		else:
			evento_climatico = "Chuva Boa de Plantio"
			fator_mercado_diario = 0.95
	
	# Restaura Energia e Sono (A.3.1)
	energia = energia_maxima
	sono = sono_maximo
	atributos_alterados.emit(energia, sono)
	
	# Liquida Varejo da Carreta (A.6.2)
	var resumo: PackedStringArray = []
	if receita_varejo_pendente > 0:
		saldo_reais += receita_varejo_pendente
		registrar_transacao("+R$ %d | Liquidação da Carreta de Varejo (Dia %d)" % [receita_varejo_pendente, dia_atual])
		resumo.append("+R$ %d do Varejo" % receita_varejo_pendente)
		receita_varejo_pendente = 0
		saldo_alterado.emit(saldo_reais)
	
	# Entrega compras no Correio (Atraso Logístico de 1 dia - A.6.1)
	if entregas_correio_pendentes.size() > 0:
		var entregues: int = 0
		for pedido in entregas_correio_pendentes:
			adicionar_item(pedido["id"], int(pedido["qtd"]))
			entregues += int(pedido["qtd"])
		entregas_correio_pendentes.clear()
		resumo.append("%d itens chegaram no Correio" % entregues)
	
	# Ajusta relógio para 06:00 da manhã
	if CicloDiaNoite.instancia != null:
		CicloDiaNoite.instancia.definir_horario(6, 0)
	
	dia_avancou.emit(dia_atual, estacao_atual, evento_climatico)
	var msg_final: String = "Dia %d iniciado! Energia restaurada e jogo salvo." % dia_atual
	if resumo.size() > 0:
		msg_final += " (" + ", ".join(resumo) + ")"
	notificacao_celular.emit(msg_final)
	return msg_final

func processar_desmaio(por_sono: bool, por_energia: bool) -> String:
	# Chama dormir_e_salvar() para avançar o dia, restaurar energia/sono, pagar vendas e entregar correio
	dormir_e_salvar()
	
	var penalidades: PackedStringArray = []
	
	# Se desmaiou por sono, perde 4 horas da manhã (acorda às 10:00 em vez de 06:00)
	if por_sono:
		if CicloDiaNoite.instancia != null:
			CicloDiaNoite.instancia.definir_horario(10, 0)
		penalidades.append("acordou atrasado às 10:00")
		
	# Se desmaiou por exaustão física, acorda com apenas 50% da energia
	if por_energia:
		energia = energia_maxima * 0.5
		atributos_alterados.emit(energia, sono)
		penalidades.append("acordou cansado com 50% de energia")
		
	var aviso: String = "Você desmaiou! " + " e ".join(penalidades).capitalize() + "."
	notificacao_celular.emit(aviso)
	return aviso

func registrar_transacao(texto: String) -> void:
	historico_transacoes.push_front("[Dia %d] %s" % [dia_atual, texto])
	if historico_transacoes.size() > 30:
		historico_transacoes.resize(30)
