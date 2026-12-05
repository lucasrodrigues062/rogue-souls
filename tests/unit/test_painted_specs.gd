extends GutTest
## Modo pintado (estilo Hades): todos os manifests de classe carregam com
## animações e texturas válidas (pipeline de extração em tools/).

const CLASS_IDS := ["barbaro", "assassino", "bardo", "bruxo", "cacador", "mago", "necromante", "paladino", "andarilho"]


func test_all_class_manifests_load() -> void:
	for class_id in CLASS_IDS:
		var spec := PaintedSpecs.for_class(class_id)
		assert_false(spec.is_empty(), "manifest de %s carregado" % class_id)
		var anims: Dictionary = spec.get("animations", {})
		assert_true(anims.has("idle"), "%s tem idle" % class_id)
		assert_true(anims.has("run"), "%s tem run" % class_id)
		assert_true(anims.has("attack"), "%s tem attack" % class_id)
		assert_true(anims.has("ultimate"), "%s tem ultimate" % class_id)
		var idle: Dictionary = anims.get("idle", {})
		var textures: Array = idle.get("textures", [])
		assert_gt(textures.size(), 0, "%s idle com texturas" % class_id)
		assert_gt(float(spec.get("units_per_px", 0.0)), 0.0, "%s com escala" % class_id)


func test_unknown_class_returns_empty() -> void:
	assert_true(PaintedSpecs.for_class("inexistente").is_empty(), "classe sem manifest -> vazio")


func test_enemy_manifest_loads() -> void:
	var spec := PaintedSpecs.for_class("cavaleiro_vazio")
	assert_false(spec.is_empty(), "manifest do Cavaleiro Vazio carregado")
	var anims: Dictionary = spec.get("animations", {})
	for name in ["idle", "run", "attack", "skill_slam", "hurt", "death"]:
		assert_true(anims.has(name), "inimigo tem %s" % name)
		var textures: Array = anims[name].get("textures", [])
		assert_gt(textures.size(), 0, "%s do inimigo com texturas" % name)
	# 3 m de altura (1 unidade ≈ 2,77 m de escala visual do protagonista)
	assert_almost_eq(float(spec.get("height_units", 0.0)), 8.3, 0.2, "altura visual de 3 m")
