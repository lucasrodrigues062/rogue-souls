extends Node
## Atmosfera de sala (T069): escurecimento global (CanvasModulate) + vinheta
## nas bordas (CanvasLayer com shader). Puramente visual — não afeta HUD,
## que vive em CanvasLayers próprios, nem a simulação.

@export var darkness: Color = Color(0.72, 0.7, 0.8)
@export var vignette_strength: float = 0.8

const VIGNETTE_SHADER := """
shader_type canvas_item;
uniform float strength = 0.8;
void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	float d = length(uv * vec2(1.0, 1.15));
	float v = smoothstep(0.32, 0.78, d);
	COLOR = vec4(0.02, 0.02, 0.045, v * strength);
}
"""

var _dim: CanvasModulate = null


func _ready() -> void:
	_dim = CanvasModulate.new()
	_dim.color = darkness
	add_child(_dim)


## Ajusta o escurecimento da sala em runtime (ex.: arena sombria do chefe).
func set_darkness(color: Color) -> void:
	darkness = color
	if _dim != null:
		_dim.color = color
	var layer := CanvasLayer.new()
	layer.layer = 5 # acima do mundo, abaixo do HUD (10)
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = VIGNETTE_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("strength", vignette_strength)
	rect.material = material
	layer.add_child(rect)
