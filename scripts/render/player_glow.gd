extends Sprite2D
## Brilho quente que acompanha o jogador (atmosfera — T069). Textura radial
## gerada em código, blend aditivo, desenhado abaixo dos atores (acima do chão).

func _ready() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.72, 0.38, 0.45))
	gradient.set_color(1, Color(1.0, 0.72, 0.38, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	texture = tex
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	self.material = material
