extends Node

signal pause_toggled(is_paused: bool)
signal phone_toggled

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		_toggle_fullscreen()
		get_viewport().set_input_as_handled()
		return

	var current_scene := get_tree().current_scene
	if current_scene != null and current_scene.is_in_group("main_menu"):
		return

	if event.is_action_pressed("pause"):
		if _tem_modal_jogo_aberto():
			return
		_handle_escape_key()
		get_viewport().set_input_as_handled()
		
	elif event.is_action_pressed("toggle_phone") and not get_tree().paused:
		phone_toggled.emit()
		get_viewport().set_input_as_handled()

func _tem_modal_jogo_aberto() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var cel := scene.find_child("CelularUI", true, false)
	if cel != null and "celular_aberto" in cel and cel.celular_aberto:
		return true
	var sto := scene.find_child("StorageUI", true, false)
	if sto != null and "_is_open" in sto and sto._is_open:
		return true
	var porta_casa := scene.find_child("Porta", true, false)
	for node in scene.find_children("*", "Area2D", true, false):
		if "popup_panel" in node and node.popup_panel != null and node.popup_panel.visible:
			return true
	if porta_casa != null and "popup_panel" in porta_casa and porta_casa.popup_panel != null and porta_casa.popup_panel.visible:
		return true
	return false

func _toggle_fullscreen() -> void:
	var current_mode := DisplayServer.window_get_mode()
	if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _handle_escape_key() -> void:
	var new_pause_state := not get_tree().paused
	get_tree().paused = new_pause_state
	pause_toggled.emit(new_pause_state)
