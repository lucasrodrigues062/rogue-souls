extends GutTest
## Combate JRPG por turnos: ordem, ataques, habilidades, status e fim.

var kits: ClassKitCatalog


func before_each() -> void:
	kits = ClassKitCatalog.load_default()


func _hero(class_id: String = "paladino") -> BattleUnit:
	return BattleFactory.hero_from_data({
		"name": "Herói",
		"class_id": class_id,
		"max_hp": 200.0,
		"max_mp": 100.0,
		"max_sp": 100.0,
		"attack": 25.0,
		"defense": 6.0,
		"speed": 30.0,
		"crit": 0.0,
		"evasion": 0.0,
		"kit": kits.kit_for(class_id),
	})


func _enemy(id: String = "ghoul", hp: float = 100.0) -> BattleUnit:
	var e := BattleFactory.enemy_from_config({
		"id": id, "name": "Ghoul", "max_health": hp, "damage": 20.0, "speed": 2.0,
	}, 1.0)
	e.evasion = 0.0
	return e


func _engine(class_id: String = "paladino", enemy_count: int = 1) -> BattleEngine:
	var enemies: Array = []
	for i in range(enemy_count):
		var e := _enemy("ghoul", 100.0)
		e.unit_name = "Ghoul %s" % char(65 + i)
		enemies.append(e)
	var engine := BattleEngine.new()
	engine.setup(_hero(class_id), enemies, 99)
	engine.start()
	return engine


func test_attack_damages_enemy() -> void:
	var engine := _engine()
	assert_true(engine.is_player_turn(), "herói age primeiro")
	var before: float = engine.enemies[0].hp
	var result := engine.player_attack(0)
	assert_gt(float(result.get("damage", 0.0)), 0.0, "ataque causa dano")
	assert_lt(engine.enemies[0].hp, before, "vida do inimigo cai")


func test_end_turn_gives_enemy_a_turn() -> void:
	var engine := _engine()
	engine.player_attack(0)
	engine.end_turn()
	assert_false(engine.is_player_turn(), "vez do inimigo")
	var result := engine.enemy_action()
	assert_true(str(result.get("action", "")).begins_with("enemy"), "ação inimiga")
	assert_lt(engine.hero.hp, engine.hero.max_hp, "herói sofre dano")


func test_skill_spends_resources_and_cooldown() -> void:
	var engine := _engine("paladino")
	var skill: Dictionary = engine.skill_at(1)
	var sp_before: float = engine.hero.sp
	var mp_before: float = engine.hero.mp
	var result := engine.player_skill(1, 0)
	assert_false(result.has("denied"), "habilidade aceita")
	assert_lt(engine.hero.sp, sp_before, "gasta stamina")
	assert_lt(engine.hero.mp, mp_before, "gasta mana")
	assert_gt(int(engine.hero.cooldowns.get(1, 0)), 0, "entra em recarga")
	var denied := engine.player_skill(1, 0)
	assert_true(denied.has("denied"), "recarga bloqueia")


func test_barbarian_cone_hits_all() -> void:
	var engine := _engine("barbaro", 2)
	var result := engine.player_skill(1, 0)
	assert_eq((result.get("targets", []) as Array).size(), 2, "cone atinge os dois")
	assert_lt(engine.enemies[0].hp, 100.0)
	assert_lt(engine.enemies[1].hp, 100.0)


func test_target_modes_follow_class_kit() -> void:
	var barbaro: Dictionary = kits.kit_for("barbaro")
	assert_eq(BattleAbility.target_mode(barbaro["skills"][0]), "all")
	assert_eq(BattleAbility.target_mode(barbaro["skills"][1]), "self")
	assert_eq(BattleAbility.target_mode(barbaro["skills"][2]), "single")
	assert_eq(BattleAbility.target_mode(barbaro["ultimate"]), "all")
	var paladino: Dictionary = kits.kit_for("paladino")
	assert_eq(BattleAbility.target_mode(paladino["skills"][0]), "single")
	assert_eq(BattleAbility.target_mode(paladino["skills"][1]), "all")
	assert_eq(BattleAbility.target_mode(paladino["skills"][2]), "self")


func test_defend_halves_incoming_damage() -> void:
	var normal := _hero()
	var guarded := _hero()
	guarded.defending = true
	var a := normal.take_damage(50.0)
	var b := guarded.take_damage(50.0)
	assert_almost_eq(b, a * 0.5, 0.01, "defender reduz pela metade")


func test_mark_increases_incoming_damage() -> void:
	var normal := _hero()
	var marked := _hero()
	marked.add_status("mark", 2, {"damage_taken_mult": 1.15})
	var a := normal.take_damage(50.0)
	var b := marked.take_damage(50.0)
	assert_almost_eq(b, a * 1.15, 0.01, "marca aumenta o dano recebido")


func test_flask_heals_and_consumes_charge() -> void:
	var engine := _engine()
	engine.hero.hp = 50.0
	var result := engine.player_item()
	assert_false(result.has("denied"), "frasco usado")
	assert_gt(engine.hero.hp, 50.0, "cura")
	assert_eq(engine.hero.flask_charges, 2, "consome carga")


func test_victory_and_defeat_conditions() -> void:
	var engine := _engine()
	engine.enemies[0].hp = 0.0
	assert_eq(engine.check_end(), "victory", "todos mortos = vitória")
	var other := _engine()
	other.hero.hp = 0.0
	assert_eq(other.check_end(), "defeat", "herói morto = derrota")


func test_stun_skips_and_expires() -> void:
	var unit := _hero()
	unit.add_status("stun", 1, {})
	assert_true(unit.has_control_status(), "atordoado")
	unit.begin_turn()
	assert_true(unit.has_control_status(), "continua atordoado no início")
	unit.end_turn()
	assert_false(unit.has_control_status(), "stun expira no fim do turno")


func test_factory_names_repeated_enemies() -> void:
	var configs := BattleFactory.enemy_configs()
	var units := BattleFactory.encounter_units({"enemies": ["ghoul", "ghoul"]}, configs, 1.0, false)
	assert_eq(units.size(), 2)
	assert_eq((units[0] as BattleUnit).unit_name, "Ghoul A")
	assert_eq((units[1] as BattleUnit).unit_name, "Ghoul B")


func test_boss_has_reduced_health_for_turn_based_pacing() -> void:
	var config := {"id": "warden", "name": "Guardião", "max_health": 400.0,
		"damage": 35.0, "speed": 2.8, "phases": [{"hp_ratio": 1.0}]}
	var normal := BattleFactory.enemy_from_config(config, 1.0, false)
	var boss := BattleFactory.enemy_from_config(config, 1.0, true)
	assert_eq(normal.max_hp, 400.0)
	assert_eq(boss.max_hp, 280.0, "chefe com 70% da vida para não arrastar")

