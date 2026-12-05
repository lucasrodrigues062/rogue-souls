extends CanvasLayer
## Weapon selection before a run — FR-018 (escolha antes da tentativa).

signal weapon_selected(weapon_id: String)

const CATEGORY_LABELS := {
	"rapida": "🗡 Rápida",
	"pesada": "🪓 Pesada",
	"distancia": "🏹 Distância",
	"magica": "🔮 Mágica",
}

var catalog: WeaponCatalog = null
var unlocked_filter: Array = [] # vazio = sem restrição (sem plano confirmado)
var _selected: String = WeaponCatalog.DEFAULT_WEAPON

@onready var list: VBoxContainer = $Panel/VBox/Scroll/WeaponList
@onready var confirm_button: Button = $Panel/VBox/ConfirmButton
@onready var detail_label: Label = $Panel/VBox/DetailLabel


func setup(p_catalog: WeaponCatalog) -> void:
	catalog = p_catalog


func _ready() -> void:
	visible = false
	confirm_button.pressed.connect(_on_confirm)


func open(unlocked_weapons: Array = []) -> void:
	unlocked_filter = unlocked_weapons.duplicate()
	if not unlocked_filter.is_empty() and not unlocked_filter.has(_selected):
		_selected = WeaponCatalog.DEFAULT_WEAPON
	_refresh()
	visible = true


func close() -> void:
	visible = false


func _refresh() -> void:
	if catalog == null:
		return
	for child in list.get_children():
		child.queue_free()
	for id in catalog.weapons:
		var weapon: Dictionary = catalog.weapons[id]
		var available := unlocked_filter.is_empty() or unlocked_filter.has(str(id))
		var button := Button.new()
		button.custom_minimum_size = Vector2(460, 40)
		var cat: String = str(weapon.get("category", ""))
		if available:
			button.text = "%s  —  %s" % [str(weapon.get("name", id)), CATEGORY_LABELS.get(cat, cat)]
		else:
			button.text = "🔒 %s — requer atributo (plano)" % str(weapon.get("name", id))
		button.toggle_mode = true
		button.disabled = not available
		button.button_pressed = id == _selected
		var wid := str(id)
		button.pressed.connect(func() -> void:
			_selected = wid
			_show_detail(wid))
		list.add_child(button)
	_show_detail(_selected)


func _show_detail(weapon_id: String) -> void:
	var weapon: Dictionary = catalog.get_weapon(weapon_id)
	if weapon.is_empty():
		return
	var light: Dictionary = catalog.moveset(weapon_id, "light", 0)
	var heavy: Dictionary = catalog.moveset(weapon_id, "heavy", 0)
	detail_label.text = "Leve: %d dano / %d stamina / %.1fs startup  |  Pesado: %d dano / %d stamina / alcance %.1f" % [
		int(light.get("damage", 0)), int(light.get("stamina_cost", 0)), float(light.get("startup", 0)),
		int(heavy.get("damage", 0)), int(heavy.get("stamina_cost", 0)), float(light.get("range", 0))]


func _on_confirm() -> void:
	if not unlocked_filter.is_empty() and not unlocked_filter.has(_selected):
		return # arma bloqueada pelo plano de personagem
	weapon_selected.emit(_selected)
	close()
