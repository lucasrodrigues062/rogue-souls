extends GutTest
## Gate T15 (V16): save v2 + migração v1→v2 sem perda (contracts/save-format-v2.md).


func test_default_progress_has_v2_fields() -> void:
	var progress := SaveManager.default_progress()
	assert_eq(int(progress.get("attribute_points_bonus", -1)), 0, "bônus de pontos inicia em 0")
	assert_eq(progress.get("last_character_plan", "x"), {}, "sem preset no primeiro acesso")


func test_migrate_v1_preserves_progress() -> void:
	var v1 := {
		"schema_version": 1,
		"progress": {
			"available_points": 3,
			"permanent_currency": 50,
			"unlocked_skill_nodes": ["necro_01"],
		},
		"active_run": {"seed": 123, "state": "in_progress"},
	}
	var migrated := SaveManager.migrate(v1)
	assert_eq(int(migrated.get("schema_version", 0)), SaveManager.SCHEMA_VERSION, "vira v2")
	var progress: Dictionary = migrated["progress"]
	assert_eq(int(progress["attribute_points_bonus"]), 0, "bônus com default")
	assert_eq(progress["last_character_plan"], {}, "preset vazio")
	assert_eq(int(progress["available_points"]), 3, "pontos preservados")
	assert_eq(int(progress["permanent_currency"]), 50, "moeda preservada")
	assert_eq(int(migrated["active_run"]["seed"]), 123, "tentativa preservada")


func test_plan_round_trip() -> void:
	var catalog := CharacterPlanCatalog.load_default()
	var plan := CharacterPlan.new(catalog)
	plan.set_pool(10)
	plan.set_points({"forca": 3, "fe": 3})
	var data := plan.to_dict()
	assert_eq(str(data.get("class_id", "")), "paladino")
	var restored := CharacterPlan.new(catalog)
	restored.set_pool(10)
	restored.from_dict(data)
	assert_eq(restored.points, plan.points, "pontos round-trip")
	assert_eq(restored.derived_class(), "paladino", "classe round-trip")
	assert_true(restored.confirmed, "restaurado vem confirmado")
