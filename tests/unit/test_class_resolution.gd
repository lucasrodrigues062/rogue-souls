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
	var plan := _plan({"forca": 5, "fe": 5})
	assert_eq(plan.derived_class(), "paladino", "Força 5 + Fé 5 gera Paladino")


func test_barbarian_from_vigor_and_strength() -> void:
	var plan := _plan({"vigor": 5, "forca": 5})
	assert_eq(plan.derived_class(), "barbaro", "Vigor 5 + Força 5 gera Bárbaro")


func test_ten_in_one_attribute_falls_back() -> void:
	var plan := _plan({"forca": 10})
	assert_eq(plan.derived_class(), "andarilho", "10 em Força não forma classe especializada")
	var vigor := _plan({"vigor": 10})
	assert_eq(vigor.derived_class(), "andarilho", "10 em Vigor também cai no Andarilho")


func test_no_class_yields_fallback() -> void:
	var plan := _plan({"vigor": 2})
	assert_eq(plan.derived_class(), "andarilho")
	var definition := plan.class_definition()
	assert_false(definition.is_empty(), "Andarilho tem definição de fallback")
	assert_true(bool(definition.get("is_default_fallback", false)), "marcado como fallback")
	assert_true((definition.get("grants", {}) as Dictionary).is_empty(), "fallback sem grants")


func test_deterministic_tie_uses_data_order() -> void:
	# pool 15: int4+fe4+forca2+destreza2 satisfaz bruxo e necromante; vence bruxo (ordem)
	var plan := _plan({"inteligencia": 4, "fe": 4, "forca": 2, "destreza": 2}, 15)
	assert_eq(plan.derived_class(), "bruxo")
	var other := _plan({"inteligencia": 4, "fe": 4, "forca": 2, "destreza": 2}, 15)
	assert_eq(other.derived_class(), plan.derived_class(), "mesmo plano => mesma classe")


func test_exact_requirements_are_needed() -> void:
	# perto de Paladino, mas sem Fé 5 -> nenhuma classe especializada
	var almost := _plan({"forca": 5, "fe": 4, "destreza": 1})
	assert_eq(almost.derived_class(), "andarilho")
	var exact := _plan({"forca": 5, "fe": 5})
	assert_eq(exact.derived_class(), "paladino")
