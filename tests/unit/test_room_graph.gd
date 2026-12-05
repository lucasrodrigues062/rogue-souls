extends GutTest
## Gate T7 (quickstart.md): seeded room graph — FR-010, V5/V6, SC-003.
## Mesma seed ⇒ mesmo mapa; 50 seeds ⇒ sequências distintas; estrutura DAG válida.


func test_same_seed_same_layout() -> void:
	var a := RoomGraph.generate(12345)
	var b := RoomGraph.generate(12345)
	assert_eq(a.serialize(), b.serialize(), "same seed must reproduce layout (V6)")


func test_fifty_seeds_fifty_distinct_layouts() -> void:
	var seen: Dictionary = {}
	for i in range(50):
		seen[RoomGraph.generate(1000 + i).serialize()] = true
	assert_eq(seen.size(), 50, "50 seeds => 50 distinct layouts (SC-003/FR-010)")


func test_graph_structure_is_valid_dag() -> void:
	for seed in range(20):
		var g := RoomGraph.generate(seed)
		var rooms: Array = g.rooms
		assert_gt(rooms.size(), 2, "run has rooms (FR-009)")
		# V5: single entrance (stage 0), single final boss with no exits
		assert_eq(str(rooms[0]["type"]), "entrada", "first room is entrance")
		var boss_count := 0
		var last: Dictionary = rooms[rooms.size() - 1]
		for room in rooms:
			if str(room["type"]) == "chefe":
				boss_count += 1
				assert_eq(room, last, "boss is the final room")
				assert_eq((room["exits"] as Array).size(), 0, "boss has no exits")
			else:
				assert_gt((room["exits"] as Array).size(), 0, "every non-boss room has exits (no dead end)")
		assert_eq(boss_count, 1, "exactly one boss room (V5)")
		# acyclic: edges always go to a strictly greater room index
		for room in rooms:
			for exit_idx in room["exits"]:
				assert_gt(int(exit_idx), int(room["index"]), "edges advance forward (DAG, V5)")
		# reachable: BFS from entrance covers all rooms
		var reached: Dictionary = {0: true}
		var queue: Array = [0]
		while not queue.is_empty():
			var idx: int = queue.pop_front()
			for exit_idx in rooms[idx]["exits"]:
				if not reached.has(exit_idx):
					reached[exit_idx] = true
					queue.append(exit_idx)
		assert_eq(reached.size(), rooms.size(), "all rooms reachable from entrance (V5)")
