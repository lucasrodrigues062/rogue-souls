class_name BattleActor
extends Node2D
## Ator visual da batalha: usa o ActorVisual existente (pintado ou folha) e
## anima ataque/dano/morte com tweens simples.

var unit: BattleUnit = null
var visual: ActorVisual = null
var home_position: Vector2 = Vector2.ZERO
var side: String = "left"


func setup(p_unit: BattleUnit, p_side: String) -> void:
	unit = p_unit
	side = p_side
	home_position = position
	visual = ActorVisual.new()
	visual.name = "Visual"
	visual.radius = 0.72
	visual.height = 1.8
	visual.size_mult = 1.35 if unit.is_boss else 1.0
	visual.color = Color.WHITE
	add_child(visual)
	var painted := PaintedSpecs.for_class(unit.visual_id)
	if not painted.is_empty():
		visual.configure_painted(painted)
		_fit_painted_height(painted)
	else:
		visual.configure(SheetRegistry.spec_for(unit.visual_id))
	visual.facing = Vector2(1, 0) if side == "left" else Vector2(-1, 0)
	visual.set_state("idle")
	z_index = 10 if side == "left" else 5


## Normaliza a altura visual das folhas pintadas (o Andarilho tem canvas bem
## maior que o Paladino). Mantém os pés na origem.
func _fit_painted_height(painted: Dictionary) -> void:
	var height_units := float(painted.get("height_units", 0.0))
	var idle: Dictionary = (painted.get("animations", {}) as Dictionary).get("idle", {})
	var canvas: Array = idle.get("canvas", [256, 256])
	var units_per_px := float(painted.get("units_per_px", 0.0185))
	var current := height_units if height_units > 0.0 \
		else float(canvas[1]) * units_per_px * visual.size_mult
	var desired := 5.2 if unit.is_boss else 4.1
	if current <= 0.01:
		return
	var factor := desired / current
	visual.scale = Vector2(factor, factor)


func play_attack(target_position: Vector2) -> void:
	if visual == null:
		return
	visual.set_state("attack")
	var direction := (target_position - home_position)
	var lunge := home_position + direction.normalized() * 0.9
	var tween := create_tween()
	tween.tween_property(self, "position", lunge, 0.16)
	tween.tween_property(self, "position", home_position, 0.22)
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(self):
		visual.set_state("idle")


func play_skill() -> void:
	if visual == null:
		return
	if PaintedSpecs.has_class(unit.visual_id):
		visual.play_painted("skill_cast")
	else:
		visual.set_state("attack")
	await get_tree().create_timer(0.7).timeout
	if is_instance_valid(self) and visual != null:
		visual.set_state("idle")


func play_hit(direction: Vector2 = Vector2.ZERO) -> void:
	if visual == null:
		return
	visual.flash_hit(0.2, direction)
	var tween := create_tween()
	tween.tween_property(self, "position", home_position + direction.normalized() * 0.22, 0.05)
	tween.tween_property(self, "position", home_position, 0.12)


func play_heal() -> void:
	if visual == null:
		return
	var tween := create_tween()
	tween.tween_property(visual, "modulate", Color(0.6, 1.0, 0.7), 0.15)
	tween.tween_property(visual, "modulate", Color.WHITE, 0.35)


func play_death() -> void:
	if visual == null:
		return
	visual.set_state("death")
	await get_tree().create_timer(1.15).timeout
	if is_instance_valid(self):
		visible = false
