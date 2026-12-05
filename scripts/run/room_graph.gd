class_name RoomGraph
extends RefCounted
## Seeded DAG of rooms per attempt — FR-009/FR-010, V5/V6, research R4.
## stage 0 = entrada; stages 1..n-2 = 2-3 salas (escolha de rota); final = chefe.

const TYPE_WEIGHTS := [
	{"type": "combate", "weight": 0.50},
	{"type": "recompensa", "weight": 0.30},
	{"type": "elite", "weight": 0.20},
]

var rooms: Array = [] # {index, stage, type, exits:[indices], variant}
var seed_value: int = 0


static func generate(p_seed: int, stages: int = 6, min_width: int = 2, max_width: int = 3) -> RoomGraph:
	var graph := RoomGraph.new()
	graph.seed_value = p_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed

	# widths per stage: 1 entrance, random middle, 1 boss
	var widths: Array[int] = [1]
	for stage in range(1, stages - 1):
		widths.append(rng.randi_range(min_width, max_width))
	widths.append(1)

	# assign sequential indexes per stage
	var stage_rooms: Array = [] # Array of Arrays of room dicts
	var next_index := 0
	for stage in range(stages):
		var stage_arr: Array = []
		for w in range(widths[stage]):
			var room_type := "combate"
			if stage == 0:
				room_type = "entrada"
			elif stage == stages - 1:
				room_type = "chefe"
			else:
				room_type = _pick_type(rng)
			stage_arr.append({
				"index": next_index,
				"stage": stage,
				"type": room_type,
				"exits": [],
				"variant": rng.randi_range(0, 2),
			})
			next_index += 1
		stage_rooms.append(stage_arr)

	# edges: stage s -> stage s+1 (guarantees DAG: strictly forward, V5)
	for stage in range(stages - 1):
		var current: Array = stage_rooms[stage]
		var following: Array = stage_rooms[stage + 1]
		var covered: Dictionary = {}
		for room in current:
			var exits: Array = room["exits"]
			var count := 1
			if rng.randf() < 0.35 and following.size() > 1:
				count = 2
			var attempts := 0
			while exits.size() < count and attempts < following.size() * 3:
				attempts += 1
				var target: Dictionary = following[rng.randi_range(0, following.size() - 1)]
				if not exits.has(target["index"]):
					exits.append(target["index"])
					covered[target["index"]] = true
		# every following room must have >= 1 incoming (no unreachable rooms, V5)
		for target in following:
			if covered.has(target["index"]):
				continue
			var candidates: Array = []
			for room in current:
				if (room["exits"] as Array).size() < 2:
					candidates.append(room)
			if candidates.is_empty():
				candidates = current
			var source: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
			(source["exits"] as Array).append(target["index"])
			covered[target["index"]] = true

	for stage in stage_rooms:
		graph.rooms.append_array(stage)
	return graph


static func _pick_type(rng: RandomNumberGenerator) -> String:
	var roll := rng.randf()
	var acc := 0.0
	for entry in TYPE_WEIGHTS:
		acc += float(entry["weight"])
		if roll <= acc:
			return str(entry["type"])
	return "combate"


## Modo simplificado (até a gameplay evoluir): uma única arena-coliseu.
static func single_arena(p_seed: int) -> RoomGraph:
	var graph := RoomGraph.new()
	graph.seed_value = p_seed
	graph.rooms = [{
		"index": 0,
		"stage": 0,
		"type": "arena",
		"exits": [],
		"variant": 0,
	}]
	return graph


func room_count() -> int:
	return rooms.size()


func boss_index() -> int:
	return rooms.size() - 1


func room_at(index: int) -> Dictionary:
	if index < 0 or index >= rooms.size():
		return {}
	return rooms[index]


func exits_of(index: int) -> Array:
	var room := room_at(index)
	return room.get("exits", [])


func serialize() -> String:
	return JSON.stringify(rooms)
