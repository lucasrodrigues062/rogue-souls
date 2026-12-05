class_name BattleFactory
extends RefCounted
## Cria BattleUnits a partir do plano do herói e dos dados de inimigos.


static func hero_from_data(data: Dictionary) -> BattleUnit:
	var unit := BattleUnit.new()
	unit.is_player = true
	unit.unit_name = str(data.get("name", "Herói"))
	unit.class_id = str(data.get("class_id", "andarilho"))
	unit.visual_id = str(data.get("visual_id", unit.class_id))
	unit.max_hp = float(data.get("max_hp", 100.0))
	unit.hp = unit.max_hp
	unit.max_mp = float(data.get("max_mp", 100.0))
	unit.mp = unit.max_mp
	unit.max_sp = float(data.get("max_sp", 100.0))
	unit.sp = unit.max_sp
	unit.attack = float(data.get("attack", 20.0))
	unit.defense = float(data.get("defense", 4.0))
	unit.speed = float(data.get("speed", 10.0))
	unit.crit = float(data.get("crit", 0.05))
	unit.evasion = float(data.get("evasion", 0.02))
	unit.flask_charges = int(data.get("flask_charges", 3))
	unit.kit = (data.get("kit", {}) as Dictionary).duplicate(true)
	unit.cooldowns = {}
	for skill in unit.kit.get("skills", []):
		unit.cooldowns[int((skill as Dictionary).get("slot", 0))] = 0
	unit.cooldowns["ultimate"] = 0
	return unit


static func enemy_from_config(config: Dictionary, scale: float = 1.0,
		boss: bool = false) -> BattleUnit:
	var unit := BattleUnit.new()
	unit.is_player = false
	unit.enemy_id = str(config.get("id", "ghoul"))
	unit.visual_id = unit.enemy_id
	unit.unit_name = str(config.get("name", "Inimigo"))
	var hp_scale := scale * (0.7 if boss else 1.0)
	unit.max_hp = maxf(float(config.get("max_health", 60.0)) * hp_scale, 1.0)
	unit.hp = unit.max_hp
	unit.max_mp = 0.0
	unit.mp = 0.0
	unit.max_sp = 0.0
	unit.sp = 0.0
	unit.attack = maxf(float(config.get("damage", 30.0)) * 0.42 * scale, 5.0)
	unit.defense = 2.0 + maxf(scale - 1.0, 0.0) * 2.0
	unit.speed = maxf(float(config.get("speed", 3.0)) * 2.0, 4.0)
	unit.crit = 0.05
	unit.evasion = 0.02
	unit.heavy_chance = 0.12 + (0.15 if not (config.get("phases", []) as Array).is_empty() else 0.0)
	return unit


static func encounter_units(encounter: Dictionary, configs: Dictionary,
		scale: float = 1.0, boss: bool = false) -> Array:
	var units: Array = []
	var seen: Dictionary = {}
	for enemy_id in encounter.get("enemies", []):
		var id := str(enemy_id)
		var config: Dictionary = configs.get(id, {})
		if config.is_empty():
			continue
		var unit := enemy_from_config(config, scale, boss)
		var count := int(seen.get(id, 0)) + 1
		seen[id] = count
		unit.unit_name = "%s %s" % [unit.unit_name, char(64 + count)] if _repeated(encounter, id) else unit.unit_name
		units.append(unit)
	return units


static func _repeated(encounter: Dictionary, enemy_id: String) -> bool:
	var count := 0
	for id in encounter.get("enemies", []):
		if str(id) == enemy_id:
			count += 1
	return count > 1


static func enemy_configs() -> Dictionary:
	var out: Dictionary = {}
	for entry in CatalogLoader.load_dir("res://data/enemies"):
		if entry is Dictionary:
			out[str((entry as Dictionary).get("id", ""))] = entry
	return out
