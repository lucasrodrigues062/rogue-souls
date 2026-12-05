class_name BlockComponent
extends Node
## Frontal block with guard break — FR-003: bloqueio reduz dano em troca de
## stamina; zerar a stamina durante o bloqueio causa guard break (vulnerável).

signal guard_broken

var damage_reduction: float = 0.75 # 75% of incoming damage blocked
var block_drain_per_second: float = 15.0

var is_blocking: bool = false
var stamina: StaminaComponent = null


func start_block() -> void:
	is_blocking = true


func stop_block() -> void:
	is_blocking = false


## Returns damage that passes through to health (FR-003).
func absorb_damage(raw_damage: float) -> float:
	if not is_blocking:
		return raw_damage
	if stamina != null and stamina.spend(raw_damage):
		return raw_damage * (1.0 - damage_reduction)
	trigger_guard_break()
	return raw_damage # full damage: player vulnerable


func trigger_guard_break() -> void:
	if not is_blocking:
		return
	is_blocking = false
	if stamina != null:
		stamina.is_exhausted = true
	guard_broken.emit()


## Upkeep: continuous drain while blocking; depletion breaks the guard.
func update(delta: float) -> void:
	if not is_blocking or stamina == null:
		return
	if not stamina.spend(block_drain_per_second * delta):
		trigger_guard_break()
