extends Node

const SAVE_PATH := "user://save_fazenda.json"

func existe_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	
	# Garante que arquivos vazios (0 bytes) não sejam considerados saves válidos
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return false
	var tamanho := file.get_length()
	file.close()
	return tamanho > 0

func salvar_jogo(dados: Dictionary) -> void:
	if dados.is_empty():
		return
		
	# FileAccess.WRITE cria o arquivo automaticamente se ele ainda não existir
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		push_error("Erro ao criar/abrir arquivo de save: " + str(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(dados, "\t"))
	file.close()

func mesclar_e_salvar(novos_dados: Dictionary) -> void:
	var atual := carregar_jogo()
	atual.merge(novos_dados, true)
	salvar_jogo(atual)

func carregar_jogo() -> Dictionary:
	if not existe_save():
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return {}
	var texto := file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(texto) == OK and typeof(json.data) == TYPE_DICTIONARY:
		return json.data
	return {}

func deletar_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
