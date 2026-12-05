class_name EffectPipeline
extends RefCounted
## Typed effect descriptors + stacking rules — contracts/skill-node-schema.md,
## FR-015, spec edge cases: mesmo tipo soma; controle de dano 1 aplicação/vez.

const EFFECT_TYPES := [
	"modify_stat", "add_damage_type", "on_hit",
	"projectile_mod", "summon_ally", "defense",
]

# Aggregated build state derived from unlocked nodes.
var stat_mults: Dictionary = {} # stat -> product of multipliers
var stat_adds: Dictionary = {} # stat -> sum of flat adds
var damage_elements: Dictionary = {} # element -> summed amount (stacking, FR-015)
var on_hit_effects: Array = [] # {status, chance, duration_s} (dedup by status)
var projectile_mods: Dictionary = {} # key pierce/bounce/explosive -> max value
var summons: Array = [] # {creature, count, duration_s}
var defense: Dictionary = {"block_plus": 0.0, "thorns": 0.0, "holy_shield": 0.0}


func clear() -> void:
	stat_mults = {}
	stat_adds = {}
	damage_elements = {}
	on_hit_effects = []
	projectile_mods = {}
	summons = []
	defense = {"block_plus": 0.0, "thorns": 0.0, "holy_shield": 0.0}


## Rebuild the full pipeline from an unlocked-node set; run effects (plano
## de personagem / classe) entram depois dos nós (T024).
func rebuild(catalog: SkillCatalog, unlocked: Dictionary, run_effects: Array = []) -> void:
	clear()
	for id in unlocked:
		var node: Dictionary = catalog.nodes.get(id, {})
		for effect in node.get("effects", []):
			apply_descriptor(effect)
	for effect in run_effects:
		if effect is Dictionary:
			apply_descriptor(effect as Dictionary)


func apply_descriptor(effect: Dictionary) -> void:
	var type := str(effect.get("type", ""))
	if not EFFECT_TYPES.has(type):
		push_warning("EffectPipeline: unknown effect type %s" % type)
		return
	var params: Dictionary = effect.get("params", {})
	match type:
		"modify_stat":
			var stat := str(params.get("stat", ""))
			if params.has("mult"):
				stat_mults[stat] = float(stat_mults.get(stat, 1.0)) * float(params["mult"])
			if params.has("add"):
				stat_adds[stat] = float(stat_adds.get(stat, 0.0)) + float(params["add"])
		"add_damage_type":
			# stacking: dano do mesmo tipo soma (spec edge case)
			var element := str(params.get("element", ""))
			damage_elements[element] = float(damage_elements.get(element, 0.0)) + float(params.get("amount", 0.0))
		"on_hit":
			# controle de dano: 1 aplicação de status por vez (dedup por status)
			var status := str(params.get("status", ""))
			var existing := -1
			for i in range(on_hit_effects.size()):
				if str(on_hit_effects[i]["status"]) == status:
					existing = i
					break
			var entry := {
				"status": status,
				"chance": float(params.get("chance", 0.0)),
				"duration_s": float(params.get("duration_s", 0.0)),
			}
			if existing >= 0:
				on_hit_effects[existing] = entry # refresh: nunca duplica simultâneo
			else:
				on_hit_effects.append(entry)
		"projectile_mod":
			for key in ["pierce", "bounce", "explosive"]:
				if params.has(key) and bool(params[key]):
					projectile_mods[key] = maxf(float(projectile_mods.get(key, 0.0)), float(params.get("value", 0.0)))
		"summon_ally":
			summons.append({
				"creature": str(params.get("creature", "")),
				"count": int(params.get("count", 1)),
				"duration_s": float(params.get("duration_s", 0.0)),
			})
		"defense":
			var mode := str(params.get("mode", "block_plus"))
			defense[mode] = float(defense.get(mode, 0.0)) + float(params.get("value", 0.0))


## Final value for a stat given its base value.
func stat_value(stat: String, base: float) -> float:
	return (base + float(stat_adds.get(stat, 0.0))) * float(stat_mults.get(stat, 1.0))


## Flat + elemental bonus damage for a hit of `base` with optional element.
func bonus_damage(base: float, element: String = "") -> float:
	var total := base * (float(stat_mults.get("damage", 1.0)) - 1.0)
	if element != "":
		total += float(damage_elements.get(element, 0.0))
	return total
