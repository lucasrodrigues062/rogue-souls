class_name PlayerController
extends CharacterBody2D
## Player actor: movement, stamina, dodge i-frames, block/guard break, combos,
## limited healing flask (FR-001..006, FR-023). Espaço lógico top-down;
## apresentação isométrica via ActorVisual (research R1).

signal player_died
signal flask_used(remaining: int)
signal class_changed(class_id: String)

const GROUP := "player"
const THRUST_WEAPONS := ["staff_spark"] # armas com animação de estocada (T068)

@export var move_speed: float = 5.5
@export var flask_max: int = 3
@export var flask_heal: float = 40.0

@onready var health: HealthComponent = $Health
@onready var stamina: StaminaComponent = $Stamina
@onready var mana: ManaComponent = get_node_or_null("Mana") as ManaComponent
@onready var dodge: DodgeComponent = $Dodge
@onready var block: BlockComponent = $Block
@onready var attacks: AttackSystem = $Attacks
@onready var abilities: AbilitySystem = $Abilities
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox
@onready var visual: ActorVisual = $Visual

var flask_charges: int = 3
var stats: PlayerStats = PlayerStats.new()
var build_modifiers: Dictionary = {} # populated by US3 effect pipeline (T042)
var class_id: String = "" # classe derivada do plano (visual/HUD)

var shield_hp: float = 0.0
var _shield_left: float = 0.0
var _invuln_left: float = 0.0
var _invisible_left: float = 0.0
var _invis_speed_mult: float = 1.0
var _buffs: Array = [] # [{ params: Dictionary, left: float }]
var _click_target: Vector2 = Vector2.ZERO
var _click_move_active: bool = false
var _using_mouse: bool = true

var _camera: Camera2D = null
var _ghost_left: float = 0.0
var _ghost_t: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	# wiring (components are plain nodes; cross-reference here)
	dodge.stamina = stamina
	dodge.hurtbox = hurtbox
	block.stamina = stamina
	attacks.stamina = stamina
	attacks.hitbox = hitbox
	hitbox.source = self
	hurtbox.entity = self
	hurtbox.health = health
	health.setup(stats.get_stat("max_health"))
	stamina.setup(stats.get_stat("stamina"), 30.0, 0.55)
	if mana != null:
		mana.setup(stats.get_stat("max_mana"))
	move_speed = stats.get_stat("move_speed")
	flask_charges = flask_max
	health.died.connect(_on_died)
	hitbox.hit_landed.connect(_on_hit_landed)
	if visual != null: # sprite do jogador + reações visuais (T068)
		visual.configure(SheetRegistry.spec_for("player"))
		hurtbox.damaged.connect(_on_hurtbox_damaged)
		attacks.attack_started.connect(_on_attack_started)
	_camera = get_parent().get_node_or_null("Camera") as Camera2D
	dodge.dodged.connect(_on_dodged)
	if abilities != null:
		abilities.configure(self, stamina, mana)


## T042: aplica build (nós desbloqueados) + efeitos de run do plano de
## personagem (limiares/classe) aos stats de combate.
func apply_build(catalog: SkillCatalog, unlocked: Dictionary, run_effects: Array = []) -> void:
	stats.rebuild(catalog, unlocked, run_effects)
	var old_ratio: float = health.ratio()
	health.setup(stats.get_stat("max_health"))
	health.health = health.max_health * old_ratio # preserva fração atual
	health.health_changed.emit(health.health, health.max_health)
	stamina.setup(stats.get_stat("stamina"), 30.0, 0.55)
	if mana != null:
		var old_mana_ratio: float = mana.mana / maxf(mana.max_mana, 0.01)
		mana.setup(stats.get_stat("max_mana"))
		mana.mana = mana.max_mana * old_mana_ratio
		mana.mana_changed.emit(mana.mana, mana.max_mana)
	move_speed = stats.get_stat("move_speed")
	attacks.damage_mult = stats.get_stat("damage") / maxf(stats.base["damage"], 0.01)
	attacks.element_bonus = stats.element_bonus("fogo") + stats.element_bonus("raio") \
		+ stats.element_bonus("gelo") + stats.element_bonus("sombra") \
		+ stats.element_bonus("sagrado") + stats.element_bonus("sangramento")
	build_modifiers = stats.pipeline.stat_mults.duplicate()


## Aplica o visual da classe derivada: modo pintado (estilo Hades) quando
## houver folha extraída para a classe; senão mantém o sprite atual.
func apply_class_kit(p_class_id: String) -> void:
	class_id = p_class_id
	if abilities != null:
		abilities.set_class(class_id)
	if visual == null:
		return
	var painted := PaintedSpecs.for_class(IconCatalog.art_class(p_class_id))
	if not painted.is_empty():
		visual.configure_painted(painted)
	else:
		visual.configure(SheetRegistry.spec_for("player"))
	class_changed.emit(class_id)


func _physics_process(delta: float) -> void:
	if health.is_dead:
		return
	dodge.update(delta)
	block.update(delta)
	attacks.update(delta)
	stamina.regen(delta)
	if mana != null:
		mana.regen(delta)
	_tick_ability_timers(delta)
	_handle_actions()
	_handle_movement(delta)
	_update_feel(delta)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_using_mouse = true
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_using_mouse = false


func _handle_actions() -> void:
	# Dodge (FR-002)
	if Input.is_action_just_pressed("dodge"):
		var dir := _logical_direction()
		if dir == Vector2.ZERO:
			dir = _aim_direction()
		dodge.try_dodge(dir)
	# Block (FR-003): held, disabled while attacking/dodging
	if Input.is_action_pressed("block") and not attacks.is_attacking and not dodge.is_dodging:
		block.start_block()
	else:
		block.stop_block()
	# Attacks (FR-004): clique esquerdo (LoL) ou J/gamepad
	if Input.is_action_just_pressed("attack_light"):
		_face_aim()
		attacks.aim_direction = _aim_direction()
		attacks.try_attack("light")
	if Input.is_action_just_pressed("attack_heavy"):
		_face_aim()
		attacks.aim_direction = _aim_direction()
		attacks.try_attack("heavy")
	# Habilidades de classe: Q/W/E/R (feature 003)
	if abilities != null and not abilities.kit.is_empty():
		for slot in [1, 2, 3, "ultimate"]:
			var action := str(AbilitySystem.SLOT_ACTIONS[slot])
			if Input.is_action_just_pressed(action):
				_face_aim()
				abilities.try_cast(slot, _aim_point(), _aim_direction())
	# Limited healing (FR-006)
	if Input.is_action_just_pressed("use_flask"):
		use_flask()


func use_flask() -> void:
	if flask_charges <= 0 or health.is_dead:
		return
	if health.health >= health.max_health:
		return
	flask_charges -= 1
	health.heal(flask_heal)
	flask_used.emit(flask_charges)


func _handle_movement(delta: float) -> void:
	var direction := _movement_direction()
	if dodge.is_dodging:
		velocity = dodge.dodge_direction() * dodge.dodge_speed
	elif attacks.is_attacking:
		velocity = velocity.move_toward(Vector2.ZERO, 30.0 * delta)
	else:
		velocity = direction * _move_speed_now()
		if direction.length_squared() > 0.01:
			_facing = direction
			if visual != null:
				visual.facing = direction
	move_and_slide()
	if visual != null:
		visual.set_state("walk" if velocity.length_squared() > 1.0 else "idle")


## Direção de movimento: WASD/analógico têm prioridade; senão o destino do
## clique direito (estilo LoL) continua valendo até chegar.
func _movement_direction() -> Vector2:
	var keyboard := _logical_direction()
	if keyboard != Vector2.ZERO:
		_click_move_active = false
		return keyboard
	if Input.is_action_pressed("move_to"):
		_click_target = _mouse_logical()
		_click_move_active = true
		if Input.is_action_just_pressed("move_to"):
			_spawn_move_marker(_click_target)
	if _click_move_active:
		var offset := _click_target - global_position
		if offset.length() <= 0.18:
			_click_move_active = false
			return Vector2.ZERO
		return offset.normalized()
	return Vector2.ZERO


func _mouse_logical() -> Vector2:
	return Iso.unproject(get_global_mouse_position())


func _spawn_move_marker(target: Vector2) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := AbilityFx.new()
	fx.logical_position = target
	fx.radius = 0.7
	fx.color = Color(0.45, 1.0, 0.55)
	fx.duration = 0.28
	parent.add_child(fx)


## Direção de mira para ataques/habilidades: mouse no PC, facing no gamepad.
func _aim_direction() -> Vector2:
	if _using_mouse:
		var offset := _mouse_logical() - global_position
		if offset.length_squared() > 0.0001:
			return offset.normalized()
	return _facing


## Ponto lógico alvo (armadilhas/zonas). No gamepad projeta à frente.
func _aim_point() -> Vector2:
	if _using_mouse:
		return _mouse_logical()
	return global_position + _facing_vector() * 5.0


func _face_aim() -> void:
	var dir := _aim_direction()
	if dir.length_squared() > 0.0001:
		_facing = dir
		if visual != null:
			visual.facing = dir


func _move_speed_now() -> float:
	var speed := move_speed
	for buff in _buffs:
		speed *= float((buff as Dictionary).get("params", {}).get("move_speed_mult", 1.0))
	if _invisible_left > 0.0:
		speed *= _invis_speed_mult
	return speed


func _tick_ability_timers(delta: float) -> void:
	if _invuln_left > 0.0:
		_invuln_left = maxf(_invuln_left - delta, 0.0)
		hurtbox.invincible = true
	if _shield_left > 0.0:
		_shield_left = maxf(_shield_left - delta, 0.0)
		if _shield_left <= 0.0:
			shield_hp = 0.0
	if _invisible_left > 0.0:
		_invisible_left = maxf(_invisible_left - delta, 0.0)
		if _invisible_left <= 0.0:
			_invis_speed_mult = 1.0
	if not _buffs.is_empty():
		var alive: Array = []
		for buff in _buffs:
			var entry: Dictionary = buff
			entry["left"] = float(entry.get("left", 0.0)) - delta
			if float(entry["left"]) > 0.0:
				alive.append(entry)
		_buffs = alive
	_refresh_attack_buffs()


func _refresh_attack_buffs() -> void:
	var speed_mult := 1.0
	var damage_mult := 1.0
	for buff in _buffs:
		var params: Dictionary = (buff as Dictionary).get("params", {})
		speed_mult *= float(params.get("attack_speed_mult", 1.0))
		damage_mult *= float(params.get("damage_mult", 1.0))
	if attacks != null:
		attacks.attack_speed_mult = speed_mult
		attacks.extra_damage_mult = damage_mult


# --- API usada pelo AbilityExecutor -----------------------------------------

func grant_shield(amount: float, duration: float) -> void:
	if amount <= 0.0:
		return
	shield_hp += amount
	_shield_left = maxf(_shield_left, duration)


## Absorve dano no escudo antes da vida (Hurtbox.receive_hit).
func absorb_damage(amount: float) -> float:
	if shield_hp <= 0.0:
		return amount
	var absorbed := minf(shield_hp, amount)
	shield_hp -= absorbed
	if shield_hp <= 0.0:
		_shield_left = 0.0
	return amount - absorbed


func heal_amount(amount: float) -> void:
	if amount > 0.0 and not health.is_dead:
		health.heal(amount)


func apply_buff(params: Dictionary, duration: float) -> void:
	_buffs.append({"params": params.duplicate(true), "left": maxf(duration, 0.0)})
	_refresh_attack_buffs()


func set_invisible(duration: float, move_speed_mult: float = 1.0) -> void:
	_invisible_left = maxf(duration, 0.0)
	_invis_speed_mult = maxf(move_speed_mult, 1.0)


func is_invisible() -> bool:
	return _invisible_left > 0.0


func make_invulnerable(duration: float) -> void:
	_invuln_left = maxf(_invuln_left, duration)
	hurtbox.invincible = true


func modify_incoming_damage(amount: float, _element: String) -> float:
	return amount


var _facing: Vector2 = Vector2(0, 1)


func _facing_vector() -> Vector2:
	return _facing


func _input_direction() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


## Direção lógica: o input é de tela e é des-projetado para o espaço de
## simulação (empurrar "cima" move o ator para cima na tela — research R1).
func _logical_direction() -> Vector2:
	var screen := _input_direction()
	if screen.length_squared() < 0.0001:
		return Vector2.ZERO
	return Iso.unproject(screen).normalized()


func _on_hit_landed(_target: Node, damage: float) -> void:
	# juice (T069): hitstop curto + tremor leve; ganchos de US3 entram aqui
	_hitstop(0.045 + minf(damage / 900.0, 0.05))
	if _camera != null and _camera.has_method("add_shake"):
		_camera.add_shake(0.12 + minf(damage / 500.0, 0.16), 0.2)


func _on_attack_started(_kind: String, _index: int) -> void:
	# animação de golpe (T068): estocada para armas da lista, senão corte
	if visual == null:
		return
	visual.set_attack_alt(attacks.current_weapon_id in THRUST_WEAPONS)
	visual.set_state("attack")


func _on_hurtbox_damaged(_amount: float, source: Node, _element: String) -> void:
	if health.is_dead:
		return
	if visual != null:
		var hit_dir := Vector2.ZERO
		if source is Node2D:
			hit_dir = global_position - (source as Node2D).global_position
		visual.set_state("hurt")
		visual.flash_hit(0.1, hit_dir)
	if _camera != null and _camera.has_method("add_shake"):
		_camera.add_shake(0.3, 0.3)


func _on_dodged(_direction: Vector2) -> void:
	_ghost_left = dodge.dodge_duration
	_ghost_t = 0.07
	if visual != null:
		visual.spawn_afterimage(0.35)


## Feedback contínuo de esquiva: i-frames piscando + rastro de afterimages.
func _update_feel(delta: float) -> void:
	if visual == null:
		return
	visual.set_iframes(dodge.is_dodging and dodge.has_iframes())
	if _ghost_left > 0.0:
		_ghost_left -= delta
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = 0.07
			visual.spawn_afterimage(0.3)


## Hitstop: desacelera o tempo por instantes no acerto (game feel — T069).
func _hitstop(duration: float) -> void:
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0 # nunca deixa o tempo congelado ao trocar de sala


func _on_died(_victim: Node) -> void:
	block.stop_block()
	remove_from_group(GROUP) # enemies/HUD stop targeting the corpse
	if visual != null:
		visual.color = Color(0.3, 0.3, 0.32) # mesma convenção de morte (T068)
		visual.set_state("death")
	if _camera != null and _camera.has_method("add_shake"):
		_camera.add_shake(0.5, 0.45)
	player_died.emit() # GameFlow listens via the room wiring (no double-handling)
