extends CanvasLayer
## Tela do plano de personagem (T014/T023): distribuição de pontos com prévia
## ao vivo de armas/ramos/classe e confirmação explícita. CanvasLayer 17.
## O plano em si (regras) vive em `CharacterPlan` (lógica pura testável).

signal plan_confirmed(points: Dictionary, class_id: String)

const BRANCH_LABELS := {
	"necromante": "Necromante",
	"elemental": "Elemental",
	"guerreiro": "Guerreiro",
	"arqueiro": "Arqueiro",
	"bruxo": "Bruxo",
	"paladino": "Paladino",
}

var plan_catalog: CharacterPlanCatalog = null
var weapon_catalog: WeaponCatalog = null
var skill_catalog: SkillCatalog = null
var plan: CharacterPlan = null
var _allow_leftover: bool = false

@onready var pool_label: Label = $Panel/VBox/PoolLabel
@onready var attr_list: VBoxContainer = $Panel/VBox/AttrList
@onready var preview_label: Label = $Panel/VBox/PreviewLabel
@onready var class_label: Label = $Panel/VBox/ClassLabel
@onready var icon_row: HBoxContainer = $Panel/VBox/IconRow
@onready var status_label: Label = $Panel/VBox/StatusLabel
@onready var confirm_button: Button = $Panel/VBox/ConfirmButton


func setup(p_plan_catalog: CharacterPlanCatalog, p_weapon_catalog: WeaponCatalog,
		p_skill_catalog: SkillCatalog) -> void:
	plan_catalog = p_plan_catalog
	weapon_catalog = p_weapon_catalog
	skill_catalog = p_skill_catalog


func _ready() -> void:
	visible = false
	confirm_button.pressed.connect(_on_confirm)


func open(p_plan: CharacterPlan) -> void:
	plan = p_plan
	_allow_leftover = false
	status_label.text = ""
	confirm_button.text = "Confirmar plano"
	_rebuild()
	visible = true


func close() -> void:
	visible = false


func _rebuild() -> void:
	if plan == null or plan_catalog == null:
		return
	for child in attr_list.get_children():
		child.queue_free()
	for attr in plan_catalog.attributes:
		attr_list.add_child(_make_row(attr))
	_refresh_preview()


func _make_row(attr: Dictionary) -> Control:
	var attr_id := str(attr.get("id", ""))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.custom_minimum_size = Vector2(300, 0)
	name_label.text = "%s — %s" % [str(attr.get("name", attr_id)), str(attr.get("description", ""))]
	name_label.clip_text = true
	row.add_child(name_label)
	var minus := Button.new()
	minus.text = "−"
	minus.custom_minimum_size = Vector2(44, 34)
	minus.pressed.connect(func() -> void:
		if plan.remove(attr_id):
			_rebuild())
	row.add_child(minus)
	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(56, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.text = str(int(plan.points.get(attr_id, 0)))
	row.add_child(value_label)
	var plus := Button.new()
	plus.text = "+"
	plus.custom_minimum_size = Vector2(44, 34)
	plus.pressed.connect(func() -> void:
		if plan.add(attr_id):
			_rebuild())
	row.add_child(plus)
	box.add_child(row)
	var hint := Label.new()
	hint.modulate = Color(0.62, 0.68, 0.78)
	hint.text = "    " + _threshold_hint(attr)
	box.add_child(hint)
	return box


## Resumo dos limiares do atributo ("Libera → 2: ramo · 4: arma").
func _threshold_hint(attr: Dictionary) -> String:
	var parts: Array = []
	for threshold in attr.get("thresholds", []):
		var items: Array = []
		for branch in threshold.get("branches", []):
			items.append("ramo " + str(BRANCH_LABELS.get(str(branch), str(branch))))
		for weapon_id in threshold.get("weapons", []):
			var weapon: Dictionary = weapon_catalog.get_weapon(str(weapon_id)) if weapon_catalog != null else {}
			items.append(str(weapon.get("name", weapon_id)))
		if not (threshold.get("effects", []) as Array).is_empty():
			items.append("bônus")
		if not items.is_empty():
			parts.append("%d: %s" % [int(threshold.get("min", 0)), ", ".join(items)])
	if parts.is_empty():
		return ""
	return "Libera → " + "  ·  ".join(parts)


func _refresh_preview() -> void:
	var bonus := plan.pool_size - CharacterPlan.BASE_POOL
	var composition := ""
	if bonus > 0:
		composition = " (%d base + %d de vitórias)" % [CharacterPlan.BASE_POOL, bonus]
	pool_label.text = "Pontos de atributo: %d gastos / %d disponíveis%s (restam %d)" % [
		plan.spent(), plan.pool_size, composition, plan.remaining()]
	var weapon_names: Array = []
	for wid in plan.unlocked_weapons():
		var weapon: Dictionary = weapon_catalog.get_weapon(str(wid)) if weapon_catalog != null else {}
		weapon_names.append(str(weapon.get("name", wid)) if not weapon.is_empty() else str(wid))
	var branch_names: Array = []
	for bid in plan.available_branches():
		branch_names.append(BRANCH_LABELS.get(str(bid), str(bid)))
	preview_label.text = "Armas liberadas: %s\nRamos liberados: %s" % [
		", ".join(weapon_names) if not weapon_names.is_empty() else "—",
		", ".join(branch_names) if not branch_names.is_empty() else "—"]
	_refresh_class()
	confirm_button.disabled = not plan.can_confirm(_allow_leftover)


func _refresh_class() -> void:
	var class_id := plan.derived_class()
	var class_def := plan_catalog.class_def(class_id)
	_refresh_icons(class_id)
	if class_def.is_empty():
		class_label.text = "Classe: Aventureiro — nenhuma regra de classe satisfeita"
		class_label.modulate = Color(0.75, 0.78, 0.85)
		return
	var requirements: Array = []
	for key in class_def.get("requires", {}):
		requirements.append("%s ≥ %d" % [str(key), int(class_def["requires"][key])])
	class_label.text = "Classe: %s (%s) — %s" % [
		str(class_def.get("name", class_id)),
		" e ".join(requirements),
		str(class_def.get("description", ""))]
	class_label.modulate = Color(0.65, 1.0, 0.7)


## Crest + ícones do kit da classe derivada (quando houver arte).
func _refresh_icons(class_id: String) -> void:
	for child in icon_row.get_children():
		child.queue_free()
	var has_any := false
	var crest := IconCatalog.crest(class_id)
	if crest != null:
		icon_row.add_child(_icon_rect(crest, 56))
		has_any = true
	for slot in ["passive", "s1", "s2", "s3", "ult"]:
		var tex := IconCatalog.skill_icon(class_id, slot)
		if tex != null:
			icon_row.add_child(_icon_rect(tex, 42))
			has_any = true
	icon_row.visible = has_any


func _icon_rect(tex: Texture2D, size: int) -> Control:
	var rect := TextureRect.new()
	rect.texture = tex
	rect.custom_minimum_size = Vector2(size, size)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return rect


func _on_confirm() -> void:
	if plan == null:
		return
	if not plan.can_confirm(_allow_leftover):
		if plan.spent() < plan.pool_size and not _allow_leftover:
			_allow_leftover = true
			status_label.text = "Ainda restam %d pontos. Clique em Confirmar novamente para começar assim." % plan.remaining()
			confirm_button.text = "Confirmar com %d restantes" % plan.remaining()
			confirm_button.disabled = false
		return
	if not plan.confirm(true):
		return
	plan_confirmed.emit(plan.points.duplicate(true), plan.derived_class())
	close()
