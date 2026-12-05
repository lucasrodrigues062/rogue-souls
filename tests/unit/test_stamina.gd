extends GutTest
## Gate T1 (quickstart.md): stamina gating — FR-001, data-model V2.
## "Ação exige stamina >= custo; regenera fora de ação."


func test_action_denied_when_stamina_insufficient() -> void:
	var st: StaminaComponent = StaminaComponent.new()
	add_child_autofree(st)
	st.setup(100.0, 25.0, 0.6)
	st.spend(80.0)
	assert_false(st.can_spend(30.0), "cannot afford 30 with 20 left")
	assert_false(st.spend(30.0), "spend must fail below cost (V2)")
	assert_eq(st.stamina, 20.0, "failed spend must not drain stamina")
	assert_true(st.is_exhausted, "denied action marks exhaustion")


func test_action_allowed_and_drains_when_sufficient() -> void:
	var st: StaminaComponent = StaminaComponent.new()
	add_child_autofree(st)
	st.setup(100.0)
	assert_true(st.can_spend(40.0))
	assert_true(st.spend(40.0))
	assert_eq(st.stamina, 60.0)
	assert_false(st.is_exhausted)


func test_stamina_regen_after_delay_outside_actions() -> void:
	var st: StaminaComponent = StaminaComponent.new()
	add_child_autofree(st)
	st.setup(100.0, 25.0, 0.6)
	st.spend(50.0)
	st.regen(0.3) # inside delay: no regen
	assert_eq(st.stamina, 50.0, "no regen during delay window")
	st.regen(1.0) # delay had 0.3s left: 0.7s carryover at 25/s => 67.5
	assert_almost_eq(st.stamina, 67.5, 0.01, "regen resumes after delay")
	st.refill()
	assert_eq(st.stamina, 100.0)
