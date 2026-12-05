class_name GameFlow
extends Node
## Main bootstrap: run lifecycle (Hades-style loop), screens and persistence.
## FR-009..011, FR-017 (save per room), FR-012 (points banked at run end),
## SC-004 (restart < 10s).

signal player_died
signal run_restarted
signal victory

var screens: Dictionary = {} # name -> Node (CanvasLayer etc.)
var run: RunManager = null
var progress: Dictionary = {}
var skill_catalog: SkillCatalog = null
var allocator: SkillAllocator = null
var _death_timestamp_ms: int = 0
var _current_arena: Node = null

@onready var world: Node = $World
@onready var ui: CanvasLayer = $UI
@onready var game_over: CanvasLayer = $UI/GameOver
@onready var route_choice: CanvasLayer = $UI/RouteChoice
@onready var skill_tree: CanvasLayer = $UI/SkillTree
@onready var weapon_select: CanvasLayer = $UI/WeaponSelect
@onready var tutorial: CanvasLayer = $UI/Tutorial
@onready var character_plan_screen: CanvasLayer = $UI/CharacterPlan

var weapon_catalog: WeaponCatalog = null
var plan_catalog: CharacterPlanCatalog = null
var character_plan: CharacterPlan = null
var selected_weapon: String = WeaponCatalog.DEFAULT_WEAPON
var settings: SettingsManager = null
var _weapon_shown: bool = false


func _ready() -> void:
	run = RunManager.new()
	progress = _load_progress()
	skill_catalog = SkillCatalog.load_default()
	weapon_catalog = WeaponCatalog.load_default()
	settings = SettingsManager.new(progress.get("settings", {}))
	settings.apply_all() # FR-024: aplica volume/esquema ao iniciar
	allocator = SkillAllocator.new(skill_catalog)
	allocator.available_points = int(progress.get("available_points", 0))
	for id in progress.get("unlocked_skill_nodes", []):
		allocator.unlocked[str(id)] = true
	allocator.node_unlocked.connect(_on_node_unlocked)
	if world.get_child_count() > 0:
		_current_arena = world.get_child(0) # fallback arena (US1)
	screens["game_over"] = game_over
	screens["route_choice"] = route_choice
	screens["skill_tree"] = skill_tree
	screens["weapon_select"] = weapon_select
	route_choice.route_selected.connect(_on_route_selected)
	skill_tree.setup(skill_catalog, allocator)
	weapon_select.setup(weapon_catalog)
	weapon_select.weapon_selected.connect(_on_weapon_selected)
	plan_catalog = CharacterPlanCatalog.load_default()
	character_plan_screen.setup(plan_catalog, weapon_catalog, skill_catalog)
	character_plan_screen.plan_confirmed.connect(_on_plan_confirmed)
	tutorial.toggle_requested.connect(toggle_tutorial)
	call_deferred("start_run")


func _on_weapon_selected(weapon_id: String) -> void:
	# FR-018: arma escolhida antes da run; persiste entre tentativas
	selected_weapon = weapon_id
	var unlocked: Array = progress.get("unlocked_weapons", [])
	if not unlocked.has(weapon_id):
		unlocked.append(weapon_id)
	progress["unlocked_weapons"] = unlocked
	_save_now()
	_apply_weapon_to_player()
	if run.is_active():
		weapon_select.close()
	else:
		start_run() # selection happened before the run began


func _unhandled_input(event: InputEvent) -> void:
	# Mini menu de tutorial (F1 / D-Pad ↑ / botão "?"): enquanto aberto,
	# os demais atalhos ficam bloqueados (o mundo está pausado por baixo).
	if tutorial.is_open():
		if event.is_action_pressed("tutorial") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			toggle_tutorial()
		return
	if event.is_action_pressed("tutorial"):
		get_viewport().set_input_as_handled()
		toggle_tutorial()
	elif event.is_action_pressed("skill_tree") and skill_tree != null:
		get_viewport().set_input_as_handled()
		if skill_tree.visible:
			skill_tree.close()
		else:
			skill_tree.open() # FR-022: UI de árvore acessível a qualquer momento


## Alterna o mini menu de tutorial e pausa só o nó World (player/inimigos/
## salas). Diferente de get_tree().paused: a UI e os testes GUT — que vivem
## fora do World — continuam rodando.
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
	# FR-014: desbloqueios persistem como progressão permanente
	progress["unlocked_skill_nodes"] = allocator.unlocked.keys()
	progress["available_points"] = allocator.available_points
	progress["spent_points"] = allocator.spent_points
	_save_now()
	_apply_build_to_player()


# --- persistence (FR-012/FR-017) ---

func _load_progress() -> Dictionary:
	var save := SaveManager.load_game()
	if save.is_empty():
		return SaveManager.default_progress()
	return save.get("progress", SaveManager.default_progress())


func _save_now() -> void:
	if settings != null:
		progress["settings"] = settings.to_dict() # FR-024 persistido
	SaveManager.save_game({
		"schema_version": SaveManager.SCHEMA_VERSION,
		"progress": progress,
		"active_run": run.to_save_dict(),
	})


func bank_run_results() -> void:
	# FR-012: pontos/moeda da tentativa viram progressão permanente;
	# excedente acima do cap converte em moeda permanente (1 ponto = 1 moeda).
	var capped: int = mini(run.earned_points, RunManager.RUN_POINT_CAP)
	allocator.grant_points(capped) # acúmulo no allocator (FR-012)
	progress["available_points"] = allocator.available_points
	progress["permanent_currency"] = int(progress.get("permanent_currency", 0)) \
		+ run.run_currency + run.excess_points_over_cap()


# --- run loop (FR-009/FR-010) ---

func start_run() -> void:
	var save := SaveManager.load_game()
	var resumed := false
	if not save.is_empty():
		var active: Dictionary = save.get("active_run", {})
		if not active.is_empty() and str(active.get("state", "")) == "in_progress":
			resumed = run.restore_from_save(active) # FR-017: resume entre salas
	if not resumed:
		run.start_run()
		run.enter_room(0)
	_load_current_room()
	if resumed:
		_restore_plan_from_run()
		if character_plan == null:
			# retomada sem plano (save antigo ou confirmação interrompida):
			# o construtor abre antes de continuar
			_open_character_plan()
		else:
			_apply_build_to_player() # reaplica a classe/efeitos restaurados
			_maybe_open_weapon_select()
	else:
		_open_character_plan() # T015: plano antes da seleção de arma
	# Tutorial de controles: mostra uma vez na primeira execução (a sala de
	# entrada é segura — nenhum inimigo — então pausar o mundo aqui é grátis).
	if not bool(progress.get("tutorial_seen", false)):
		progress["tutorial_seen"] = true
		_save_now()
		call_deferred("_open_tutorial_first_time")


# --- plano de personagem (T015/T021/T024/T025) ---

func _pool_size() -> int:
	return CharacterPlan.BASE_POOL + int(progress.get("attribute_points_bonus", 0))


func _open_character_plan() -> void:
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
	progress["last_character_plan"] = character_plan.to_dict() # FR-014: preset
	_save_now()
	_set_gameplay_paused(false)
	_apply_plan_to_run()
	_apply_build_to_player() # aplica classe/efeitos do plano recém-confirmado
	_maybe_open_weapon_select()


func _restore_plan_from_run() -> void:
	var data: Dictionary = run.character_plan
	if data.is_empty():
		character_plan = null # save v1: tentativa retomada segue sem restrição
		return
	character_plan = CharacterPlan.new(plan_catalog)
	character_plan.set_pool(_pool_size())
	character_plan.from_dict(data)
	_apply_plan_to_run()


## T021: ramos disponíveis entram no allocator da tentativa.
func _apply_plan_to_run() -> void:
	if allocator == null:
		return
	if character_plan == null:
		allocator.set_available_branches([])
	else:
		allocator.set_available_branches(character_plan.available_branches())


func _maybe_open_weapon_select() -> void:
	if not _weapon_shown:
		# FR-018: escolha de arma antes da run (sala de entrada é segura)
		_weapon_shown = true
		weapon_select.open(_plan_weapon_unlocks())


func _plan_weapon_unlocks() -> Array:
	if character_plan == null:
		return []
	return character_plan.unlocked_weapons()


## Nós que efetivamente aplicam nesta tentativa (ramo disponível no plano).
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


func _pool_for_area() -> Array:
	var data: Variant = CatalogLoader.load_json_file("res://data/rooms/rooms.json")
	if data is Dictionary:
		return (data as Dictionary).get("pools", {}).get("area_catacombs", ["ghoul"])
	return ["ghoul"]


func _load_current_room() -> void:
	clear_arena()
	var room_data := run.graph.room_at(run.current_index)
	var scene: PackedScene = load("res://scenes/rooms/room.tscn")
	if scene == null:
		push_error("GameFlow: room scene missing")
		return
	var room: Node = scene.instantiate()
	room.setup(run.current_index, str(room_data["type"]), int(room_data["variant"]), _pool_for_area())
	_current_arena = room
	world.add_child(room)
	room.cleared.connect(_on_room_cleared)
	var player := room.get_node("Player")
	player.player_died.connect(_on_player_died)
	# T050: flask upgrades persistem entre sessões (SC-009)
	player.flask_max = 3 + int(progress.get("flask_upgrades", 0))
	player.flask_charges = player.flask_max
	_apply_build_to_player(player) # T042: efeitos da árvore observáveis em combate
	_apply_weapon_to_player(player) # T045: moveset da arma escolhida
	if run.completed_rooms.has(run.current_index):
		room.call_deferred("_clear") # resume: porta aberta na sala concluída (FR-017)


func _apply_weapon_to_player(player: Node = null) -> void:
	var target := player
	if target == null:
		if _current_arena == null:
			return
		target = _current_arena.get_node_or_null("Player")
	if target == null or not target.has_node("Attacks"):
		return
	var attacks: AttackSystem = target.get_node("Attacks")
	attacks.set_weapon(weapon_catalog, selected_weapon)
	# T048: sinergia arma × ramo aplicada aos stats
	var branches: Array = Synergy.unlocked_branches(skill_catalog, allocator.unlocked)
	var category: String = str(weapon_catalog.get_weapon(selected_weapon).get("category", ""))
	var bonus: Dictionary = Synergy.bonuses_for(category, branches)
	if bonus["damage"] != 1.0 or bonus["attack_speed"] != 1.0:
		attacks.damage_mult *= float(bonus["damage"])


func _apply_build_to_player(player: Node = null) -> void:
	var target := player
	if target == null:
		if _current_arena == null:
			return
		target = _current_arena.get_node_or_null("Player")
	if target != null and target.has_method("apply_build"):
		var run_effects: Array = character_plan.run_effects() if character_plan != null else []
		target.apply_build(skill_catalog, _effective_unlocked(), run_effects)
		if target.has_method("apply_class_kit"):
			target.apply_class_kit(character_plan.derived_class() if character_plan != null else "")


func _on_room_cleared() -> void:
	run.complete_room()
	if run.state == "victory":
		# T025: meta-progressão do plano — +1 ponto de atributo por vitória
		progress["attribute_points_bonus"] = int(progress.get("attribute_points_bonus", 0)) + 1
	_save_now() # V9: gravação na conclusão de sala (FR-017)
	if run.state == "victory":
		victory.emit()
		game_over.show_result(true)
		game_over.visible = true
	else:
		_show_route_choice()


func _show_route_choice() -> void:
	var options: Array = []
	for idx in run.exits_of_current():
		var room := run.graph.room_at(idx)
		options.append({"index": idx, "type": str(room["type"]), "variant": int(room["variant"])})
	if options.is_empty():
		return
	route_choice.show_options(options)


func _on_route_selected(target_index: int) -> void:
	route_choice.visible = false # defensive: hide even when triggered programmatically
	if run.enter_room(target_index):
		_load_current_room()


# --- lifecycle signals ---

func grant_kill_reward(reward: int) -> void:
	if run.is_active():
		run.add_currency(reward)


func _on_player_died() -> void:
	_death_timestamp_ms = Time.get_ticks_msec()
	run.end_run()
	bank_run_results() # FR-011: só a progressão permanente sobrevive
	_save_now()
	player_died.emit()
	game_over.show_result(false)
	game_over.visible = true


## Full restart: nova tentativa imediatamente (SC-004 < 10s).
func restart_run(_scene_path: String = "res://scenes/rooms/arena_test.tscn") -> void:
	game_over.visible = false
	if tutorial.is_open():
		toggle_tutorial() # despausa o world antes de reiniciar
	start_run() # save sem active_run válido => nova seed
	run_restarted.emit()


func on_player_died() -> void:
	_on_player_died()


func clear_arena() -> void:
	if _current_arena != null:
		_current_arena.queue_free()
		_current_arena = null


func load_arena(scene_path: String = "res://scenes/rooms/arena_test.tscn") -> void:
	clear_arena()
	var scene: PackedScene = load(scene_path)
	if scene == null:
		push_error("GameFlow: cannot load arena %s" % scene_path)
		return
	_current_arena = scene.instantiate()
	world.add_child(_current_arena)


func elapsed_since_death_ms() -> int:
	if _death_timestamp_ms == 0:
		return 0
	return Time.get_ticks_msec() - _death_timestamp_ms
