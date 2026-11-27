@abstract
class_name State
extends Node

signal transition_requested(target_state: StringName)

var _owner: Node = null

func setup(owner_node: Node) -> void:
	_owner = owner_node

func enter() -> void:
	pass

func exit() -> void:
	pass

func update(_delta: float) -> void:
	pass

func physics_update(_delta: float) -> void:
	pass

func handle_input(_event: InputEvent) -> void:
	pass