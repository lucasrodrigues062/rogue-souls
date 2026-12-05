extends GutTest
## Efeitos universais do ActorVisual: X no ponto de impacto e morte virando
## uma chama de alma branca (corpo desvanece, chama sobe).

var _visual: ActorVisual


func before_each() -> void:
	var body := Node2D.new()
	add_child_autofree(body)
	_visual = ActorVisual.new()
	_visual.radius = 0.6
	_visual.height = 1.6
	body.add_child(_visual)
	var spec := PaintedSpecs.for_class("andarilho")
	assert_false(spec.is_empty(), "manifest do Andarilho disponível")
	_visual.configure_painted(spec)


func test_flash_hit_spawns_damage_x() -> void:
	var before := _visual.get_child_count()
	_visual.flash_hit(0.1, Vector2.RIGHT)
	assert_eq(_visual.get_child_count(), before + 1, "X de dano criado")
	var mark := _visual.get_child(_visual.get_child_count() - 1) as Sprite2D
	assert_not_null(mark, "marca é um Sprite2D")
	assert_not_null(mark.texture, "marca tem textura")
	assert_eq(mark.z_index, 2, "X desenha sobre o corpo")


func test_death_spawns_soul_flame() -> void:
	var before := _visual.get_child_count()
	_visual.set_state("death")
	assert_eq(_visual.get_child_count(), before + 2, "clarão + âncora da chama")
	assert_eq(_visual.get("_body_fade"), 1.0, "corpo começa opaco (fade via tween)")


func test_soul_and_x_textures_are_generated() -> void:
	var soul: Texture2D = ActorVisual._build_soul_texture()
	assert_eq(soul.get_height(), 160, "chama é alta e estreita")
	var soul_img := soul.get_image()
	assert_gt(soul_img.get_pixel(32, 120).a, 0.5, "base da chama opaca")
	assert_lt(soul_img.get_pixel(0, 0).a, 0.1, "canto transparente")

	var x_tex: Texture2D = ActorVisual._build_x_texture()
	assert_eq(x_tex.get_width(), 64)
	assert_gt(x_tex.get_image().get_pixel(32, 32).a, 0.5, "centro do X opaco")
