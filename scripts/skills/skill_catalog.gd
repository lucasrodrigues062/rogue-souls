class_name SkillCatalog
extends RefCounted
## Skill node catalog loader + validation — contracts/skill-node-schema.md,
## FR-013/FR-014, V3/V8.

const EFFECT_TYPES := [
	"modify_stat", "add_damage_type", "on_hit",
	"projectile_mod", "summon_ally", "defense",
]
const BRANCHES := ["necromante", "elemental", "guerreiro", "arqueiro", "bruxo", "paladino"]

var nodes: Dictionary = {} # id -> node dict


static func load_default() -> SkillCatalog:
	var catalog := SkillCatalog.new()
	var data: Variant = CatalogLoader.load_json_file("res://data/skills/skill_nodes.json")
	var entries: Array = []
	if data is Array:
		entries = data
	elif data is Dictionary:
		# grouped-by-branch format: {"necromante": [nodes...], ...}
		for branch in data:
			var arr: Variant = data[branch]
			if arr is Array:
				entries.append_array(arr)
	for entry in entries:
		if entry is Dictionary:
			var id := str((entry as Dictionary).get("id", ""))
			if id != "":
				catalog.nodes[id] = entry
	return catalog


func branch_ids(branch: String) -> Array:
	var out: Array = []
	for id in nodes:
		if str(nodes[id].get("branch", "")) == branch:
			out.append(id)
	out.sort()
	return out


func requires_of(id: String) -> Array:
	var node: Dictionary = nodes.get(id, {})
	return node.get("requires", [])


func has_node(id: String) -> bool:
	return nodes.has(id)


## Prereq gating (FR-014/V3): all requires unlocked.
func prereqs_met(id: String, unlocked: Dictionary) -> bool:
	if not nodes.has(id):
		return false
	for req in requires_of(id):
		if not unlocked.has(str(req)):
			return false
	return true


## Full validation: unique ids, prereqs exist, acyclic, branch/cost/effects (V8).
func validate() -> Array:
	var errors: Array = []
	if nodes.is_empty():
		errors.append("catalog empty")
		return errors
	for id in nodes:
		var node: Dictionary = nodes[id]
		var branch := str(node.get("branch", ""))
		if not BRANCHES.has(branch):
			errors.append("%s: unknown branch '%s'" % [id, branch])
		if int(node.get("cost", 0)) < 1:
			errors.append("%s: cost must be >= 1" % id)
		var effects: Array = node.get("effects", [])
		if effects.is_empty():
			errors.append("%s: no effects (FR-015)" % id)
		for effect in effects:
			if not EFFECT_TYPES.has(str((effect as Dictionary).get("type", ""))):
				errors.append("%s: invalid effect type %s" % [id, (effect as Dictionary).get("type")])
		for req in node.get("requires", []):
			if not nodes.has(str(req)):
				errors.append("%s: requires missing node %s" % [id, req])
	# cycle detection (V8): DFS over requires edges
	var state: Dictionary = {} # id -> 1 visiting, 2 done
	var stack: Array = []
	for id in nodes:
		if not state.has(id) and _has_cycle(str(id), state, stack):
			errors.append("cycle detected: %s" % " -> ".join(stack))
			break
	return errors


func _has_cycle(id: String, state: Dictionary, stack: Array) -> bool:
	state[id] = 1
	stack.append(id)
	for req in requires_of(id):
		var rid := str(req)
		if state.get(rid, 0) == 1:
			stack.append(rid)
			return true
		if state.get(rid, 0) == 0 and _has_cycle(rid, state, stack):
			return true
	stack.pop_back()
	state[id] = 2
	return false
