class_name BattleUnit
extends RefCounted
## Unidade de batalha por turnos (herói ou inimigo). Guarda stats, recursos,
## status, buffs, escudo e recargas. Não conhece a UI nem a cena.

var unit_name: String = ""
var is_player: bool = false
var class_id: String = ""
var enemy_id: String = ""
var visual_id: String = "" # id para o ActorVisual (classe pintada ou inimigo)
var is_boss: bool = false

var max_hp: float = 100.0
var hp: float = 100.0
var max_mp: float = 100.0
var mp: float = 100.0
var max_sp: float = 100.0
var sp: float = 100.0

var attack: float = 20.0
var defense: float = 4.0
var speed: float = 10.0
var crit: float = 0.05
var evasion: float = 0.02

var kit: Dictionary = {}
var cooldowns: Dictionary = {} # slot -> turnos restantes
var statuses: Dictionary = {} # status -> { turns, data }
var buffs: Array = [] # [{ turns, params }]
var shield: float = 0.0
var shield_turns: int = 0
var defending: bool = false
var flask_charges: int = 3
var flask_heal: float = 40.0
var heavy_chance: float = 0.18


func is_alive() -> bool:
	return hp > 0.0


func hp_ratio() -> float:
	return clampf(hp / maxf(max_hp, 0.01), 0.0, 1.0)


func mp_ratio() -> float:
	return clampf(mp / maxf(max_mp, 0.01), 0.0, 1.0)


func sp_ratio() -> float:
	return clampf(sp / maxf(max_sp, 0.01), 0.0, 1.0)


func has_status(status: String) -> bool:
	return statuses.has(status) and int((statuses[status] as Dictionary).get("turns", 0)) > 0


func status_turns(status: String) -> int:
	return int((statuses.get(status, {}) as Dictionary).get("turns", 0))


func has_control_status() -> bool:
	return has_status("stun") or has_status("freeze") or has_status("root")


func is_marked() -> bool:
	return has_status("mark")


func status_label() -> String:
	var labels: Array = []
	for status in statuses:
		if int((statuses[status] as Dictionary).get("turns", 0)) > 0:
			labels.append("%s(%d)" % [str(status), int(statuses[status]["turns"])])
	return ", ".join(labels)


func speed_now() -> float:
	var value := speed
	for buff in buffs:
		value *= float((buff as Dictionary).get("params", {}).get("speed_mult", 1.0))
	if has_status("slow"):
		value *= 0.6
	if has_status("fear"):
		value *= 0.85
	return maxf(value, 1.0)


func evasion_now() -> float:
	var value := evasion
	for buff in buffs:
		value += float((buff as Dictionary).get("params", {}).get("evasion_add", 0.0))
	if has_status("invisible"):
		value += 0.5
	return clampf(value, 0.0, 0.8)


func crit_now() -> float:
	var value := crit
	for buff in buffs:
		value += float((buff as Dictionary).get("params", {}).get("crit_add", 0.0))
	return clampf(value, 0.0, 1.0)


func damage_out_mult() -> float:
	var value := 1.0
	for buff in buffs:
		value *= float((buff as Dictionary).get("params", {}).get("damage_mult", 1.0))
	return value


func damage_in_mult() -> float:
	var value := 1.0
	for buff in buffs:
		value *= float((buff as Dictionary).get("params", {}).get("damage_taken_mult", 1.0))
	if has_status("mark"):
		var data: Dictionary = (statuses["mark"] as Dictionary).get("data", {})
		value *= float(data.get("damage_taken_mult", 1.15))
	return value


## Aplica dano após defesa, defesa ativa, marca e escudo. Retorna o dano real.
func take_damage(amount: float, _element: String = "physical") -> float:
	if not is_alive():
		return 0.0
	var incoming := maxf(amount - defense, 1.0)
	incoming *= damage_in_mult()
	if defending:
		incoming *= 0.5
	if shield > 0.0:
		var absorbed := minf(shield, incoming)
		shield -= absorbed
		incoming -= absorbed
		if shield <= 0.0:
			shield_turns = 0
	var applied := minf(incoming, hp)
	hp = maxf(hp - incoming, 0.0)
	return applied


func heal(amount: float) -> float:
	if not is_alive() or amount <= 0.0:
		return 0.0
	var before := hp
	hp = minf(hp + amount, max_hp)
	return hp - before


func restore_resources(amount_sp: float, amount_mp: float) -> void:
	sp = minf(sp + amount_sp, max_sp)
	mp = minf(mp + amount_mp, max_mp)


func add_shield(amount: float, turns: int) -> void:
	if amount <= 0.0:
		return
	shield += amount
	shield_turns = maxi(shield_turns, turns)


func add_status(status: String, turns: int, data: Dictionary = {}) -> void:
	if status == "" or turns <= 0:
		return
	var entry: Dictionary = statuses.get(status, {})
	entry["turns"] = maxi(int(entry.get("turns", 0)), turns)
	entry["data"] = data.duplicate(true)
	statuses[status] = entry


func add_buff(params: Dictionary, turns: int) -> void:
	if turns <= 0:
		return
	buffs.append({"turns": turns, "params": params.duplicate(true)})


func can_cast(skill: Dictionary) -> bool:
	if skill.is_empty():
		return false
	var slot: Variant = _slot_key(skill.get("slot", 0))
	if int(cooldowns.get(slot, 0)) > 0:
		return false
	return sp >= float(skill.get("cost_stamina", 0.0)) \
		and mp >= float(skill.get("cost_mana", 0.0))


func spend_for(skill: Dictionary) -> void:
	sp = maxf(sp - float(skill.get("cost_stamina", 0.0)), 0.0)
	mp = maxf(mp - float(skill.get("cost_mana", 0.0)), 0.0)
	var slot: Variant = _slot_key(skill.get("slot", 0))
	if slot is String and str(slot) == "ultimate":
		cooldowns[slot] = 8
	else:
		cooldowns[slot] = clampi(int(round(float(skill.get("cooldown_sec", 0)) / 3.0)), 1, 8)


func _slot_key(slot: Variant) -> Variant:
	if slot is String:
		return "ultimate" if str(slot) == "ultimate" else int(str(slot))
	return int(slot)


## Início do turno: recargas, escudo/buffs, DoT e limpeza da defesa.
func begin_turn() -> Array:
	var logs: Array = []
	defending = false
	if not cooldowns.is_empty():
		for slot in cooldowns.keys():
			cooldowns[slot] = maxi(int(cooldowns[slot]) - 1, 0)
	if shield_turns > 0:
		shield_turns -= 1
		if shield_turns <= 0:
			shield = 0.0
	var dot := 0.0
	for status in statuses.keys():
		if status == "bleed" or status == "poison" or status == "burn":
			dot += float((statuses[status] as Dictionary).get("tick_damage", 3.0))
	if dot > 0.0 and is_alive():
		var applied := take_damage(dot, "sangramento")
		logs.append("%s sofre %d de dano contínuo." % [unit_name, int(round(applied))])
	return logs


## Fim do turno da própria unidade: durações de status/buffs caem.
func end_turn() -> void:
	for status in statuses.keys():
		var entry: Dictionary = statuses[status]
		entry["turns"] = int(entry.get("turns", 0)) - 1
		if int(entry["turns"]) <= 0:
			statuses.erase(status)
	var alive: Array = []
	for buff in buffs:
		var entry: Dictionary = buff
		entry["turns"] = int(entry.get("turns", 0)) - 1
		if int(entry["turns"]) > 0:
			alive.append(entry)
	buffs = alive
	defending = false
