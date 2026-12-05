class_name AbilityZone
extends Node2D
## Zona de efeito contínuo (dano/status por tick) no espaço lógico. Desenha
## o círculo projetado em isométrico para casar com o chão.

var logical_position: Vector2 = Vector2.ZERO
var radius: float = 3.0
var duration: float = 5.0
var tick_interval: float = 1.0
var damage: float = 10.0
var element: String = "physical"
var color: Color = Color(0.8, 0.6, 0.4)
var status: String = ""
var status_duration: float = 1.0
var secondary_status: String = ""
var secondary_duration: float = 0.0
var owner_actor: Node = null

var _tick_left: float = 0.0
var _life_left: float = 0.0
var _color: Color = Color(0.8, 0.6, 0.4)


func _ready() -> void:
	z_index = 420
	_life_left = duration
	_tick_left = 0.05
	_color = color
	position = Iso.project(logical_position)
	queue_redraw()


func _process(delta: float) -> void:
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()
		return
	_tick_left -= delta
	if _tick_left <= 0.0:
		_tick_left = maxf(tick_interval, 0.05)
		_tick()
	queue_redraw()


func _tick() -> void:
	for enemy in _enemies():
		if logical_position.distance_to((enemy as Node2D).global_position) > radius:
			continue
		var hurtbox := enemy.get_node_or_null("Hurtbox") as Hurtbox
		if hurtbox != null and damage > 0.0:
			hurtbox.receive_hit(damage, owner_actor, element)
		if enemy.has_method("apply_status"):
			if status != "":
				enemy.apply_status(status, status_duration, {})
			if secondary_status != "":
				enemy.apply_status(secondary_status, secondary_duration, {})


func _enemies() -> Array:
	var out: Array = []
	if get_tree() == null:
		return out
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Node2D and is_instance_valid(node):
			var health := node.get_node_or_null("Health") as HealthComponent
			if health == null or not health.is_dead:
				out.append(node)
	return out


func _draw() -> void:
	var points := PackedVector2Array()
	var glow := PackedVector2Array()
	for i in range(40):
		var a := TAU * float(i) / 40.0
		var p := Vector2(cos(a), sin(a)) * radius
		points.append(Iso.project(p))
		glow.append(Iso.project(p * 1.06))
	draw_colored_polygon(glow, Color(_color.r, _color.g, _color.b, 0.10))
	draw_colored_polygon(points, Color(_color.r, _color.g, _color.b, 0.20))
	for i in range(points.size()):
		draw_line(points[i], points[(i + 1) % points.size()], Color(_color.r, _color.g, _color.b, 0.55), 0.05)
