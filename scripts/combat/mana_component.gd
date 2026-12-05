class_name ManaComponent
extends Node
## Mana: recurso das habilidades de classe (FR-013). Base 50; o Vigor aumenta
## a mana máxima quando os atributos forem aplicados (feature 003, T20).

signal mana_changed(current: float, max_value: float)
signal depleted

var max_mana: float = 50.0
var mana: float = 50.0
var regen_per_second: float = 4.0
var regen_delay: float = 0.8
var _delay_left: float = 0.0


func setup(max_m: float, regen: float = 4.0, delay: float = 0.8) -> void:
	max_mana = maxf(max_m, 1.0)
	mana = max_mana
	regen_per_second = regen
	regen_delay = delay
	_delay_left = 0.0


func can_spend(cost: float) -> bool:
	return mana >= cost


## Gasta mana; devolve false (e emite depleted) quando não há o suficiente.
func spend(cost: float) -> bool:
	if cost <= 0.0:
		return true
	if mana < cost:
		depleted.emit()
		return false
	mana = maxf(mana - cost, 0.0)
	_delay_left = regen_delay
	mana_changed.emit(mana, max_mana)
	return true


func regen(delta: float) -> void:
	if _delay_left > 0.0:
		_delay_left -= delta
		if _delay_left > 0.0:
			return
		delta = -_delay_left
		_delay_left = 0.0
	if mana >= max_mana:
		return
	mana = minf(mana + regen_per_second * delta, max_mana)
	mana_changed.emit(mana, max_mana)


func refill() -> void:
	mana = max_mana
	_delay_left = 0.0
	mana_changed.emit(mana, max_mana)
