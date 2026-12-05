class_name EnemyAI
extends CharacterBody2D
## Enemy state machine with telegraphed attacks — FR-005 (windup legível),
## FR-006 (dano alto), research R3: idle → chase → windup → attack → recover.
## Espaço lógico top-down; apresentação isométrica via ActorVisual (R1).

const GROUP := "enemy"

# Cores de estado do visual greybox (o renderer dummy não aceita materiais
# criados em runtime — a conversão 2D trocou materiais por cores de canvas).
const COLOR_TELEGRAPH := Color(1.0, 0.72, 0.2)
const COLOR_PHASE2 := Color(0.8, 0.4, 0.85)
const COLOR_DEAD := Color(0.3, 0.3, 0.32)

@export var enemy_id: String = "ghoul"
@export var size_mult: float = 1.0

@onready var health: HealthComponent = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox
@onready var state: StateMachine = $StateMachine
@onready var visual: ActorVisual = $Visual

var config: Dictionary = {}
var stagger_threshold: float = 25.0
var reward: int = 5

var _windup_left: float = 0.0
var _attack_left: float = 0.0
var _recover_left: float = 0.0
var _stagger_left: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _base_color: Color = Color.WHITE
var _current_phase: int = 1
var _speed_mult: float = 1.0
var _telegraph_mult: float = 1.0
var _damage_mult: float = 1.0

# Status effects das habilidades de classe: status -> { left, data }
var statuses: Dictionary = {}
var _dot_clock: float = 1.0


func _ready() -> void:
	add_to_group(GROUP)
	config = _load_config(enemy_id)
	health.setup(float(config.get("max_health", 60.0)))
	stagger_threshold = float(config.get("stagger_threshold", 25.0))
	reward = int(config.get("reward", 5))
	hitbox.source = self
	hitbox.damage = float(config.get("damage", 30.0))
	hurtbox.entity = self
	hurtbox.health = health
	hurtbox.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	if visual != null:
		_base_color = visual.color
		visual.size_mult = size_mult
		var painted := PaintedSpecs.for_class(enemy_id)
		if not painted.is_empty():
			visual.configure_painted(painted) # arte pintada (inimigos/chefes)
		else:
			visual.configure(SheetRegistry.spec_for(enemy_id))
		visual.bind_health(health) # barra de vida flutuante (T069)
	# hitbox/hurtbox proporcionais ao tamanho (ex.: chefe 1.8×)
	hitbox.scale_shape(size_mult)
	hurtbox.scale_shape(size_mult)
	_register_states()
	state.transition_to(&"idle")


func _register_states() -> void:
	state.register_state(&"idle", {"update": _tick_idle})
	state.register_state(&"chase", {"update": _tick_chase})
	state.register_state(&"windup", {"enter": _enter_windup, "update": _tick_windup, "exit": _exit_windup})
	state.register_state(&"attack", {"enter": _enter_attack, "update": _tick_attack})
	state.register_state(&"recover", {"enter": _enter_recover, "update": _tick_recover})
	state.register_state(&"stagger", {"enter": _enter_stagger, "update": _tick_stagger})
	state.register_state(&"dead", {"enter": _enter_dead})


func _physics_process(delta: float) -> void:
	if health.is_dead:
		return
	_tick_statuses(delta)
	if health.is_dead:
		return
	if _has_control_lock():
		velocity = Vector2.ZERO
		hitbox.deactivate()
		return
	# T053: distance LOD — IA dorme longe do jogador (SC-008: 8+ inimigos 60fps)
	if _distance_to_player() > float(config.get("aggro_range", 10.0)) * 3.0:
		velocity = Vector2.ZERO
		return
	_check_phases()
	state.update(delta)
	velocity += _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, 30.0 * delta)
	move_and_slide()


## Boss multi-phase (FR-007): apply next phase modifiers at HP thresholds.
func _check_phases() -> void:
	var phases: Array = config.get("phases", [])
	if phases.is_empty():
		return
	for i in range(phases.size()):
		var phase: Dictionary = phases[i]
		var threshold := float(phase.get("hp_ratio", 1.0))
		if health.ratio() <= threshold and _current_phase < i + 1:
			_current_phase = i + 1
			_speed_mult = float(phase.get("speed_mult", 1.0))
			_telegraph_mult = float(phase.get("telegraph_mult", 1.0))
			_damage_mult = float(phase.get("damage_mult", 1.0))
			if visual != null:
				visual.color = COLOR_PHASE2


func _player() -> Node:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	var target := players[0]
	if target.has_method("is_invisible") and bool(target.is_invisible()):
		return null
	return target


func _distance_to_player() -> float:
	var player := _player()
	if player == null:
		return INF
	return global_position.distance_to(player.global_position)


func _face_player() -> Vector2:
	var player := _player()
	if player == null:
		return Vector2.ZERO
	var dir: Vector2 = player.global_position - global_position
	if dir.length_squared() > 0.001:
		dir = dir.normalized()
		if visual != null:
			visual.facing = dir
	return dir


# --- state ticks ---

func _tick_idle(_delta: float) -> void:
	velocity = Vector2.ZERO
	if visual != null:
		visual.set_state("idle")
	if _distance_to_player() <= float(config.get("aggro_range", 10.0)):
		state.transition_to(&"chase")


func _tick_chase(delta: float) -> void:
	var player := _player()
	if player == null:
		state.transition_to(&"idle")
		return
	var dist := _distance_to_player()
	if dist > float(config.get("aggro_range", 10.0)) * 2.0:
		state.transition_to(&"idle")
		return
	if _is_feared():
		var away := global_position - (player as Node2D).global_position
		velocity = away.normalized() * float(config.get("speed", 3.5)) * _slow_mult()
		if visual != null:
			visual.set_state("walk")
		return
	if dist <= float(config.get("attack_range", 2.2)):
		state.transition_to(&"windup")
		return
	var dir := _face_player()
	var speed := float(config.get("speed", 3.5)) * _speed_mult * _slow_mult()
	velocity = dir * speed
	if visual != null:
		visual.set_state("walk")


func _enter_windup() -> void:
	velocity = Vector2.ZERO
	_face_player()
	_windup_left = float(config.get("telegraph_ms", 650.0)) / 1000.0 * _telegraph_mult
	if visual != null: # telegraph visual: windup color shift (FR-005)
		visual.color = COLOR_TELEGRAPH
		visual.set_state("windup") # pose: frame 0 do golpe (T068)


func _tick_windup(delta: float) -> void:
	_windup_left -= delta
	if _windup_left <= 0.0:
		state.transition_to(&"attack")


func _exit_windup() -> void:
	if visual != null:
		visual.color = _base_color # restore base color (FR-005 readable)


func _enter_attack() -> void:
	_attack_left = float(config.get("attack_active_ms", 150.0)) / 1000.0
	hitbox.damage = float(config.get("damage", 30.0)) * _damage_mult
	hitbox.activate()
	if visual != null:
		visual.set_state("attack")


func _tick_attack(delta: float) -> void:
	_attack_left -= delta
	if _attack_left <= 0.0:
		hitbox.deactivate()
		state.transition_to(&"recover")


func _enter_recover() -> void:
	_recover_left = float(config.get("recovery_ms", 500.0)) / 1000.0


func _tick_recover(delta: float) -> void:
	_recover_left -= delta
	if _recover_left <= 0.0:
		state.transition_to(&"chase")


func _enter_stagger() -> void:
	hitbox.deactivate()
	_stagger_left = float(config.get("stagger_ms", 400.0)) / 1000.0
	if visual != null:
		visual.set_state("hurt")


func _tick_stagger(delta: float) -> void:
	_stagger_left -= delta
	if _stagger_left <= 0.0:
		state.transition_to(&"chase")


func _enter_dead() -> void:
	hitbox.deactivate()
	set_physics_process(false)
	if visual != null:
		visual.color = COLOR_DEAD
		visual.set_state("death") # corpo desvanece + alma (chama branca)
	await get_tree().create_timer(1.2).timeout
	queue_free()


# --- status effects (habilidades de classe) --------------------------------

func apply_status(status: String, duration: float, data: Dictionary = {}) -> void:
	if status == "" or duration <= 0.0 or health.is_dead:
		return
	var entry: Dictionary = statuses.get(status, {})
	entry["left"] = maxf(float(entry.get("left", 0.0)), duration)
	entry["data"] = data.duplicate(true)
	statuses[status] = entry
	if status == "stun" or status == "freeze" or status == "root":
		velocity = Vector2.ZERO
		hitbox.deactivate()
		if visual != null:
			visual.set_state("hurt", false)


func has_status(status: String) -> bool:
	return statuses.has(status) and float((statuses[status] as Dictionary).get("left", 0.0)) > 0.0


func _has_control_lock() -> bool:
	return has_status("stun") or has_status("freeze") or has_status("root")


func _is_feared() -> bool:
	return has_status("fear")


func _slow_mult() -> float:
	return 0.55 if has_status("slow") else 1.0


func _tick_statuses(delta: float) -> void:
	if statuses.is_empty():
		return
	_dot_clock -= delta
	var dot := 0.0
	for status in statuses.keys():
		var entry: Dictionary = statuses[status]
		entry["left"] = float(entry.get("left", 0.0)) - delta
		if float(entry["left"]) <= 0.0:
			statuses.erase(status)
			continue
		if status == "bleed" or status == "poison":
			dot += float((entry.get("data", {}) as Dictionary).get("tick_damage", 3.0))
	if dot > 0.0 and _dot_clock <= 0.0:
		_dot_clock = 1.0
		health.take_damage(dot)


func modify_incoming_damage(amount: float, _element: String) -> float:
	if has_status("mark"):
		var data: Dictionary = (statuses["mark"] as Dictionary).get("data", {})
		return amount * float(data.get("damage_taken_mult", 1.15))
	return amount


func apply_knockback(direction: Vector2, force: float) -> void:
	if force > 0.0 and direction.length_squared() > 0.001:
		_knockback += direction.normalized() * force


# --- reactions -------------------------------------------------------------

func _on_damaged(amount: float, source: Node, _element: String) -> void:
	var away := Vector2.ZERO
	if source is Node2D:
		away = global_position - (source as Node2D).global_position
		if away.length_squared() > 0.0001:
			_knockback = away.normalized() * minf(2.2, amount * 0.05) / maxf(size_mult, 1.0)
	if visual != null and not health.is_dead:
		visual.set_state("hurt", false) # dano leve: só se nada estiver tocando
		visual.flash_hit(0.08, away) # flash + X no ponto de impacto
	# Stagger interrupts windup/attack when damage is heavy enough (FR-005 feedback)
	if state.is_in_state(&"windup") or state.is_in_state(&"attack"):
		if amount >= stagger_threshold:
			state.transition_to(&"stagger")


func _on_died(_victim: Node) -> void:
	state.transition_to(&"dead")
	var flow := get_tree().current_scene
	if flow != null and flow.has_method("grant_kill_reward"):
		flow.grant_kill_reward(reward)


func _load_config(id: String) -> Dictionary:
	var all: Array = CatalogLoader.load_dir("res://data/enemies")
	for entry in all:
		if str(entry.get("id", "")) == id:
			return entry
	push_warning("EnemyAI: config '%s' not found, using defaults" % id)
	return {}
