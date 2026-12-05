extends Node2D
## Props decorativos do tileset pintado por tipo de sala (entrada, combate,
## elite, chefe, arena, recompensa), com jitter determinístico por variante e
## brilho aditivo tremulante nos braseiros. Puramente visual (sem colisão).

const UNITS_PER_PX := 0.022
const TEXTURES := {
	"column_tall": "res://assets/props/column_tall.png",
	"column_small": "res://assets/props/column_small.png",
	"brazier": "res://assets/props/brazier.png",
	"brazier_small": "res://assets/props/brazier_small.png",
	"rubble_wall": "res://assets/props/rubble_wall.png",
	"bones": "res://assets/props/bones.png",
	"plant": "res://assets/props/plant.png",
	"broken_column": "res://assets/props/broken_column.png",
}

const SETS := {
	"entrada": [
		{ "tex": "column_tall", "pos": Vector2(-11, -11) },
		{ "tex": "column_tall", "pos": Vector2(11, 11) },
		{ "tex": "plant", "pos": Vector2(-8, 5) },
		{ "tex": "broken_column", "pos": Vector2(8, -3) },
	],
	"combate": [
		{ "tex": "rubble_wall", "pos": Vector2(0, -14), "scale": 0.85 },
		{ "tex": "bones", "pos": Vector2(5, 9) },
		{ "tex": "broken_column", "pos": Vector2(9, 2) },
		{ "tex": "plant", "pos": Vector2(-9, 6) },
	],
	"elite": [
		{ "tex": "brazier", "pos": Vector2(-12, -6) },
		{ "tex": "brazier", "pos": Vector2(12, 6) },
		{ "tex": "bones", "pos": Vector2(0, 10) },
		{ "tex": "rubble_wall", "pos": Vector2(0, -14), "scale": 0.85 },
	],
	"chefe": [
		{ "tex": "brazier", "pos": Vector2(-12, -8) },
		{ "tex": "brazier", "pos": Vector2(12, -8) },
		{ "tex": "brazier", "pos": Vector2(-12, 8) },
		{ "tex": "brazier", "pos": Vector2(12, 8) },
		{ "tex": "column_tall", "pos": Vector2(-13, 0) },
		{ "tex": "column_tall", "pos": Vector2(13, 0) },
	],
	"arena": [
		{ "tex": "column_tall", "pos": Vector2(-15, -4) },
		{ "tex": "column_tall", "pos": Vector2(15, 4) },
		{ "tex": "column_tall", "pos": Vector2(-4, 15) },
		{ "tex": "column_tall", "pos": Vector2(4, -15) },
		{ "tex": "column_small", "pos": Vector2(-13, 9) },
		{ "tex": "column_small", "pos": Vector2(13, -9) },
		{ "tex": "brazier", "pos": Vector2(-12, -9) },
		{ "tex": "brazier", "pos": Vector2(12, 9) },
		{ "tex": "brazier", "pos": Vector2(-9, 12) },
		{ "tex": "brazier", "pos": Vector2(9, -12) },
		{ "tex": "rubble_wall", "pos": Vector2(-6, -13), "scale": 0.8 },
	],
	"recompensa": [
		{ "tex": "plant", "pos": Vector2(-9, -9) },
		{ "tex": "broken_column", "pos": Vector2(9, 9) },
		{ "tex": "brazier_small", "pos": Vector2(0, 0) },
	],
	"_default": [
		{ "tex": "column_tall", "pos": Vector2(-12, -12) },
		{ "tex": "column_tall", "pos": Vector2(13, 12), "scale": 0.9 },
		{ "tex": "brazier", "pos": Vector2(-10, 4) },
		{ "tex": "brazier_small", "pos": Vector2(10, -4) },
		{ "tex": "rubble_wall", "pos": Vector2(0, -14), "scale": 0.85 },
		{ "tex": "bones", "pos": Vector2(5, 9) },
		{ "tex": "plant", "pos": Vector2(-9, 6) },
		{ "tex": "broken_column", "pos": Vector2(9, 2) },
	],
}

var _configured := false
var _glows: Array = [] # { node, base, speed, phase }
var _time := 0.0
var _glow_texture: GradientTexture2D = null


func _ready() -> void:
	call_deferred("_spawn_default_if_needed")


func _spawn_default_if_needed() -> void:
	if not _configured:
		_spawn_set(SETS["_default"], 0)


## Configura os props do tipo de sala (chamado pelo room.gd no _ready).
func setup(room_type: String, variant: int) -> void:
	_configured = true
	for child in get_children():
		child.queue_free()
	var entries: Array = SETS.get(room_type, SETS["_default"])
	_spawn_set(entries, variant)


func _spawn_set(entries: Array, variant: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash(str(variant)) + 17 * variant)
	for entry in entries:
		var tex := load(str(TEXTURES.get(str(entry.tex), ""))) as Texture2D
		if tex == null:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var s := float(entry.get("scale", 1.0)) * UNITS_PER_PX
		sprite.scale = Vector2(s, s)
		sprite.centered = true
		sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)
		var base_pos: Vector2 = entry.pos
		var pos := base_pos + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
		sprite.position = Iso.project(pos)
		sprite.z_index = int(round((pos.x + pos.y) * 4.0))
		add_child(sprite)
		if str(entry.tex).begins_with("brazier"):
			_add_glow(sprite.position, sprite.z_index - 1, rng.randf())


func _add_glow(at: Vector2, z: int, phase_seed: float) -> void:
	if _glow_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 0.62, 0.25, 0.55))
		gradient.set_color(1, Color(1.0, 0.62, 0.25, 0.0))
		_glow_texture = GradientTexture2D.new()
		_glow_texture.gradient = gradient
		_glow_texture.fill = GradientTexture2D.FILL_RADIAL
		_glow_texture.fill_from = Vector2(0.5, 0.5)
		_glow_texture.fill_to = Vector2(1.0, 0.5)
		_glow_texture.width = 128
		_glow_texture.height = 128
	var glow := Sprite2D.new()
	glow.texture = _glow_texture
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = material
	glow.position = at + Vector2(0.0, -1.2)
	glow.scale = Vector2(0.035, 0.035)
	glow.z_index = z
	add_child(glow)
	_glows.append({
		"node": glow,
		"base": 0.75 + phase_seed * 0.25,
		"speed": 4.0 + phase_seed * 3.0,
		"phase": phase_seed * TAU,
	})


func _process(delta: float) -> void:
	if _glows.is_empty():
		return
	_time += delta
	for entry in _glows:
		var node: Sprite2D = entry.node
		if is_instance_valid(node):
			node.modulate.a = float(entry.base) * (0.82 + 0.18 * sin(_time * float(entry.speed) + float(entry.phase)))
