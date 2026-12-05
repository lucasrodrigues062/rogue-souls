extends Node2D
## Preview do modo pintado (piloto Bárbaro): cicla as animações extraídas
## de `characters_animations_raw/barbaro.jpeg` (PaintedSpecs).
## Uso: godot --path . res://scenes/dev/painted_preview.tscn -- --capture=out.png

const CYCLE := ["idle", "run", "attack", "skill_slam", "skill_roar", "skill_charge", "ultimate"]
const STEP_SEC := 1.8

var _capture_path := ""
var _capture_at_ms := 0
var _start_ms := 0
var _idx := 0
var _t := 0.0
var _visual: ActorVisual = null

@onready var label: Label = $UI/Label


func _ready() -> void:
	_start_ms = Time.get_ticks_msec()
	_visual = get_node("Actor/Visual") as ActorVisual
	var spec := PaintedSpecs.for_class("barbaro")
	if spec.is_empty():
		label.text = "manifest do Bárbaro não encontrado"
		return
	_visual.configure_painted(spec)
	_visual.play_painted(CYCLE[0])
	label.text = "Bárbaro — " + CYCLE[0]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture_path = arg.substr(10)
			_capture_at_ms = 1200
		elif arg.begins_with("--at="):
			_capture_at_ms = int(float(arg.substr(5)) * 1000.0)


func _process(delta: float) -> void:
	if _visual == null:
		return
	_t += delta
	if _t >= STEP_SEC:
		_t = 0.0
		_idx = (_idx + 1) % CYCLE.size()
		_visual.play_painted(CYCLE[_idx])
		label.text = "Bárbaro — " + CYCLE[_idx]
	if _capture_path != "" and Time.get_ticks_msec() - _start_ms >= _capture_at_ms:
		var img := get_viewport().get_texture().get_image()
		img.save_png(_capture_path)
		print("[capture] ", _capture_path)
		get_tree().quit()
