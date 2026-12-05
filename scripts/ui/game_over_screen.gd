extends CanvasLayer
## Game over / victory screen: waits for restart input (SC-004: restart < 10s).

func show_result(victory: bool) -> void:
	var title: Label = $Center/VBox/Title
	var hint: Label = $Center/VBox/Hint
	if victory:
		title.text = "VITÓRIA!"
		title.modulate = Color(1.0, 0.85, 0.3)
	else:
		title.text = "VOCÊ MORREU"
		title.modulate = Color.WHITE
	hint.text = "Pressione E (gamepad: A) para nova tentativa"
	visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("attack_light"):
		get_viewport().set_input_as_handled()
		var flow := get_tree().current_scene
		if flow != null and flow.has_method("restart_run"):
			flow.restart_run()
