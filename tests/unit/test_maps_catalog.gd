extends GutTest
## Mapas da campanha JRPG: 3 desafios + chefe em cada mapa.

var catalog: MapCatalog


func before_each() -> void:
	catalog = MapCatalog.load_default()


func test_catalog_is_valid() -> void:
	assert_eq(catalog.validate(), [], "maps.json sem erros")


func test_three_maps_with_four_challenges() -> void:
	assert_eq(catalog.count(), 3, "3 mapas")
	for i in range(catalog.count()):
		var map := catalog.map_at(i)
		assert_false(map.is_empty(), "mapa %d existe" % i)
		assert_eq((map.get("encounters", []) as Array).size(), 3, "3 desafios normais")
		assert_false((map.get("boss", {}) as Dictionary).is_empty(), "chefe presente")
		assert_eq(catalog.challenge_total(i), 4, "3 desafios + chefe")
		assert_eq(catalog.encounter(i, 3), map["boss"], "quarto desafio é o chefe")


func test_every_encounter_has_enemies() -> void:
	for i in range(catalog.count()):
		for j in range(4):
			var encounter := catalog.encounter(i, j)
			assert_false(encounter.is_empty(), "encontro %d/%d" % [i, j])
			assert_gt((encounter.get("enemies", []) as Array).size(), 0,
				"%s tem inimigos" % encounter.get("name", "?"))
