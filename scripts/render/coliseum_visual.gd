class_name ColiseumVisual
extends Node2D
## Arena-coliseu desenhada em código (provisória até arte dedicada): areia,
## arquibancadas escuras, multidão e marcas no chão. Puramente visual; a
## colisão elíptica fica em `room.gd`. A projeção iso 2:1 é aplicada com
## `draw_set_transform(..., Vector2(1, 0.5))`.

@export var radius: float = 14.0

const SAND := Color(0.82, 0.69, 0.5)
const SAND_DARK := Color(0.62, 0.5, 0.34)
const SAND_LIGHT := Color(0.9, 0.79, 0.6)
const STONE := Color(0.29, 0.27, 0.32)
const STONE_DARK := Color(0.16, 0.15, 0.19)
const STANDS := Color(0.1, 0.09, 0.12)


func _ready() -> void:
	z_index = -1000
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	# arquibancadas / muro externo
	draw_circle(Vector2.ZERO, radius + 6.0, STANDS)
	draw_circle(Vector2.ZERO, radius + 3.2, STONE_DARK)
	draw_circle(Vector2.ZERO, radius + 1.4, STONE)
	# multidão (silhuetas) na arquibancada
	var crowd := RandomNumberGenerator.new()
	crowd.seed = 20261205
	for i in range(110):
		var ang := crowd.randf() * TAU
		var r := radius + crowd.randf_range(2.0, 5.4)
		var at := Vector2(cos(ang) * r, sin(ang) * r)
		var tint := Color(0.25, 0.18, 0.14) if i % 5 == 0 else Color(0.11, 0.1, 0.13)
		draw_circle(at, crowd.randf_range(0.12, 0.22), tint)
	# areia
	draw_circle(Vector2.ZERO, radius, SAND)
	# anel de sombra junto ao muro
	draw_circle(Vector2.ZERO, radius - 0.35, Color(0.18, 0.11, 0.05, 0.55), false, 0.5)
	# manchas/textura da areia
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(420):
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf()) * (radius - 0.6)
		var at := Vector2(cos(ang) * r, sin(ang) * r)
		var tint := SAND_LIGHT if i % 3 == 0 else SAND_DARK
		tint.a = rng.randf_range(0.08, 0.28)
		draw_circle(at, rng.randf_range(0.05, 0.28), tint)
	# marcas do chão (anel central, raias e emblema)
	var mark := Color(0.47, 0.36, 0.22, 0.5)
	draw_circle(Vector2.ZERO, radius * 0.7, mark, false, 0.14)
	draw_circle(Vector2.ZERO, radius * 0.38, mark, false, 0.12)
	for i in range(8):
		var ang := TAU * float(i) / 8.0
		draw_line(Vector2(cos(ang) * radius * 0.38, sin(ang) * radius * 0.38),
			Vector2(cos(ang) * radius * 0.7, sin(ang) * radius * 0.7), mark, 0.06)
	# emblema central
	draw_circle(Vector2.ZERO, 1.1, Color(0.35, 0.27, 0.2, 0.55))
	draw_circle(Vector2.ZERO, 0.6, Color(0.55, 0.32, 0.2, 0.7))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
