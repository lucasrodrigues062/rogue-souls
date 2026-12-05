extends CanvasLayer
## Skill tree UI: navigation, prereqs visible, effects, available points
## (FR-022), free respec button (FR-016).

signal closed

const BRANCH_LABELS := {
	"necromante": "Necromante",
	"elemental": "Elemental",
	"guerreiro": "Guerreiro",
	"arqueiro": "Arqueiro",
	"bruxo": "Bruxo",
	"paladino": "Paladino",
}

var catalog: SkillCatalog = null
var allocator: SkillAllocator = null
var _selected_branch: String = "necromante"
var _status_tween: Tween = null

@onready var points_label: Label = $Panel/VBox/PointsLabel
@onready var branch_tabs: HBoxContainer = $Panel/VBox/BranchTabs
@onready var node_list: VBoxContainer = $Panel/VBox/Scroll/NodeList
@onready var status_label: Label = $Panel/VBox/StatusLabel
@onready var respec_button: Button = $Panel/VBox/Actions/RespecButton
@onready var close_button: Button = $Panel/VBox/Actions/CloseButton


func setup(p_catalog: SkillCatalog, p_allocator: SkillAllocator) -> void:
	catalog = p_catalog
	allocator = p_allocator
	if allocator != null:
		allocator.points_changed.connect(func(_a: int, _s: int) -> void: _refresh())


func _ready() -> void:
	visible = false
	respec_button.pressed.connect(_on_respec)
	close_button.pressed.connect(close)
	if allocator != null:
		allocator.points_changed.connect(func(_a: int, _s: int) -> void: _refresh())
		allocator.node_unlocked.connect(func(_id: String) -> void: _refresh())


func _build_tabs() -> void:
	for child in branch_tabs.get_children():
		child.queue_free()
	for branch in BRANCH_LABELS:
		var button := Button.new()
		button.text = BRANCH_LABELS[branch]
		button.toggle_mode = true
		button.button_pressed = branch == _selected_branch
		button.pressed.connect(func() -> void:
			_selected_branch = branch
			_refresh())
		branch_tabs.add_child(button)


func _refresh() -> void:
	if catalog == null or allocator == null:
		return
	points_label.text = "Pontos disponíveis: %d   |   Investidos: %d" % [
		allocator.available_points, allocator.spent_points]
	# build eligibility: ramos liberados pelo plano de personagem (T020)
	if not allocator.branch_available(_selected_branch):
		status_label.text = "Ramo bloqueado nesta tentativa — libere o atributo correspondente no plano de personagem"
		status_label.modulate = Color(1.0, 0.8, 0.5)
	elif status_label.text.begins_with("Ramo bloqueado"):
		status_label.text = ""
	# rebuild tabs only once
	if branch_tabs.get_child_count() == 0:
		_build_tabs()
	for child in node_list.get_children():
		child.queue_free()
	for id in catalog.branch_ids(_selected_branch):
		node_list.add_child(_make_row(str(id)))


func _make_row(id: String) -> Control:
	var node: Dictionary = catalog.nodes[id]
	var row := HBoxContainer.new()
	var branch_ok: bool = allocator.branch_available(str(node.get("branch", "")))
	var unlock_button := Button.new()
	unlock_button.custom_minimum_size = Vector2(260, 34)
	var unlocked := allocator.is_unlocked(id)
	var cost := int(node.get("cost", 0))
	if unlocked:
		unlock_button.text = "[X] %s" % str(node.get("name", id))
		unlock_button.disabled = true
	else:
		var met: bool = catalog.prereqs_met(id, allocator.unlocked)
		var afford: bool = allocator.available_points >= cost
		unlock_button.text = "%s (%d pts)" % [str(node.get("name", id)), cost]
		unlock_button.disabled = not (met and afford and branch_ok)
		if not branch_ok:
			unlock_button.tooltip_text = "Ramo bloqueado nesta tentativa (plano de personagem)"
		elif not met:
			unlock_button.tooltip_text = "Requer: %s" % ", ".join(node.get("requires", []))
		elif not afford:
			unlock_button.tooltip_text = "Pontos insuficientes"
	unlock_button.pressed.connect(func() -> void: _on_unlock(id))
	row.add_child(unlock_button)

	var effect_label := Label.new()
	effect_label.custom_minimum_size = Vector2(360, 0)
	effect_label.text = _describe_effects(node)
	effect_label.modulate = Color(0.8, 0.85, 0.9)
	row.add_child(effect_label)

	if not unlocked and (node.get("requires", []) as Array).size() > 0:
		var req_label := Label.new()
		req_label.text = "Requer: %s" % ", ".join(node.get("requires", []))
		req_label.modulate = Color(0.6, 0.6, 0.65)
		row.add_child(req_label)
	return row


func _describe_effects(node: Dictionary) -> String:
	var parts: Array = []
	for effect in node.get("effects", []):
		var type := str(effect.get("type", ""))
		var params: Dictionary = effect.get("params", {})
		match type:
			"modify_stat":
				if params.has("mult"):
					parts.append("%s x%.2f" % [params["stat"], float(params["mult"])])
				else:
					parts.append("%s +%s" % [params["stat"], str(params.get("add", 0))])
			"add_damage_type":
				parts.append("dano %s +%s" % [params.get("element", "?"), str(params.get("amount", 0))])
			"on_hit":
				parts.append("%s ao acertar (%.0f%%)" % [params.get("status", "?"), float(params.get("chance", 0)) * 100])
			"projectile_mod":
				var key: String = ["pierce", "bounce", "explosive"].filter(func(k: String) -> void: return params.has(k))[0] if not ["pierce", "bounce", "explosive"].filter(func(k: String) -> void: return params.has(k)).is_empty() else "?"
				parts.append("projétil: %s %s" % [key, str(params.get("value", ""))])
			"summon_ally":
				parts.append("invoca %s x%d" % [params.get("creature", "?"), int(params.get("count", 1))])
			"defense":
				parts.append("%s +%.2f" % [params.get("mode", "?"), float(params.get("value", 0))])
	return " · ".join(parts)


func _on_unlock(id: String) -> void:
	if allocator != null and allocator.unlock(id):
		_flash_status("Desbloqueado: %s" % str(catalog.nodes[id].get("name", id)), Color(0.5, 1.0, 0.5))
	else:
		_flash_status("Não foi possível desbloquear (pré-req ou pontos)", Color(1.0, 0.5, 0.5))


func _on_respec() -> void:
	if allocator != null:
		allocator.respec() # FR-016: 100% devolvido
		_flash_status("Respec concluído — todos os pontos devolvidos", Color(0.6, 0.8, 1.0))
		_refresh()


func _flash_status(text: String, color: Color) -> void:
	status_label.text = text
	status_label.modulate = color
	if _status_tween != null:
		_status_tween.kill()
	_status_tween = create_tween()
	_status_tween.tween_interval(2.5)
	_status_tween.tween_property(status_label, "modulate:a", 0.0, 0.5)


func open() -> void:
	_refresh()
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
