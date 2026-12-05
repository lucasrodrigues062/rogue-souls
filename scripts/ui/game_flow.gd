class_name GameFlow
extends Node
## Bootstrap da campanha JRPG: construtor de personagem, mapas com 3 desafios
## + chefe, batalhas por turno, progressão permanente e save.

signal player_died
signal run_restarted
signal victory

const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const RUN_POINT_CAP := 12

var screens: Dictionary = {}
var run: Campaign = null
var progress: Dictionary = {}
var skill_catalog: SkillCatalog = null
var allocator: SkillAllocator = null
var map_catalog: MapCatalog = null
var _death_timestamp_ms: int = 0
var _battle_screen: BattleScreen = null

@onready var world: Node = $World
@onready var ui: CanvasLayer = $UI
@onready var game_over: CanvasLayer = $UI/GameOver
@onready var skill_tree: CanvasLayer = $UI/SkillTree
@onready var tutorial: CanvasLayer = $UI/Tutorial
@onready var character_plan_screen: CanvasLayer = $UI/CharacterPlan

var weapon_catalog: WeaponCatalog = null
var plan_catalog: CharacterPlanCatalog = null
var character_plan: CharacterPlan = null
var selected_weapon: String = WeaponCatalog.DEFAULT_WEAPON
var settings: SettingsManager = null


func _ready() -> void:
	progress = _load_progress()
	skill_catalog = SkillCatalog.load_default()
	weapon_catalog = WeaponCatalog.load_default()
	map_catalog = MapCatalog.load_default()
	settings = SettingsManager.new(progress.get("settings", {}))
	settings.apply_all()
	allocator = SkillAllocator.new(skill_catalog)
	allocator.available_points = int(progress.get("available_points", 0))
	for id in progress.get("unlocked_skill_nodes", []):
		allocator.unlocked[str(id)] = true
	allocator.node_unlocked.connect(_on_node_unlocked)
	screens["game_over"] = game_over
	screens["skill_tree"] = skill_tree
	skill_tree.setup(skill_catalog, allocator)
	plan_catalog = CharacterPlanCatalog.load_default()
	character_plan_screen.setup(plan_catalog, weapon_catalog, skill_catalog)
	character_plan_screen.plan_confirmed.connect(_on_plan_confirmed)
	tutorial.toggle_requested.connect(toggle_tutorial)
	call_deferred("start_run")


func _unhandled_input(event: InputEvent) -> void:
	if tutorial.is_open():
		if event.is_action_pressed("tutorial") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			toggle_tutorial()
		return
	if event.is_action_pressed("tutorial"):
		get_viewport().set_input_as_handled()
		toggle_tutorial()
	elif event.is_action_pressed("skill_tree") and skill_tree != null:
		if skill_tree.visible:
			get_viewport().set_input_as_handled()
			skill_tree.close()
		elif not _battle_active() or _battle_screen.is_overlay_visible():
			get_viewport().set_input_as_handled()
			skill_tree.open()


func _battle_active() -> bool:
	return _battle_screen != null and is_instance_valid(_battle_screen)


func _open_skill_tree() -> void:
	if skill_tree != null:
		skill_tree.open()


func toggle_tutorial() -> void:
	if tutorial.is_open():
		tutorial.close()
		_set_gameplay_paused(false)
	else:
		tutorial.open()
		_set_gameplay_paused(true)


func _set_gameplay_paused(paused: bool) -> void:
	if world != null:
		world.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_PAUSABLE


func _on_node_unlocked(_id: String) -> void:
	progress["unlocked_skill_nodes"] = allocator.unlocked.keys()
	progress["available_points"] = allocator.available_points
	progress["spent_points"] = allocator.spent_points
	_save_now()


# --- persistence ------------------------------------------------------------

func _load_progress() -> Dictionary:
	var save := SaveManager.load_game()
	if save.is_empty():
		return SaveManager.default_progress()
	return save.get("progress", SaveManager.default_progress())


func _save_now() -> void:
	if settings != null:
		progress["settings"] = settings.to_dict()
	SaveManager.save_game({
		"schema_version": SaveManager.SCHEMA_VERSION,
		"progress": progress,
		"active_run": run.to_save_dict() if run != null else {},
	})


func bank_run_results() -> void:
	if run == null:
		return
	var capped: int = mini(run.earned_points, RUN_POINT_CAP)
	allocator.grant_points(capped)
	progress["available_points"] = allocator.available_points
	progress["permanent_currency"] = int(progress.get("permanent_currency", 0)) \
		+ run.run_currency + maxi(run.earned_points - RUN_POINT_CAP, 0)


# --- ciclo da campanha ------------------------------------------------------

func start_run() -> void:
	var save := SaveManager.load_game()
	var resumed := false
	if not save.is_empty():
		var active: Dictionary = save.get("active_run", {})
		if not active.is_empty() and str(active.get("state", "")) == Campaign.STATE_IN_PROGRESS:
			var restored := Campaign.new()
			if restored.restore_from_save(active, map_catalog.maps):
				run = restored
				resumed = true
	if not resumed:
		run = Campaign.new()
		run.start(map_catalog.maps)
	if resumed:
		if run.character_plan.is_empty():
			_open_character_plan()
		else:
			_restore_plan_from_run()
			_apply_plan_to_run()
			_start_current_battle()
	else:
		_open_character_plan()
	if not bool(progress.get("tutorial_seen", false)):
		progress["tutorial_seen"] = true
		_save_now()
		call_deferred("_open_tutorial_first_time")


func _pool_size() -> int:
	return CharacterPlan.BASE_POOL + int(progress.get("attribute_points_bonus", 0))


func _open_character_plan() -> void:
	_clear_battle()
	character_plan = CharacterPlan.new(plan_catalog)
	character_plan.set_pool(_pool_size())
	var preset: Variant = progress.get("last_character_plan", {})
	if preset is Dictionary and not (preset as Dictionary).is_empty():
		character_plan.set_points((preset as Dictionary).get("points", {}))
	character_plan_screen.open(character_plan)
	_set_gameplay_paused(true)


func _on_plan_confirmed(points: Dictionary, _class_id: String) -> void:
	if character_plan == null:
		return
	character_plan_screen.close()
	character_plan.set_points(points)
	character_plan.confirm(true)
	run.character_plan = character_plan.to_dict()
	progress["last_character_plan"] = character_plan.to_dict()
	_save_now()
	_apply_plan_to_run()
	_set_gameplay_paused(false)
	_start_current_battle()


func _restore_plan_from_run() -> void:
	var data: Dictionary = run.character_plan
	character_plan = CharacterPlan.new(plan_catalog)
	character_plan.set_pool(_pool_size())
	character_plan.from_dict(data)
	_apply_plan_to_run()


func _apply_plan_to_run() -> void:
	if allocator == null:
		return
	if character_plan == null:
		allocator.set_available_branches([])
	else:
		allocator.set_available_branches(character_plan.available_branches())


func _effective_unlocked() -> Dictionary:
	if character_plan == null:
		return allocator.unlocked
	var out: Dictionary = {}
	var available: Array = character_plan.available_branches()
	for id in allocator.unlocked:
		var branch := str(skill_catalog.nodes.get(id, {}).get("branch", ""))
		if available.has(branch):
			out[id] = true
	return out


func _open_tutorial_first_time() -> void:
	if not tutorial.is_open():
		tutorial.open()
		_set_gameplay_paused(true)


# --- batalha ----------------------------------------------------------------

func _start_current_battle() -> void:
	_clear_battle()
	game_over.visible = false
	var map: Dictionary = run.current_map()
	var encounter: Dictionary = run.current_encounter()
	if map.is_empty() or encounter.is_empty():
		return
	var scene := load(BATTLE_SCENE) as PackedScene
	_battle_screen = scene.instantiate() as BattleScreen
	_battle_screen.setup(run, map, encounter, _hero_data())
	_battle_screen.battle_finished.connect(_on_battle_finished)
	_battle_screen.skill_tree_requested.connect(_open_skill_tree)
	world.add_child(_battle_screen)


func _clear_battle() -> void:
	if _battle_screen != null and is_instance_valid(_battle_screen):
		_battle_screen.queue_free()
		_battle_screen = null


func _on_battle_finished(won: bool) -> void:
	if not won:
		_on_player_died()
		return
	run.add_currency(5 + run.encounter_index * 2)
	var transition := run.complete_encounter()
	if transition == "campaign_victory":
		progress["attribute_points_bonus"] = int(progress.get("attribute_points_bonus", 0)) + 1
		bank_run_results()
		_save_now()
		victory.emit()
		game_over.show_result(true)
		game_over.visible = true
		return
	_save_now()
	_start_current_battle()


func _hero_data() -> Dictionary:
	var class_id := character_plan.derived_class() if character_plan != null else "andarilho"
	var definition: Dictionary = plan_catalog.class_def(class_id)
	var points: Dictionary = character_plan.points if character_plan != null else {}
	var stats := PlayerStats.new()
	var unlocked := _effective_unlocked()
	var effects: Array = character_plan.run_effects() if character_plan != null else []
	stats.rebuild(skill_catalog, unlocked, effects)
	var fe := int(points.get("fe", 0))
	var res := int(points.get("resistencia", 0))
	var des := int(points.get("destreza", 0))
	var sorte := int(points.get("sorte", 0))
	return {
		"name": str(definition.get("name", class_id.capitalize())),
		"class_name": str(definition.get("name", class_id.capitalize())),
		"class_id": class_id,
		"visual_id": IconCatalog.art_class(class_id),
		"max_hp": stats.get_stat("max_health"),
		"max_mp": stats.get_stat("max_mana"),
		"max_sp": stats.get_stat("stamina"),
		"attack": stats.get_stat("damage"),
		"defense": 4.0 + fe * 0.6 + res * 0.5,
		"speed": 8.0 + des * 2.0 + sorte * 0.5,
		"crit": stats.get_stat("crit_chance"),
		"evasion": clampf(0.02 + res * 0.01, 0.0, 0.2),
		"flask_charges": 3 + int(progress.get("flask_upgrades", 0)),
		"kit": ClassKitCatalog.load_default().kit_for(class_id),
	}


# --- morte/restart ----------------------------------------------------------

func _on_player_died() -> void:
	_death_timestamp_ms = Time.get_ticks_msec()
	run.end_run()
	bank_run_results()
	_save_now()
	player_died.emit()
	game_over.show_result(false)
	game_over.visible = true


func restart_run(_scene_path: String = "") -> void:
	game_over.visible = false
	if tutorial.is_open():
		toggle_tutorial()
	run = Campaign.new()
	run.start(map_catalog.maps)
	_open_character_plan()
	run_restarted.emit()


func on_player_died() -> void:
	_on_player_died()


func elapsed_since_death_ms() -> int:
	if _death_timestamp_ms == 0:
		return 0
	return Time.get_ticks_msec() - _death_timestamp_ms
