class_name PaintedSpecs
extends RefCounted
## Manifests de animação "pintada" (estilo Hades) por classe.
## Fonte: `data/characters/<classe>.json` gerado pelo pipeline de extração
## (folhas em `characters_animations_raw/`). As texturas são carregadas aqui
## e entregues ao ActorVisual.configure_painted().

const MANIFESTS := {
	"barbaro": "res://data/characters/barbaro.json",
	"assassino": "res://data/characters/assassino.json",
	"bardo": "res://data/characters/bardo.json",
	"bruxo": "res://data/characters/bruxo.json",
	"cacador": "res://data/characters/cacador.json",
	"mago": "res://data/characters/mago.json",
	"necromante": "res://data/characters/necromante.json",
	"paladino": "res://data/characters/paladino.json",
	"andarilho": "res://data/characters/andarilho.json",
	"cavaleiro_vazio": "res://data/characters/cavaleiro_vazio.json",
}


static func has_class(class_id: String) -> bool:
	return MANIFESTS.has(class_id)


## Retorna a spec com `animations[nome].textures` carregadas, ou {}.
static func for_class(class_id: String) -> Dictionary:
	if not MANIFESTS.has(class_id):
		return {}
	var path: String = MANIFESTS[class_id]
	if not FileAccess.file_exists(path):
		push_warning("PaintedSpecs: manifest ausente %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_warning("PaintedSpecs: JSON inválido em %s" % path)
		return {}
	var spec: Dictionary = parsed
	spec["class_id"] = class_id
	var anims: Dictionary = spec.get("animations", {})
	for anim_name in anims.keys():
		var anim: Dictionary = anims[anim_name]
		var textures: Array = []
		for frame_path in anim.get("frames", []):
			var tex: Texture2D = load(str(frame_path))
			if tex != null:
				textures.append(tex)
		anim["textures"] = textures
	return spec
