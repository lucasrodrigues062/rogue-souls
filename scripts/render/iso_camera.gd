extends Camera2D
## Câmera isométrica: segue o jogador após projeção iso (research R1) com
## enquadramento "action roguelike" (Iso.CAMERA_ZOOM) e tremor de tela
## (juice — T069).

@export var target_path: NodePath

var _target: Node2D = null
var _shake_left: float = 0.0
var _shake_total: float = 1.0
var _shake_strength: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	zoom = Vector2(Iso.CAMERA_ZOOM, Iso.CAMERA_ZOOM)
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0
	_rng.randomize()
	if target_path != NodePath():
		_target = get_node_or_null(target_path) as Node2D
	if _target == null:
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_target = players[0] as Node2D


## Tremor de tela em unidades de mundo (ex.: 0.15 leve, 0.5 forte).
func add_shake(strength: float, duration: float = 0.25) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_left = maxf(_shake_left, duration)
	_shake_total = maxf(_shake_total, duration)


func _process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	var cam_pos := Iso.project(_target.global_position)
	if _shake_left > 0.0:
		_shake_left -= delta
		var falloff := clampf(_shake_left / maxf(_shake_total, 0.001), 0.0, 1.0)
		var amp := _shake_strength * falloff
		cam_pos += Vector2(_rng.randf_range(-amp, amp), _rng.randf_range(-amp, amp))
		if _shake_left <= 0.0:
			_shake_left = 0.0
			_shake_strength = 0.0
	global_position = cam_pos
