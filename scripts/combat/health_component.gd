class_name HealthComponent
extends Node
## Health with death event — data-model V1: "vida <= 0 => evento de morte" (FR-006).

signal died(victim: Node)
signal health_changed(current: float, max_value: float)

var max_health: float = 100.0
var health: float = 100.0
var is_dead: bool = false


func setup(max_hp: float) -> void:
	max_health = maxf(max_hp, 1.0)
	health = max_health
	is_dead = false
	health_changed.emit(health, max_health)


## Returns actual damage applied (after floor at 0). Emits died once at <= 0.
func take_damage(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var applied := minf(amount, health)
	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		is_dead = true
		died.emit(get_parent())
	return applied


func heal(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var before := health
	health = minf(health + amount, max_health)
	health_changed.emit(health, max_health)
	return health - before


func ratio() -> float:
	return health / max_health if max_health > 0.0 else 0.0


func revive_full() -> void:
	is_dead = false
	health = max_health
	health_changed.emit(health, max_health)
