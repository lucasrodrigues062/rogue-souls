extends GutTest
## Gate T16 (fluxo: plano antes da arma, retomada pula) + T17 (aplicação).


func test_run_effects_apply_on_top_of_nodes() -> void:
	var skills := SkillCatalog.load_default()
	var stats := PlayerStats.new()
	stats.rebuild(skills, {"guer_01": true},
		[{"type": "modify_stat", "params": {"stat": "max_health", "add": 10}}])
	# base 100 + guer_01 (+8) + efeito de run (+10)
	assert_eq(stats.get_stat("max_health"), 118.0)


func test_branch_gating_denies_nodes() -> void:
	var catalog := SkillCatalog.load_default()
	var allocator := SkillAllocator.new(catalog)
	allocator.available_points = 50
	allocator.set_available_branches(["guerreiro"])
	assert_false(allocator.can_unlock("necro_01"), "ramo indisponível nega nó")
	assert_true(allocator.can_unlock("guer_01"), "ramo disponível permite nó")


func test_new_run_opens_plan_and_applies_default_weapon() -> void:
	SaveManager.wipe()
	var main := load("res://scenes/main/main.tscn").instantiate() as GameFlow
	add_child_autofree(main)
	for i in range(6):
		await get_tree().process_frame
	assert_not_null(main.character_plan, "plano criado na nova tentativa")
	assert_true(main.character_plan_screen.visible, "tela do plano aberta")
	main._on_plan_confirmed(main.character_plan.points.duplicate(true), main.character_plan.derived_class())
	await get_tree().process_frame
	assert_false(main.character_plan_screen.visible, "plano fecha ao confirmar")
	var player := main._current_arena.get_node("Player")
	var attacks := player.get_node("Attacks") as AttackSystem
	assert_eq(attacks.current_weapon_id, WeaponCatalog.DEFAULT_WEAPON, "arma padrão aplicada sem menu")


func test_confirmed_plan_applies_class_to_player() -> void:
	SaveManager.wipe()
	var main := load("res://scenes/main/main.tscn").instantiate() as GameFlow
	add_child_autofree(main)
	for i in range(6):
		await get_tree().process_frame
	main.character_plan.add("forca", 3)
	main.character_plan.add("fe", 3)
	main._on_plan_confirmed(main.character_plan.points.duplicate(true), main.character_plan.derived_class())
	await get_tree().process_frame
	var player := main._current_arena.get_node("Player")
	assert_eq(str(player.get("class_id")), "paladino", "classe aplicada ao jogador ao confirmar")


func test_confirm_with_leftover_needs_second_click() -> void:
	SaveManager.wipe()
	var main := load("res://scenes/main/main.tscn").instantiate() as GameFlow
	add_child_autofree(main)
	for i in range(6):
		await get_tree().process_frame
	var screen := main.character_plan_screen
	assert_true(screen.visible, "construtor aberto")
	screen._on_confirm() # 0 de 10 pontos: pede confirmação explícita
	await get_tree().process_frame
	assert_true(screen.visible, "não confirma com sobra no primeiro clique")
	assert_true(bool(screen.get("_allow_leftover")), "sobra liberada após aviso")
	assert_true(screen.confirm_button.text.contains("restantes"), "texto avisa a sobra")
	screen._on_confirm()
	await get_tree().process_frame
	assert_true(screen.visible, "confirma mostra a revelação")
	assert_true(screen.reveal.visible, "classe revelada após confirmar")
	assert_eq(screen.reveal_name.text, "Andarilho", "revela a classe derivada")
	screen._on_enter_reveal()
	await get_tree().process_frame
	assert_false(screen.visible, "entrar na arena fecha o construtor")


func test_plus_button_adds_and_minus_removes() -> void:
	SaveManager.wipe()
	var main := load("res://scenes/main/main.tscn").instantiate() as GameFlow
	add_child_autofree(main)
	for i in range(6):
		await get_tree().process_frame
	var screen := main.character_plan_screen
	var before := int(main.character_plan.points.get("vigor", 0))
	_click_row_button(screen, 0, true) # +
	await get_tree().process_frame
	assert_eq(int(main.character_plan.points.get("vigor", 0)), before + 1, "+ soma ponto")
	_click_row_button(screen, 0, false) # −
	await get_tree().process_frame
	assert_eq(int(main.character_plan.points.get("vigor", 0)), before, "− devolve ponto")


func _click_row_button(screen: CanvasLayer, index: int, plus: bool) -> void:
	var list: Node = screen.get("attr_list")
	var slot: Node = list.get_child(index)
	var row: Node = slot.get_child(0) if slot.get_child_count() > 0 else slot
	var btn := row.get_child(row.get_child_count() - (1 if plus else 2)) as TextureButton
	btn.pressed.emit()


func test_resume_without_plan_opens_builder() -> void:
	SaveManager.wipe()
	SaveManager.save_game({
		"schema_version": SaveManager.SCHEMA_VERSION,
		"progress": SaveManager.default_progress(),
		"active_run": {
			"seed": 7,
			"completed_room_index": 0,
			"run_currency": 0,
			"run_attributes": {},
			"state": "in_progress",
			"character_plan": {},
		},
	})
	var main := load("res://scenes/main/main.tscn").instantiate() as GameFlow
	add_child_autofree(main)
	for i in range(6):
		await get_tree().process_frame
	assert_true(main.run.is_active(), "tentativa retomada")
	assert_true(main.character_plan_screen.visible, "sem plano no snapshot -> construtor abre")


func test_resume_skips_plan() -> void:
	SaveManager.wipe()
	var main := load("res://scenes/main/main.tscn").instantiate() as GameFlow
	add_child_autofree(main)
	for i in range(6):
		await get_tree().process_frame
	main.character_plan.add("forca", 3)
	main.character_plan.add("fe", 3)
	main._on_plan_confirmed(main.character_plan.points.duplicate(true), main.character_plan.derived_class())
	await get_tree().process_frame
	main.queue_free()
	await get_tree().process_frame
	var resumed := load("res://scenes/main/main.tscn").instantiate() as GameFlow
	add_child_autofree(resumed)
	for i in range(6):
		await get_tree().process_frame
	assert_false(resumed.character_plan_screen.visible, "retomada não reabre o plano")
	assert_not_null(resumed.character_plan, "plano restaurado do snapshot")
	assert_eq(resumed.character_plan.derived_class(), "paladino", "classe restaurada")
