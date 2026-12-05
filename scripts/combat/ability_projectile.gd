class_name AbilityProjectile
extends Node2D
## Projétil declarativo das habilidades de classe. Vive no espaço lógico e
## desenha na posição isométrica projetada (mesma convenção do ActorVisual).

var logical_position: Vector2 = Vector2.ZERO
var direction: Vector2 = Vector2.RIGHT
var speed: float = 14.0
var damage: float = 15.0
var element: String = "physical"
var color: Color = Color(0.8, 0.85, 1.0)
var pierce: int = 1
var bounces: int = 0
var homing: bool = false
var lifetime: float = 2.0
var owner_actor: Node = null

var _hit_ids: Dictionary = {}
var _radius: float = 0.7
var _color: Color = Color(0.8, 0.85, 1.0)


func _ready() -> void:
	z_index = 600
	_color = color
	position = Iso.project(logical_position)


func _process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	if homing:
		var target := _nearest_enemy(_radius + 6.0)
		if target != null:
			var wanted := (target.global_position - logical_position).normalized()
			direction = direction.lerp(wanted, clampf(delta * 6.0, 0.0, 1.0)).normalized()
	logical_position += direction * speed * delta
	position = Iso.project(logical_position)
	_check_hits()
	queue_redraw()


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
			var health := node.get_node_or_null("Health") as HealthComponent
			if health == null or not health.is_dead:
				out.append(node)
	return out


func _check_hits() -> void:
	for enemy in _enemies():
		var id := (enemy as Node).get_instance_id()
		if _hit_ids.has(id):
			continue
		if logical_position.distance_to((enemy as Node2D).global_position) > _radius:
			continue
		_hit_ids[id] = true
		var hurtbox := enemy.get_node_or_null("Hurtbox") as Hurtbox
		if hurtbox != null:
			hurtbox.receive_hit(damage, owner_actor, element)
		if bounces > 0:
			bounces -= 1
			var next := _nearest_enemy(8.0)
			if next != null:
				direction = ((next as Node2D).global_position - logical_position).normalized()
				_hit_ids.erase(next.get_instance_id())
		else:
			pierce -= 1
			if pierce <= 0:
				queue_free()
				return


func _draw() -> void:
	draw_circle(Vector2.ZERO, _radius * 0.34, Color(_color.r, _color.g, _color.b, 0.35))
	draw_circle(Vector2.ZERO, _radius * 0.18, _color)
	draw_circle(Vector2.ZERO, _radius * 0.08, Color(1, 1, 1, 0.9))
