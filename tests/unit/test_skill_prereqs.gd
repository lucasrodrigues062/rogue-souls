extends GutTest
## Gate T4 (quickstart.md): prereq gating + grafo acíclico — FR-014, V3/V8.


func test_every_requires_points_to_existing_node() -> void:
	var catalog := SkillCatalog.load_default()
	assert_false(catalog.nodes.is_empty(), "catalog loaded")
	for id in catalog.nodes:
		var node: Dictionary = catalog.nodes[id]
		for req in node.get("requires", []):
			assert_true(catalog.nodes.has(str(req)), "%s requires missing node %s" % [id, req])


func test_graph_is_acyclic() -> void:
	var catalog := SkillCatalog.load_default()
	var errors: Array = catalog.validate()
	# validate() detects cycles (V8): no error mentioning cycle/ciclo
	var cycle_count := 0
	for e in errors:
		if str(e).containsn("cycle") or str(e).containsn("ciclo"):
			cycle_count += 1
	assert_eq(cycle_count, 0, "nenhum ciclo detectado (V8)")


func test_unlock_denied_without_prereqs() -> void:
	var catalog := SkillCatalog.load_default()
	# find a node that requires at least one prereq
	var gated: Dictionary = {}
	for id in catalog.nodes:
		var node: Dictionary = catalog.nodes[id]
		if (node.get("requires", []) as Array).size() > 0:
			gated = node
			break
	assert_false(gated.is_empty(), "found a gated node")
	var allocator := SkillAllocator.new(catalog)
	allocator.available_points = 999
	var first_req: String = str((gated["requires"] as Array)[0])
	# first_req itself may have prereqs: unlock its whole chain except `gated`
	var chain: Array = []
	var queue: Array = [first_req]
	while not queue.is_empty():
		var nid: String = queue.pop_front()
		if chain.has(nid):
			continue
		chain.append(nid)
		for r in catalog.nodes[nid].get("requires", []):
			queue.append(str(r))
	for nid in chain:
		allocator.unlock(str(nid)) # best-effort: fill the chain
	assert_false(allocator.is_unlocked(str(gated["id"])), "gated node still locked")
	var ok: bool = allocator.unlock(str(gated["id"]))
	assert_false(ok, "unlock denied without prereqs (FR-014/V3)")
	assert_false(allocator.is_unlocked(str(gated["id"])), "still locked after denied attempt")


func test_unlock_allowed_when_prereqs_met() -> void:
	var catalog := SkillCatalog.load_default()
	var allocator := SkillAllocator.new(catalog)
	allocator.available_points = 9999
	# unlock root nodes (no requires) then one gated node fully
	var changed := true
	var guard := 0
	while changed and guard < 10:
		changed = false
		guard += 1
		for id in catalog.nodes:
			if allocator.is_unlocked(str(id)):
				continue
			if allocator.can_unlock(str(id)):
				allocator.unlock(str(id))
				changed = true
	var gated: Dictionary = {}
	for id in catalog.nodes:
		if (catalog.nodes[id].get("requires", []) as Array).size() > 0:
			gated = catalog.nodes[id]
			break
	assert_true(allocator.is_unlocked(str(gated["id"])), "gated node unlockable when prereqs met")
