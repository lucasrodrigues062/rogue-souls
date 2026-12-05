extends Node2D
## Preview do modo pintado (estilo Hades): cicla as animações da classe
## escolhida (PaintedSpecs). Uso:
##   godot --path . res://scenes/dev/painted_preview.tscn -- --class=paladino --capture=out.png --at=4.2

const STEP_SEC := 1.8

var _capture_path := ""
var _capture_at_ms := 1200
var _start_ms := 0
var _idx := 0
var _t := 0.0
var _visual: ActorVisual = null
var _class_id := "barbaro"
var _cycle: Array = []
var _compare := false
var _fx := ""
var _fx_done := false

@onready var label: Label = $UI/Label


func _ready() -> void:
	_start_ms = Time.get_ticks_msec()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--class="):
			_class_id = arg.substr(8)
		elif arg.begins_with("--capture="):
			_capture_path = arg.substr(10)
		elif arg.begins_with("--at="):
			_capture_at_ms = int(float(arg.substr(5)) * 1000.0)
		elif arg.begins_with("--fx="):
			_fx = arg.substr(5)
		elif arg == "--compare":
			_compare = true

	_visual = get_node("Actor/Visual") as ActorVisual
	var spec := PaintedSpecs.for_class(_class_id)
	if spec.is_empty():
		label.text = "manifest de %s não encontrado" % _class_id
		return
	_visual.configure_painted(spec)
	if _compare:
		_add_compare_actor()
	var names: Array = spec.get("animations", {}).keys()
	var preferred := ["idle", "run", "attack"]
	for n in preferred:
		if names.has(n):
			_cycle.append(n)
	for n in names:
		if not _cycle.has(n):
			_cycle.append(n)
	if not _cycle.is_empty():
		_visual.play_painted(str(_cycle[0]))
		label.text = "%s — %s" % [_class_id, str(_cycle[0])]


func _process(delta: float) -> void:
	if _visual == null or _cycle.is_empty():
		return
	if _fx != "":
		if not _fx_done and Time.get_ticks_msec() - _start_ms >= 700:
			_fx_done = true
			if _fx == "death":
				_visual.set_state("death")
			else:
				_visual.flash_hit(0.5, Vector2(1, 0.4))
	else:
		_t += delta
		if _t >= STEP_SEC:
			_t = 0.0
			_idx = (_idx + 1) % _cycle.size()
			_visual.play_painted(str(_cycle[_idx]))
			label.text = "%s — %s" % [_class_id, str(_cycle[_idx])]
	if _capture_path != "" and Time.get_ticks_msec() - _start_ms >= _capture_at_ms:
		var img := get_viewport().get_texture().get_image()
		img.save_png(_capture_path)
		print("[capture] ", _capture_path)
		get_tree().quit()


## Adiciona o protagonista (Bárbaro) ao lado para comparação de escala.
func _add_compare_actor() -> void:
	var compare_spec := PaintedSpecs.for_class("barbaro")
	if compare_spec.is_empty():
		return
	var actor := Node2D.new()
	actor.position = Vector2(-4, 4)
	add_child(actor)
	var visual := ActorVisual.new()
	visual.radius = 0.6
	visual.height = 1.6
	visual.facing = Vector2(1, -1)
	actor.add_child(visual)
	visual.configure_painted(compare_spec)
	visual.play_painted("idle")
