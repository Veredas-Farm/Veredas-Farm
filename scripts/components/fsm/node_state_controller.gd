class_name NodeStateController
extends Node

signal state_changed(previous_state: StringName, new_state: StringName)

@export var initial_state: State

var current_state: State = null
var _states: Dictionary[StringName, State] = {}

func _process(delta: float) -> void:
	if current_state:
		current_state.update(delta)

func _physics_process(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)

func _unhandled_input(event: InputEvent) -> void:
	if current_state:
		current_state.handle_input(event)

func initialize(owner_node: Node, initial_state_name: StringName = &"") -> void:
	_states.clear()

	for child in get_children():
		if child is State:
			var state_key := StringName(child.name.to_lower())
			_states[state_key] = child
			child.setup(owner_node)
			if not child.transition_requested.is_connected(_on_transition_requested):
				child.transition_requested.connect(_on_transition_requested)

	if initial_state_name != &"":
		change_state(initial_state_name)
	elif initial_state != null:
		change_state(StringName(initial_state.name.to_lower()))

func change_state(state_name: StringName) -> void:
	var target_key := StringName(String(state_name).to_lower())
	if not _states.has(target_key):
		push_warning("Estado não encontrado na FSM: " + String(state_name))
		return

	var next_state: State = _states[target_key]
	if current_state == next_state:
		return

	var prev_name: StringName = StringName(current_state.name.to_lower()) if current_state else &""

	if current_state:
		current_state.exit()

	current_state = next_state
	current_state.enter()
	state_changed.emit(prev_name, target_key)

func _on_transition_requested(target_state: StringName) -> void:
	change_state(target_state)