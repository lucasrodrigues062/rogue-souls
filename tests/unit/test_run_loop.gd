extends GutTest
## Integration smoke: run loop boots, entrance clears, save is written (FR-017),
## route choice appears (FR-009), restart works (SC-004).


func _boot_main() -> GameFlow:
	SaveManager.wipe() # isolated save for this test
	var main := load("res://scenes/main/main.tscn").instantiate() as GameFlow
	add_child_autofree(main)
	return main


func test_run_starts_boots_saves_and_offers_route() -> void:
	var main := _boot_main()
	for i in range(4):
		await get_tree().process_frame
	assert_not_null(main.run, "run manager exists")
	assert_true(main.run.is_active(), "run active after boot")
	assert_eq(main.run.current_index, 0, "starts at entrance (FR-009)")
	assert_true(main.run.completed_rooms.has(0), "entrance auto-clears (no combat)")
	# FR-017: save written at room completion
	assert_true(FileAccess.file_exists("user://save.json"), "save exists after room clear")
	var save := SaveManager.load_game()
	assert_false(save.is_empty(), "save parses")
	assert_eq(int(save["active_run"]["seed"]), main.run.seed(), "save carries run seed (V9)")
	# FR-009: route choice visible with 2-3 options
	assert_true(main.route_choice.visible, "route choice shown after clear")
	var exits: Array = main.run.exits_of_current()
	assert_gte(exits.size(), 1, "at least one exit")
	assert_lte(exits.size(), 3, "max 3 route options (FR-009)")


func test_route_selection_advances_run() -> void:
	var main := _boot_main()
	for i in range(4):
		await get_tree().process_frame
	var exits: Array = main.run.exits_of_current()
	var target: int = exits[0]
	main._on_route_selected(target)
	# hide happens synchronously; a combat-free room may re-open the choice
	# on the next frame (correct behavior), so assert immediately after pick
	assert_eq(main.route_choice.visible, false, "route choice hidden on pick")
	await get_tree().process_frame
	assert_eq(main.run.current_index, target, "entered chosen room")


func test_restart_after_death_starts_fresh_attempt() -> void:
	var main := _boot_main()
	for i in range(4):
		await get_tree().process_frame
	var first_seed: int = main.run.seed()
	main.on_player_died() # FR-011: death ends attempt, banks progress
	await get_tree().process_frame
	assert_false(main.run.is_active(), "run ended on death")
	assert_true(main.game_over.visible, "game over shown")
	main.restart_run() # SC-004: immediate restart
	for i in range(4):
		await get_tree().process_frame
	assert_true(main.run.is_active(), "new attempt active")
	assert_ne(main.run.seed(), first_seed, "fresh attempt = new seed (FR-010)")
	assert_false(main.game_over.visible, "game over hidden after restart")
