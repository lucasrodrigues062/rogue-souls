extends CanvasLayer
## Game over / victory screen: waits for restart input (SC-004: restart < 10s).

var _input_at_ms: int = 0


func show_result(victory: bool) -> void:
	var title: Label = $Center/Panel/VBox/Title
	var hint: Label = $Center/Panel/VBox/Hint
	if victory:
		title.text = "Vitória!"
		title.modulate = Color(1.0, 0.85, 0.3)
	else:
		title.text = "Você Morreu"
		title.modulate = Color.WHITE
	hint.text = "Pressione E (gamepad: A) para nova tentativa"
	visible = true
	_input_at_ms = Time.get_ticks_msec() + 900 # deixa a alma subir antes de aceitar input
	# deixa a animação de morte (corpo virando chama) respirar antes de escurecer
	var overlay: ColorRect = $Overlay
	var center: CenterContainer = $Center
	overlay.color = Color(0, 0, 0, 0)
	center.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(0.85)
	tween.set_parallel(true)
	tween.tween_property(overlay, "color:a", 0.7, 0.5)
	tween.tween_property(center, "modulate:a", 1.0, 0.4)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if Time.get_ticks_msec() < _input_at_ms:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("attack_light"):
		get_viewport().set_input_as_handled()
		var flow := get_tree().current_scene
		if flow != null and flow.has_method("restart_run"):
			flow.restart_run()
