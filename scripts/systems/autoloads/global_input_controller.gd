extends Node

signal pause_toggled(is_paused: bool)
signal phone_toggled

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		_toggle_fullscreen()
		get_viewport().set_input_as_handled()
		
	elif event.is_action_pressed("pause"):
		_handle_escape_key()
		get_viewport().set_input_as_handled()
		
	elif event.is_action_pressed("toggle_phone") and not get_tree().paused:
		phone_toggled.emit()
		get_viewport().set_input_as_handled()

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
