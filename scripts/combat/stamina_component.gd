class_name StaminaComponent
extends Node
## Stamina gating combat actions — FR-001, data-model V2:
## "acao exige stamina >= custo; regenera fora de ação".

signal stamina_changed(current: float, max_value: float)
signal exhausted # fired when an action is denied for lack of stamina

var max_stamina: float = 100.0
var stamina: float = 100.0
var regen_per_second: float = 25.0
var regen_delay: float = 0.6 # seconds after spending before regen resumes
var _delay_left: float = 0.0
var is_exhausted: bool = false


func setup(max_st: float, regen: float = 25.0, delay: float = 0.6) -> void:
	max_stamina = maxf(max_st, 1.0)
	stamina = max_stamina
	regen_per_second = regen
	regen_delay = delay
	is_exhausted = false


func can_spend(cost: float) -> bool:
	return stamina >= cost


## Attempts to spend; returns false (and emits exhausted) when insufficient (V2).
func spend(cost: float) -> bool:
	if cost <= 0.0:
		return true
	if stamina < cost:
		is_exhausted = true
		exhausted.emit()
		return false
	stamina = maxf(stamina - cost, 0.0)
	_delay_left = regen_delay
	stamina_changed.emit(stamina, max_stamina)
	return true


func regen(delta: float) -> void:
	if _delay_left > 0.0:
		_delay_left -= delta
		if _delay_left > 0.0:
			return
		delta = -_delay_left # carry over leftover time into regen
		_delay_left = 0.0
	if stamina >= max_stamina:
		return
	stamina = minf(stamina + regen_per_second * delta, max_stamina)
	if stamina > 0.0:
		is_exhausted = false
	stamina_changed.emit(stamina, max_stamina)


func refill() -> void:
	stamina = max_stamina
	is_exhausted = false
	_delay_left = 0.0
	stamina_changed.emit(stamina, max_stamina)
