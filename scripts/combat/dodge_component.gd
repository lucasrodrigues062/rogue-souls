class_name DodgeComponent
extends Node
## Dodge roll with i-frames — FR-002: janela de invencibilidade + recovery
## que impede uso infinito (custo de stamina).

signal dodged(direction: Vector2)

var stamina_cost: float = 25.0
var iframes_duration: float = 0.3
var dodge_duration: float = 0.4
var cooldown_duration: float = 0.15
var dodge_speed: float = 9.0

var is_dodging: bool = false
var stamina: StaminaComponent = null
var hurtbox: Hurtbox = null

var _iframe_left: float = 0.0
var _dodge_left: float = 0.0
var _cooldown_left: float = 0.0
var _direction: Vector2 = Vector2.ZERO


func try_dodge(direction: Vector2) -> bool:
	if is_dodging or _cooldown_left > 0.0:
		return false
	if stamina != null and not stamina.spend(stamina_cost):
		return false # V2: denied below cost
	is_dodging = true
	_iframe_left = iframes_duration
	_dodge_left = dodge_duration
	_cooldown_left = cooldown_duration + dodge_duration
	_direction = direction.normalized() if direction.length_squared() > 0.0 else Vector2.ZERO
	if hurtbox != null:
		hurtbox.invincible = true
	dodged.emit(_direction)
	return true


func has_iframes() -> bool:
	return _iframe_left > 0.0


func dodge_direction() -> Vector2:
	return _direction


func update(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left -= delta
	if _iframe_left > 0.0:
		_iframe_left -= delta
		if _iframe_left <= 0.0:
			_iframe_left = 0.0
			if hurtbox != null and is_dodging:
				hurtbox.invincible = false # i-frames end before roll ends
	elif hurtbox != null:
		hurtbox.invincible = false
	if _dodge_left > 0.0:
		_dodge_left -= delta
		if _dodge_left <= 0.0:
			_dodge_left = 0.0
			is_dodging = false
