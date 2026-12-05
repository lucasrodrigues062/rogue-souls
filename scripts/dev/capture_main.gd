extends SceneTree
## Ferramenta de verificação (dev): abre a cena principal, deixa o fluxo de
## boot rodar (tela do plano de personagem) e salva um PNG do viewport.
## Uso: godot --path . -s res://scripts/dev/capture_main.gd -- <saida.png>

var _frames: int = 0
var _output := "user://capture_main.png"
var _target_frames := 120


func _initialize() -> void:
	var wipe := false
	var skip_tutorial := false
	for arg in OS.get_cmdline_user_args():
		if arg == "--wipe":
			wipe = true
		elif arg == "--no-tutorial":
			skip_tutorial = true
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
		root.add_child(scene.instantiate())


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames >= _target_frames:
		var image := root.get_texture().get_image()
		image.save_png(_output)
		print("[capture] saved ", _output, " ", image.get_width(), "x", image.get_height())
		return true
	return false
