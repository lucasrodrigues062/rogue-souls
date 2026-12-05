extends GutTest
## Gate T11 (quickstart.md): integridade do catálogo do plano — V11–V13.

func _catalog() -> CharacterPlanCatalog:
	return CharacterPlanCatalog.load_default()


func test_catalog_loads_minimums() -> void:
	var catalog := _catalog()
	assert_gte(catalog.attributes.size(), 5, ">= 5 atributos")
	assert_gte(catalog.classes.size(), 6, ">= 6 classes")


func test_catalog_validates_clean() -> void:
	var catalog := _catalog()
	var errors: Array = catalog.validate()
	assert_eq(errors.size(), 0, "erros de catálogo: %s" % str(errors))


func test_thresholds_are_strictly_increasing() -> void:
	var catalog := _catalog()
	for attr in catalog.attributes:
		var last_min := 0
		for threshold in attr.get("thresholds", []):
			var min_points := int(threshold.get("min", 0))
			assert_gt(min_points, last_min, "%s: limiares crescentes" % str(attr.get("id", "")))
			last_min = min_points


func test_all_references_exist() -> void:
	var catalog := _catalog()
	var weapons := WeaponCatalog.load_default()
	for attr in catalog.attributes:
		for threshold in attr.get("thresholds", []):
			for weapon_id in threshold.get("weapons", []):
				assert_true(weapons.weapons.has(str(weapon_id)), "arma %s existe" % str(weapon_id))
			for branch in threshold.get("branches", []):
				assert_true(SkillCatalog.BRANCHES.has(str(branch)), "ramo %s existe" % str(branch))


func test_classes_have_valid_requirements() -> void:
	var catalog := _catalog()
	for class_entry in catalog.classes:
		var requires: Dictionary = class_entry.get("requires", {})
		var is_fallback := bool(class_entry.get("is_default_fallback", false))
		assert_false(requires.is_empty() and not is_fallback,
			"%s tem requires (ou é fallback)" % str(class_entry.get("id", "")))
		for key in requires:
			assert_true(CharacterPlanCatalog.ATTRIBUTE_IDS.has(str(key)), "atributo %s conhecido" % str(key))
