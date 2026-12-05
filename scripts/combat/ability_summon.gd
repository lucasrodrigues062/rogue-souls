class_name AbilitySummon
extends Node2D
## Aliado temporário das habilidades (ex.: esqueletos do Necromante).
## IA simples: segue o inimigo mais próximo e golpeia periodicamente.

var logical_position: Vector2 = Vector2.ZERO
var duration: float = 15.0
var damage: float = 10.0
var health: float = 30.0
var owner_actor: Node = null
var speed: float = 3.2

var _life_left: float = 15.0
var _attack_left: float = 0.0
var _facing: Vector2 = Vector2(0, 1)


func _ready() -> void:
	z_index = 500
	_life_left = duration
	position = Iso.project(logical_position)
	queue_redraw()


func _process(delta: float) -> void:
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()
		return
	var target := _nearest_enemy(12.0)
	if target != null:
		var offset := (target as Node2D).global_position - logical_position
		_facing = offset.normalized() if offset.length_squared() > 0.001 else _facing
		if offset.length() > 1.35:
			logical_position += offset.normalized() * speed * delta
		_attack_left -= delta
		if _attack_left <= 0.0 and offset.length() <= 1.7:
			_attack_left = 0.9
			var hurtbox := target.get_node_or_null("Hurtbox") as Hurtbox
			if hurtbox != null:
				hurtbox.receive_hit(damage, owner_actor, "physical")
			var fx := AbilityFx.new()
			fx.logical_position = (target as Node2D).global_position
			fx.radius = 0.8
			fx.color = Color(0.85, 0.8, 0.65)
			fx.duration = 0.22
			_add_fx(fx)
	position = Iso.project(logical_position)
	queue_redraw()


func _add_fx(fx: Node2D) -> void:
	var parent := get_parent()
	if parent != null:
		parent.add_child(fx)
	else:
		fx.queue_free()


func _nearest_enemy(max_distance: float) -> Node2D:
	var best: Node2D = null
	var best_dist := max_distance
	for enemy in _enemies():
		var dist := logical_position.distance_to((enemy as Node2D).global_position)
		if dist < best_dist:
			best_dist = dist
			best = enemy
	return best


func _enemies() -> Array:
	var out: Array = []
	if get_tree() == null:
		return out
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Node2D and is_instance_valid(node):
			var h := node.get_node_or_null("Health") as HealthComponent
			if h == null or not h.is_dead:
				out.append(node)
	return out


func _draw() -> void:
	# esqueleto estilizado: sombra + ossos claros, espelhado pelo facing
	var flip := -1.0 if Iso.project(_facing).x < 0.0 else 1.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(flip, 1.0))
	draw_circle(Vector2(0.0, 0.0), 0.42, Color(0, 0, 0, 0.25))
	var bone := Color(0.88, 0.86, 0.75)
	draw_line(Vector2(0, -0.1), Vector2(0, -1.2), bone, 0.14)
	draw_circle(Vector2(0, -1.35), 0.18, bone)
	draw_line(Vector2(0, -0.95), Vector2(-0.35, -0.55), bone, 0.09)
	draw_line(Vector2(0, -0.95), Vector2(0.35, -0.55), bone, 0.09)
	draw_line(Vector2(0, -0.1), Vector2(-0.2, 0.35), bone, 0.1)
	draw_line(Vector2(0, -0.1), Vector2(0.2, 0.35), bone, 0.1)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
