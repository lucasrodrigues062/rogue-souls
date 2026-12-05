class_name SaveManager
extends RefCounted
## Atomic versioned JSON save — contracts/save-format.md, FR-017, V7/V9.

const SAVE_PATH := "user://save.json"
const BAK_PATH := "user://save.json.bak"
const TMP_PATH := "user://save.json.tmp"
const SCHEMA_VERSION := 2


static func default_progress() -> Dictionary:
	return {
		"unlocked_skill_nodes": [],
		"spent_points": 0,
		"available_points": 0,
		"unlocked_weapons": ["sword_long"],
		"permanent_currency": 0,
		"flask_upgrades": 0,
		"settings": {"master_volume": 0.8, "input_scheme": "auto"},
		# v2 — plano de personagem (T010)
		"attribute_points_bonus": 0,
		"last_character_plan": {},
	}


static func default_save() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"timestamp": Time.get_datetime_string_from_system(),
		"progress": default_progress(),
		"active_run": {},
	}


## Atomic: write tmp -> rotate current into .bak -> rename tmp (contract rule 1).
static func save_game(data: Dictionary) -> bool:
	var payload := data.duplicate(true)
	payload["schema_version"] = SCHEMA_VERSION
	payload["timestamp"] = Time.get_datetime_string_from_system()
	var tmp := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if tmp == null:
		push_error("SaveManager: cannot write %s" % TMP_PATH)
		return false
	tmp.store_string(JSON.stringify(payload, "\t"))
	tmp.close()
	var dir := DirAccess.open("user://")
	if dir == null:
		push_error("SaveManager: cannot open user://")
		return false
	if FileAccess.file_exists(SAVE_PATH):
		if FileAccess.file_exists(BAK_PATH):
			dir.remove("save.json.bak")
		dir.rename("save.json", "save.json.bak") # keep previous as backup
	dir.rename("save.json.tmp", "save.json")
	return FileAccess.file_exists(SAVE_PATH)


## Returns save dict, or {} with safe-reset semantics (V7 edge case).
static func load_game() -> Dictionary:
	var data := _read(SAVE_PATH)
	if data.is_empty():
		data = _read(BAK_PATH) # fallback to backup (corruption edge case)
	if data.is_empty():
		return {}
	var version := int(data.get("schema_version", -1))
	if version == 1:
		return migrate(data) # v1 -> v2 sem perda (contracts/save-format-v2.md)
	if version != SCHEMA_VERSION:
		push_warning("SaveManager: schema %d unsupported (have %d) -> safe reset" % [version, SCHEMA_VERSION])
		return {} # caller starts fresh without crashing (edge case do spec)
	return data


## Migração pura v1 -> v2: adiciona campos novos com defaults, nunca remove.
static func migrate(data: Dictionary) -> Dictionary:
	var migrated := data.duplicate(true)
	var version := int(migrated.get("schema_version", -1))
	if version != 1:
		return migrated
	migrated["schema_version"] = SCHEMA_VERSION
	var progress: Dictionary = migrated.get("progress", {})
	if progress.is_empty():
		progress = default_progress()
	if not progress.has("attribute_points_bonus"):
		progress["attribute_points_bonus"] = 0
	if not progress.has("last_character_plan"):
		progress["last_character_plan"] = {}
	migrated["progress"] = progress
	# active_run v1 não tem character_plan: tentativa retomada joga sem restrição
	return migrated


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(text) != OK or not (parser.data is Dictionary):
		return {} # corrupt JSON -> caller tries .bak / safe reset (V7, no engine error)
	return parser.data


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BAK_PATH)


static func wipe() -> void:
	for path in [SAVE_PATH, BAK_PATH, TMP_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
