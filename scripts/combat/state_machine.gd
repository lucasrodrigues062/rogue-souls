class_name StateMachine
extends Node
## Base state machine for combat actors (player/enemy/boss) — research R2/R3.

signal state_changed(old_state: StringName, new_state: StringName)

var current_state: StringName = &""
var _states: Dictionary = {} # StringName -> { "enter": Callable, "exit": Callable, "update": Callable }


func register_state(state_name: StringName, callbacks: Dictionary = {}) -> void:
	_states[state_name] = callbacks


func has_state(state_name: StringName) -> bool:
	return _states.has(state_name)


func transition_to(new_state: StringName) -> bool:
	if not _states.has(new_state):
		push_warning("StateMachine: unknown state '%s'" % new_state)
		return false
	if new_state == current_state:
		return false
	var old := current_state
	if old != &"" and _states[old].has("exit"):
		_states[old]["exit"].call()
	current_state = new_state
	if _states[new_state].has("enter"):
		_states[new_state]["enter"].call()
	state_changed.emit(old, new_state)
	return true


func update(delta: float) -> void:
	if current_state == &"":
		return
	var callbacks: Dictionary = _states[current_state]
	if callbacks.has("update"):
		callbacks["update"].call(delta)


func is_in_state(state_name: StringName) -> bool:
	return current_state == state_name
