class_name MapCatalog
extends RefCounted
## Mapas da campanha: cada mapa tem 3 desafios + 1 chefe.

const PATH := "res://data/maps/maps.json"

var maps: Array = []


static func load_default() -> MapCatalog:
	var catalog := MapCatalog.new()
	var data: Variant = CatalogLoader.load_json_file(PATH)
	if data is Dictionary:
		var loaded: Variant = (data as Dictionary).get("maps", [])
		if loaded is Array:
			catalog.maps = loaded
	return catalog


func count() -> int:
	return maps.size()


func map_at(index: int) -> Dictionary:
	if index < 0 or index >= maps.size():
		return {}
	return maps[index]


func encounter(map_index: int, encounter_index: int) -> Dictionary:
	var map: Dictionary = map_at(map_index)
	if map.is_empty():
		return {}
	if encounter_index >= 0 and encounter_index < (map.get("encounters", []) as Array).size():
		return map["encounters"][encounter_index]
	if encounter_index == (map.get("encounters", []) as Array).size():
		return map.get("boss", {})
	return {}


func challenge_total(map_index: int) -> int:
	var map: Dictionary = map_at(map_index)
	return (map.get("encounters", []) as Array).size() + (0 if map.get("boss", {}).is_empty() else 1)


func validate() -> Array:
	var errors: Array = []
	if maps.is_empty():
		errors.append("maps.json sem mapas")
		return errors
	var enemy_ids := _enemy_ids()
	var seen: Dictionary = {}
	for i in range(maps.size()):
		var map: Dictionary = maps[i]
		var map_id := str(map.get("id", ""))
		if map_id == "":
			errors.append("mapa %d sem id" % i)
		elif seen.has(map_id):
			errors.append("mapa duplicado: %s" % map_id)
		seen[map_id] = true
		if str(map.get("name", "")) == "":
			errors.append("%s: sem nome" % map_id)
		var encounters: Array = map.get("encounters", [])
		if encounters.size() != 3:
			errors.append("%s: esperados 3 desafios, veio %d" % [map_id, encounters.size()])
		for encounter in encounters:
			_validate_encounter(errors, map_id, encounter, enemy_ids)
		var boss: Dictionary = map.get("boss", {})
		if boss.is_empty():
			errors.append("%s: chefe ausente" % map_id)
		else:
			_validate_encounter(errors, map_id + "/chefe", boss, enemy_ids)
	return errors


func _validate_encounter(errors: Array, map_id: String, encounter: Dictionary,
		enemy_ids: Dictionary) -> void:
	var encounter_id := str(encounter.get("id", "?"))
	if str(encounter.get("name", "")) == "":
		errors.append("%s/%s: sem nome" % [map_id, encounter_id])
	var enemies: Array = encounter.get("enemies", [])
	if enemies.is_empty():
		errors.append("%s/%s: sem inimigos" % [map_id, encounter_id])
	for enemy_id in enemies:
		if not enemy_ids.has(str(enemy_id)):
			errors.append("%s/%s: inimigo desconhecido %s" % [map_id, encounter_id, enemy_id])


func _enemy_ids() -> Dictionary:
	var out: Dictionary = {}
	var all: Array = CatalogLoader.load_dir("res://data/enemies")
	for entry in all:
		if entry is Dictionary:
			out[str((entry as Dictionary).get("id", ""))] = true
	return out
