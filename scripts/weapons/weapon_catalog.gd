class_name WeaponCatalog
extends RefCounted
## Weapon catalog + moveset schema — contracts (data-model V8/V10), FR-018.

const DEFAULT_WEAPON := "sword_long"
const CATEGORIES := ["rapida", "pesada", "distancia", "magica"]

var weapons: Dictionary = {} # id -> weapon dict


static func load_default() -> WeaponCatalog:
	var catalog := WeaponCatalog.new()
	var data: Variant = CatalogLoader.load_json_file("res://data/weapons/weapons.json")
	var entries: Array = []
	if data is Dictionary:
		entries = (data as Dictionary).get("weapons", [])
	elif data is Array:
		entries = data
	for entry in entries:
		if entry is Dictionary:
			var id := str((entry as Dictionary).get("id", ""))
			if id != "":
				catalog.weapons[id] = entry
	return catalog


func get_weapon(id: String) -> Dictionary:
	return weapons.get(id, {})


func weapons_of_category(category: String) -> Array:
	var out: Array = []
	for id in weapons:
		if str(weapons[id].get("category", "")) == category:
			out.append(id)
	return out


## Moveset lookup: returns array of move dicts for kind (light|heavy).
func moveset(weapon_id: String, kind: String, combo_index: int = 0) -> Dictionary:
	var weapon := get_weapon(weapon_id)
	var movesets: Dictionary = weapon.get("movesets", {})
	var moves: Array = movesets.get(kind, [])
	if moves.is_empty():
		return {}
	return moves[combo_index % moves.size()]


## V8: ids únicos, categoria válida, movesets completos, default exists (V10).
func validate() -> Array:
	var errors: Array = []
	if weapons.is_empty():
		errors.append("weapon catalog empty")
		return errors
	if not weapons.has(DEFAULT_WEAPON):
		errors.append("default weapon missing: %s (V10)" % DEFAULT_WEAPON)
	for id in weapons:
		var weapon: Dictionary = weapons[id]
		if not CATEGORIES.has(str(weapon.get("category", ""))):
			errors.append("%s: invalid category %s" % [id, weapon.get("category")])
		var movesets: Dictionary = weapon.get("movesets", {})
		if not movesets.has("light") or not movesets.has("heavy"):
			errors.append("%s: movesets must define light+heavy (FR-019)" % id)
			continue
		for kind in movesets:
			for move in movesets[kind]:
				for field in ["startup", "active", "recovery", "damage", "stamina_cost", "range"]:
					if not (move as Dictionary).has(field):
						errors.append("%s/%s: move missing field %s" % [id, kind, field])
	return errors
