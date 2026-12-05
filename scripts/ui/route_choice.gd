extends CanvasLayer
## Route choice after room clear — FR-009 (escolha de caminho com recompensas).

signal route_selected(target_index: int)

const TYPE_LABELS := {
	"combate": "⚔️ Combate",
	"recompensa": "🎁 Recompensa",
	"elite": "💀 Elite",
	"chefe": "👑 Chefe",
}


func show_options(options: Array) -> void:
	var container: VBoxContainer = $Center/Panel/VBox/Options
	for child in container.get_children():
		child.queue_free()
	for option in options:
		var button := Button.new()
		button.custom_minimum_size = Vector2(420, 56)
		var type_label: String = TYPE_LABELS.get(str(option.get("type", "")), str(option.get("type", "")))
		button.text = "%s  —  variante %d" % [type_label, int(option.get("variant", 0))]
		var target := int(option["index"])
		button.pressed.connect(func() -> void: _on_pick(target))
		container.add_child(button)
	visible = true


func _on_pick(target_index: int) -> void:
	visible = false
	route_selected.emit(target_index)
