class_name CicloDiaNoite
extends CanvasModulate

## Ciclo completo de dia e noite para Veredas Farm.
## Duração padrão: 12 minutos de tempo real (720 segundos) para um dia completo (24 horas).

static var instancia: CicloDiaNoite = null

signal minuto_passou(hora: int, minuto: int)
signal hora_passou(nova_hora: int)
signal dia_passou(novo_dia: int)
signal periodo_alterado(novo_periodo: String)
signal velocidade_alterada(nova_velocidade: float)
signal tempo_pausado_alterado(esta_pausado: bool)

const MINUTOS_TOTAIS_DIA: float = 1440.0 # 24 horas * 60 minutos

@export_group("Configurações do Tempo")
## Duração de um dia completo de 24 horas em segundos de tempo real (720.0s = 12 minutos)
@export var duracao_dia_segundos: float = 720.0
## Hora inicial do jogo (0 a 23). Padrão 6 = 06:00 da manhã
@export_range(0, 23, 1) var hora_inicial: int = 6
## Minuto inicial do jogo (0 a 59)
@export_range(0, 59, 1) var minuto_inicial: int = 0
## Dia inicial (geralmente Dia 1)
@export var dia_inicial: int = 1
## Se o tempo começa pausado
@export var pausado: bool = false
## Multiplicador de velocidade (1.0 = normal, 5.0 = 5x mais rápido)
@export var escala_velocidade: float = 1.0

@export_group("Iluminação Ambiente")
## Gradiente de cores para as 24 horas do dia (0.0 = 00:00, 1.0 = 24:00)
@export var gradiente_dia: Gradient

@export_group("Lanterna do Jogador")
## Se deve gerenciar automaticamente uma luz suave ao redor do jogador à noite
@export var ativar_lanterna_jogador: bool = true
## Referência opcional ao nó do jogador. Se vazio, busca automaticamente
@export var jogador: CharacterBody2D
## Intensidade máxima da lanterna à noite
@export_range(0.0, 2.0, 0.05) var intensidade_maxima_lanterna: float = 0.85

@export_group("Depuração")
## Habilita teclas de atalho de debug (F1: mudar velocidade, F2: +1h, F3: +6h, F4: pausar)
@export var debug_atalhos_ativos: bool = true

# Variáveis internas de tempo
var minutos_do_dia: float = 0.0
var dia_atual: int = 1
var hora_atual: int = 0
var minuto_atual: int = 0
var periodo_atual: String = ""

# Referência da lanterna criada dinamicamente
var lanterna_jogador: PointLight2D = null

func _enter_tree() -> void:
	instancia = self

func _exit_tree() -> void:
	if instancia == self:
		instancia = null

func _ready() -> void:
	dia_atual = dia_inicial
	minutos_do_dia = (hora_inicial * 60.0) + minuto_inicial
	hora_atual = hora_inicial
	minuto_atual = minuto_inicial
	
	_configurar_gradiente_padrao()
	_atualizar_periodo(true)
	_aplicar_cor_iluminacao()
	
	if ativar_lanterna_jogador:
		call_deferred("_configurar_lanterna_jogador")

func _process(delta: float) -> void:
	if not pausado and duracao_dia_segundos > 0.0:
		# Taxa: 1440 minutos divididos pela duração do dia em segundos
		var taxa_minutos_por_segundo: float = MINUTOS_TOTAIS_DIA / duracao_dia_segundos
		var incremento: float = delta * taxa_minutos_por_segundo * escala_velocidade
		_adicionar_minutos(incremento)
	
	_aplicar_cor_iluminacao()
	_atualizar_lanterna_jogador(delta)

func _adicionar_minutos(qtd: float) -> void:
	minutos_do_dia += qtd
	
	# Passagem de dia
	while minutos_do_dia >= MINUTOS_TOTAIS_DIA:
		minutos_do_dia -= MINUTOS_TOTAIS_DIA
		dia_atual += 1
		GameManager.advance_day()
	
	while minutos_do_dia < 0.0:
		minutos_do_dia += MINUTOS_TOTAIS_DIA
		dia_atual = max(1, dia_atual - 1)
		GameManager.advance_day()
	
	var nova_hora: int = int(minutos_do_dia / 60.0) % 24
	var novo_minuto: int = int(minutos_do_dia) % 60
	
	if novo_minuto != minuto_atual:
		minuto_atual = novo_minuto
		minuto_passou.emit(hora_atual, minuto_atual)
	
	if nova_hora != hora_atual:
		hora_atual = nova_hora
		hora_passou.emit(hora_atual)
		_atualizar_periodo()

func _atualizar_periodo(forcar: bool = false) -> void:
	var novo_periodo: String
	
	if hora_atual >= 0 and hora_atual < 5:
		novo_periodo = "Madrugada"
	elif hora_atual >= 5 and hora_atual < 7:
		novo_periodo = "Amanhecer"
	elif hora_atual >= 7 and hora_atual < 12:
		novo_periodo = "Manhã"
	elif hora_atual >= 12 and hora_atual < 14:
		novo_periodo = "Meio-dia"
	elif hora_atual >= 14 and hora_atual < 18:
		novo_periodo = "Tarde"
	elif hora_atual >= 18 and hora_atual < 20:
		novo_periodo = "Pôr do Sol"
	else:
		novo_periodo = "Noite"
	
	if novo_periodo != periodo_atual or forcar:
		periodo_atual = novo_periodo
		periodo_alterado.emit(periodo_atual)

func _aplicar_cor_iluminacao() -> void:
	if gradiente_dia == null:
		return
	
	var progresso_dia: float = minutos_do_dia / MINUTOS_TOTAIS_DIA
	# O CanvasModulate modula todo o CanvasItem da cena 2D
	var cor_atual: Color = gradiente_dia.sample(progresso_dia)
	self.color = cor_atual
	_aplicar_tom_sutil_jogador(cor_atual)

func _aplicar_tom_sutil_jogador(cor_ambiente: Color) -> void:
	if jogador == null:
		return
	
	# Aplica uma tonalidade sutil do ambiente ao jogador para que pareça mais coeso
	# Garante que o jogador acompanhe a luz do amanhecer, entardecer e noite suavemente
	var tom_ambiente_base = cor_ambiente.clamp(Color(0.35, 0.35, 0.45), Color(1.0, 1.0, 1.0))
	var tom_sutil: Color = Color.WHITE.lerp(tom_ambiente_base, 0.25)
	jogador.modulate = tom_sutil

func _configurar_gradiente_padrao() -> void:
	if gradiente_dia != null:
		return
	
	# Cria uma transição rica de 24 horas com noite bem escura e desafiadora
	gradiente_dia = Gradient.new()
	gradiente_dia.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	
	gradiente_dia.offsets = PackedFloat32Array([
		0.000, # 00:00 - Noite profunda bem escura
		0.187, # 04:30 - Madrugada escura
		0.229, # 05:30 - Primeiras luzes / Aurora suave
		0.281, # 06:45 - Nascer do sol dourado / pêssego
		0.354, # 08:30 - Manhã ensolarada aconchegante
		0.500, # 12:00 - Pleno dia / Meio-dia limpo
		0.645, # 15:30 - Tarde aquecida
		0.729, # 17:30 - Golden hour / Pôr do sol dourado-alaranjado
		0.781, # 18:45 - Crepúsculo escurecendo
		0.833, # 20:00 - Início da noite escura
		0.916, # 22:00 - Noite profunda fechada
		1.000  # 24:00 - Fechamento contínuo perfeito com 00:00
	])
	
	gradiente_dia.colors = PackedColorArray([
		Color(0.04, 0.05, 0.10, 1.0),
		Color(0.05, 0.06, 0.12, 1.0),
		Color(0.35, 0.22, 0.38, 1.0),
		Color(0.98, 0.72, 0.52, 1.0),
		Color(1.00, 0.96, 0.90, 1.0),
		Color(1.00, 1.00, 1.00, 1.0),
		Color(1.00, 0.96, 0.88, 1.0),
		Color(1.00, 0.65, 0.38, 1.0),
		Color(0.38, 0.18, 0.35, 1.0),
		Color(0.07, 0.08, 0.15, 1.0),
		Color(0.04, 0.05, 0.10, 1.0),
		Color(0.04, 0.05, 0.10, 1.0)
	])

func _configurar_lanterna_jogador() -> void:
	if jogador == null:
		# Tenta localizar o jogador na cena
		jogador = get_tree().root.find_child("CharacterBody2D", true, false) as CharacterBody2D
	
	if jogador == null:
		return
	
	# Verifica se já possui PointLight2D como filha
	var luz_existente: PointLight2D = jogador.find_child("LanternaJogador", false, false) as PointLight2D
	if luz_existente != null:
		lanterna_jogador = luz_existente
	else:
		lanterna_jogador = PointLight2D.new()
		lanterna_jogador.name = "LanternaJogador"
		jogador.add_child(lanterna_jogador)
	
	lanterna_jogador.energy = 0.0
	lanterna_jogador.color = Color(1.0, 0.86, 0.60, 1.0) # Luz quente de lampião
	# Alcance reduzido para apenas 1 bloco de distância (~38-42px ao redor do jogador)
	lanterna_jogador.texture_scale = 0.65
	lanterna_jogador.position = Vector2(0, 2)
	
	# Textura com gradiente radial que atinge apenas 1 bloco de raio
	var grad_tex = GradientTexture2D.new()
	grad_tex.fill = GradientTexture2D.FILL_RADIAL
	grad_tex.fill_from = Vector2(0.5, 0.5)
	grad_tex.fill_to = Vector2(1.0, 0.5)
	grad_tex.width = 128
	grad_tex.height = 128
	
	var grad = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.30, 0.65, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.94, 0.72, 1.0), # Centro claro no jogador
		Color(1.0, 0.82, 0.55, 0.75), # Até ~1 bloco de distância
		Color(0.80, 0.55, 0.25, 0.20), # Queda acentuada na borda do bloco
		Color(0.0, 0.0, 0.0, 0.0)      # Escuridão além de 1 bloco
	])
	grad_tex.gradient = grad
	
	lanterna_jogador.texture = grad_tex

func _atualizar_lanterna_jogador(delta: float) -> void:
	if lanterna_jogador == null:
		return
	
	# A lanterna acende suavemente entre 18:00 e 20:00, e apaga entre 05:00 e 07:00
	var alvo_energia: float = 0.0
	var hora_com_minutos: float = float(hora_atual) + (float(minuto_atual) / 60.0)
	
	if hora_com_minutos >= 20.0 or hora_com_minutos < 5.0:
		# Plena noite
		alvo_energia = intensidade_maxima_lanterna
	elif hora_com_minutos >= 18.0 and hora_com_minutos < 20.0:
		# Entardecer: transiciona de 0.0 para intensidade máxima
		var t = (hora_com_minutos - 18.0) / 2.0
		alvo_energia = lerp(0.0, intensidade_maxima_lanterna, t)
	elif hora_com_minutos >= 5.0 and hora_com_minutos < 7.0:
		# Amanhecer: transiciona de intensidade máxima para 0.0
		var t = (hora_com_minutos - 5.0) / 2.0
		alvo_energia = lerp(intensidade_maxima_lanterna, 0.0, t)
	else:
		# Dia
		alvo_energia = 0.0
	
	lanterna_jogador.energy = lerp(lanterna_jogador.energy, alvo_energia, delta * 3.0)


func _unhandled_input(event: InputEvent) -> void:
	if not debug_atalhos_ativos:
		return
	
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			# Alterna velocidade: 1x -> 5x -> 20x -> 60x -> 1x
			if escala_velocidade <= 1.0:
				definir_escala_velocidade(5.0)
			elif escala_velocidade <= 5.0:
				definir_escala_velocidade(20.0)
			elif escala_velocidade <= 20.0:
				definir_escala_velocidade(60.0)
			else:
				definir_escala_velocidade(1.0)
		elif event.keycode == KEY_F2:
			# Avança 1 hora
			avancar_tempo(1.0)
		elif event.keycode == KEY_F3:
			# Avança 6 horas
			avancar_tempo(6.0)
		elif event.keycode == KEY_F4:
			# Alterna pausa
			alternar_pausa()

## Funções utilitárias públicas
func obter_horario_formatado() -> String:
	return "%02d:%02d" % [hora_atual, minuto_atual]

func obter_dia_formatado() -> String:
	return "Dia %d" % dia_atual

func obter_periodo_formatado() -> String:
	return periodo_atual

func obter_progresso_dia() -> float:
	return minutos_do_dia / MINUTOS_TOTAIS_DIA

func esta_de_noite() -> bool:
	return hora_atual >= 19 or hora_atual < 5

func definir_horario(nova_hora: int, novo_minuto: int = 0) -> void:
	nova_hora = clamp(nova_hora, 0, 23)
	novo_minuto = clamp(novo_minuto, 0, 59)
	minutos_do_dia = (nova_hora * 60.0) + novo_minuto
	hora_atual = nova_hora
	minuto_atual = novo_minuto
	_atualizar_periodo(true)
	_aplicar_cor_iluminacao()
	minuto_passou.emit(hora_atual, minuto_atual)
	hora_passou.emit(hora_atual)

func avancar_tempo(horas: float) -> void:
	_adicionar_minutos(horas * 60.0)
	_atualizar_periodo()
	_aplicar_cor_iluminacao()

func pausar_tempo(novo_pausado: bool) -> void:
	pausado = novo_pausado
	tempo_pausado_alterado.emit(pausado)

func alternar_pausa() -> void:
	pausar_tempo(not pausado)

func definir_escala_velocidade(nova_escala: float) -> void:
	escala_velocidade = max(0.0, nova_escala)
	velocidade_alterada.emit(escala_velocidade)
	
func advance_to_morning() -> void:
	dia_atual += 1
	definir_horario(hora_inicial, minuto_inicial)
