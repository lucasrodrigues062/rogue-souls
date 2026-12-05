extends GutTest
## Gate T13 (V15): resolução automática e determinística de classe.

var catalog: CharacterPlanCatalog


func before_each() -> void:
	catalog = CharacterPlanCatalog.load_default()


func _plan(points: Dictionary, pool: int = 10) -> CharacterPlan:
	var plan := CharacterPlan.new(catalog)
	plan.set_pool(pool)
	assert_true(plan.set_points(points), "distribuição válida: %s" % str(points))
	return plan


func test_paladin_from_strength_and_faith() -> void:
	var plan := _plan({"forca": 3, "fe": 3})
	assert_eq(plan.derived_class(), "paladino", "combinação Força+Fé gera Paladino")


func test_mono_attribute_yields_base_class() -> void:
	var plan := _plan({"forca": 4})
	assert_eq(plan.derived_class(), "guerreiro")


func test_no_class_yields_fallback() -> void:
	var plan := _plan({"vigor": 2})
	assert_eq(plan.derived_class(), "andarilho")
	var definition := plan.class_definition()
	assert_false(definition.is_empty(), "Andarilho tem definição de fallback")
	assert_true(bool(definition.get("is_default_fallback", false)), "marcado como fallback")
	assert_true((definition.get("grants", {}) as Dictionary).is_empty(), "fallback sem grants")


func test_deterministic_tie_uses_data_order() -> void:
	# necromante (int3+vig3) e elemental (int3+des3) somam 6 — vence o primeiro
	var plan := _plan({"inteligencia": 3, "vigor": 3, "destreza": 3})
	assert_eq(plan.derived_class(), "necromante")
	var other := _plan({"inteligencia": 3, "vigor": 3, "destreza": 3})
	assert_eq(other.derived_class(), plan.derived_class(), "mesmo plano => mesma classe")


func test_combination_beats_mono_requirement_sum() -> void:
	# forca4+fe3: guerreiro (soma 4) vs paladino (soma 6) -> paladino
	var plan := _plan({"forca": 4, "fe": 3})
	assert_eq(plan.derived_class(), "paladino")
