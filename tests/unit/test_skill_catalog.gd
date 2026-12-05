extends GutTest
## Gate T8 (quickstart.md): catálogo íntegro — FR-013/V8, ≥60 nós, ≥6 ramos.


const BRANCHES := ["necromante", "elemental", "guerreiro", "arqueiro", "bruxo", "paladino"]
const EFFECT_TYPES := [
	"modify_stat", "add_damage_type", "on_hit",
	"projectile_mod", "summon_ally", "defense",
]


func test_catalog_has_at_least_60_nodes() -> void:
	var catalog := SkillCatalog.load_default()
	assert_gte(catalog.nodes.size(), 60, "FR-013: >= 60 nós")


func test_catalog_has_all_six_branches() -> void:
	var catalog := SkillCatalog.load_default()
	var present: Dictionary = {}
	for id in catalog.nodes:
		present[str(catalog.nodes[id].get("branch", ""))] = true
	for branch in BRANCHES:
		assert_true(present.has(branch), "ramo ausente: %s (FR-013)" % branch)
	assert_gte(present.size(), 6, ">= 6 ramos")


func test_ids_unique_and_prefixed_by_branch() -> void:
	var catalog := SkillCatalog.load_default()
	var seen: Dictionary = {}
	for id in catalog.nodes:
		assert_false(seen.has(id), "id duplicado: %s" % id)
		seen[id] = true
		var node: Dictionary = catalog.nodes[id]
		var branch: String = str(node.get("branch", ""))
		assert_true(id.begins_with(branch.left(5)) or id.contains(branch.left(4)),
			"id %s não carrega prefixo do ramo %s" % [id, branch])


func test_validation_passes() -> void:
	var catalog := SkillCatalog.load_default()
	var errors: Array = catalog.validate()
	assert_eq(errors, [], "V8: catálogo sem erros de validação")


func test_costs_positive_and_effects_typed() -> void:
	var catalog := SkillCatalog.load_default()
	for id in catalog.nodes:
		var node: Dictionary = catalog.nodes[id]
		assert_gt(int(node.get("cost", 0)), 0, "%s: custo >= 1 (V4)" % id)
		var effects: Array = node.get("effects", [])
		assert_gt(effects.size(), 0, "%s: ao menos 1 efeito (FR-015)" % id)
		for effect in effects:
			assert_true(EFFECT_TYPES.has(str(effect.get("type", ""))),
				"%s: tipo de efeito inválido %s" % [id, effect.get("type")])
