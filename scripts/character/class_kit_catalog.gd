class_name ClassKitCatalog
extends RefCounted
## Catálogo declarativo dos kits de classe (feature 003):
## 8 classes especializadas + Andarilho, com passiva, 3 ativas e ultimate.
## Fonte: data/character/classes.json (adaptado de character_skills.json).

const PATH := "res://data/character/classes.json"

const SPECIALIZED_IDS := [
	"barbaro", "cacador", "mago", "bruxo",
	"necromante", "paladino", "assassino", "bardo",
]
const FALLBACK_ID := "andarilho"
const PRIMITIVES := [
	"damage_area", "projectile", "status", "dash", "teleport", "shield",
	"heal", "buff", "taunt", "summon", "zone", "mark", "invisibility", "trap",
]

var classes: Dictionary = {} # id -> definition


static func load_default() -> ClassKitCatalog:
	var catalog := ClassKitCatalog.new()
	var data: Variant = CatalogLoader.load_json_file(PATH)
	if data is Dictionary:
		for entry in (data as Dictionary).get("classes", []):
			if entry is Dictionary:
				var id := str((entry as Dictionary).get("id", ""))
				if id != "":
					catalog.classes[id] = entry
	return catalog


func kit_for(class_id: String) -> Dictionary:
	return classes.get(class_id, {})


func has_class(class_id: String) -> bool:
	return classes.has(class_id)


## Entrada da habilidade por slot (1, 2, 3 ou "ultimate").
func ability(class_id: String, slot: Variant) -> Dictionary:
	var definition: Dictionary = kit_for(class_id)
	if definition.is_empty():
		return {}
	if slot is int or (slot is String and str(slot).is_valid_int()):
		for skill in definition.get("skills", []):
			if int((skill as Dictionary).get("slot", -1)) == int(slot):
				return skill
		return {}
	return definition.get("ultimate", {})


func all_abilities(class_id: String) -> Array:
	var definition: Dictionary = kit_for(class_id)
	if definition.is_empty():
		return []
	var out: Array = []
	out.append_array(definition.get("skills", []))
	var ult: Dictionary = definition.get("ultimate", {})
	if not ult.is_empty():
		out.append(ult)
	return out


func validate() -> Array:
	var errors: Array = []
	if classes.is_empty():
		errors.append("classes.json sem classes")
		return errors
	for id in SPECIALIZED_IDS:
		if not classes.has(id):
			errors.append("classe ausente: %s" % id)
	for id in classes:
		var definition: Dictionary = classes[id]
		var is_fallback: bool = str(id) == FALLBACK_ID
		if not is_fallback and not bool(definition.get("is_default_fallback", false)):
			if not SPECIALIZED_IDS.has(id):
				errors.append("%s: classe desconhecida" % id)
		var requires: Dictionary = definition.get("requirements", {})
		var sum := 0
		for attr_id in requires:
			if not CharacterPlanCatalog.ATTRIBUTE_IDS.has(str(attr_id)):
				errors.append("%s: atributo desconhecido %s" % [id, attr_id])
			sum += int(requires[attr_id])
		if is_fallback:
			if not bool(definition.get("is_default_fallback", false)):
				errors.append("%s: fallback sem is_default_fallback" % id)
			if not requires.is_empty():
				errors.append("%s: fallback deve ter requirements vazio" % id)
		else:
			if sum != 10:
				errors.append("%s: requisitos somam %d (esperado 10)" % [id, sum])
		var passive: Dictionary = definition.get("passive", {})
		if str(passive.get("name", "")) == "":
			errors.append("%s: passiva sem nome" % id)
		var skills: Array = definition.get("skills", [])
		if skills.size() != 3:
			errors.append("%s: esperado 3 skills, veio %d" % [id, skills.size()])
		var slots: Dictionary = {}
		for skill in skills:
			var entry: Dictionary = skill
			var slot := int(entry.get("slot", -1))
			if slot < 1 or slot > 3:
				errors.append("%s: slot de skill inválido %d" % [id, slot])
			if slots.has(slot):
				errors.append("%s: slot duplicado %d" % [id, slot])
			slots[slot] = true
			_validate_ability(errors, id, entry)
		var ultimate: Dictionary = definition.get("ultimate", {})
		if ultimate.is_empty():
			errors.append("%s: ultimate ausente" % id)
		else:
			if str(ultimate.get("slot", "")) != "ultimate":
				errors.append("%s: ultimate sem slot 'ultimate'" % id)
			_validate_ability(errors, id, ultimate)
	return errors


func _validate_ability(errors: Array, class_id: String, ability: Dictionary) -> void:
	var label := "%s/%s" % [class_id, ability.get("name", "?")]
	if str(ability.get("id", "")) == "":
		errors.append("%s: id ausente" % label)
	if float(ability.get("cooldown_sec", 0.0)) <= 0.0:
		errors.append("%s: cooldown deve ser > 0" % label)
	if float(ability.get("cost_stamina", 0.0)) < 0.0:
		errors.append("%s: custo de stamina negativo" % label)
	if float(ability.get("cost_mana", 0.0)) < 0.0:
		errors.append("%s: custo de mana negativo" % label)
	var primitives: Array = ability.get("primitives", [])
	if primitives.is_empty():
		errors.append("%s: sem primitivas" % label)
	for primitive in primitives:
		var type := str((primitive as Dictionary).get("type", ""))
		if not PRIMITIVES.has(type):
			errors.append("%s: primitiva inválida %s" % [label, type])
		if not ((primitive as Dictionary).get("params", {}) is Dictionary):
			errors.append("%s: params inválidos em %s" % [label, type])
