extends GutTest
## Progressão da campanha: 3 desafios + chefe por mapa, 3 mapas.

var maps: Array


func before_each() -> void:
	maps = MapCatalog.load_default().maps


func _campaign() -> Campaign:
	var campaign := Campaign.new()
	campaign.start(maps, 1234)
	return campaign


func test_start_at_first_map_and_challenge() -> void:
	var c := _campaign()
	assert_true(c.is_active(), "campanha ativa")
	assert_eq(c.map_index, 0)
	assert_eq(c.encounter_index, 0)
	assert_eq(c.challenge_number(), 1)
	assert_eq(c.challenge_total(), 4)
	assert_false(c.is_boss(), "primeiro é normal")
	assert_eq(str(c.current_encounter().get("id", "")), "cat_1")


func test_three_challenges_then_boss() -> void:
	var c := _campaign()
	assert_eq(c.complete_encounter(), "next")
	assert_eq(c.encounter_index, 1)
	assert_eq(c.complete_encounter(), "next")
	assert_eq(c.encounter_index, 2)
	assert_eq(c.complete_encounter(), "next")
	assert_true(c.is_boss(), "quarto desafio é o chefe")
	assert_eq(c.challenge_number(), 4)
	assert_eq(c.earned_points, 3)


func test_boss_advances_map() -> void:
	var c := _campaign()
	for i in range(3):
		c.complete_encounter()
	assert_true(c.is_boss())
	assert_eq(c.complete_encounter(), "map_cleared")
	assert_eq(c.map_index, 1)
	assert_eq(c.encounter_index, 0)
	assert_true(bool(c.completed_maps.get("catacumbas", false)), "mapa concluído")
	assert_eq(c.earned_points, 8, "3 normais + 5 do chefe")


func test_full_campaign_victory() -> void:
	var c := _campaign()
	for map_i in range(c.map_count()):
		for i in range(4):
			var result := c.complete_encounter()
			if map_i == c.map_count() - 1 and i == 3:
				assert_eq(result, "campaign_victory")
			else:
				assert_true(result in ["next", "map_cleared"], "transição válida")
	assert_eq(c.state, Campaign.STATE_VICTORY)
	assert_eq(c.earned_points, 24, "3 mapas × (3 + 5)")


func test_save_and_restore() -> void:
	var c := _campaign()
	c.complete_encounter()
	c.complete_encounter()
	c.add_currency(17)
	c.character_plan = {"points": {"forca": 10}, "class_id": "andarilho"}
	var data := c.to_save_dict()
	var restored := Campaign.new()
	assert_true(restored.restore_from_save(data, maps))
	assert_eq(restored.map_index, 0)
	assert_eq(restored.encounter_index, 2)
	assert_eq(restored.run_currency, 17)
	assert_eq(str(restored.character_plan.get("class_id", "")), "andarilho")


func test_end_run_marks_dead() -> void:
	var c := _campaign()
	c.end_run()
	assert_false(c.is_active())
	assert_eq(c.state, Campaign.STATE_DEAD)
