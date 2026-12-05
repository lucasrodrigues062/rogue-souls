extends GutTest
## Integration smoke: modo arena única (coliseu) — sem escolha de rota.


func _boot_main() -> GameFlow:
	SaveManager.wipe() # isolated save for this test
	var main := load("res://scenes/main/main.tscn").instantiate() as GameFlow
	add_child_autofree(main)
	return main


func _confirm_plan(main: GameFlow) -> void:
	main._on_plan_confirmed(main.character_plan.points.duplicate(true), main.character_plan.derived_class())


func test_arena_boots_as_single_room() -> void:
	var main := _boot_main()
	for i in range(6):
		await get_tree().process_frame
	assert_not_null(main.run, "run manager exists")
	assert_true(main.run.is_active(), "run active after boot")
	assert_eq(main.run.current_index, 0, "arena room (index 0)")
	assert_eq(main.run.graph.room_count(), 1, "one room only")
	assert_eq(str(main.run.graph.room_at(0)["type"]), "arena", "coliseum arena")
	assert_false(main.route_choice.visible, "no route choice in arena mode")
	_confirm_plan(main)
	await get_tree().process_frame
	assert_true(FileAccess.file_exists("user://save.json"), "save exists after plan")
	var save := SaveManager.load_game()
	assert_eq(int(save["active_run"]["seed"]), main.run.seed(), "save carries run seed")


func test_arena_waves_reach_boss_and_victory() -> void:
	var main := _boot_main()
	for i in range(6):
		await get_tree().process_frame
	_confirm_plan(main)
	var room := main._current_arena
	await get_tree().create_timer(1.6).timeout
	assert_eq(room.get_node("Spawns").get_child_count(), 3, "wave 1 = 3 inimigos")
	_kill_spawns(room)
	await get_tree().create_timer(2.6).timeout
	assert_eq(room.get_node("Spawns").get_child_count(), 4, "wave 2 = 4 inimigos")
	_kill_spawns(room)
	await get_tree().create_timer(2.6).timeout
	assert_gt(get_tree().get_nodes_in_group("boss").size(), 0, "chefe spawnou na onda 3")
	assert_true(main._current_arena.get_node("HUD").boss_bar.visible, "barra do chefe no HUD")
	_kill_spawns(room)
	await get_tree().create_timer(1.6).timeout
	assert_eq(main.run.state, "victory", "arena limpa = vitória")
	assert_true(main.game_over.visible, "tela de vitória")


func _kill_spawns(room: Node) -> void:
	for child in room.get_node("Spawns").get_children():
		var health := child.get_node_or_null("Health") as HealthComponent
		if health != null and not health.is_dead:
			health.take_damage(9999.0)


func test_arena_clear_ends_run_with_victory() -> void:
	var main := _boot_main()
	for i in range(6):
		await get_tree().process_frame
	_confirm_plan(main)
	main._on_room_cleared()
	await get_tree().process_frame
	assert_eq(main.run.state, "victory", "arena clear = victory")
	assert_true(main.game_over.visible, "victory screen shown")
	assert_false(main.route_choice.visible, "no route choice")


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
	assert_ne(main.run.seed(), first_seed, "fresh attempt = new seed")
	assert_false(main.game_over.visible, "game over hidden after restart")
