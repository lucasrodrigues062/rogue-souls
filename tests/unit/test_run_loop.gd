extends GutTest
## Integração da campanha JRPG: 3 desafios + chefe, vitória, derrota e restart.

const MAIN := "res://scenes/main/main.tscn"


func _boot() -> GameFlow:
	SaveManager.wipe()
	var main := (load(MAIN) as PackedScene).instantiate() as GameFlow
	add_child_autofree(main)
	return main


func _confirm(main: GameFlow) -> void:
	main._on_plan_confirmed(main.character_plan.points.duplicate(true),
		main.character_plan.derived_class())


func test_campaign_boots_with_plan_and_battle() -> void:
	var main := _boot()
	for i in range(6):
		await get_tree().process_frame
	assert_not_null(main.run, "campanha existe")
	assert_true(main.run.is_active(), "campanha ativa")
	assert_eq(main.run.map_index, 0, "primeiro mapa")
	assert_eq(main.run.encounter_index, 0, "primeiro desafio")
	assert_true(main.character_plan_screen.visible, "construtor aberto")
	_confirm(main)
	for i in range(4):
		await get_tree().process_frame
	assert_false(main.character_plan_screen.visible, "construtor fecha")
	assert_not_null(main._battle_screen, "batalha ativa")
	assert_true(FileAccess.file_exists("user://save.json"), "save existe após plano")
	var save := SaveManager.load_game()
	assert_eq(str(save["active_run"].get("mode", "")), "jrpg", "save da campanha JRPG")
	assert_eq(int(save["active_run"].get("seed", -1)), main.run.seed(), "seed preservada")


func test_victory_advances_to_next_challenge() -> void:
	var main := _boot()
	for i in range(6):
		await get_tree().process_frame
	_confirm(main)
	await get_tree().process_frame
	assert_eq(main.run.encounter_index, 0)
	main._on_battle_finished(true)
	for i in range(3):
		await get_tree().process_frame
	assert_eq(main.run.encounter_index, 1, "próximo desafio")
	assert_not_null(main._battle_screen, "nova batalha iniciada")
	assert_true(main.run.is_active(), "campanha continua")


func test_boss_victory_advances_map() -> void:
	var main := _boot()
	for i in range(6):
		await get_tree().process_frame
	_confirm(main)
	await get_tree().process_frame
	main.run.encounter_index = 3
	main._on_battle_finished(true)
	for i in range(3):
		await get_tree().process_frame
	assert_eq(main.run.map_index, 1, "próximo mapa")
	assert_eq(main.run.encounter_index, 0, "primeiro desafio do novo mapa")
	assert_true(bool(main.run.completed_maps.get("catacumbas", false)), "mapa concluído")


func test_campaign_victory_shows_result() -> void:
	var main := _boot()
	for i in range(6):
		await get_tree().process_frame
	_confirm(main)
	await get_tree().process_frame
	main.run.map_index = main.run.map_count() - 1
	main.run.encounter_index = 3
	main._on_battle_finished(true)
	await get_tree().process_frame
	assert_eq(main.run.state, Campaign.STATE_VICTORY, "campanha vencida")
	assert_true(main.game_over.visible, "tela de vitória")


func test_death_ends_campaign_and_restart_reopens_plan() -> void:
	var main := _boot()
	for i in range(4):
		await get_tree().process_frame
	var first_seed: int = main.run.seed()
	main.on_player_died()
	await get_tree().process_frame
	assert_false(main.run.is_active(), "campanha encerrada na morte")
	assert_true(main.game_over.visible, "game over visível")
	main.restart_run()
	for i in range(4):
		await get_tree().process_frame
	assert_true(main.run.is_active(), "nova campanha ativa")
	assert_ne(main.run.seed(), first_seed, "nova campanha = nova seed")
	assert_false(main.game_over.visible, "game over escondido")
	assert_true(main.character_plan_screen.visible, "novo plano abre")


func test_victory_overlay_opens_skill_tree() -> void:
	var main := _boot()
	for i in range(6):
		await get_tree().process_frame
	_confirm(main)
	await get_tree().process_frame
	var battle := main._battle_screen
	battle._finish(true)
	await get_tree().process_frame
	assert_true(battle._overlay.visible, "overlay de vitória")
	assert_true(battle._overlay_skill_button.visible, "botão de habilidades no overlay")
	battle._overlay_skill_button.pressed.emit()
	await get_tree().process_frame
	assert_true(main.skill_tree.visible, "árvore abre entre batalhas")
	main.skill_tree.close()
	await get_tree().process_frame
	assert_false(main.skill_tree.visible, "árvore fecha")
