extends GutTest
## HUD: barra do chefe aparece quando há um nó no grupo "boss" com Health e
## some quando ele morre.


func test_boss_bar_binds_and_hides_on_death() -> void:
	var boss := Node2D.new()
	var health := HealthComponent.new()
	health.name = "Health"
	boss.add_child(health)
	add_child_autofree(boss)
	boss.add_to_group("boss")
	health.setup(200.0)
	health.take_damage(50.0)

	var wrapper := Node.new()
	add_child_autofree(wrapper)
	var hud := (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate()
	wrapper.add_child(hud)
	for i in range(3):
		await get_tree().process_frame
	assert_true(hud.boss_bar.visible, "barra do chefe visível")
	assert_eq(hud.boss_bar.max_value, 200.0, "max do chefe")
	assert_eq(hud.boss_bar.value, 150.0, "vida atual do chefe")

	health.take_damage(200.0)
	await get_tree().process_frame
	assert_false(hud.boss_bar.visible, "barra some na morte do chefe")
