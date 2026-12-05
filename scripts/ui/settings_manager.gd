class_name SettingsManager
extends RefCounted
## Persist settings per FR-024 (volume, sensibilidade/esquema de input) —
## stored inside save.json `progress.settings`.

const DEFAULTS := {
	"master_volume": 0.8,
	"music_volume": 0.7,
	"sfx_volume": 0.9,
	"mouse_sensitivity": 1.0,
	"input_scheme": "auto", # auto | wasd | arrows
}

var values: Dictionary = {}


func _init(initial: Dictionary = {}) -> void:
	values = DEFAULTS.duplicate(true)
	for key in initial:
		values[key] = initial[key]


func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func set_value(key: String, value: Variant) -> void:
	values[key] = value
	_apply_runtime(key, value)


func apply_all() -> void:
	for key in values:
		_apply_runtime(key, values[key])


func _apply_runtime(key: String, value: Variant) -> void:
	match key:
		"master_volume":
			AudioServer.set_bus_volume_db(0, linear_to_db(clampf(float(value), 0.0, 1.0)))
		"music_volume":
			if AudioServer.get_bus_count() > 1:
				AudioServer.set_bus_volume_db(1, linear_to_db(clampf(float(value), 0.0, 1.0)))
		"input_scheme":
			# FR-023: esquema escolhido pelo jogador (auto detecta gamepad)
			pass


func to_dict() -> Dictionary:
	return values.duplicate(true)
