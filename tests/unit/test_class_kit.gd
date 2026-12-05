extends GutTest
## Feature 003: kits declarativos (passiva + 3 ativas + ultimate) e requisitos.

const EXPECTED_REQUIREMENTS := {
	"barbaro": {"vigor": 5, "forca": 5},
	"cacador": {"resistencia": 5, "destreza": 5},
	"mago": {"inteligencia": 6, "destreza": 4},
	"bruxo": {"inteligencia": 4, "fe": 4, "forca": 2},
	"necromante": {"inteligencia": 3, "fe": 3, "forca": 2, "destreza": 2},
	"paladino": {"forca": 5, "fe": 5},
	"assassino": {"destreza": 4, "forca": 3, "inteligencia": 3},
	"bardo": {"inteligencia": 5, "sorte": 5},
}

var catalog: ClassKitCatalog


func before_each() -> void:
	catalog = ClassKitCatalog.load_default()


func test_catalog_is_valid() -> void:
	assert_eq(catalog.validate(), [], "classes.json sem erros de validação")


func test_all_classes_present() -> void:
	for id in ClassKitCatalog.SPECIALIZED_IDS:
		assert_true(catalog.has_class(id), "classe ausente: %s" % id)
	assert_true(catalog.has_class(ClassKitCatalog.FALLBACK_ID), "andarilho presente")


func test_exact_requirements_sum_ten() -> void:
	for id in EXPECTED_REQUIREMENTS:
		var definition: Dictionary = catalog.kit_for(id)
		var requires: Dictionary = definition.get("requirements", {})
		var expected: Dictionary = EXPECTED_REQUIREMENTS[id]
		assert_eq(requires.size(), expected.size(), "%s: atributos exigidos" % id)
		var total := 0
		for attr_id in expected:
			assert_eq(int(requires.get(attr_id, -1)), int(expected[attr_id]),
				"%s: requisito de %s" % [id, attr_id])
			total += int(expected[attr_id])
		assert_eq(total, 10, "%s: soma exata de 10 pontos" % id)


func test_fallback_has_empty_requirements() -> void:
	var andarilho: Dictionary = catalog.kit_for("andarilho")
	assert_true(bool(andarilho.get("is_default_fallback", false)), "fallback marcado")
	assert_eq(andarilho.get("requirements", {}), {}, "fallback sem requisitos")


func test_each_kit_has_three_skills_and_ultimate() -> void:
	for id in ClassKitCatalog.SPECIALIZED_IDS + [ClassKitCatalog.FALLBACK_ID]:
		var definition: Dictionary = catalog.kit_for(id)
		var passive: Dictionary = definition.get("passive", {})
		assert_false(str(passive.get("name", "")).is_empty(), "%s: passiva" % id)
		var skills: Array = definition.get("skills", [])
		assert_eq(skills.size(), 3, "%s: 3 ativas" % id)
		assert_false((definition.get("ultimate", {}) as Dictionary).is_empty(),
			"%s: ultimate" % id)
		var abilities := catalog.all_abilities(id)
		assert_eq(abilities.size(), 4, "%s: 4 habilidades" % id)
		for ability in abilities:
			assert_false((ability as Dictionary).get("primitives", []).is_empty(),
				"%s/%s: primitivas" % [id, ability.get("name", "?")])


func test_ability_cooldowns_and_costs() -> void:
	for id in catalog.classes:
		for ability in catalog.all_abilities(id):
			var entry: Dictionary = ability
			assert_gt(float(entry.get("cooldown_sec", 0.0)), 0.0,
				"%s/%s: recarga positiva" % [id, entry.get("name", "?")])
			assert_gte(float(entry.get("cost_stamina", 0.0)), 0.0, "custo stamina >= 0")
			assert_gte(float(entry.get("cost_mana", 0.0)), 0.0, "custo mana >= 0")


func test_requirements_match_character_plan_catalog() -> void:
	var plan_catalog := CharacterPlanCatalog.load_default()
	for id in catalog.classes:
		var kit_requires: Dictionary = (catalog.kit_for(id) as Dictionary).get("requirements", {})
		var plan_requires: Dictionary = plan_catalog.class_def(id).get("requires", {})
		assert_eq(kit_requires.size(), plan_requires.size(),
			"%s: mesmos atributos no plano e no kit" % id)
		for attr_id in kit_requires:
			assert_eq(int(kit_requires[attr_id]), int(plan_requires.get(attr_id, -1)),
				"%s/%s: requisito igual nos dois catálogos" % [id, attr_id])

