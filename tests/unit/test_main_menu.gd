extends GutTest
## Menu inicial: continuar só com tentativa em andamento; novo jogo preserva a
## progressão permanente; modais de confirmação/ajuda abrem e fecham.

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const ACTIVE := {
	"seed": 3,
	"completed_room_index": -1,
	"run_currency": 0,
	"run_attributes": {},
	"state": "in_progress",
	"character_plan": {},
}


func _make_save(active: Dictionary, overrides: Dictionary = {}) -> void:
	var progress := SaveManager.default_progress()
	for key in overrides:
		progress[key] = overrides[key]
	SaveManager.save_game({"progress": progress, "active_run": active})


func _menu() -> Control:
	return (load(MENU_SCENE) as PackedScene).instantiate() as Control


func test_continue_disabled_without_active_run() -> void:
	SaveManager.wipe()
	var menu := _menu()
	add_child_autofree(menu)
	await get_tree().process_frame
	assert_true(menu.get_node("Menu/ContinueButton").disabled, "sem tentativa -> Continuar desativado")


func test_continue_enabled_with_active_run() -> void:
	SaveManager.wipe()
	_make_save(ACTIVE)
	var menu := _menu()
	add_child_autofree(menu)
	await get_tree().process_frame
	assert_false(menu.get_node("Menu/ContinueButton").disabled, "com tentativa -> Continuar ativo")


func test_new_run_clears_active_run_but_keeps_progress() -> void:
	SaveManager.wipe()
	_make_save(ACTIVE, {"permanent_currency": 123, "attribute_points_bonus": 2})
	var menu := _menu()
	add_child_autofree(menu)
	await get_tree().process_frame
	menu.call("_clear_active_run")
	var save := SaveManager.load_game()
	assert_true((save.get("active_run", {}) as Dictionary).is_empty(), "active_run limpo")
	assert_eq(int(save["progress"]["permanent_currency"]), 123, "moeda permanente mantida")
	assert_eq(int(save["progress"]["attribute_points_bonus"]), 2, "pontos bônus mantidos")


func test_help_and_confirm_panels_toggle() -> void:
	SaveManager.wipe()
	var menu := _menu()
	add_child_autofree(menu)
	await get_tree().process_frame
	menu.call("_on_help_pressed")
	assert_true(menu.get_node("HelpPanel").visible, "ajuda abre")
	menu.call("_close_help")
	assert_false(menu.get_node("HelpPanel").visible, "ajuda fecha")
	menu.call("_open_confirm")
	assert_true(menu.get_node("Confirm").visible, "confirmação abre")
	menu.call("_close_confirm")
	assert_false(menu.get_node("Confirm").visible, "confirmação fecha")
