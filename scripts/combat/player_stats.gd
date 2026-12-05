class_name PlayerStats
extends RefCounted
## Applies build modifiers from unlocked skill nodes to combat stats —
## FR-015 (efeito observável), T042 integration point.

var pipeline: EffectPipeline = EffectPipeline.new()

# Base values (before skill tree).
var base: Dictionary = {
	"max_health": 100.0,
	"max_mana": 100.0,
	"damage": 20.0,
	"stamina": 100.0,
	"move_speed": 6.0,
	"attack_speed": 1.0,
	"crit_chance": 0.05,
}


func rebuild(catalog: SkillCatalog, unlocked: Dictionary, run_effects: Array = []) -> void:
	pipeline.rebuild(catalog, unlocked, run_effects)


func get_stat(stat: String) -> float:
	return pipeline.stat_value(stat, float(base.get(stat, 0.0)))


## Called by AttackSystem when a swing lands: flat elemental bonuses.
func extra_damage(element: String = "") -> float:
	return pipeline.bonus_damage(0.0, element)


func element_bonus(element: String) -> float:
	return float(pipeline.damage_elements.get(element, 0.0))


func defense_value(mode: String) -> float:
	return float(pipeline.defense.get(mode, 0.0))


func on_hit_effects() -> Array:
	return pipeline.on_hit_effects
