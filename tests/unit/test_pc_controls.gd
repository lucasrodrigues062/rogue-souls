extends GutTest
## Controles de PC estilo LoL: destino do clique direito e ataque mirando no
## cursor (hitbox avança na direção da mira).


func test_click_target_sets_movement_direction() -> void:
	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(player)
	await get_tree().process_frame
	player._click_target = player.global_position + Vector2(4.0, 0.0)
	player._click_move_active = true
	var direction: Vector2 = player._movement_direction()
	assert_almost_eq(direction.x, 1.0, 0.01, "segue o destino à direita")
	assert_almost_eq(direction.y, 0.0, 0.01)


func test_reaching_target_stops_movement() -> void:
	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(player)
	await get_tree().process_frame
	player._click_target = player.global_position
	player._click_move_active = true
	assert_eq(player._movement_direction(), Vector2.ZERO, "parou ao chegar")
	assert_false(player._click_move_active, "destino consumido")


func test_hitbox_moves_toward_aim() -> void:
	var holder := Node2D.new()
	add_child_autofree(holder)
	var attacks := AttackSystem.new()
	holder.add_child(attacks)
	var stamina := StaminaComponent.new()
	stamina.setup(100.0)
	attacks.stamina = stamina
	var hitbox := (load("res://scenes/combat/hitbox.tscn") as PackedScene).instantiate()
	holder.add_child(hitbox)
	attacks.hitbox = hitbox
	attacks.light_combo = [{
		"startup": 0.01, "active": 0.01, "recovery": 0.01,
		"damage": 10.0, "stamina_cost": 1.0, "range": 4.0,
	}]
	attacks.aim_direction = Vector2.RIGHT
	assert_true(attacks.try_attack("light"))
	attacks.update(0.02) # startup -> active
	assert_gt(hitbox.position.x, 1.0, "hitbox avança na direção da mira")
	assert_almost_eq(hitbox.position.y, 0.0, 0.01)
	attacks.update(0.02) # active -> recovery
	attacks.update(0.02) # recovery -> fim
	assert_false(attacks.is_attacking, "ataque termina")
