class_name AbilityExecutor
extends RefCounted
## Executa as primitivas declarativas das habilidades de classe
## (data/character/classes.json). Nenhum comportamento é hardcoded por classe.

const ProjectileScript := preload("res://scripts/combat/ability_projectile.gd")
const ZoneScript := preload("res://scripts/combat/ability_zone.gd")
const SummonScript := preload("res://scripts/combat/ability_summon.gd")
const FxScript := preload("res://scripts/combat/ability_fx.gd")

const ELEMENT_COLORS := {
	"physical": Color(0.92, 0.86, 0.7),
	"magico": Color(0.55, 0.72, 1.0),
	"sagrado": Color(1.0, 0.9, 0.45),
	"fogo": Color(1.0, 0.45, 0.2),
	"raio": Color(0.6, 0.85, 1.0),
	"gelo": Color(0.55, 0.9, 1.0),
	"sombra": Color(0.6, 0.35, 0.9),
	"sangramento": Color(0.85, 0.15, 0.2),
}

var player: Node2D = null


func _init(p_player: Node2D = null) -> void:
	player = p_player


## Executa todas as primitivas da habilidade. `aim` é o ponto lógico alvo e
## `direction` a direção normalizada usada por cones/projéteis.
func execute(ability: Dictionary, aim: Vector2, direction: Vector2) -> void:
	if player == null or not is_instance_valid(player):
		return
	var dir := direction.normalized() if direction.length_squared() > 0.001 else Vector2(0, 1)
	for primitive in ability.get("primitives", []):
		if primitive is Dictionary:
			_run(str(primitive.get("type", "")), primitive.get("params", {}), aim, dir)


func _enemies() -> Array:
	var out: Array = []
	if player == null or player.get_tree() == null:
		return out
	for node in player.get_tree().get_nodes_in_group("enemy"):
		if node is Node2D and is_instance_valid(node) and not _is_dead(node):
			out.append(node)
	return out


func _is_dead(node: Node) -> bool:
	var health := node.get_node_or_null("Health") as HealthComponent
	return health != null and health.is_dead


func _hurtbox(node: Node) -> Hurtbox:
	return node.get_node_or_null("Hurtbox") as Hurtbox


func _nearest_enemy(from: Vector2, max_distance: float = INF) -> Node2D:
	var best: Node2D = null
	var best_dist := max_distance
	for enemy in _enemies():
		var dist := from.distance_to((enemy as Node2D).global_position)
		if dist < best_dist:
			best_dist = dist
			best = enemy
	return best


func _hit(enemy: Node, damage: float, element: String) -> void:
	var hurtbox := _hurtbox(enemy)
	if hurtbox != null:
		hurtbox.receive_hit(damage, player, element)


func _in_shape(enemy: Node2D, origin: Vector2, shape: String, radius: float,
		angle_deg: float, direction: Vector2) -> bool:
	var offset := enemy.global_position - origin
	var dist := offset.length()
	if dist > radius:
		return false
	if shape == "circle":
		return true
	if dist < 0.001:
		return true
	var cos_angle := direction.normalized().dot(offset / dist)
	return cos_angle >= cos(deg_to_rad(angle_deg * 0.5))


func _run(type: String, params: Dictionary, aim: Vector2, direction: Vector2) -> void:
	match type:
		"damage_area":
			_damage_area(params, aim, direction)
		"status":
			_status(params, aim, direction)
		"projectile":
			_projectile(params, direction)
		"dash":
			_dash(params, direction)
		"teleport":
			_teleport(params, aim, direction)
		"shield":
			_shield(params)
		"heal":
			_heal(params)
		"buff":
			_buff(params)
		"taunt":
			_taunt(params)
		"summon":
			_summon(params)
		"zone":
			_zone(params, aim)
		"mark":
			_mark(params, aim, direction)
		"invisibility":
			_invisibility(params)
		"trap":
			_trap(params, aim)
		_:
			push_warning("AbilityExecutor: primitiva desconhecida %s" % type)


# --- primitivas -------------------------------------------------------------

func _damage_area(params: Dictionary, aim: Vector2, direction: Vector2) -> void:
	var shape := str(params.get("shape", "circle"))
	var radius := float(params.get("radius", 2.0))
	var angle := float(params.get("angle", 90.0))
	var damage := float(params.get("damage", 10.0))
	var element := str(params.get("element", "physical"))
	var origin := aim if bool(params.get("at_aim", false)) else player.global_position
	for enemy in _enemies():
		if _in_shape(enemy as Node2D, origin, shape, radius, angle, direction):
			_hit(enemy, damage, element)
			if enemy.has_method("apply_knockback"):
				enemy.apply_knockback(direction, float(params.get("knockback", 0.0)))
	_spawn_fx(origin, shape, radius, angle, direction, ELEMENT_COLORS.get(element, Color.WHITE))


func _status(params: Dictionary, aim: Vector2, direction: Vector2) -> void:
	var status := str(params.get("status", "stun"))
	var duration := float(params.get("duration", 1.0))
	var targets: Array = []
	if bool(params.get("target", false)):
		var nearest := _nearest_enemy(player.global_position, float(params.get("radius", 12.0)))
		if nearest != null:
			targets.append(nearest)
	else:
		var radius := float(params.get("radius", 3.0))
		var shape := str(params.get("shape", "circle"))
		var angle := float(params.get("angle", 90.0))
		var origin := aim if bool(params.get("at_aim", false)) else player.global_position
		for enemy in _enemies():
			if _in_shape(enemy as Node2D, origin, shape, radius, angle, direction):
				targets.append(enemy)
	for enemy in targets:
		if enemy.has_method("apply_status"):
			enemy.apply_status(status, duration, params)


func _projectile(params: Dictionary, direction: Vector2) -> void:
	var count := maxi(int(params.get("count", 1)), 1)
	var spread := float(params.get("spread", 12.0 if count > 1 else 0.0))
	for i in range(count):
		var t := 0.5 if count == 1 else float(i) / float(count - 1)
		var offset := deg_to_rad(lerpf(-spread, spread, t))
		var projectile := ProjectileScript.new()
		projectile.direction = direction.rotated(offset)
		projectile.speed = float(params.get("speed", 14.0))
		projectile.damage = float(params.get("damage", 15.0))
		projectile.element = str(params.get("element", "physical"))
		projectile.color = ELEMENT_COLORS.get(projectile.element, Color.WHITE)
		projectile.pierce = int(params.get("pierce", 1))
		projectile.bounces = int(params.get("bounce", 0))
		projectile.homing = bool(params.get("homing", false))
		projectile.lifetime = float(params.get("lifetime", 2.0))
		projectile.logical_position = player.global_position
		projectile.owner_actor = player
		_add_world_node(projectile)


func _dash(params: Dictionary, direction: Vector2) -> void:
	var distance := float(params.get("distance", 3.0))
	var invuln := float(params.get("invuln", 0.0))
	if invuln > 0.0 and player.has_method("make_invulnerable"):
		player.make_invulnerable(invuln)
	if player is CharacterBody2D:
		(player as CharacterBody2D).move_and_collide(direction * distance)
	else:
		player.global_position += direction * distance
	if float(params.get("damage", 0.0)) > 0.0:
		for enemy in _enemies():
			if (enemy as Node2D).global_position.distance_to(player.global_position) <= 1.8:
				_hit(enemy, float(params["damage"]), str(params.get("element", "physical")))
	_spawn_fx(player.global_position, "circle", 1.8, 0.0, direction, Color(0.9, 0.85, 0.65))
	player.velocity = Vector2.ZERO


func _teleport(params: Dictionary, aim: Vector2, direction: Vector2) -> void:
	var distance := float(params.get("distance", 4.0))
	var offset := aim - player.global_position
	if offset.length_squared() < 0.01:
		offset = direction * distance
	offset = offset.limit_length(distance)
	player.global_position += offset
	_spawn_fx(player.global_position, "circle", 1.4, 0.0, direction, Color(0.7, 0.6, 1.0))


func _shield(params: Dictionary) -> void:
	if not player.has_method("grant_shield"):
		return
	var amount := float(params.get("amount", 0.0))
	if params.has("percent_max_health"):
		amount += player.health.max_health * float(params["percent_max_health"])
	if params.has("percent_max_mana") and player.mana != null:
		amount += player.mana.max_mana * float(params["percent_max_mana"])
	player.grant_shield(amount, float(params.get("duration", 5.0)))


func _heal(params: Dictionary) -> void:
	if not player.has_method("heal_amount"):
		return
	var amount := float(params.get("amount", 0.0))
	if params.has("percent_max"):
		amount += player.health.max_health * float(params["percent_max"])
	player.heal_amount(amount)


func _buff(params: Dictionary) -> void:
	if player.has_method("apply_buff"):
		player.apply_buff(params, float(params.get("duration", 5.0)))


func _taunt(params: Dictionary) -> void:
	var radius := float(params.get("radius", 4.0))
	var duration := float(params.get("duration", 3.0))
	for enemy in _enemies():
		if (enemy as Node2D).global_position.distance_to(player.global_position) <= radius:
			if enemy.has_method("apply_status"):
				enemy.apply_status("taunt", duration, {})
	_spawn_fx(player.global_position, "circle", radius, 0.0, Vector2.ZERO, Color(1.0, 0.7, 0.35))


func _summon(params: Dictionary) -> void:
	var count := maxi(int(params.get("count", 1)), 1)
	for i in range(count):
		var angle := TAU * float(i) / float(count)
		var summon := SummonScript.new()
		summon.logical_position = player.global_position + Vector2(cos(angle), sin(angle)) * 1.1
		summon.duration = float(params.get("duration", 15.0))
		summon.damage = float(params.get("damage", 10.0))
		summon.health = float(params.get("health", 30.0))
		summon.owner_actor = player
		_add_world_node(summon)


func _zone(params: Dictionary, aim: Vector2) -> void:
	var zone := ZoneScript.new()
	zone.logical_position = aim if bool(params.get("at_aim", false)) else player.global_position
	zone.radius = float(params.get("radius", 3.0))
	zone.duration = float(params.get("duration", 5.0))
	zone.tick_interval = float(params.get("tick_interval", 1.0))
	zone.damage = float(params.get("damage", 10.0))
	zone.element = str(params.get("element", "physical"))
	zone.color = ELEMENT_COLORS.get(zone.element, Color.WHITE)
	zone.status = str(params.get("status", ""))
	zone.status_duration = float(params.get("status_duration", 1.0))
	zone.owner_actor = player
	_add_world_node(zone)


func _mark(params: Dictionary, aim: Vector2, direction: Vector2) -> void:
	var targets: Array = []
	if bool(params.get("target", false)):
		var nearest := _nearest_enemy(aim if aim.distance_to(player.global_position) > 0.1 else player.global_position, 14.0)
		if nearest != null:
			targets.append(nearest)
	else:
		var radius := float(params.get("radius", 3.0))
		for enemy in _enemies():
			if (enemy as Node2D).global_position.distance_to(aim) <= radius:
				targets.append(enemy)
	for enemy in targets:
		if enemy.has_method("apply_status"):
			enemy.apply_status("mark", float(params.get("duration", 5.0)), params)
	_spawn_fx(aim, "circle", 1.2, 0.0, direction, Color(0.7, 0.3, 1.0))


func _invisibility(params: Dictionary) -> void:
	if player.has_method("set_invisible"):
		player.set_invisible(float(params.get("duration", 3.0)),
			float(params.get("move_speed_mult", 1.0)))


func _trap(params: Dictionary, aim: Vector2) -> void:
	# Armadilha persistente: zona que reaplica raiz/sangramento enquanto o
	# inimigo permanece dentro (simulação fiel ao comportamento descrito).
	var zone := ZoneScript.new()
	zone.logical_position = aim
	zone.radius = float(params.get("radius", 2.0))
	zone.duration = 8.0
	zone.tick_interval = 0.4
	zone.damage = float(params.get("damage", 5.0))
	zone.element = "physical"
	zone.color = Color(0.5, 0.8, 0.4)
	zone.status = "root"
	zone.status_duration = 0.55
	zone.secondary_status = "bleed"
	zone.secondary_duration = float(params.get("bleed_duration", 3.0))
	zone.owner_actor = player
	_add_world_node(zone)
	_spawn_fx(aim, "circle", float(params.get("radius", 2.0)), 0.0, Vector2.ZERO, Color(0.5, 0.8, 0.4))


func _spawn_fx(origin: Vector2, shape: String, radius: float, angle: float,
		direction: Vector2, color: Color) -> void:
	var fx := FxScript.new()
	fx.logical_position = origin
	fx.shape = shape
	fx.radius = maxf(radius, 0.6)
	fx.angle = angle
	fx.direction = direction
	fx.color = color
	_add_world_node(fx)


func _add_world_node(node: Node2D) -> void:
	var parent := player.get_parent() if player != null else null
	if parent == null:
		node.queue_free()
		return
	parent.add_child(node)
