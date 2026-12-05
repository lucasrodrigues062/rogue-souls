extends GutTest
## Gate T6 (quickstart.md): save round-trip + version safety — FR-017, V7, SC-009.


func _sample_save() -> Dictionary:
	return {
		"schema_version": SaveManager.SCHEMA_VERSION,
		"progress": {
			"unlocked_skill_nodes": ["necro_01", "guer_01"],
			"spent_points": 4,
			"available_points": 7,
			"unlocked_weapons": ["sword_long", "war_axe"],
			"permanent_currency": 120,
			"flask_upgrades": 2,
			"settings": {"master_volume": 0.6, "input_scheme": "wasd"},
		},
		"active_run": {},
	}


func test_save_round_trip_equal() -> void:
	SaveManager.wipe()
	var original := _sample_save()
	assert_true(SaveManager.save_game(original), "save succeeds")
	var loaded := SaveManager.load_game()
	assert_false(loaded.is_empty(), "load returns data")
	assert_eq(int(loaded["schema_version"]), SaveManager.SCHEMA_VERSION, "version stamped")
	var progress: Dictionary = loaded["progress"]
	assert_eq(progress["unlocked_skill_nodes"], original["progress"]["unlocked_skill_nodes"], "nodes round-trip")
	assert_eq(int(progress["available_points"]), 7, "points round-trip")
	assert_eq(int(progress["permanent_currency"]), 120, "currency round-trip")
	assert_eq(int(progress["flask_upgrades"]), 2, "flask upgrades round-trip (SC-009)")
	assert_eq(progress["settings"]["master_volume"], 0.6, "settings round-trip (FR-024)")
	SaveManager.wipe()


func test_unknown_schema_version_safe_reset() -> void:
	SaveManager.wipe()
	# write a future-version save directly
	var payload := _sample_save()
	payload["schema_version"] = 999
	var file := FileAccess.open("user://save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(payload))
	file.close()
	var loaded := SaveManager.load_game()
	assert_true(loaded.is_empty(), "V7: unknown version -> safe reset, no crash")
	SaveManager.wipe()


func test_corrupt_save_falls_back_to_backup() -> void:
	SaveManager.wipe()
	# two saves: the first gets rotated into .bak by the second (atomic contract)
	assert_true(SaveManager.save_game(_sample_save()), "first save ok")
	assert_true(SaveManager.save_game(_sample_save()), "second save rotates .bak")
	# corrupt main file
	var bad := FileAccess.open("user://save.json", FileAccess.WRITE)
	bad.store_string("{ this is not json !!!")
	bad.close()
	var loaded := SaveManager.load_game()
	assert_false(loaded.is_empty(), "corrupt main falls back to .bak (edge case)")
	assert_eq(int(loaded["schema_version"]), SaveManager.SCHEMA_VERSION, "backup is valid")
	SaveManager.wipe()


func test_completely_missing_save_returns_empty() -> void:
	SaveManager.wipe()
	var loaded := SaveManager.load_game()
	assert_true(loaded.is_empty(), "no save -> {} (caller starts fresh)")
	assert_false(SaveManager.has_save(), "has_save false when wiped")
