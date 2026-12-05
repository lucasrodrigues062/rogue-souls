class_name AttackSystem
extends Node
## Data-driven attack phases (FR-004: startup / hitbox ativa / recovery) and
## light combo chaining. Windows are animation-timed; greybox uses timers.

signal attack_started(kind: String, index: int)
signal attack_finished(kind: String, index: int)

var hitbox: Hitbox = null
var stamina: StaminaComponent = null
var damage_mult: float = 1.0 # from PlayerStats build (T042)
var element_bonus: float = 0.0 # summed elemental bonuses (T042)
var extra_damage_mult: float = 1.0 # buffs temporários de habilidade
var attack_speed_mult: float = 1.0 # buffs temporários de velocidade
var aim_direction: Vector2 = Vector2(0, 1) # mira do mouse (LoL-style)

# Data-driven moveset (T045/FR-019): swapped per weapon via set_weapon().
var light_combo: Array = [
	{"startup": 0.12, "active": 0.10, "recovery": 0.22, "damage": 18.0, "stamina_cost": 16.0, "range": 2.2},
	{"startup": 0.10, "active": 0.10, "recovery": 0.24, "damage": 20.0, "stamina_cost": 18.0, "range": 2.2},
	{"startup": 0.14, "active": 0.12, "recovery": 0.34, "damage": 30.0, "stamina_cost": 24.0, "range": 2.4},
]
var heavy_attack: Dictionary = {
	"startup": 0.30, "active": 0.14, "recovery": 0.42, "damage": 40.0, "stamina_cost": 30.0, "range": 2.4,
}
var combo_window: float = 0.7

var current_weapon_id: String = WeaponCatalog.DEFAULT_WEAPON
var weapon_element: String = "" # elemental weapons (magia) adicionam tipo (T048)

var is_attacking: bool = false

var _phase: String = &"" # startup | active | recovery
var _phase_left: float = 0.0
var _current: Dictionary = {}
var _kind: String = "light"
var _index: int = 0
var _combo_left: float = 0.0


## T045: load a weapon's data-driven movesets (FR-019).
func set_weapon(catalog: WeaponCatalog, weapon_id: String) -> void:
	var weapon: Dictionary = catalog.get_weapon(weapon_id)
	if weapon.is_empty():
		push_warning("AttackSystem: unknown weapon %s, keeping current moveset" % weapon_id)
		return
	current_weapon_id = weapon_id
	weapon_element = str(weapon.get("element", ""))
	var movesets: Dictionary = weapon.get("movesets", {})
	if movesets.has("light"):
		light_combo = (movesets["light"] as Array).duplicate(true)
	if movesets.has("heavy"):
		var heavies: Array = movesets["heavy"]
		heavy_attack = heavies[0].duplicate(true) if not heavies.is_empty() else heavy_attack


func try_attack(kind: String = "light") -> bool:
	if is_attacking:
		return false
	if kind == "light":
		_index = 0 if _combo_left <= 0.0 else _index # window expired -> restart combo
		_current = light_combo[_index]
	else:
		_current = heavy_attack
	_kind = kind
	if stamina != null and not stamina.spend(_current["stamina_cost"]):
		return false # V2: denied below cost
	is_attacking = true
	_begin_phase(&"startup", _current["startup"])
	attack_started.emit(_kind, _index)
	return true


func _begin_phase(phase: StringName, duration: float) -> void:
	_phase = phase
	_phase_left = duration
	if phase == &"active" and hitbox != null:
		var reach := float(_current.get("range", 2.2)) * 0.55
		hitbox.position = aim_direction.normalized() * reach
		hitbox.damage = float(_current["damage"]) * damage_mult * extra_damage_mult + element_bonus
		hitbox.element = weapon_element if weapon_element != "" else "physical"
		hitbox.activate() # hitbox ativa apenas na janela do golpe (FR-004)


func update(delta: float) -> void:
	if _combo_left > 0.0:
		_combo_left -= delta
	if not is_attacking:
		return
	_phase_left -= delta * maxf(attack_speed_mult, 0.05)
	match _phase:
		&"startup":
			if _phase_left <= 0.0:
				_begin_phase(&"active", _current["active"])
		&"active":
			if _phase_left <= 0.0:
				if hitbox != null:
					hitbox.deactivate()
				_begin_phase(&"recovery", _current["recovery"])
		&"recovery":
			if _phase_left <= 0.0:
				is_attacking = false
				_phase = &""
				_combo_left = combo_window
				attack_finished.emit(_kind, _index)
				if _kind == "light":
					_index = (_index + 1) % light_combo.size()


func is_in_phase(phase: String) -> bool:
	return is_attacking and _phase == phase


func current_index() -> int:
	return _index
