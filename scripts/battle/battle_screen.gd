class_name BattleScreen
extends Node2D
## Tela de batalha por turnos (JRPG): herói solo, comandos, habilidades,
## alvos, registro e progressão do mapa. A lógica fica no BattleEngine.

signal battle_finished(victory: bool)
signal skill_tree_requested

const UI_THEME := preload("res://resources/ui/game_ui_theme.tres")
const TITLE_FONT := preload("res://assets/fonts/PirataOne-Regular.ttf")

const GOLD := Color(0.95, 0.8, 0.38)
const TEXT := Color(0.94, 0.91, 0.84)
const MUTED := Color(0.68, 0.67, 0.7)
const HP_COLOR := Color(0.72, 0.16, 0.2)
const MP_COLOR := Color(0.26, 0.5, 0.95)
const SP_COLOR := Color(0.3, 0.72, 0.4)

var campaign: Campaign = null
var map_data: Dictionary = {}
var encounter: Dictionary = {}
var hero_data: Dictionary = {}
var engine: BattleEngine = null

var _stage: Node2D = null
var _actors: Dictionary = {} # instance_id -> BattleActor
var _ui_root: Control = null
var _hero_name: Label = null
var _hero_class: Label = null
var _hero_hp: ProgressBar = null
var _hero_hp_text: Label = null
var _hero_mp: ProgressBar = null
var _hero_mp_text: Label = null
var _hero_sp: ProgressBar = null
var _hero_sp_text: Label = null
var _map_name: Label = null
var _map_challenge: Label = null
var _turn_box: HBoxContainer = null
var _log_label: Label = null
var _command_panel: PanelContainer = null
var _skill_panel: PanelContainer = null
var _log_panel: PanelContainer = null
var _target_hint: Label = null
var _command_buttons: Array = []
var _skill_buttons: Array = []
var _enemy_cards: Array = []
var _overlay: Control = null
var _overlay_title: Label = null
var _overlay_subtitle: Label = null
var _overlay_button: Button = null
var _overlay_skill_button: Button = null
var _log_lines: Array = []
var _busy: bool = false
var _targeting: bool = false
var _pending_kind: String = ""
var _pending_skill: Dictionary = {}
var _victory: bool = false


func setup(p_campaign: Campaign, p_map: Dictionary, p_encounter: Dictionary,
		p_hero_data: Dictionary) -> void:
	campaign = p_campaign
	map_data = p_map
	encounter = p_encounter
	hero_data = p_hero_data


func _ready() -> void:
	_build_background()
	_build_stage()
	_build_ui()
	call_deferred("_start_battle")


func is_overlay_visible() -> bool:
	return _overlay != null and _overlay.visible


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		if _overlay != null and _overlay.visible and event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			_on_overlay_continue()
		return
	if _overlay.visible:
		if event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_on_overlay_continue()
		return
	if _targeting:
		match int(event.physical_keycode):
			KEY_1:
				_on_enemy_pressed(0)
			KEY_2:
				_on_enemy_pressed(1)
			KEY_3:
				_on_enemy_pressed(2)
			KEY_ESCAPE:
				_cancel_targeting()
		get_viewport().set_input_as_handled()
		return
	if not _can_act():
		return
	match int(event.physical_keycode):
		KEY_1:
			_on_attack_pressed()
		KEY_2:
			_on_skills_pressed()
		KEY_3:
			_on_item_pressed()
		KEY_4:
			_on_defend_pressed()
		KEY_Q:
			_on_skill_pressed(1)
		KEY_W:
			_on_skill_pressed(2)
		KEY_E:
			_on_skill_pressed(3)
		KEY_R:
			_on_skill_pressed("ultimate")
		KEY_ESCAPE:
			if _skill_panel.visible:
				_on_skills_back()
		_:
			return
	get_viewport().set_input_as_handled()


# --- construção da cena -----------------------------------------------------

func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -5
	add_child(layer)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tint: Array = map_data.get("tint", [0.5, 0.5, 0.6])
	bg.color = Color(float(tint[0]) * 0.09, float(tint[1]) * 0.09, float(tint[2]) * 0.11, 1.0)
	layer.add_child(bg)


func _build_stage() -> void:
	_stage = Node2D.new()
	_stage.name = "Stage"
	add_child(_stage)
	var backdrop := BattleBackdrop.new()
	backdrop.name = "Backdrop"
	_stage.add_child(backdrop)
	var tint: Array = map_data.get("tint", [0.5, 0.5, 0.6])
	backdrop.setup(str(map_data.get("theme", "catacumbas")),
		Color(float(tint[0]), float(tint[1]), float(tint[2])))
	var camera := Camera2D.new()
	camera.name = "Camera"
	camera.position = Vector2(0.0, 0.2)
	camera.zoom = Vector2(40.0, 40.0)
	_stage.add_child(camera)
	camera.make_current()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.name = "UI"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UI_THEME
	layer.add_child(root)
	_ui_root = root
	_build_hero_card(root)
	_build_map_card(root)
	_build_turn_card(root)
	_build_enemy_list(root)
	_build_log(root)
	_build_commands(root)
	_build_skills(root)
	_build_overlay(root)
	_target_hint = _mk_label(root, "Escolha um alvo", 16, GOLD)
	_target_hint.position = Vector2(824, 138)
	_target_hint.visible = false


func _build_hero_card(root: Control) -> void:
	var panel := _panel(root, Vector2(20, 16), Vector2(366, 136))
	var margin := _margin(panel, 10)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	var crest := TextureRect.new()
	crest.custom_minimum_size = Vector2(92, 100)
	crest.texture = IconCatalog.crest(str(hero_data.get("class_id", "")))
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(crest)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	box.add_child(info)
	_hero_name = _mk_label(info, str(hero_data.get("name", "Herói")), 25, TEXT, true)
	_hero_class = _mk_label(info, str(hero_data.get("class_name", hero_data.get("class_id", ""))), 13, MUTED)
	var hp_row := _stat_row(info, "VIDA", HP_COLOR)
	_hero_hp = hp_row["bar"]
	_hero_hp_text = hp_row["value"]
	var mp_row := _stat_row(info, "MANA", MP_COLOR)
	_hero_mp = mp_row["bar"]
	_hero_mp_text = mp_row["value"]
	var sp_row := _stat_row(info, "STAMINA", SP_COLOR)
	_hero_sp = sp_row["bar"]
	_hero_sp_text = sp_row["value"]


func _build_map_card(root: Control) -> void:
	var panel := _panel(root, Vector2(398, 14), Vector2(350, 66))
	var margin := _margin(panel, 8)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	margin.add_child(box)
	_map_name = _mk_label(box, "MAPA", 23, TEXT, true)
	_map_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_challenge = _mk_label(box, "", 13, GOLD)
	_map_challenge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_turn_card(root: Control) -> void:
	var panel := _panel(root, Vector2(798, 56), Vector2(334, 78))
	var margin := _margin(panel, 8)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	margin.add_child(box)
	var title := _mk_label(box, "ORDEM DOS TURNOS", 17, GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn_box = HBoxContainer.new()
	_turn_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_turn_box.add_theme_constant_override("separation", 8)
	box.add_child(_turn_box)


func _build_enemy_list(root: Control) -> void:
	var list := VBoxContainer.new()
	list.name = "EnemyList"
	list.position = Vector2(824, 160)
	list.size = Vector2(308, 290)
	list.add_theme_constant_override("separation", 8)
	root.add_child(list)
	_enemy_cards = []


func _build_log(root: Control) -> void:
	_log_panel = _panel(root, Vector2(20, 464), Vector2(722, 168))
	var margin := _margin(_log_panel, 10)
	var box := VBoxContainer.new()
	margin.add_child(box)
	var title := _mk_label(box, "REGISTRO", 18, GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log_label = _mk_label(box, "", 15, TEXT)
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _build_commands(root: Control) -> void:
	_command_panel = _panel(root, Vector2(758, 462), Vector2(374, 170))
	var margin := _margin(_command_panel, 8)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)
	var title := _mk_label(box, "AÇÃO", 19, GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	_command_buttons = []
	_command_buttons.append(_command_button(grid, "Atacar", _on_attack_pressed))
	_command_buttons.append(_command_button(grid, "Habilidades", _on_skills_pressed))
	_command_buttons.append(_command_button(grid, "Item", _on_item_pressed))
	_command_buttons.append(_command_button(grid, "Defender", _on_defend_pressed))


func _build_skills(root: Control) -> void:
	_skill_panel = _panel(root, Vector2(20, 464), Vector2(722, 168))
	_skill_panel.visible = false
	var margin := _margin(_skill_panel, 8)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	box.add_child(header)
	var title := _mk_label(header, "HABILIDADES", 19, GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back := Button.new()
	back.text = "Voltar"
	back.custom_minimum_size = Vector2(96, 28)
	back.add_theme_font_size_override("font_size", 14)
	back.pressed.connect(_on_skills_back)
	header.add_child(back)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	_skill_buttons = []
	var slots := [1, 2, 3, "ultimate"]
	for slot in slots:
		var button := Button.new()
		button.custom_minimum_size = Vector2(346, 46)
		button.focus_mode = Control.FOCUS_ALL
		button.add_theme_font_size_override("font_size", 15)
		button.pressed.connect(_on_skill_pressed.bind(slot))
		grid.add_child(button)
		_skill_buttons.append({"button": button, "slot": slot})


func _build_overlay(root: Control) -> void:
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	root.add_child(_overlay)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.0, 0.0, 0.0, 0.68)
	_overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 350)
	center.add_child(panel)
	var margin := _margin(panel, 24)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	_overlay_title = _mk_label(box, "", 44, GOLD, true)
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_subtitle = _mk_label(box, "", 18, TEXT)
	_overlay_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_button = Button.new()
	_overlay_button.custom_minimum_size = Vector2(300, 58)
	_overlay_button.text = "Continuar"
	_overlay_button.pressed.connect(_on_overlay_continue)
	box.add_child(_overlay_button)
	_overlay_skill_button = Button.new()
	_overlay_skill_button.custom_minimum_size = Vector2(300, 44)
	_overlay_skill_button.text = "Habilidades (T)"
	_overlay_skill_button.pressed.connect(func() -> void: skill_tree_requested.emit())
	box.add_child(_overlay_skill_button)


# --- início/fluxo -----------------------------------------------------------

func _start_battle() -> void:
	if campaign == null:
		return
	var hero := BattleFactory.hero_from_data(hero_data)
	var configs := BattleFactory.enemy_configs()
	var scale := float(map_data.get("enemy_scale", 1.0))
	var boss := campaign.is_boss()
	var enemies := BattleFactory.encounter_units(encounter, configs, scale, boss)
	for enemy in enemies:
		(enemy as BattleUnit).is_boss = boss
	if boss and enemies.size() == 1:
		(enemies[0] as BattleUnit).unit_name = str(encounter.get("name", (enemies[0] as BattleUnit).unit_name))
	engine = BattleEngine.new()
	engine.setup(hero, enemies, campaign.seed_value + campaign.map_index * 100 + campaign.encounter_index)
	engine.start()
	_spawn_actors()
	_refresh_all()
	_push_log("%s — %s" % [str(map_data.get("name", "Mapa")), str(encounter.get("name", "Encontro"))])
	if boss:
		_push_log("CHEFE: %s" % str(encounter.get("name", "?")))
	call_deferred("_advance")


func _spawn_actors() -> void:
	_actors.clear()
	_add_actor(engine.hero, Vector2(-2.8, 1.8), "left")
	var count := engine.enemies.size()
	var positions: Array = []
	match count:
		1:
			positions = [Vector2(3.4, 0.2)]
		2:
			positions = [Vector2(3.2, -1.2), Vector2(4.0, 1.6)]
		_:
			positions = [Vector2(3.0, -2.2), Vector2(4.0, 0.2), Vector2(3.2, 2.4)]
	for i in range(count):
		_add_actor(engine.enemies[i], positions[clampi(i, 0, positions.size() - 1)], "right")


func _add_actor(unit: BattleUnit, pos: Vector2, side: String) -> void:
	var actor := BattleActor.new()
	actor.name = "Actor_%s" % unit.unit_name.replace(" ", "_")
	actor.position = pos
	_stage.add_child(actor)
	actor.setup(unit, side)
	_actors[unit.get_instance_id()] = actor


func _advance() -> void:
	if _busy or engine == null:
		return
	var end := engine.check_end()
	if end != "":
		_finish(end == "victory")
		return
	var unit := engine.current_unit()
	if unit == null or not unit.is_alive():
		engine.end_turn()
		call_deferred("_advance")
		return
	_busy = true
	var logs := engine.begin_turn()
	if not logs.is_empty():
		_push_logs(logs)
	_refresh_all()
	if not unit.is_alive():
		_busy = false
		engine.end_turn()
		call_deferred("_advance")
		return
	if unit.has_control_status():
		_push_log("%s está incapacitado e perde o turno." % unit.unit_name)
		_refresh_all()
		await get_tree().create_timer(0.75).timeout
		_busy = false
		engine.end_turn()
		call_deferred("_advance")
		return
	if unit.is_player:
		_busy = false
		_show_commands(true)
		_refresh_all()
		return
	_show_commands(false)
	await get_tree().create_timer(0.55).timeout
	var result := engine.enemy_action()
	await _play_result(result, unit)
	_refresh_all()
	_busy = false
	var end2 := engine.check_end()
	if end2 != "":
		_finish(end2 == "victory")
		return
	engine.end_turn()
	call_deferred("_advance")


# --- comandos do jogador ----------------------------------------------------

func _on_attack_pressed() -> void:
	if not _can_act():
		return
	_begin_action("attack", {})


func _on_skills_pressed() -> void:
	if not _can_act():
		return
	_show_commands(false)
	_skill_panel.visible = true
	_log_panel.visible = false
	_refresh_all()


func _on_skills_back() -> void:
	_skill_panel.visible = false
	_log_panel.visible = true
	_show_commands(true)
	_refresh_all()


func _on_skill_pressed(slot: Variant) -> void:
	if not _can_act():
		return
	var skill := engine.skill_at(slot)
	if skill.is_empty():
		return
	if not engine.hero.can_cast(skill):
		_push_log("Habilidade em recarga ou sem recursos.")
		return
	_skill_panel.visible = false
	_log_panel.visible = true
	var mode := BattleAbility.target_mode(skill)
	if mode == "single":
		_begin_action("skill", skill)
	else:
		_execute_skill(skill, 0)


func _on_item_pressed() -> void:
	if not _can_act():
		return
	var result := engine.player_item()
	if result.has("denied"):
		_push_log(str(result["denied"]))
		return
	await _play_result(result, engine.hero)
	_finish_player_turn()


func _on_defend_pressed() -> void:
	if not _can_act():
		return
	var result := engine.player_defend()
	await _play_result(result, engine.hero)
	_finish_player_turn()


func _begin_action(kind: String, skill: Dictionary) -> void:
	_pending_kind = kind
	_pending_skill = skill
	var alive := engine.alive_enemies()
	if alive.size() <= 1:
		var index := engine.enemies.find(alive[0]) if not alive.is_empty() else -1
		if index >= 0:
			_execute_action(index)
		return
	_targeting = true
	_target_hint.visible = true
	_show_commands(false)
	_set_enemy_buttons(true)
	_refresh_all()


func _on_enemy_pressed(index: int) -> void:
	if not _targeting:
		return
	if index < 0 or index >= engine.enemies.size():
		return
	if not (engine.enemies[index] as BattleUnit).is_alive():
		return
	_execute_action(index)


func _cancel_targeting() -> void:
	_targeting = false
	_pending_kind = ""
	_pending_skill = {}
	_target_hint.visible = false
	_set_enemy_buttons(false)
	_show_commands(true)
	_refresh_all()


func _execute_action(index: int) -> void:
	_targeting = false
	_target_hint.visible = false
	_set_enemy_buttons(false)
	_busy = true
	var result: Dictionary
	if _pending_kind == "attack":
		result = engine.player_attack(index)
	else:
		result = engine.player_skill(_pending_skill.get("slot", 1), index)
	if result.has("denied"):
		_push_log(str(result["denied"]))
		_busy = false
		_show_commands(true)
		_refresh_all()
		return
	await _play_result(result, engine.hero)
	_refresh_all()
	_busy = false
	_finish_player_turn()


func _execute_skill(skill: Dictionary, target_index: int) -> void:
	_targeting = false
	_target_hint.visible = false
	_set_enemy_buttons(false)
	_busy = true
	var result := engine.player_skill(skill.get("slot", 1), target_index)
	if result.has("denied"):
		_push_log(str(result["denied"]))
		_busy = false
		_show_commands(true)
		_refresh_all()
		return
	await _play_result(result, engine.hero)
	_refresh_all()
	_busy = false
	_finish_player_turn()


func _finish_player_turn() -> void:
	var end := engine.check_end()
	if end != "":
		_finish(end == "victory")
		return
	engine.end_turn()
	call_deferred("_advance")


func _can_act() -> bool:
	return engine != null and not _busy and not _targeting and engine.is_player_turn()


# --- animação/feedback ------------------------------------------------------

func _play_result(result: Dictionary, actor_unit: BattleUnit) -> void:
	if result.has("denied"):
		_push_log(str(result["denied"]))
		return
	_push_logs(result.get("logs", []))
	var actor: BattleActor = _actors.get(actor_unit.get_instance_id())
	var action := str(result.get("action", ""))
	if actor != null:
		if action == "skill":
			await actor.play_skill()
		elif action in ["attack", "enemy_attack", "enemy_heavy"]:
			var target_unit: BattleUnit = null
			var targets: Array = result.get("targets", [])
			if not targets.is_empty():
				target_unit = targets[0]
			var target_pos: Vector2 = actor.position + Vector2(3.0, 0.0)
			if target_unit != null:
				var target_actor: BattleActor = _actors.get(target_unit.get_instance_id())
				if target_actor != null:
					target_pos = target_actor.position
			await actor.play_attack(target_pos)
		elif action == "item":
			actor.play_heal()
			await get_tree().create_timer(0.5).timeout
		elif action == "defend":
			actor.play_heal()
			await get_tree().create_timer(0.45).timeout
	for target in result.get("targets", []):
		var target_unit: BattleUnit = target
		var target_actor: BattleActor = _actors.get(target_unit.get_instance_id())
		if target_actor == null:
			continue
		var actor_pos: Vector2 = actor.position if actor != null else Vector2.ZERO
		var dir: Vector2 = target_actor.position - actor_pos
		target_actor.play_hit(dir)
		if not target_unit.is_alive():
			await target_actor.play_death()
	_refresh_all()
	await get_tree().create_timer(0.25).timeout


func _finish(victory: bool) -> void:
	_victory = victory
	_busy = true
	_show_commands(false)
	_set_enemy_buttons(false)
	_target_hint.visible = false
	_overlay.visible = true
	if victory:
		if campaign.is_boss():
			_overlay_title.text = "MAPA CONCLUÍDO"
			_overlay_subtitle.text = "%s\nO próximo desafio aguarda." % str(map_data.get("name", ""))
		else:
			_overlay_title.text = "VITÓRIA"
			_overlay_subtitle.text = "%s vencido.\nDesafio %d de %d." % [
				str(encounter.get("name", "Inimigo")),
				campaign.challenge_number(), campaign.challenge_total()]
	else:
		_overlay_title.text = "VOCÊ CAIU"
		_overlay_subtitle.text = "A escuridão reclama o seu nome."
	_overlay_button.text = "Continuar"
	var final_boss := campaign.is_boss() and campaign.map_index >= campaign.map_count() - 1
	if _overlay_skill_button != null:
		_overlay_skill_button.visible = victory and not final_boss
	_overlay_button.grab_focus()


func _on_overlay_continue() -> void:
	_overlay.visible = false
	battle_finished.emit(_victory)


# --- atualização da UI ------------------------------------------------------

func _refresh_all() -> void:
	if engine == null or engine.hero == null:
		return
	_hero_name.text = engine.hero.unit_name
	_hero_class.text = str(hero_data.get("class_name", hero_data.get("class_id", "")))
	_set_bar(_hero_hp, _hero_hp_text, engine.hero.hp, engine.hero.max_hp)
	_set_bar(_hero_mp, _hero_mp_text, engine.hero.mp, engine.hero.max_mp)
	_set_bar(_hero_sp, _hero_sp_text, engine.hero.sp, engine.hero.max_sp)
	_map_name.text = "%s  ·  MAPA %d/%d" % [str(map_data.get("name", "")),
		campaign.map_number(), campaign.map_count()]
	_map_challenge.text = "Desafio %d de %d%s" % [campaign.challenge_number(),
		campaign.challenge_total(), "  ·  CHEFE" if campaign.is_boss() else ""]
	_refresh_enemy_cards()
	_refresh_turn_order()
	_refresh_skill_buttons()
	if _target_hint != null and not _targeting:
		_target_hint.visible = false


func _refresh_enemy_cards() -> void:
	while _enemy_cards.size() > engine.enemies.size():
		var old: Dictionary = _enemy_cards.pop_back()
		(old["button"] as Button).queue_free()
	while _enemy_cards.size() < engine.enemies.size():
		_append_enemy_card(_enemy_cards.size())
	for i in range(engine.enemies.size()):
		var unit: BattleUnit = engine.enemies[i]
		var card: Dictionary = _enemy_cards[i]
		var button: Button = card["button"]
		var label: Label = card["label"]
		var bar: ProgressBar = card["bar"]
		label.text = unit.unit_name if unit.is_alive() else "%s  ☠" % unit.unit_name
		bar.max_value = unit.max_hp
		bar.value = unit.hp
		button.disabled = not unit.is_alive() or not _targeting
		button.modulate = Color(1, 1, 1, 1) if unit.is_alive() else Color(0.45, 0.45, 0.45, 0.8)


func _append_enemy_card(index: int) -> void:
	var list := _ui_root.get_node_or_null("EnemyList") as VBoxContainer
	if list == null:
		return
	var button := Button.new()
	button.custom_minimum_size = Vector2(300, 62)
	button.text = ""
	button.pressed.connect(_on_enemy_pressed.bind(index))
	list.add_child(button)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12
	box.offset_right = -12
	box.offset_top = 5
	box.offset_bottom = -5
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	button.add_child(box)
	var label := _mk_label(box, "", 16, TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := _bar(HP_COLOR)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bar)
	_enemy_cards.append({"button": button, "label": label, "bar": bar})


func _refresh_turn_order() -> void:
	for child in _turn_box.get_children():
		child.queue_free()
	if engine.order.is_empty():
		return
	var current := engine.current_unit()
	for unit in engine.order:
		var u: BattleUnit = unit
		if not u.is_alive():
			continue
		var label := _mk_label(_turn_box, _short_name(u.unit_name, 11), 13,
			GOLD if u == current else MUTED, u == current)
		label.add_theme_constant_override("outline_size", 2)
	_mk_label(_turn_box, " ", 10, MUTED)


func _refresh_skill_buttons() -> void:
	if _skill_buttons.is_empty():
		return
	var labels := {1: "Q", 2: "W", 3: "E", "ultimate": "R"}
	for entry in _skill_buttons:
		var slot: Variant = entry["slot"]
		var button: Button = entry["button"]
		var skill := engine.skill_at(slot)
		if skill.is_empty():
			button.visible = false
			continue
		button.visible = true
		var key := str(labels.get(slot, "?"))
		var cost := _cost_text(skill)
		var cd := int(engine.hero.cooldowns.get(slot, 0))
		var cd_text := "  ·  %d turnos" % cd if cd > 0 else ""
		button.text = "%s · %s\n%s%s" % [key, str(skill.get("name", "?")), cost, cd_text]
		button.tooltip_text = str(skill.get("description", ""))
		button.disabled = cd > 0 or not engine.hero.can_cast(skill)


func _short_name(value: String, max_len: int) -> String:
	if value.length() <= max_len:
		return value
	return value.left(max_len - 1) + "…"


func _cost_text(skill: Dictionary) -> String:
	var parts: Array = []
	var st := float(skill.get("cost_stamina", 0.0))
	var mp := float(skill.get("cost_mana", 0.0))
	if st > 0.0:
		parts.append("%d ST" % int(st))
	if mp > 0.0:
		parts.append("%d MP" % int(mp))
	return " · ".join(parts) if not parts.is_empty() else "sem custo"


func _show_commands(visible: bool) -> void:
	_command_panel.visible = visible
	if not visible:
		_skill_panel.visible = false
	for button in _command_buttons:
		(button as Button).disabled = not visible
	if visible:
		_command_buttons[0].grab_focus()


func _set_enemy_buttons(enabled: bool) -> void:
	for i in range(_enemy_cards.size()):
		var card: Dictionary = _enemy_cards[i]
		var button: Button = card["button"]
		var alive: bool = i < engine.enemies.size() and (engine.enemies[i] as BattleUnit).is_alive()
		button.disabled = not (enabled and alive)


func _set_bar(bar: ProgressBar, label: Label, value: float, max_value: float) -> void:
	bar.max_value = maxf(max_value, 0.01)
	bar.value = clampf(value, 0.0, bar.max_value)
	label.text = "%d/%d" % [int(round(value)), int(round(max_value))]


func _push_logs(lines: Array) -> void:
	for line in lines:
		_push_log(str(line))


func _push_log(text: String) -> void:
	if text.strip_edges() == "":
		return
	_log_lines.append(text)
	while _log_lines.size() > 6:
		_log_lines.pop_front()
	if _log_label != null:
		_log_label.text = "\n".join(_log_lines)


# --- helpers de UI ----------------------------------------------------------

func _panel(root: Control, pos: Vector2, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = pos
	panel.size = size
	panel.custom_minimum_size = size
	root.add_child(panel)
	return panel


func _margin(panel: PanelContainer, amount: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", amount)
	margin.add_theme_constant_override("margin_top", amount)
	margin.add_theme_constant_override("margin_right", amount)
	margin.add_theme_constant_override("margin_bottom", amount)
	panel.add_child(margin)
	return margin


func _mk_label(parent: Node, text: String, size: int, color: Color,
		title: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.01, 1))
	label.add_theme_constant_override("outline_size", 3 if title else 1)
	if title:
		label.add_theme_font_override("font", TITLE_FONT)
	parent.add_child(label)
	return label


func _stat_row(parent: VBoxContainer, name: String, color: Color) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var label := _mk_label(row, name, 11, MUTED)
	label.custom_minimum_size = Vector2(54, 0)
	var bar := _bar(color)
	row.add_child(bar)
	var value := _mk_label(row, "", 11, TEXT)
	value.custom_minimum_size = Vector2(64, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return {"bar": bar, "value": value}


func _bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 13)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.035, 0.03, 0.045, 0.95)
	bg.border_color = Color(0.35, 0.28, 0.16, 0.8)
	bg.border_width_left = 1
	bg.border_width_top = 1
	bg.border_width_right = 1
	bg.border_width_bottom = 1
	bg.corner_radius_top_left = 3
	bg.corner_radius_top_right = 3
	bg.corner_radius_bottom_left = 3
	bg.corner_radius_bottom_right = 3
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.corner_radius_top_left = 3
	fill.corner_radius_top_right = 3
	fill.corner_radius_bottom_left = 3
	fill.corner_radius_bottom_right = 3
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _command_button(parent: Node, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(172, 44)
	button.add_theme_font_size_override("font_size", 17)
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
