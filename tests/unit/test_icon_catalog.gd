extends GutTest
## Ícones de classe/skill gerados por tools/extract_icons.ps1 (assets/icons).

const CLASS_IDS := ["barbaro", "cacador", "mago", "bruxo", "necromante", "paladino", "assassino", "bardo"]
const SLOTS := ["passive", "s1", "s2", "s3", "ult"]


func test_crests_and_skill_icons_load() -> void:
	for class_id in CLASS_IDS + ["andarilho"]:
		assert_not_null(IconCatalog.crest(class_id), "crest %s" % class_id)
		for slot in SLOTS:
			assert_not_null(IconCatalog.skill_icon(class_id, slot), "%s_%s" % [class_id, slot])


func test_missing_icons_are_null() -> void:
	assert_null(IconCatalog.crest("inexistente"), "classe sem arte -> null")
	assert_null(IconCatalog.skill_icon("inexistente", "s1"), "skill sem arte -> null")
