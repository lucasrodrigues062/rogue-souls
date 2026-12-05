extends Node2D
## A run room: spawns enemies by room type, opens exit when cleared
## (FR-009/FR-010 integration; FR-017 completion handled by GameFlow).
## Nó raiz em 2D (espaço lógico); visual isométrico via Floor/Camera (R1).

signal cleared

const ENEMY_SCENE := "res://scenes/enemies/enemy.tscn"
const BOSS_SCENE := "res://scenes/enemies/boss.tscn"

var room_index: int = -1
var room_type: String = "combate"
var room_variant: int = 0
var enemy_pool: Array = []
var is_cleared: bool = false

var _alive: int = 0

@onready var spawns: Node2D = $Spawns
@onready var exit_label: Label = $ExitLayer/ExitLabel
@onready var props: Node2D = get_node_or_null("Props")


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
		else:
			atmo.set_darkness(Color(0.62, 0.6, 0.72))
	exit_label.visible = false
	match room_type:
		"chefe":
			_spawn(BOSS_SCENE, _boss_id(), Vector2(0, -8))
		"combate":
			_spawn_group(2 + (room_variant % 3)) # 2-4 enemies (rooms.json min/max)
		"elite":
			_spawn(ENEMY_SCENE, "brute", Vector2(0, -8))
			_spawn_group(2, ["hound", "ghoul"])
		_:
			pass # entrada/recompensa: sem combate — saída liberada (FR-009)
	if _alive <= 0:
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


func _boss_id() -> String:
	var data: Variant = CatalogLoader.load_json_file("res://data/rooms/rooms.json")
	if data is Dictionary:
		var configs: Dictionary = (data as Dictionary).get("room_configs", {})
		var boss := str(configs.get("chefe", {}).get("boss", ""))
		if boss != "":
			return boss
	return "cavaleiro_vazio"


func alive_add() -> void:
	_alive += 1


func _on_enemy_died(_victim: Node) -> void:
	_alive -= 1
	if _alive <= 0 and not is_cleared:
		_clear()


func _clear() -> void:
	if is_cleared:
		return
	is_cleared = true
	exit_label.visible = true
	cleared.emit()
