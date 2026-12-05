extends GutTest
## Piloto do modo pintado (estilo Hades): o manifest do Bárbaro carrega com
## animações e texturas válidas (PaintedSpecs + pipeline de extração).


func test_barbaro_manifest_loads() -> void:
	var spec := PaintedSpecs.for_class("barbaro")
	assert_false(spec.is_empty(), "manifest do Bárbaro carregado")
	var anims: Dictionary = spec.get("animations", {})
	for name in ["idle", "run", "attack", "skill_slam", "skill_roar", "skill_charge", "ultimate"]:
		assert_true(anims.has(name), "animação %s presente" % name)
		var anim: Dictionary = anims[name]
		var textures: Array = anim.get("textures", [])
		assert_gt(textures.size(), 0, "%s com texturas carregadas" % name)
		assert_gt(int((anim.get("canvas", [0, 0]) as Array)[0]), 0, "%s canvas válido" % name)
	assert_gt(float(spec.get("units_per_px", 0.0)), 0.0, "escala definida")


func test_unknown_class_returns_empty() -> void:
	assert_true(PaintedSpecs.for_class("inexistente").is_empty(), "classe sem manifest -> vazio")
