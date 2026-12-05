class_name CatalogLoader
extends RefCounted
## Loads declarative game data from data/ and enforces V8 referential integrity.


static func load_json_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("CatalogLoader: file not found: %s" % path)
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("CatalogLoader: cannot open %s" % path)
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed == null:
		push_error("CatalogLoader: invalid JSON in %s" % path)
	return parsed


## Loads every *.json in a directory, returning a flat array of records.
static func load_dir(dir_path: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_error("CatalogLoader: cannot open dir %s" % dir_path)
		return out
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			var data: Variant = load_json_file(dir_path.path_join(file_name))
			if data is Array:
				out.append_array(data)
			elif data is Dictionary:
				out.append(data)
		file_name = dir.get_next()
	dir.list_dir_end()
	return out


## V8: unique ids, existing references, no cycles (skill nodes graph).
static func validate_nodes(nodes: Array) -> PackedStringArray:
	var errors: PackedStringArray = []
	var ids: Dictionary = {}
	for node in nodes:
		var id := str(node.get("id", ""))
		if id.is_empty():
			errors.append("node without id")
			continue
		if ids.has(id):
			errors.append("duplicate id: %s" % id)
		ids[id] = node
	for node in nodes:
		for req in node.get("requires", []):
			if not ids.has(str(req)):
				errors.append("node %s requires unknown id %s" % [node.get("id"), req])
	# cycle detection: iterative DFS with per-path markers
	var visited: Dictionary = {}
	for start in ids.keys():
		if visited.has(start):
			continue
		var on_path: Dictionary = {}
		var stack: Array = [[start, false]] # [id, expanded]
		while not stack.is_empty():
			var pair: Array = stack.pop_back()
			var current: String = pair[0]
			var expanded: bool = pair[1]
			if expanded:
				on_path.erase(current)
				visited[current] = true
				continue
			if visited.has(current):
				continue
			if on_path.has(current):
				errors.append("cycle detected at %s" % current)
				continue
			on_path[current] = true
			stack.append([current, true])
			var n: Variant = ids.get(current)
			if n != null:
				for req in n.get("requires", []):
					var rid := str(req)
					if not visited.has(rid):
						stack.append([rid, false])
	return errors
