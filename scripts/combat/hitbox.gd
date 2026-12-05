class_name Hitbox
extends Area2D
## Deals damage during an active window — research R2 (Area2D, set_deferred,
## one hit per target per swing).

signal hit_landed(target: Node, damage: float)

var damage: float = 10.0
var element: String = "physical"
var source: Node = null
var _hit_targets: Dictionary = {} # target instance_id -> true, cleared per activation


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	set_deferred("monitoring", false)


## Escala o raio do círculo (ex.: chefe 1.8×). Duplica a shape antes de
## alterar: sub-resources de cena são compartilhadas entre instâncias.
func scale_shape(mult: float) -> void:
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs != null and cs.shape is CircleShape2D:
		var circle := cs.shape.duplicate() as CircleShape2D
		circle.radius *= mult
		cs.shape = circle


## Opens the hit window (FR-004: active only during hitbox phase of animation).
func activate() -> void:
	_hit_targets.clear()
	set_deferred("monitoring", true)


func deactivate() -> void:
	set_deferred("monitoring", false)
	_hit_targets.clear()


func _on_area_entered(area: Area2D) -> void:
	if area is Hurtbox:
		var target_id := area.get_instance_id()
		if _hit_targets.has(target_id):
			return # single hit per swing (no per-frame damage)
		_hit_targets[target_id] = true
		var applied: float = area.receive_hit(damage, source, element)
		if applied > 0.0:
			hit_landed.emit(area.get_parent(), applied)
