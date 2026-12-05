class_name RunManager
extends RefCounted
## One attempt lifecycle — FR-009..011, FR-012 (points), V6/V9.

signal room_entered(index: int, room: Dictionary)
signal room_completed(index: int, room: Dictionary)
signal run_ended(victory: bool)
signal currency_changed(total: int)
signal points_earned(total: int)

const POINTS_PER_ROOM := 1
const POINTS_PER_BOSS := 5
## FR-012: cap por tentativa; excedente converte em moeda permanente.
const RUN_POINT_CAP := 12
## Até a gameplay evoluir: uma única arena (coliseu) por tentativa.
const SINGLE_ARENA := true

var graph: RoomGraph = null
var current_index: int = -1
var completed_rooms: Dictionary = {} # index -> true
var run_currency: int = 0
var run_attributes: Dictionary = {"damage_bonus": 0.0, "max_health_bonus": 0.0}
var earned_points: int = 0
var state: String = "idle" # idle | in_progress | dead | victory
var character_plan: Dictionary = {} # plano confirmado da tentativa (v2)


func start_run(p_seed: int = -1) -> void:
	if p_seed < 0:
		p_seed = randi()
	graph = RoomGraph.single_arena(p_seed) if SINGLE_ARENA else RoomGraph.generate(p_seed)
	current_index = -1
	completed_rooms = {}
	run_currency = 0
	run_attributes = {"damage_bonus": 0.0, "max_health_bonus": 0.0}
	earned_points = 0
	character_plan = {}
	state = "in_progress"


func seed() -> int:
	return graph.seed_value if graph != null else 0


func is_active() -> bool:
	return state == "in_progress"


## Enter the entrance or a chosen next room (FR-009 route choice).
func enter_room(index: int) -> bool:
	if graph == null or state != "in_progress":
		return false
	if index != 0 and not (index in exits_of_current()):
		# allow entering the entrance only at run start
		if not (current_index == -1 and index == 0):
			return false
	current_index = index
	room_entered.emit(index, graph.room_at(index))
	return true


func exits_of_current() -> Array:
	if current_index < 0:
		return [0] # start at entrance
	return graph.exits_of(current_index)


## Called when the current room's combat is cleared (FR-017: save on completion).
func complete_room() -> Dictionary:
	if graph == null or current_index < 0:
		return {}
	var room := graph.room_at(current_index)
	if completed_rooms.has(current_index):
		return room
	completed_rooms[current_index] = true
	var room_type := str(room["type"])
	var bonus := POINTS_PER_BOSS if room_type in ["chefe", "arena"] else POINTS_PER_ROOM
	earned_points += bonus
	points_earned.emit(earned_points)
	room_completed.emit(current_index, room)
	if room_type in ["chefe", "arena"]:
		state = "victory"
		run_ended.emit(true)
	return room


func add_currency(amount: int) -> void:
	run_currency += amount
	currency_changed.emit(run_currency)


## FR-012: pontos acumulados na tentativa (para bank_run_results aplicar cap
## e conversão de excedente em moeda permanente).
func excess_points_over_cap() -> int:
	return maxi(0, earned_points - RUN_POINT_CAP)


func end_run() -> void:
	if state != "in_progress":
		return
	state = "dead"
	run_ended.emit(false)


## Snapshot for save-format.md `active_run` (V9: only between rooms).
func to_save_dict() -> Dictionary:
	if graph == null or state != "in_progress":
		return {} # no attempt in progress -> active_run null (contract)
	return {
		"seed": graph.seed_value,
		"area_id": "area_catacombs",
		"completed_room_index": current_index if completed_rooms.has(current_index) else -1,
		"run_currency": run_currency,
		"run_attributes": run_attributes.duplicate(),
		"state": state,
		"character_plan": character_plan.duplicate(true),
	}


## Restore a run snapshot (resume between rooms — FR-017).
func restore_from_save(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	start_run(int(data.get("seed", 0)))
	current_index = 0 # começa na sala inicial (arena única ou entrada)
	run_currency = int(data.get("run_currency", 0))
	run_attributes = data.get("run_attributes", {}).duplicate()
	character_plan = data.get("character_plan", {}).duplicate(true) if data.get("character_plan", {}) is Dictionary else {}
	state = str(data.get("state", "in_progress"))
	var last := int(data.get("completed_room_index", -1))
	if last >= 0:
		# mark all rooms up to `last` on the path as completed (resume point)
		completed_rooms[last] = true
		current_index = last
	return true
