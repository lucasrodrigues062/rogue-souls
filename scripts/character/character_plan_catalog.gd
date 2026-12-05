class_name CharacterPlanCatalog
extends RefCounted
## Catálogo do plano de personagem (T004): atributos, limiares e classes.
## contracts/character-plan-schema.md; validação V11–V13.

const ATTRIBUTE_IDS := ["forca", "destreza", "fe", "inteligencia", "vigor", "resistencia", "sorte"]
const MAX_REQUIREMENT_SUM := 10 # V13: soma dos requisitos de classe ≤ pool base

var attributes: Array = [] # defs na ordem do arquivo
var classes: Array = [] # defs na ordem do arquivo (desempate de classe)
var attributes_by_id: Dictionary = {}
var classes_by_id: Dictionary = {}


static func load_default() -> CharacterPlanCatalog:
	var catalog := CharacterPlanCatalog.new()
	var data: Variant = CatalogLoader.load_json_file("res://data/character/character_plan.json")
	if data is Dictionary:
		catalog.load_from(data as Dictionary)
	return catalog


func load_from(data: Dictionary) -> void:
	attributes.clear()
	classes.clear()
	attributes_by_id.clear()
	classes_by_id.clear()
	for entry in data.get("attributes", []):
		if entry is Dictionary:
			attributes.append(entry)
			attributes_by_id[str(entry.get("id", ""))] = entry
	for entry in data.get("classes", []):
		if entry is Dictionary:
			classes.append(entry)
			classes_by_id[str(entry.get("id", ""))] = entry


func attribute(attr_id: String) -> Dictionary:
	return attributes_by_id.get(attr_id, {})


func class_def(class_id: String) -> Dictionary:
	return classes_by_id.get(class_id, {})


## Limiares atingidos por um atributo com `points` investidos.
func reached_thresholds(attr_id: String, points: int) -> Array:
	var out: Array = []
	for threshold in attribute(attr_id).get("thresholds", []):
		if points >= int(threshold.get("min", 0)):
			out.append(threshold)
	return out


## Validação completa (V11–V13). Retorna lista de erros (vazia = ok).
func validate(weapon_catalog: WeaponCatalog = null, skill_catalog: SkillCatalog = null) -> Array:
	var errors: Array = []
	var weapons: WeaponCatalog = weapon_catalog if weapon_catalog != null else WeaponCatalog.load_default()
	var skills: SkillCatalog = skill_catalog if skill_catalog != null else SkillCatalog.load_default()
	if attributes.size() < 5:
		errors.append("catalog needs >= 5 attributes")
	var seen_attrs: Dictionary = {}
	for attr in attributes:
		var aid := str(attr.get("id", ""))
		if aid == "":
			errors.append("attribute without id")
			continue
		if seen_attrs.has(aid):
			errors.append("%s: duplicate attribute" % aid)
		seen_attrs[aid] = true
		if not ATTRIBUTE_IDS.has(aid):
			errors.append("%s: unknown attribute id" % aid)
		var thresholds: Array = attr.get("thresholds", [])
		if thresholds.is_empty():
			errors.append("%s: no thresholds" % aid)
		var last_min := 0
		var seen_items: Dictionary = {}
		for threshold in thresholds:
			var min_points := int(threshold.get("min", 0))
			if min_points <= last_min:
				errors.append("%s: threshold min must be > previous" % aid)
			last_min = min_points
			for weapon_id in threshold.get("weapons", []):
				var wid := str(weapon_id)
				if not weapons.weapons.has(wid):
					errors.append("%s@%d: unknown weapon '%s'" % [aid, min_points, wid])
				if seen_items.has("w:" + wid):
					errors.append("%s: weapon %s duplicated across thresholds" % [aid, wid])
				seen_items["w:" + wid] = true
			for branch in threshold.get("branches", []):
				var bid := str(branch)
				if not SkillCatalog.BRANCHES.has(bid):
					errors.append("%s@%d: unknown branch '%s'" % [aid, min_points, bid])
				if seen_items.has("b:" + bid):
					errors.append("%s: branch %s duplicated across thresholds" % [aid, bid])
				seen_items["b:" + bid] = true
			for effect in threshold.get("effects", []):
				var etype := str((effect as Dictionary).get("type", ""))
				if not SkillCatalog.EFFECT_TYPES.has(etype):
					errors.append("%s@%d: invalid effect type '%s'" % [aid, min_points, etype])
	# V13: classes
	var seen_classes: Dictionary = {}
	for class_def_entry in classes:
		var cid := str(class_def_entry.get("id", ""))
		if cid == "":
			errors.append("class without id")
			continue
		if cid == "aventureiro":
			errors.append("class id 'aventureiro' is reserved (implicit)")
		if seen_classes.has(cid):
			errors.append("%s: duplicate class" % cid)
		seen_classes[cid] = true
		var requires: Dictionary = class_def_entry.get("requires", {})
		var is_fallback := bool(class_def_entry.get("is_default_fallback", false))
		if requires.is_empty() and not is_fallback:
			errors.append("%s: requires must not be empty" % cid)
		var total := 0
		for key in requires:
			var attr_id := str(key)
			if not ATTRIBUTE_IDS.has(attr_id):
				errors.append("%s: unknown required attribute %s" % [cid, attr_id])
			var value := int(requires[key])
			if value < 1:
				errors.append("%s: required min must be >= 1" % cid)
			total += value
		if total > MAX_REQUIREMENT_SUM:
			errors.append("%s: requirement sum %d exceeds max pool" % [cid, total])
		var grants: Dictionary = class_def_entry.get("grants", {})
		for weapon_id in grants.get("weapons", []):
			if not weapons.weapons.has(str(weapon_id)):
				errors.append("%s: unknown granted weapon '%s'" % [cid, weapon_id])
		for branch in grants.get("branches", []):
			if not SkillCatalog.BRANCHES.has(str(branch)):
				errors.append("%s: unknown granted branch '%s'" % [cid, branch])
		for effect in grants.get("effects", []):
			var etype := str((effect as Dictionary).get("type", ""))
			if not SkillCatalog.EFFECT_TYPES.has(etype):
				errors.append("%s: invalid granted effect '%s'" % [cid, etype])
	if classes.size() < 6:
		errors.append("catalog needs >= 6 classes")
	return errors
