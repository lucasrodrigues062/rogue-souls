extends SceneTree
## Captura uma cena para PNG (dev):
##   godot --path . -s res://scripts/dev/capture_scene.gd -- <cena.tscn> <saida.png> [frames]

var _scene_path := "res://scenes/ui/main_menu.tscn"
var _output := "user://capture_scene.png"
var _target_frames := 90
var _frames := 0
var _call_method := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		_scene_path = args[0]
	if args.size() >= 2:
		_output = args[1]
	if args.size() >= 3:
		_target_frames = int(args[2])
	for arg in args:
		if arg.begins_with("--call="):
			_call_method = arg.substr(7)
	var scene: PackedScene = load(_scene_path)
	if scene == null:
		push_error("capture_scene: não carregou %s" % _scene_path)
		return
	var instance := scene.instantiate()
	root.add_child(instance)
	current_scene = instance


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 30 and _call_method != "" and root.get_child_count() > 0:
		root.get_child(0).call(_call_method)
	if _frames >= _target_frames:
		var image := root.get_texture().get_image()
		image.save_png(_output)
		print("[capture] ", _output, " ", image.get_width(), "x", image.get_height())
		return true
	return false
