class_name BattleBackdrop
extends Node2D
## Cenário procedural da batalha: piso isométrico tingido pelo tema do mapa.

var tint: Color = Color(0.6, 0.55, 0.7)
var theme_id: String = "catacumbas"

const RING := Color(0.05, 0.04, 0.06, 0.55)


func setup(p_theme: String, p_tint: Color) -> void:
	theme_id = p_theme
	tint = p_tint
	z_index = -900
	queue_redraw()


func _draw() -> void:
	var deep := tint.darkened(0.72)
	var mid := tint.darkened(0.45)
	var light := tint.lightened(0.18)
	# chão elíptico (projeção iso 2:1)
	draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 17.0, deep)
	draw_circle(Vector2.ZERO, 15.6, mid)
	draw_circle(Vector2.ZERO, 13.8, tint.darkened(0.25))
	# anéis decorativos
	draw_circle(Vector2.ZERO, 11.2, RING, false, 0.18)
	draw_circle(Vector2.ZERO, 7.0, RING, false, 0.14)
	draw_circle(Vector2.ZERO, 3.0, RING, false, 0.1)
	# raias
	for i in range(8):
		var a := TAU * float(i) / 8.0
		draw_line(Vector2(cos(a), sin(a)) * 3.0,
			Vector2(cos(a), sin(a)) * 11.2, RING, 0.08)
	# pedras/rachaduras
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme_id) + 17
	for i in range(90):
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 13.0
		var at := Vector2(cos(a), sin(a)) * r
		var col := light if i % 4 == 0 else deep
		col.a = rng.randf_range(0.05, 0.18)
		draw_circle(at, rng.randf_range(0.05, 0.24), col)
	# brilho central
	draw_circle(Vector2.ZERO, 2.0, Color(light.r, light.g, light.b, 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
