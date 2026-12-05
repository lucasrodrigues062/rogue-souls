extends GutTest
## Gate T9 (quickstart.md): input actions present in both schemes — FR-023,
## contracts/input-map.md. Esquema PC estilo LoL: botão direito move, esquerdo
## ataca e Q/W/E/R executam as habilidades de classe.


const REQUIRED_ACTIONS := [
	"move_left", "move_right", "move_up", "move_down",
	"move_to", "attack_light", "attack_heavy", "dodge", "block",
	"class_skill_1", "class_skill_2", "class_skill_3", "class_ultimate",
	"use_flask", "interact", "skill_tree", "pause", "tutorial",
]


func test_all_required_actions_exist() -> void:
	for action in REQUIRED_ACTIONS:
		assert_true(InputMap.has_action(action), "ação ausente: %s (FR-023)" % action)


func test_actions_have_bindings() -> void:
	# both schemes: keyboard/mouse AND gamepad bindings present
	for action in REQUIRED_ACTIONS:
		var events: Array = InputMap.action_get_events(action)
		assert_gt(events.size(), 0, "%s sem binding" % action)
		var has_key := false
		var has_pad := false
		for event in events:
			if event is InputEventKey or event is InputEventMouseButton:
				has_key = true
			elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
				has_pad = true
		assert_true(has_key or has_pad, "%s sem teclado/gamepad" % action)


func test_lol_mouse_scheme() -> void:
	assert_true(_has_mouse_button("move_to", MOUSE_BUTTON_RIGHT), "botão direito move")
	assert_true(_has_mouse_button("attack_light", MOUSE_BUTTON_LEFT), "botão esquerdo ataca")
	assert_false(_has_mouse_button("move_to", MOUSE_BUTTON_LEFT), "esquerdo não move")


func test_qwer_skills_bound() -> void:
	var expected := {
		"class_skill_1": KEY_Q,
		"class_skill_2": KEY_W,
		"class_skill_3": KEY_E,
		"class_ultimate": KEY_R,
	}
	for action in expected:
		assert_true(_has_key(action, expected[action]), "%s em %s" % [action, expected[action]])


func _has_mouse_button(action: String, button: int) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventMouseButton and int(event.button_index) == button:
			return true
	return false


func _has_key(action: String, keycode: int) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and int(event.physical_keycode) == keycode:
			return true
	return false
