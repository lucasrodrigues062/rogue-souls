extends Node2D
## Props decorativos do tileset pintado (colunas, braseiros, entulho, ossos,
## plantas) posicionados no espaço lógico e projetados em iso. Puramente
## visual: sem colisão, some junto com a sala.

const UNITS_PER_PX := 0.022
const PROPS := [
	{ "tex": "res://assets/props/column_tall.png", "pos": Vector2(-12, -12), "scale": 1.0 },
	{ "tex": "res://assets/props/column_tall.png", "pos": Vector2(13, 12), "scale": 0.9 },
	{ "tex": "res://assets/props/brazier.png", "pos": Vector2(-12, 12), "scale": 1.0 },
	{ "tex": "res://assets/props/brazier_small.png", "pos": Vector2(12, -12), "scale": 1.0 },
	{ "tex": "res://assets/props/rubble_wall.png", "pos": Vector2(0, -14), "scale": 0.85 },
	{ "tex": "res://assets/props/bones.png", "pos": Vector2(5, 9), "scale": 1.0 },
	{ "tex": "res://assets/props/plant.png", "pos": Vector2(-9, 6), "scale": 1.0 },
	{ "tex": "res://assets/props/broken_column.png", "pos": Vector2(9, 2), "scale": 1.0 },
]


func _ready() -> void:
	for entry in PROPS:
		var tex := load(str(entry.tex)) as Texture2D
		if tex == null:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var s := float(entry.get("scale", 1.0)) * UNITS_PER_PX
		sprite.scale = Vector2(s, s)
		sprite.centered = true
		sprite.offset = Vector2(0.0, -float(tex.get_height()) * 0.5)
		var pos: Vector2 = entry.pos
		sprite.position = Iso.project(pos)
		sprite.z_index = int(round((pos.x + pos.y) * 4.0))
		add_child(sprite)
