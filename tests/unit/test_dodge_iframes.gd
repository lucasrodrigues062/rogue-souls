extends GutTest
## Gate T2 (quickstart.md): dodge i-frame window — FR-002.
## Dano zerado dentro da janela de invencibilidade; dano aplicado fora dela.


func _make_dodge() -> DodgeComponent:
	var dodge: DodgeComponent = DodgeComponent.new()
	add_child_autofree(dodge)
	return dodge


func test_iframes_active_within_window_then_expire() -> void:
	var dodge := _make_dodge()
	dodge.stamina = StaminaComponent.new()
	add_child_autofree(dodge.stamina)
	dodge.stamina.setup(100.0)
	dodge.hurtbox = Hurtbox.new()
	add_child_autofree(dodge.hurtbox)
	dodge.hurtbox.health = HealthComponent.new()
	add_child_autofree(dodge.hurtbox.health)
	dodge.hurtbox.health.setup(100.0)

	assert_true(dodge.try_dodge(Vector2.RIGHT), "dodge with enough stamina")
	assert_true(dodge.has_iframes(), "i-frames active right after dodge starts")
	assert_true(dodge.hurtbox.invincible, "hurtbox invincible during i-frames")
	assert_eq(dodge.hurtbox.receive_hit(50.0), 0.0, "no damage inside i-frames (FR-002)")

	dodge.update(0.1) # still inside 0.3s window
	assert_true(dodge.has_iframes())

	dodge.update(0.5) # window expired
	assert_false(dodge.has_iframes(), "i-frames expire after window")
	assert_false(dodge.hurtbox.invincible)
	assert_eq(dodge.hurtbox.receive_hit(50.0), 50.0, "damage applies after i-frames")


func test_dodge_denied_without_stamina() -> void:
	var dodge := _make_dodge()
	dodge.stamina = StaminaComponent.new()
	add_child_autofree(dodge.stamina)
	dodge.stamina.setup(100.0)
	dodge.stamina.spend(90.0) # 10 left, dodge costs 25 (V2)

	assert_false(dodge.try_dodge(Vector2.RIGHT), "dodge denied below cost")
	assert_false(dodge.has_iframes())
