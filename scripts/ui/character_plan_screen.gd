extends CanvasLayer
## Tela do plano de personagem (T014/T023): distribuição de pontos com prévia
## ao vivo de armas/ramos/classe e confirmação explícita. CanvasLayer 17.
## O plano em si (regras) vive em `CharacterPlan` (lógica pura testável).
## Visual: painel de atributos + placa de pedra da folha de distribuição.

signal plan_confirmed(points: Dictionary, class_id: String)

const DISPLAY_FONT := preload("res://assets/fonts/PirataOne-Regular.ttf")
const BAR_TEX := preload("res://assets/ui/plan/bar_points.png")
const PLUS_TEX := preload("res://assets/ui/plan/btn_plus.png")
const MINUS_TEX := preload("res://assets/ui/plan/btn_minus.png")
const ATTR_ORDER := ["vigor", "forca", "resistencia", "fe", "inteligencia", "destreza", "sorte"]
const ATTR_ICONS := {
	"vigor": preload("res://assets/ui/plan/icon_vigor.png"),
	"forca": preload("res://assets/ui/plan/icon_forca.png"),
	"resistencia": preload("res://assets/ui/plan/icon_resistencia.png"),
	"fe": preload("res://assets/ui/plan/icon_fe.png"),
	"inteligencia": preload("res://assets/ui/plan/icon_inteligencia.png"),
	"destreza": preload("res://assets/ui/plan/icon_destreza.png"),
	"sorte": preload("res://assets/ui/plan/icon_sorte.png"),
}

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

@onready var pool_label: Label = $Center/Board/PoolLabel
@onready var attr_list: VBoxContainer = $Center/Board/AttrList
@onready var preview_label: Label = $Center/Board/PreviewLabel
@onready var crest_rect: TextureRect = $Center/Board/Crest
@onready var class_label: Label = $Center/Board/ClassLabel
@onready var req_label: Label = $Center/Board/ReqLabel
@onready var desc_label: Label = $Center/Board/DescLabel
@onready var icon_row: HBoxContainer = $Center/Board/IconRow
@onready var status_label: Label = $Center/Board/StatusLabel
@onready var confirm_button: Button = $Center/Board/ConfirmButton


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
	confirm_button.text = "Confirmar"
	_rebuild()
	visible = true


func close() -> void:
	visible = false


func _rebuild() -> void:
	if plan == null or plan_catalog == null:
		return
	for child in attr_list.get_children():
		child.queue_free()
	for attr in _ordered_attributes():
		attr_list.add_child(_make_row(attr))
	_refresh_preview()


## Ordem da arte (Vigor, Força, Resistência, Fé, Inteligência, Destreza, Sorte).
func _ordered_attributes() -> Array:
	var ordered: Array = []
	for id in ATTR_ORDER:
		var attr := plan_catalog.attribute(id)
		if not attr.is_empty():
			ordered.append(attr)
	for attr in plan_catalog.attributes:
		if not ordered.has(attr):
			ordered.append(attr)
	return ordered


func _make_row(attr: Dictionary) -> Control:
	var attr_id := str(attr.get("id", ""))
	var points := int(plan.points.get(attr_id, 0))
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 34)
	row.add_theme_constant_override("separation", 4)
	var slot := PanelContainer.new()
	var slot_style := StyleBoxFlat.new()
	slot_style.bg_color = Color(0.055, 0.065, 0.085, 0.42)
	slot_style.set_corner_radius_all(5)
	slot_style.content_margin_left = 4.0
	slot_style.content_margin_top = 1.0
	slot_style.content_margin_right = 4.0
	slot_style.content_margin_bottom = 1.0
	slot.add_theme_stylebox_override("panel", slot_style)
	slot.add_child(row)
	slot.tooltip_text = "%s — %s\n%s" % [
		str(attr.get("name", attr_id)),
		str(attr.get("description", "")),
		_threshold_hint(attr)]

	var icon := TextureRect.new()
	icon.texture = ATTR_ICONS.get(attr_id)
	icon.custom_minimum_size = Vector2(24, 24)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)

	var name_label := Label.new()
	name_label.text = str(attr.get("name", attr_id))
	name_label.custom_minimum_size = Vector2(64, 0)
	name_label.clip_text = true
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 12)
	row.add_child(name_label)

	row.add_child(_make_points_bar(points))

	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(16, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.add_theme_font_override("font", DISPLAY_FONT)
	value_label.add_theme_font_size_override("font_size", 15)
	value_label.text = str(points)
	row.add_child(value_label)

	var on_minus := func() -> void:
		_allow_leftover = false
		status_label.text = ""
		confirm_button.text = "Confirmar"
		if plan.remove(attr_id):
			_rebuild()
	var on_plus := func() -> void:
		_allow_leftover = false
		status_label.text = ""
		confirm_button.text = "Confirmar"
		if plan.add(attr_id):
			_rebuild()
	row.add_child(_make_tex_button(MINUS_TEX, on_minus))
	row.add_child(_make_tex_button(PLUS_TEX, on_plus))
	return slot


## Barra de 10 slots da folha + pips acesos para os pontos investidos.
func _make_points_bar(points: int) -> Control:
	const W := 140.0
	const H := 24.0
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(W, H)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := TextureRect.new()
	bg.texture = BAR_TEX
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	var x0 := 0.058
	var slot_w := 0.0896
	var pip_w := 0.064
	for i in range(mini(points, 10)):
		var pip := ColorRect.new()
		pip.color = Color(0.38, 0.86, 0.96, 0.94)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.size = Vector2(W * pip_w, H * 0.48)
		pip.position = Vector2(
			W * (x0 + i * slot_w) + (W * slot_w - pip.size.x) * 0.5,
			H * 0.26)
		holder.add_child(pip)
	return holder


func _make_tex_button(tex: Texture2D, on_pressed: Callable) -> TextureButton:
	var btn := TextureButton.new()
	btn.texture_normal = tex
	btn.texture_hover = tex
	btn.texture_pressed = tex
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.custom_minimum_size = Vector2(24, 24)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(on_pressed)
	btn.mouse_entered.connect(func() -> void: btn.modulate = Color(0.72, 1.0, 1.0))
	btn.mouse_exited.connect(func() -> void: btn.modulate = Color.WHITE)
	return btn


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
	pool_label.text = "Pontos: %d/%d   •   restam %d" % [
		plan.spent(), plan.pool_size, plan.remaining()]
	var weapon_names: Array = []
	for wid in plan.unlocked_weapons():
		var weapon: Dictionary = weapon_catalog.get_weapon(str(wid)) if weapon_catalog != null else {}
		weapon_names.append(str(weapon.get("name", wid)) if not weapon.is_empty() else str(wid))
	var branch_names: Array = []
	for bid in plan.available_branches():
		branch_names.append(BRANCH_LABELS.get(str(bid), str(bid)))
	preview_label.text = "Armas: %s\nRamos: %s" % [
		", ".join(weapon_names) if not weapon_names.is_empty() else "—",
		", ".join(branch_names) if not branch_names.is_empty() else "—"]
	_refresh_class()
	# Permite confirmar com sobra de pontos (o primeiro clique pede confirmação
	# explícita); só bloqueia planos inválidos.
	confirm_button.disabled = not plan.can_confirm(true)


func _refresh_class() -> void:
	var class_id := plan.derived_class()
	var class_def := plan_catalog.class_def(class_id)
	_refresh_icons(class_id)
	var crest := IconCatalog.crest(class_id)
	crest_rect.texture = crest
	crest_rect.visible = crest != null
	if class_def.is_empty():
		class_label.text = "Classe: Andarilho"
		class_label.modulate = Color(0.8, 0.82, 0.88)
		req_label.text = ""
		desc_label.text = "Classe padrão quando nenhuma especializada é satisfeita."
		return
	var requirements: Array = []
	for key in class_def.get("requires", {}):
		requirements.append("%s ≥ %d" % [str(key), int(class_def["requires"][key])])
	class_label.text = "Classe: %s" % str(class_def.get("name", class_id))
	class_label.modulate = Color(0.96, 0.86, 0.6)
	req_label.text = "Requisitos: " + " e ".join(requirements) if not requirements.is_empty() else ""
	desc_label.text = str(class_def.get("description", ""))


## Ícones do kit da classe derivada (o retrato já mostra o brasão).
func _refresh_icons(class_id: String) -> void:
	for child in icon_row.get_children():
		child.queue_free()
	var has_any := false
	for slot in ["passive", "s1", "s2", "s3", "ult"]:
		var tex := IconCatalog.skill_icon(class_id, slot)
		if tex != null:
			icon_row.add_child(_icon_rect(tex, 34))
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
			status_label.text = "Faltam %d pontos. Clique de novo para confirmar assim." % plan.remaining()
			confirm_button.text = "Confirmar (%d restantes)" % plan.remaining()
			confirm_button.disabled = false
		return
	if not plan.confirm(true):
		return
	plan_confirmed.emit(plan.points.duplicate(true), plan.derived_class())
	close()
