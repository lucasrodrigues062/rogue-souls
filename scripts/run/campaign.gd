class_name Campaign
extends RefCounted
## Progressão da campanha JRPG: mapas com 3 desafios + chefe.
## Cada mapa é um "set de desafios"; vencer o chefe libera o próximo.

const STATE_IDLE := "idle"
const STATE_IN_PROGRESS := "in_progress"
const STATE_DEAD := "dead"
const STATE_VICTORY := "victory"

const POINTS_PER_CHALLENGE := 1
const POINTS_PER_BOSS := 5

var maps: Array = []
var map_index: int = 0
var encounter_index: int = 0 # 0..2 normais, 3 chefe
var state: String = STATE_IDLE
var seed_value: int = 0
var earned_points: int = 0
var run_currency: int = 0
var character_plan: Dictionary = {}
var completed_maps: Dictionary = {}


func start(p_maps: Array, p_seed: int = -1) -> void:
	maps = p_maps
	map_index = 0
	encounter_index = 0
	state = STATE_IN_PROGRESS
	seed_value = p_seed if p_seed >= 0 else randi()
	earned_points = 0
	run_currency = 0
	character_plan = {}
	completed_maps = {}


func is_active() -> bool:
	return state == STATE_IN_PROGRESS


func seed() -> int:
	return seed_value


func current_map() -> Dictionary:
	if map_index < 0 or map_index >= maps.size():
		return {}
	return maps[map_index]


func current_encounter() -> Dictionary:
	var map: Dictionary = current_map()
	if map.is_empty():
		return {}
	var encounters: Array = map.get("encounters", [])
	if encounter_index >= 0 and encounter_index < encounters.size():
		return encounters[encounter_index]
	if encounter_index == encounters.size():
		return map.get("boss", {})
	return {}


func is_boss() -> bool:
	var map: Dictionary = current_map()
	return not map.is_empty() \
		and encounter_index >= (map.get("encounters", []) as Array).size()


func challenge_number() -> int:
	return encounter_index + 1


func challenge_total() -> int:
	var map: Dictionary = current_map()
	if map.is_empty():
		return 0
	return (map.get("encounters", []) as Array).size() + (0 if map.get("boss", {}).is_empty() else 1)


func map_number() -> int:
	return map_index + 1


func map_count() -> int:
	return maps.size()


## Avança após uma batalha vencida. Retorna:
## "next" (próximo desafio), "map_cleared" (próximo mapa) ou
## "campaign_victory" (fim da campanha).
func complete_encounter() -> String:
	if state != STATE_IN_PROGRESS:
		return ""
	var was_boss := is_boss()
	earned_points += POINTS_PER_BOSS if was_boss else POINTS_PER_CHALLENGE
	if not was_boss:
		encounter_index += 1
		return "next"
	var map: Dictionary = current_map()
	completed_maps[str(map.get("id", ""))] = true
	map_index += 1
	encounter_index = 0
	if map_index >= maps.size():
		state = STATE_VICTORY
		return "campaign_victory"
	return "map_cleared"


func add_currency(amount: int) -> void:
	run_currency += maxi(amount, 0)


func end_run() -> void:
	if state == STATE_IN_PROGRESS:
		state = STATE_DEAD


func excess_points_over_cap() -> int:
	return maxi(0, earned_points - 12)


func to_save_dict() -> Dictionary:
	if state != STATE_IN_PROGRESS:
		return {}
	return {
		"mode": "jrpg",
		"seed": seed_value,
		"map_index": map_index,
		"encounter_index": encounter_index,
		"earned_points": earned_points,
		"run_currency": run_currency,
		"state": state,
		"character_plan": character_plan.duplicate(true),
		"completed_maps": completed_maps.duplicate(),
	}


func restore_from_save(data: Dictionary, p_maps: Array) -> bool:
	if data.is_empty():
		return false
	maps = p_maps
	seed_value = int(data.get("seed", 0))
	map_index = clampi(int(data.get("map_index", 0)), 0, maxi(maps.size() - 1, 0))
	encounter_index = clampi(int(data.get("encounter_index", 0)), 0, 3)
	earned_points = int(data.get("earned_points", 0))
	run_currency = int(data.get("run_currency", 0))
	character_plan = (data.get("character_plan", {}) as Dictionary).duplicate(true)
	completed_maps = (data.get("completed_maps", {}) as Dictionary).duplicate()
	state = str(data.get("state", STATE_IN_PROGRESS))
	return not maps.is_empty()
