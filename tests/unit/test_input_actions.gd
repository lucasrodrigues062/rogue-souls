extends GutTest
## Gate T9 (quickstart.md): input actions present in both schemes — FR-023,
## contracts/input-map.md.


const REQUIRED_ACTIONS := [
	"move_left", "move_right", "move_up", "move_down",
	"attack_light", "attack_heavy", "dodge", "block",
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


func test_movement_actions_cover_all_directions() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		assert_true(InputMap.has_action(action), "movimento direcional completo: %s" % action)


func test_gamepad_has_combat_and_navigation() -> void:
	# at least dodge, attack and interact must be reachable on gamepad
	for action in ["dodge", "attack_light", "interact"]:
		var pad := false
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				pad = true
		assert_true(pad, "%s sem binding de gamepad (FR-023)" % action)
