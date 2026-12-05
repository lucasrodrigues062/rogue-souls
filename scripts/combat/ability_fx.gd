class_name AbilityFx
extends Node2D
## Feedback visual leve para habilidades: anel/cone que expande e desvanece.
## Placeholder procedural (sem arte nova), alinhado ao espaço isométrico.

var logical_position: Vector2 = Vector2.ZERO
var shape: String = "circle"
var radius: float = 2.0
var angle: float = 90.0
var direction: Vector2 = Vector2(0, 1)
var color: Color = Color.WHITE
var duration: float = 0.35

var _left: float = 0.35
var _total: float = 0.35


func _ready() -> void:
	z_index = 410
	position = Iso.project(logical_position)
	_total = maxf(duration, 0.05)
	_left = _total
	queue_redraw()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(1.0 - _left / _total, 0.0, 1.0)
	var a := (1.0 - t) * 0.55
	var r := radius * (0.55 + 0.6 * t)
	if shape == "cone":
		var points := PackedVector2Array([Vector2.ZERO])
		for i in range(17):
			var deg := -angle * 0.5 + angle * float(i) / 16.0
			points.append(Iso.project(direction.normalized().rotated(deg_to_rad(deg)) * r))
		draw_colored_polygon(points, Color(color.r, color.g, color.b, a * 0.35))
		for i in range(1, points.size() - 1):
			draw_line(points[i], points[i + 1], Color(color.r, color.g, color.b, a), 0.06)
	else:
		var points := PackedVector2Array()
		for i in range(33):
			var ang := TAU * float(i) / 32.0
			points.append(Iso.project(Vector2(cos(ang), sin(ang)) * r))
		draw_polyline(points, Color(color.r, color.g, color.b, a), 0.08, true)
