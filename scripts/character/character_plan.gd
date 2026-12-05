class_name CharacterPlan
extends RefCounted
## Estado do plano de personagem de uma tentativa (T006/T008):
## distribuição de pontos, pool, classe derivada e desbloqueios.
## contracts/character-plan-schema.md; validação V14–V15.

const BASE_POOL := 10

var catalog: CharacterPlanCatalog
var points: Dictionary = {} # attribute id -> int investido
var pool_size: int = BASE_POOL
var confirmed: bool = false


func _init(p_catalog: CharacterPlanCatalog = null) -> void:
	catalog = p_catalog if p_catalog != null else CharacterPlanCatalog.load_default()
	_reset_points()


func _reset_points() -> void:
	points.clear()
	for attr in catalog.attributes:
		points[str(attr.get("id", ""))] = 0


func set_pool(size: int) -> void:
	pool_size = maxi(size, 1)


func spent() -> int:
	var total := 0
	for value in points.values():
		total += int(value)
	return total


func remaining() -> int:
	return maxi(pool_size - spent(), 0)


## V14: adiciona pontos respeitando o pool e o estado travado.
func add(attr_id: String, amount: int = 1) -> bool:
	if confirmed or amount <= 0 or not points.has(attr_id):
		return false
	if remaining() < amount:
		return false
	points[attr_id] = int(points[attr_id]) + amount
	return true


func remove(attr_id: String, amount: int = 1) -> bool:
	if confirmed or amount <= 0 or not points.has(attr_id):
		return false
	if int(points[attr_id]) < amount:
		return false
	points[attr_id] = int(points[attr_id]) - amount
	return true


## Substitui a distribuição inteira (preset/save) se couber no pool.
func set_points(new_points: Dictionary) -> bool:
	var candidate: Dictionary = {}
	for attr in catalog.attributes:
		var aid := str(attr.get("id", ""))
		candidate[aid] = maxi(int(new_points.get(aid, 0)), 0)
	var total := 0
	for value in candidate.values():
		total += int(value)
	if total > pool_size:
		return false
	points = candidate
	return true


## Confirmação: válida se nada estourar; sobra de pontos exige confirmação
## explícita (allow_leftover) — FR-005 / edge case do spec.
func can_confirm(allow_leftover: bool = false) -> bool:
	for value in points.values():
		if int(value) < 0 or int(value) > pool_size:
			return false
	if spent() > pool_size:
		return false
	if not allow_leftover and spent() < pool_size:
		return false
	return true


func confirm(allow_leftover: bool = false) -> bool:
	if not can_confirm(allow_leftover):
		return false
	confirmed = true
	return true


## V15: classe derivada — maior soma de requisitos; empate pela ordem de dados.
func derived_class() -> String:
	var best_id := ""
	var best_sum := -1
	for class_entry in catalog.classes:
		var requires: Dictionary = class_entry.get("requires", {})
		var satisfied := true
		var sum := 0
		for key in requires:
			var need := int(requires[key])
			sum += need
			if int(points.get(str(key), 0)) < need:
				satisfied = false
				break
		if satisfied and sum > best_sum:
			best_sum = sum
			best_id = str(class_entry.get("id", ""))
	return best_id if best_id != "" else "aventureiro"


func class_definition() -> Dictionary:
	return catalog.class_def(derived_class())


## Armas liberadas: limiares atingidos + grants da classe + arma padrão.
func unlocked_weapons() -> Array:
	var out: Array = [WeaponCatalog.DEFAULT_WEAPON]
	for attr_id in points:
		for threshold in catalog.reached_thresholds(str(attr_id), int(points[attr_id])):
			for weapon_id in threshold.get("weapons", []):
				_append_unique(out, str(weapon_id))
	var grants: Dictionary = class_definition().get("grants", {})
	for weapon_id in grants.get("weapons", []):
		_append_unique(out, str(weapon_id))
	return out


## Ramos disponíveis: limiares atingidos + grants da classe.
func available_branches() -> Array:
	var out: Array = []
	for attr_id in points:
		for threshold in catalog.reached_thresholds(str(attr_id), int(points[attr_id])):
			for branch in threshold.get("branches", []):
				_append_unique(out, str(branch))
	var grants: Dictionary = class_definition().get("grants", {})
	for branch in grants.get("branches", []):
		_append_unique(out, str(branch))
	return out


## Efeitos de run: limiares atingidos + grants da classe (pipeline existente).
func run_effects() -> Array:
	var out: Array = []
	for attr_id in points:
		for threshold in catalog.reached_thresholds(str(attr_id), int(points[attr_id])):
			for effect in threshold.get("effects", []):
				out.append((effect as Dictionary).duplicate(true))
	var grants: Dictionary = class_definition().get("grants", {})
	for effect in grants.get("effects", []):
		out.append((effect as Dictionary).duplicate(true))
	return out


func to_dict() -> Dictionary:
	return {"points": points.duplicate(true), "class_id": derived_class()}


## Restaura de save/preset; distribuição inválida => zerada (seguro).
func from_dict(data: Dictionary) -> void:
	_reset_points()
	if data is Dictionary and not data.is_empty():
		var raw: Dictionary = data.get("points", {})
		if not set_points(raw):
			_reset_points()
	confirmed = true


func _append_unique(arr: Array, value: String) -> void:
	if value != "" and not arr.has(value):
		arr.append(value)
