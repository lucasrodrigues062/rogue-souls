extends SceneTree
## Ferramenta de verificação (dev): abre a cena principal, deixa o fluxo de
## boot rodar (tela do plano de personagem) e salva um PNG do viewport.
## Uso: godot --path . -s res://scripts/dev/capture_main.gd -- <saida.png> [--wipe] [--no-tutorial] [--plan=attr:pts,attr:pts]

var _frames: int = 0
var _output := "user://capture_main.png"
var _target_frames := 120
var _main: Node = null
var _plan_arg := ""
var _play := false
var _tutorial := false
var _death := false
var _skills := false
var _reveal := false


func _initialize() -> void:
	var wipe := false
	var skip_tutorial := false
	for arg in OS.get_cmdline_user_args():
		if arg == "--wipe":
			wipe = true
		elif arg == "--no-tutorial":
			skip_tutorial = true
		elif arg == "--play":
			_play = true
		elif arg == "--tutorial":
			_tutorial = true
		elif arg == "--death":
			_death = true
		elif arg == "--skills":
			_skills = true
		elif arg == "--reveal":
			_reveal = true
		elif arg.begins_with("--frames="):
			_target_frames = int(arg.substr(9))
		elif arg.begins_with("--plan="):
			_plan_arg = arg.substr(7)
		else:
			_output = arg
	if wipe:
		SaveManager.wipe()
	if skip_tutorial:
		var progress := SaveManager.default_progress()
		progress["tutorial_seen"] = true
		SaveManager.save_game({
			"schema_version": SaveManager.SCHEMA_VERSION,
			"progress": progress,
			"active_run": {},
		})
	var scene := load("res://scenes/main/main.tscn")
	if scene != null:
		_main = scene.instantiate()
		root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 40 and _plan_arg != "" and _main != null:
		var parsed := {}
		for pair in _plan_arg.split(","):
			var kv := pair.split(":")
			if kv.size() == 2:
				parsed[str(kv[0])] = int(kv[1])
		var plan: Variant = _main.get("character_plan")
		if plan != null:
			plan.set_points(parsed)
			_main.character_plan_screen.open(plan)
	if _play and _frames == 55 and _main != null:
		var plan: Variant = _main.get("character_plan")
		if plan != null:
			_main._on_plan_confirmed(plan.points.duplicate(true), plan.derived_class())
	if _tutorial and _frames == 100 and _main != null:
		_main.toggle_tutorial()
	if _death and _frames == 90 and _main != null:
		_main.on_player_died()
	if _skills and _frames == 90 and _main != null:
		_main.skill_tree.open()
	if _reveal and _frames == 80 and _main != null:
		_main.character_plan_screen._on_confirm()
	if _reveal and _frames == 100 and _main != null:
		_main.character_plan_screen._on_confirm()
	if _frames >= _target_frames:
		var image := root.get_texture().get_image()
		image.save_png(_output)
		print("[capture] saved ", _output, " ", image.get_width(), "x", image.get_height())
		return true
	return false
