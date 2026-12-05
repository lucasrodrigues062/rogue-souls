extends Node2D
## A run room: spawns enemies by room type, opens exit when cleared
## (FR-009/FR-010 integration; FR-017 completion handled by GameFlow).
## Nó raiz em 2D (espaço lógico); visual isométrico via Floor/Camera (R1).

signal cleared

const ENEMY_SCENE := "res://scenes/enemies/enemy.tscn"
const BOSS_SCENE := "res://scenes/enemies/boss.tscn"
## Ondas do coliseu (até a gameplay evoluir): comuns → elite → chefe.
const ARENA_WAVES := [
	{ "label": "ONDA 1", "count": 3, "pool": ["ghoul", "hound"] },
	{ "label": "ONDA 2", "count": 4, "pool": ["ghoul", "hound", "brute"] },
	{ "label": "O CAVALEIRO VAZIO", "boss": true, "adds": 2 },
]
const ARENA_RADIUS := 14.2
const ARENA_WAVE_DELAY := 1.3
const ARENA_BETWEEN_WAVES := 0.9

var room_index: int = -1
var room_type: String = "combate"
var room_variant: int = 0
var enemy_pool: Array = []
var is_cleared: bool = false

var _alive: int = 0
var _arena_wave: int = 0
var _arena_wave_active: bool = false

@onready var spawns: Node2D = $Spawns
@onready var exit_label: Label = $ExitLayer/ExitLabel
@onready var props: Node2D = get_node_or_null("Props")
@onready var coliseum: Node2D = get_node_or_null("Coliseum") as Node2D
@onready var wave_label: Label = get_node_or_null("WaveLayer/WaveLabel") as Label


func setup(index: int, type: String, variant: int, pool: Array) -> void:
	room_index = index
	room_type = type
	room_variant = variant
	enemy_pool = pool


func _ready() -> void:
	if props != null and props.has_method("setup"):
		props.setup(room_type, room_variant)
	# Atmosfera: arena do chefe mais escura (arena sombria da primeira fase)
	var atmo := get_node_or_null("Atmosphere")
	if atmo != null and atmo.has_method("set_darkness"):
		if room_type == "chefe":
			atmo.set_darkness(Color(0.42, 0.4, 0.52))
		elif room_type == "arena":
			atmo.set_darkness(Color(0.9, 0.78, 0.64)) # coliseu: luz quente de tocha
		else:
			atmo.set_darkness(Color(0.62, 0.6, 0.72))
	exit_label.visible = false
	match room_type:
		"arena":
			_setup_arena()
		"chefe":
			_spawn(BOSS_SCENE, _boss_id(), Vector2(0, -8))
		"combate":
			_spawn_group(2 + (room_variant % 3)) # 2-4 enemies (rooms.json min/max)
		"elite":
			_spawn(ENEMY_SCENE, "brute", Vector2(0, -8))
			_spawn_group(2, ["hound", "ghoul"])
		_:
			pass # entrada/recompensa: sem combate — saída liberada (FR-009)
	if room_type != "arena" and _alive <= 0:
		# deferred so GameFlow can connect `cleared` before it fires
		call_deferred("_clear")


func _spawn_group(count: int, pool: Array = []) -> void:
	var source: Array = pool if not pool.is_empty() else enemy_pool
	if source.is_empty():
		source = ["ghoul"]
	for i in range(count):
		var id: String = source[randi() % source.size()]
		var angle := TAU * float(i) / float(maxi(count, 1)) + randf() * 0.4
		var pos := Vector2(cos(angle) * 8.0, sin(angle) * 8.0)
		_spawn(ENEMY_SCENE, id, pos)


func _spawn(scene_path: String, id: String, pos: Vector2) -> void:
	var path := scene_path
	if path == "ENEMY":
		path = ENEMY_SCENE
	var scene: PackedScene = load(path)
	if scene == null:
		push_error("Room: cannot load %s" % path)
		return
	var enemy: Node = scene.instantiate()
	if enemy.has_method("set") and "enemy_id" in enemy:
		enemy.enemy_id = id
	enemy.position = pos
	var health := enemy.get_node("Health") as HealthComponent
	health.died.connect(_on_enemy_died)
	alive_add()
	spawns.add_child(enemy)
	if path == BOSS_SCENE:
		enemy.add_to_group("boss")
		var hud := get_node_or_null("HUD")
		if hud != null and hud.has_method("bind_boss_to"):
			hud.call_deferred("bind_boss_to", enemy)


func _boss_id() -> String:
	var data: Variant = CatalogLoader.load_json_file("res://data/rooms/rooms.json")
	if data is Dictionary:
		var configs: Dictionary = (data as Dictionary).get("room_configs", {})
		var key := "arena" if room_type == "arena" else "chefe"
		var boss := str(configs.get(key, {}).get("boss", ""))
		if boss != "":
			return boss
	return "cavaleiro_vazio"


func alive_add() -> void:
	_alive += 1


func _on_enemy_died(_victim: Node) -> void:
	_alive -= 1
	if _alive > 0 or is_cleared:
		return
	if room_type == "arena" and _arena_wave_active:
		_arena_wave_active = false
		_heal_between_waves()
		await get_tree().create_timer(ARENA_BETWEEN_WAVES).timeout
		if not is_cleared:
			_start_arena_wave()
		return
	_clear()


# --- coliseu (arena única) --------------------------------------------------

func _setup_arena() -> void:
	if coliseum != null:
		coliseum.visible = true
	var floor_visual := get_node_or_null("Floor")
	if floor_visual != null:
		floor_visual.visible = false
	var player := get_node_or_null("Player")
	if player != null:
		player.position = Vector2(0, 2) # centro da arena (câmera enquadra o coliseu)
	_build_arena_walls()
	_start_arena_wave()


## Cerca elíptica invisível (a arena visual é redonda; as paredes da cena são
## quadradas). Segmentos finos aproximam o círculo lógico.
func _build_arena_walls() -> void:
	var walls := get_node_or_null("Walls")
	if walls == null:
		return
	const SEGMENTS := 28
	for i in range(SEGMENTS):
		var a0 := TAU * float(i) / float(SEGMENTS)
		var a1 := TAU * float(i + 1) / float(SEGMENTS)
		var p0 := Vector2(cos(a0), sin(a0)) * ARENA_RADIUS
		var p1 := Vector2(cos(a1), sin(a1)) * ARENA_RADIUS
		var body := StaticBody2D.new()
		body.position = (p0 + p1) * 0.5
		body.rotation = (p1 - p0).angle()
		body.collision_layer = 1
		body.collision_mask = 1
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2((p1 - p0).length() + 0.35, 0.8)
		shape.shape = rect
		body.add_child(shape)
		walls.add_child(body)


func _start_arena_wave() -> void:
	if is_cleared or not is_inside_tree():
		return
	if _arena_wave >= ARENA_WAVES.size():
		_clear()
		return
	var wave: Dictionary = ARENA_WAVES[_arena_wave]
	_arena_wave_active = true
	_show_wave_label(str(wave.get("label", "ONDA")))
	await get_tree().create_timer(ARENA_WAVE_DELAY).timeout
	if is_cleared or not is_inside_tree():
		return
	if bool(wave.get("boss", false)):
		_spawn(BOSS_SCENE, _boss_id(), Vector2(0, -7))
		var adds := int(wave.get("adds", 0))
		if adds > 0:
			_spawn_group(adds, ["hound", "ghoul"])
	else:
		_spawn_group(int(wave.get("count", 3)), wave.get("pool", []))
	_arena_wave += 1


func _show_wave_label(text: String) -> void:
	if wave_label == null:
		return
	wave_label.text = text
	wave_label.visible = true
	wave_label.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(wave_label, "modulate:a", 1.0, 0.2)
	tween.tween_interval(1.0)
	tween.tween_property(wave_label, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func() -> void: wave_label.visible = false)


## Respiro entre ondas: cura 20% da vida máxima (arena de teste).
func _heal_between_waves() -> void:
	var player := get_node_or_null("Player")
	if player == null:
		return
	var health := player.get_node_or_null("Health") as HealthComponent
	if health != null and not health.is_dead:
		health.heal(health.max_health * 0.2)


func _clear() -> void:
	if is_cleared:
		return
	is_cleared = true
	if room_type != "arena":
		exit_label.visible = true
	cleared.emit()
