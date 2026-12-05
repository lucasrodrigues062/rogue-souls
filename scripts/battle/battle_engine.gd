class_name BattleEngine
extends RefCounted
## Motor de combate por turnos (JRPG): ordem por velocidade, ações do herói,
## IA simples dos inimigos, status/buffs e condições de vitória/derrota.

var hero: BattleUnit = null
var enemies: Array = [] # BattleUnit
var order: Array = [] # BattleUnit
var turn_index: int = 0
var round: int = 1
var rng := RandomNumberGenerator.new()
var finished: bool = false


func setup(p_hero: BattleUnit, p_enemies: Array, p_seed: int = -1) -> void:
	hero = p_hero
	enemies = p_enemies
	order = []
	turn_index = 0
	round = 1
	finished = false
	if p_seed >= 0:
		rng.seed = p_seed
	else:
		rng.randomize()
	_rebuild_order()


func start() -> void:
	_rebuild_order()
	turn_index = 0
	round = 1


func _rebuild_order() -> void:
	var alive: Array = []
	if hero != null and hero.is_alive():
		alive.append(hero)
	for enemy in enemies:
		if (enemy as BattleUnit).is_alive():
			alive.append(enemy)
	alive.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
		if is_equal_approx(a.speed_now(), b.speed_now()):
			return a.is_player and not b.is_player
		return a.speed_now() > b.speed_now())
	order = alive


func current_unit() -> BattleUnit:
	if order.is_empty():
		return null
	return order[clampi(turn_index, 0, order.size() - 1)]


func is_player_turn() -> bool:
	var unit := current_unit()
	return unit != null and unit.is_player


func alive_enemies() -> Array:
	var out: Array = []
	for enemy in enemies:
		if (enemy as BattleUnit).is_alive():
			out.append(enemy)
	return out


func target_at(index: int) -> BattleUnit:
	if index < 0 or index >= enemies.size():
		return null
	var unit: BattleUnit = enemies[index]
	return unit if unit.is_alive() else null


func begin_turn() -> Array:
	var unit := current_unit()
	if unit == null:
		return []
	return unit.begin_turn()


func end_turn() -> void:
	var unit := current_unit()
	if unit != null:
		unit.end_turn()
	_advance()


func _advance() -> void:
	if order.is_empty():
		return
	turn_index += 1
	while turn_index < order.size() and not (order[turn_index] as BattleUnit).is_alive():
		turn_index += 1
	if turn_index >= order.size():
		round += 1
		_rebuild_order()
		turn_index = 0
		while turn_index < order.size() and not (order[turn_index] as BattleUnit).is_alive():
			turn_index += 1


func check_end() -> String:
	if hero == null or not hero.is_alive():
		return "defeat"
	if alive_enemies().is_empty():
		return "victory"
	return ""


func roll_damage(caster: BattleUnit, target: BattleUnit, base: float,
		element: String = "physical", allow_crit: bool = true) -> Dictionary:
	if target == null or not target.is_alive():
		return {"amount": 0.0, "crit": false, "missed": true}
	if rng.randf() > (1.0 - target.evasion_now()):
		return {"amount": 0.0, "crit": false, "missed": true}
	var damage := base * caster.damage_out_mult() * rng.randf_range(0.92, 1.08)
	var crit := allow_crit and rng.randf() < caster.crit_now()
	if crit:
		damage *= 1.6
	var applied := target.take_damage(damage, element)
	return {"amount": applied, "crit": crit, "missed": false}


func player_attack(target_index: int = 0) -> Dictionary:
	if not is_player_turn():
		return {"denied": "Não é o turno do herói."}
	var target := target_at(target_index)
	if target == null:
		return {"denied": "Sem alvo."}
	var hit := roll_damage(hero, target, hero.attack, "physical", true)
	var logs: Array = []
	if bool(hit["missed"]):
		logs.append("%s ataca, mas %s esquiva!" % [hero.unit_name, target.unit_name])
	else:
		logs.append("%s ataca %s: %d de dano%s." % [hero.unit_name, target.unit_name,
			int(round(float(hit["amount"]))), " (CRÍTICO)" if bool(hit["crit"]) else ""])
	return {"action": "attack", "targets": [target], "logs": logs,
		"damage": float(hit["amount"]), "crit": bool(hit["crit"]),
		"missed": bool(hit["missed"])}


func player_skill(slot: Variant, target_index: int = 0) -> Dictionary:
	if not is_player_turn():
		return {"denied": "Não é o turno do herói."}
	var skill := _skill(slot)
	if skill.is_empty():
		return {"denied": "Habilidade indisponível."}
	if not hero.can_cast(skill):
		return {"denied": "Sem recursos ou em recarga."}
	hero.spend_for(skill)
	var result := BattleAbility.apply(self, hero, skill, target_index)
	result["action"] = "skill"
	result["slot"] = slot
	return result


func player_defend() -> Dictionary:
	if not is_player_turn():
		return {"denied": "Não é o turno do herói."}
	hero.defending = true
	hero.restore_resources(15.0, 10.0)
	return {"action": "defend", "logs": ["%s se protege e recupera fôlego." % hero.unit_name]}


func player_item() -> Dictionary:
	if not is_player_turn():
		return {"denied": "Não é o turno do herói."}
	if hero.flask_charges <= 0:
		return {"denied": "Sem frascos."}
	if hero.hp >= hero.max_hp:
		return {"denied": "A vida já está cheia."}
	hero.flask_charges -= 1
	var healed := hero.heal(hero.flask_heal)
	return {"action": "item", "heal": healed,
		"logs": ["%s usa um frasco e recupera %d de vida." % [hero.unit_name, int(round(healed))]]}


func enemy_action() -> Dictionary:
	var unit := current_unit()
	if unit == null or unit.is_player:
		return {"denied": "Turno inválido."}
	var heavy := rng.randf() < unit.heavy_chance
	var base := unit.attack * (1.55 if heavy else 1.0)
	var hit := roll_damage(unit, hero, base, "physical", true)
	var logs: Array = []
	var action := "enemy_heavy" if heavy else "enemy_attack"
	if bool(hit["missed"]):
		logs.append("%s ataca, mas %s esquiva!" % [unit.unit_name, hero.unit_name])
	else:
		logs.append("%s %s: %d de dano%s." % [unit.unit_name,
			"golpeia com força" if heavy else "ataca", int(round(float(hit["amount"]))),
			" (CRÍTICO)" if bool(hit["crit"]) else ""])
	return {"action": action, "targets": [hero], "logs": logs,
		"damage": float(hit["amount"]), "crit": bool(hit["crit"]),
		"missed": bool(hit["missed"])}


func _skill(slot: Variant) -> Dictionary:
	if slot is String and str(slot) == "ultimate":
		return hero.kit.get("ultimate", {})
	var numeric := -1
	if slot is int or slot is float:
		numeric = int(slot)
	elif slot is String and str(slot).is_valid_int():
		numeric = int(str(slot))
	if numeric >= 0:
		for skill in hero.kit.get("skills", []):
			if int((skill as Dictionary).get("slot", -1)) == numeric:
				return skill
	return {}


func skill_at(slot: Variant) -> Dictionary:
	return _skill(slot)
