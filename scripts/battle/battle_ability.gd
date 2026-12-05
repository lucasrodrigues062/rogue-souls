class_name BattleAbility
extends RefCounted
## Traduz as primitivas declarativas de classes.json para efeitos de combate
## por turnos. A UI usa `target_mode` para decidir se pede um alvo.

const SELF_TYPES := ["shield", "heal", "buff", "invisibility", "taunt", "summon"]


static func target_mode(skill: Dictionary) -> String:
	var explicit := str(skill.get("battle_target", ""))
	if explicit in ["single", "all", "self"]:
		return explicit
	for primitive in skill.get("primitives", []):
		var type := str((primitive as Dictionary).get("type", ""))
		var params: Dictionary = (primitive as Dictionary).get("params", {})
		if type == "zone":
			return "all"
		if type == "damage_area":
			if str(params.get("shape", "circle")) in ["cone", "line"] \
				or float(params.get("radius", 0.0)) >= 3.0:
				return "all"
		if type == "status" and not bool(params.get("target", false)):
			if float(params.get("radius", 0.0)) >= 3.5:
				return "all"
		if type in ["projectile", "mark", "trap", "dash"]:
			return "single"
	if _has_only_self(skill):
		return "self"
	return "single"


static func _has_only_self(skill: Dictionary) -> bool:
	for primitive in skill.get("primitives", []):
		if not SELF_TYPES.has(str((primitive as Dictionary).get("type", ""))):
			return false
	return true


## Executa a habilidade e devolve um resultado para a tela animar/logar.
static func apply(engine: RefCounted, caster: BattleUnit, skill: Dictionary,
		target_index: int = 0) -> Dictionary:
	var mode := target_mode(skill)
	var selected: BattleUnit = engine.target_at(target_index)
	var enemies: Array = engine.alive_enemies()
	var logs: Array = []
	var total_damage := 0.0
	var healed := 0.0
	var targets_hit: Array = []
	for primitive in skill.get("primitives", []):
		var type := str((primitive as Dictionary).get("type", ""))
		var params: Dictionary = (primitive as Dictionary).get("params", {})
		match type:
			"damage_area":
				var area_targets := _damage_targets(mode, selected, enemies)
				var base := float(params.get("damage", 0.0)) + caster.attack * 0.18
				var element := str(params.get("element", "physical"))
				for target in area_targets:
					var hit: Dictionary = engine.roll_damage(caster, target, base, element, mode == "single")
					total_damage += float(hit["amount"])
					_add_target(targets_hit, target)
					if not bool(hit["missed"]):
						logs.append(_damage_log(target, hit, skill))
			"projectile":
				var target := selected if selected != null else _first(enemies)
				if target != null:
					var count := maxi(int(params.get("count", 1)), 1)
					var base := (float(params.get("damage", 0.0)) + caster.attack * 0.2) \
						* (1.0 + 0.35 * float(count - 1))
					var hit: Dictionary = engine.roll_damage(caster, target,
						base, str(params.get("element", "physical")), true)
					total_damage += float(hit["amount"])
					_add_target(targets_hit, target)
					if not bool(hit["missed"]):
						logs.append(_damage_log(target, hit, skill))
			"status":
				var status := str(params.get("status", "stun"))
				var turns := _turns(float(params.get("duration", 1.0)))
				var status_targets: Array = []
				if status in ["invisible"]:
					status_targets = [caster]
				else:
					status_targets = _damage_targets(mode, selected, enemies)
				for target in status_targets:
					target.add_status(status, turns, params)
					logs.append("%s recebe %s (%d turno%s)." % [target.unit_name,
						status, turns, "" if turns == 1 else "s"])
			"dash":
				caster.add_buff({"evasion_add": 0.25}, 2)
				if float(params.get("damage", 0.0)) > 0.0 and selected != null:
					var hit: Dictionary = engine.roll_damage(caster, selected,
						float(params["damage"]) + caster.attack * 0.2,
						str(params.get("element", "physical")), true)
					total_damage += float(hit["amount"])
					_add_target(targets_hit, selected)
					if not bool(hit["missed"]):
						logs.append(_damage_log(selected, hit, skill))
				logs.append("%s ganha evasão por 2 turnos." % caster.unit_name)
			"teleport":
				caster.add_buff({"evasion_add": 0.3}, 2)
				logs.append("%s se desloca e ganha evasão." % caster.unit_name)
			"shield":
				var amount := float(params.get("amount", 0.0))
				if params.has("percent_max_health"):
					amount += caster.max_hp * float(params["percent_max_health"])
				if params.has("percent_max_mana"):
					amount += caster.max_mp * float(params["percent_max_mana"])
				caster.add_shield(amount, _turns(float(params.get("duration", 4.0))))
				logs.append("%s ganha %d de escudo." % [caster.unit_name, int(round(amount))])
			"heal":
				var amount := float(params.get("amount", 0.0))
				if params.has("percent_max"):
					amount += caster.max_hp * float(params["percent_max"])
				var applied := caster.heal(amount)
				healed += applied
				logs.append("%s recupera %d de vida." % [caster.unit_name, int(round(applied))])
			"buff":
				var turns := _turns(float(params.get("duration", 4.0))) + 1
				var params_copy: Dictionary = params.duplicate(true)
				if params_copy.has("move_speed_mult"):
					params_copy["evasion_add"] = float(params_copy.get("evasion_add", 0.0)) + 0.15
				caster.add_buff(params_copy, turns)
				logs.append("%s recebe um efeito de aprimoramento." % caster.unit_name)
			"taunt":
				caster.add_buff({"damage_taken_mult": 0.85}, _turns(float(params.get("duration", 3.0))))
				logs.append("%s assume uma postura provocadora." % caster.unit_name)
			"summon":
				var count := maxi(int(params.get("count", 1)), 1)
				var summon_damage := float(params.get("damage", 8.0)) * float(count)
				var target := selected if selected != null else _first(enemies)
				if target != null:
					var hit: Dictionary = engine.roll_damage(caster, target, summon_damage,
						"physical", false)
					total_damage += float(hit["amount"])
					_add_target(targets_hit, target)
					logs.append("%d invocação(ões) atacam %s." % [count, target.unit_name])
					if not bool(hit["missed"]):
						logs.append(_damage_log(target, hit, skill))
			"zone":
				var zdmg := float(params.get("damage", 0.0))
				var zturns := maxi(int(ceil(float(params.get("duration", 4.0)) / 3.0)), 2)
				for target in enemies:
					target.add_status("burn", zturns, {"tick_damage": zdmg})
					logs.append("%s queima por %d turnos." % [target.unit_name, zturns])
			"mark":
				var target := selected if selected != null else _first(enemies)
				if target != null:
					target.add_status("mark", _turns(float(params.get("duration", 4.0))),
						{"damage_taken_mult": float(params.get("damage_taken_mult", 1.15))})
					logs.append("%s fica marcado." % target.unit_name)
			"invisibility":
				var turns := _turns(float(params.get("duration", 3.0)))
				caster.add_status("invisible", turns, {})
				caster.add_buff({"evasion_add": 0.25}, turns)
				logs.append("%s fica evasivo por %d turnos." % [caster.unit_name, turns])
			"trap":
				var target := selected if selected != null else _first(enemies)
				if target != null:
					target.add_status("stun", 1, {})
					target.add_status("bleed", 3,
						{"tick_damage": float(params.get("damage", 5.0))})
					logs.append("%s é enraizado e sangra." % target.unit_name)
			_:
				pass
	if logs.is_empty():
		logs.append("%s usa %s." % [caster.unit_name, str(skill.get("name", "habilidade"))])
	else:
		logs.push_front("%s usa %s." % [caster.unit_name, str(skill.get("name", "habilidade"))])
	return {
		"skill": skill,
		"logs": logs,
		"targets": targets_hit,
		"damage": total_damage,
		"heal": healed,
	}


static func _add_target(list: Array, target: BattleUnit) -> void:
	if target != null and not list.has(target):
		list.append(target)


static func _damage_targets(mode: String, selected: BattleUnit, enemies: Array) -> Array:
	if mode == "self":
		return enemies.duplicate()
	if mode == "all":
		return enemies.duplicate()
	if selected != null and selected.is_alive():
		return [selected]
	return enemies.slice(0, 1)


static func _first(enemies: Array) -> BattleUnit:
	return enemies[0] if not enemies.is_empty() else null


static func _damage_log(target: BattleUnit, hit: Dictionary, _skill: Dictionary) -> String:
	if bool(hit.get("missed", false)):
		return "%s esquivou!" % target.unit_name
	var text := "%s sofre %d de dano" % [target.unit_name, int(round(float(hit["amount"])))]
	if bool(hit.get("crit", false)):
		text += " (CRÍTICO)"
	return text + "."


static func _turns(seconds: float) -> int:
	return clampi(int(ceil(seconds / 2.0)), 1, 6)
