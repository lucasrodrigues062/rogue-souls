class_name Hurtbox
extends Area2D
## Receives damage; i-frames via `invincible` flag (FR-002).

signal damaged(amount: float, source: Node, element: String)

var invincible: bool = false
var health: HealthComponent = null
var entity: Node = null # combat actor owning this hurtbox


func _ready() -> void:
	if health == null:
		health = _find_health()
	if entity == null:
		entity = get_parent()


## Escala o raio do círculo (ex.: chefe 1.8×). Duplica a shape antes de
## alterar: sub-resources de cena são compartilhadas entre instâncias.
func scale_shape(mult: float) -> void:
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs != null and cs.shape is CircleShape2D:
		var circle := cs.shape.duplicate() as CircleShape2D
		circle.radius *= mult
		cs.shape = circle


func _find_health() -> HealthComponent:
	var node: Node = get_parent()
	while node != null:
		var found := node.get_node_or_null("Health") as HealthComponent
		if found != null:
			return found
		node = node.get_parent()
	return null


## Returns applied damage (0 when invincible/dead). FR-002/V1.
func receive_hit(damage: float, source: Node = null, element: String = "physical") -> float:
	if invincible or health == null or health.is_dead:
		return 0.0
	var incoming := damage
	if entity != null and entity.has_method("absorb_damage"):
		incoming = float(entity.absorb_damage(incoming))
	if entity != null and entity.has_method("modify_incoming_damage"):
		incoming = float(entity.modify_incoming_damage(incoming, element))
	var applied: float = health.take_damage(incoming)
	if applied > 0.0:
		damaged.emit(applied, source, element)
	return applied
