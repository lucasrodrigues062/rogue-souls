class_name Synergy
extends RefCounted
## Weapon × branch synergy bonuses — FR-020, US4 T048.
## Applied on top of the effect pipeline when weapon category matches a branch.

const PAIRS := {
	"rapida": "arqueiro",     # armas rápidas favorizam mobilidade do arqueiro
	"pesada": "guerreiro",    # armas pesadas do guerreiro
	"distancia": "bruxo",     # distância mágica do bruxo
	"magica": "elemental",    # magia elemental
}
const NECRO_BONUS_CATEGORIES := ["pesada", "rapida"] # necromante sinergiza com corpo-a-corpo

const BONUS := {
	"damage": 0.08,       # +8% dano
	"max_health": 5.0,    # +5 vida
	"attack_speed": 0.05, # +5% velocidade de ataque
}


## Returns stat bonuses for (weapon_category, unlocked branch ids from tree).
static func bonuses_for(weapon_category: String, unlocked_branches: Array) -> Dictionary:
	var out := {"damage": 1.0, "max_health": 0.0, "attack_speed": 1.0}
	var primary: String = PAIRS.get(weapon_category, "")
	if primary != "" and unlocked_branches.has(primary):
		out["damage"] += BONUS["damage"]
		out["max_health"] += BONUS["max_health"]
		out["attack_speed"] += BONUS["attack_speed"]
	if weapon_category in NECRO_BONUS_CATEGORIES and unlocked_branches.has("necromante"):
		out["damage"] += BONUS["damage"] * 0.5 # sinergia parcial
	return out


## Branches present in an unlocked-node set (helper for UI/combat).
static func unlocked_branches(catalog: SkillCatalog, unlocked: Dictionary) -> Array:
	var out: Array = []
	for id in unlocked:
		var branch := str(catalog.nodes.get(id, {}).get("branch", ""))
		if branch != "" and not out.has(branch):
			out.append(branch)
	return out
