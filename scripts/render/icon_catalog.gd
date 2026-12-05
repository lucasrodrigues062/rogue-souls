class_name IconCatalog
extends RefCounted
## Ícones de classe (crest) e de habilidades, gerados por
## `tools/extract_icons.ps1` a partir das folhas `icon_skill_classe_pt*.jpg`.
## Layout: assets/icons/classes/<classe>_crest.png e
## assets/icons/skills/<classe>_<slot>.png (slot = passive|s1|s2|s3|ult).

const CLASS_ICON_PATH := "res://assets/icons/classes/%s_crest.png"
const SKILL_ICON_PATH := "res://assets/icons/skills/%s_%s.png"

## Classes do protótipo do plano (guerreiro/arqueiro/elemental) usam a arte das
## classes equivalentes do design (barbaro/cacador/mago) até a migração dos IDs
## da feature 003.
const ART_ALIASES := {
	"guerreiro": "barbaro",
	"arqueiro": "cacador",
	"elemental": "mago",
}


static func art_class(class_id: String) -> String:
	return str(ART_ALIASES.get(class_id, class_id))


static func crest(class_id: String) -> Texture2D:
	return _load(CLASS_ICON_PATH % art_class(class_id))


static func skill_icon(class_id: String, slot: String) -> Texture2D:
	return _load(SKILL_ICON_PATH % [art_class(class_id), slot])


static func has_class_icons(class_id: String) -> bool:
	return ResourceLoader.exists(CLASS_ICON_PATH % art_class(class_id))


static func _load(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D
