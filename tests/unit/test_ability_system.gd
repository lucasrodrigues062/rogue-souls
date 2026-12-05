extends GutTest
## Feature 003/T21: slots Q/W/E/R, custos e recargas do kit de classe.

var stamina: StaminaComponent
var mana: ManaComponent
var abilities: AbilitySystem


func before_each() -> void:
	stamina = StaminaComponent.new()
	stamina.setup(100.0)
	mana = ManaComponent.new()
	mana.setup(100.0)
	abilities = AbilitySystem.new()
	add_child_autofree(abilities)
	abilities.configure(null, stamina, mana)
	abilities.set_class("barbaro")


func after_each() -> void:
	abilities.queue_free()


func test_kit_slots_resolve() -> void:
	assert_eq(int(abilities.ability(1).get("slot", 0)), 1)
	assert_eq(int(abilities.ability(2).get("slot", 0)), 2)
	assert_eq(int(abilities.ability(3).get("slot", 0)), 3)
	assert_eq(str(abilities.ability("ultimate").get("slot", "")), "ultimate")
	assert_true(abilities.ability(4).is_empty(), "slot inválido")


func test_cast_spends_resources_and_starts_cooldown() -> void:
	var ok := abilities.try_cast(1)
	assert_true(ok, "habilidade 1 conjurada")
	assert_eq(stamina.stamina, 75.0, "custo de stamina 25")
	assert_eq(mana.mana, 100.0, "skill 1 do bárbaro não custa mana")
	assert_gt(abilities.cooldown_left(1), 0.0, "entra em recarga")
	assert_false(abilities.try_cast(1), "recarga bloqueia recast")
	assert_eq(stamina.stamina, 75.0, "recast negado não consome")


func test_cooldown_ticks_down() -> void:
	abilities.try_cast(1)
	abilities._process(8.1)
	assert_eq(abilities.cooldown_left(1), 0.0, "recarga termina")
	assert_true(abilities.try_cast(1), "pode conjurar de novo")


func test_denied_without_mana() -> void:
	mana.setup(10.0)
	var before := stamina.stamina
	assert_false(abilities.try_cast(2), "skill 2 exige 15 de mana")
	assert_eq(stamina.stamina, before, "sem mana não gasta stamina")
	assert_eq(abilities.cooldown_left(2), 0.0, "sem recarga quando negado")


func test_denied_without_stamina() -> void:
	stamina.setup(10.0)
	var before := mana.mana
	assert_false(abilities.try_cast(1), "skill 1 exige 25 de stamina")
	assert_eq(mana.mana, before, "sem stamina não gasta mana")


func test_ultimate_is_available() -> void:
	assert_true(abilities.try_cast("ultimate"), "ultimate conjurada")
	assert_eq(stamina.stamina, 60.0, "ultimate custa 40 de stamina")
	assert_eq(mana.mana, 80.0, "ultimate custa 20 de mana")
	assert_gt(abilities.cooldown_left("ultimate"), 50.0, "recarga longa")


func test_changing_class_swaps_kit_and_resets_cooldowns() -> void:
	abilities.try_cast(1)
	abilities.set_class("mago")
	assert_eq(abilities.cooldown_left(1), 0.0, "troca de classe zera recargas")
	assert_eq(str(abilities.ability(1).get("name", "")), "Lança Arcana")
