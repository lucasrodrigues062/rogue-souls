extends GutTest
## Gate T12 (validação do plano: V14) + T14 (mapeamento de desbloqueios).

var catalog: CharacterPlanCatalog


func before_each() -> void:
	catalog = CharacterPlanCatalog.load_default()


func _plan(pool: int = 10) -> CharacterPlan:
	var plan := CharacterPlan.new(catalog)
	plan.set_pool(pool)
	return plan


func test_add_and_remove_within_pool() -> void:
	var plan := _plan()
	assert_true(plan.add("forca", 2))
	assert_eq(int(plan.points["forca"]), 2)
	assert_true(plan.remove("forca", 1))
	assert_eq(int(plan.points["forca"]), 1)
	assert_eq(plan.remaining(), 9)


func test_cannot_spend_beyond_pool() -> void:
	var plan := _plan()
	assert_false(plan.add("forca", 11), "não passa do pool")
	assert_true(plan.add("forca", 10))
	assert_eq(plan.remaining(), 0)
	assert_false(plan.add("destreza", 1), "pool esgotado")


func test_confirm_requires_full_spend_or_explicit_allowance() -> void:
	var plan := _plan()
	plan.add("forca", 3)
	assert_false(plan.can_confirm(), "sobra bloqueia confirmação padrão")
	assert_true(plan.can_confirm(true), "sobra permite confirmação explícita")
	assert_true(plan.confirm(true))
	assert_false(plan.add("forca", 1), "plano confirmado fica travado")


func test_set_points_rejects_overspend() -> void:
	var plan := _plan()
	assert_false(plan.set_points({"forca": 6, "fe": 6}))
	assert_true(plan.set_points({"forca": 3, "fe": 3}))


func test_unlock_mapping_thresholds() -> void:
	var plan := _plan()
	plan.add("forca", 4)
	var weapons := plan.unlocked_weapons()
	assert_true(weapons.has("war_axe"), "limiar 4 libera war_axe")
	assert_true(weapons.has(WeaponCatalog.DEFAULT_WEAPON), "arma padrão sempre disponível")
	assert_false(weapons.has("greatsword"), "limiar 6 ainda bloqueia greatsword")
	assert_true(plan.available_branches().has("guerreiro"), "ramo de Força liberado")
	assert_false(plan.available_branches().has("arqueiro"), "ramo de Destreza bloqueado")


func test_unlock_mapping_redistribution_undoes() -> void:
	var plan := _plan()
	plan.add("forca", 4)
	assert_true(plan.unlocked_weapons().has("war_axe"))
	plan.remove("forca", 3) # 4 -> 1: abaixo do limiar do ramo (2) e da arma (4)
	assert_false(plan.unlocked_weapons().has("war_axe"), "redistribuição desfaz o desbloqueio")
	assert_false(plan.available_branches().has("guerreiro"), "ramo volta a bloquear")
