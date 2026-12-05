extends GutTest
## Gate T8/T10 (quickstart.md): catálogo de armas — FR-018/FR-019, V8/V10.
## ≥8 armas, ≥4 categorias, ≥1 arma padrão inicial.


const REQUIRED_CATEGORIES := ["rapida", "pesada", "distancia", "magica"]


func test_catalog_has_8_plus_weapons() -> void:
	var catalog := WeaponCatalog.load_default()
	assert_gte(catalog.weapons.size(), 8, "FR-018: >= 8 armas")


func test_catalog_has_four_plus_categories() -> void:
	var catalog := WeaponCatalog.load_default()
	var present: Dictionary = {}
	for id in catalog.weapons:
		present[str(catalog.weapons[id].get("category", ""))] = true
	for category in REQUIRED_CATEGORIES:
		assert_true(present.has(category), "categoria ausente: %s" % category)
	assert_gte(present.size(), 4, ">= 4 categorias")


func test_default_weapon_exists_and_is_valid() -> void:
	var catalog := WeaponCatalog.load_default()
	var default_id: String = WeaponCatalog.DEFAULT_WEAPON
	assert_true(catalog.weapons.has(default_id), "arma padrão existe (T10/V10)")
	var errors: Array = catalog.validate()
	assert_eq(errors, [], "V8: catálogo sem erros")


func test_each_weapon_has_distinct_moveset_windows() -> void:
	var catalog := WeaponCatalog.load_default()
	var signatures: Dictionary = {}
	for id in catalog.weapons:
		var weapon: Dictionary = catalog.weapons[id]
		var movesets: Dictionary = weapon.get("movesets", {})
		assert_gt(movesets.size(), 0, "%s: ao menos 1 moveset (FR-019)" % id)
		for kind in movesets:
			for move in movesets[kind]:
				assert_gt(float(move.get("damage", 0)), 0.0, "%s/%s: dano > 0" % [id, kind])
				assert_gt(float(move.get("stamina_cost", 0)), 0.0, "%s/%s: stamina > 0" % [id, kind])
				assert_gt(float(move.get("startup", 0)), 0.0, "%s/%s: startup > 0" % [id, kind])
				assert_gt(float(move.get("range", 0)), 0.0, "%s/%s: alcance > 0" % [id, kind])
		# distinct feel: signature = category + first-hit damage profile
		var first_light: Dictionary = (movesets.get("light", [{}]) as Array)[0]
		var sig := "%s:%s@%s" % [str(weapon.get("category", "")), str(first_light.get("damage", 0)), str(first_light.get("startup", 0))]
		assert_false(signatures.has(sig), "moveset idêntico a %s" % signatures.get(sig, ""))
		signatures[sig] = id
