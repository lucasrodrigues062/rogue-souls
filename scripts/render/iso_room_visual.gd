class_name IsoRoomVisual
extends Node2D
## Chão isométrico: projeta a sala lógica (retângulo) como losango. O piso
## é texturizado com `floor_tile.png` (T068) recortado exatamente no
## losango; grade e contorno continuam por cima. Camada puramente visual —
## a colisão fica em StaticBody2D separados, no espaço lógico (research R1).

@export var size: Vector2 = Vector2(34, 34)
@export var floor_tex: Texture2D ## vazio → tile padrão (assets/sprites)

const DEFAULT_FLOOR := preload("res://assets/sprites/floor_tile.png")
const FLOOR_COLOR := Color(0.16, 0.17, 0.2)
const GRID_COLOR := Color(0.23, 0.24, 0.28)
const EDGE_COLOR := Color(0.45, 0.47, 0.55)
const GRID_STEP := 2.0 ## passo da grade; também = tamanho do tile em unidades


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if floor_tex == null:
		floor_tex = DEFAULT_FLOOR
	queue_redraw()


func _draw() -> void:
	var half := size * 0.5
	var corners := PackedVector2Array([
		Iso.project(Vector2(-half.x, -half.y)),
		Iso.project(Vector2(half.x, -half.y)),
		Iso.project(Vector2(half.x, half.y)),
		Iso.project(Vector2(-half.x, half.y)),
	])
	draw_colored_polygon(corners, FLOOR_COLOR)
	if floor_tex != null:
		_draw_floor(corners)
	# grade: linhas do espaço lógico projetadas (losango isométrico)
	var x := -half.x
	while x <= half.x + 0.01:
		draw_line(Iso.project(Vector2(x, -half.y)), Iso.project(Vector2(x, half.y)),
				GRID_COLOR, 0.06)
		x += GRID_STEP
	var y := -half.y
	while y <= half.y + 0.01:
		draw_line(Iso.project(Vector2(-half.x, y)), Iso.project(Vector2(half.x, y)),
				GRID_COLOR, 0.06)
		y += GRID_STEP
	# contorno da sala
	for i in range(corners.size()):
		draw_line(corners[i], corners[(i + 1) % corners.size()], EDGE_COLOR, 0.14, true)


## Piso texturizado recortado no losango: tiles de GRID_STEP alinhados à
## grade; cada tile é recortado pelo polígono (Sutherland–Hodgman) com UVs
## no espaço da textura, garantindo encaixe sem emenda.
func _draw_floor(corners: PackedVector2Array) -> void:
	var min_p := corners[0]
	var max_p := corners[0]
	for c in corners:
		min_p = Vector2(minf(min_p.x, c.x), minf(min_p.y, c.y))
		max_p = Vector2(maxf(max_p.x, c.x), maxf(max_p.y, c.y))
	var tex_size := Vector2(float(floor_tex.get_width()), float(floor_tex.get_height()))
	var y := floorf(min_p.y / GRID_STEP) * GRID_STEP
	while y < max_p.y + 0.001:
		var x := floorf(min_p.x / GRID_STEP) * GRID_STEP
		while x < max_p.x + 0.001:
			var rect := Rect2(Vector2(x, y), Vector2(GRID_STEP, GRID_STEP))
			var poly := _clip_rect(rect, corners)
			if poly.size() >= 3 and _poly_area(poly) > 0.0001:
				var uvs := PackedVector2Array()
				var colors := PackedColorArray()
				var uv_scale := tex_size / rect.size
				for i in range(poly.size()):
					uvs.append((poly[i] - rect.position) * uv_scale)
					colors.append(Color.WHITE)
				draw_polygon(poly, colors, uvs, floor_tex)
			x += GRID_STEP
		y += GRID_STEP


## Recorta um retângulo pelo polígono convexo (Sutherland–Hodgman).
func _clip_rect(rect: Rect2, poly: PackedVector2Array) -> PackedVector2Array:
	var pts := PackedVector2Array([
		rect.position,
		rect.position + Vector2(rect.size.x, 0.0),
		rect.position + rect.size,
		rect.position + Vector2(0.0, rect.size.y),
	])
	var center := Vector2.ZERO
	for c in poly:
		center += c
	center /= float(poly.size())
	for i in range(poly.size()):
		if pts.is_empty():
			return PackedVector2Array()
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var edge := b - a
		var inside := signf(edge.cross(center - a))
		pts = _clip_half(pts, a, edge, inside)
	return pts


func _clip_half(pts: PackedVector2Array, a: Vector2, edge: Vector2,
		inside: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in range(n):
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % n]
		var p_in := signf(edge.cross(p - a)) * inside >= 0.0
		var q_in := signf(edge.cross(q - a)) * inside >= 0.0
		if p_in:
			out.append(p)
		if p_in != q_in:
			var denom := edge.cross(q - p)
			if absf(denom) > 0.000001:
				var t := edge.cross(a - p) / denom
				out.append(p + (q - p) * t)
	return out


func _poly_area(poly: PackedVector2Array) -> float:
	var area := 0.0
	for i in range(poly.size()):
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(area) * 0.5
