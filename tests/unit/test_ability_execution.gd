extends GutTest
## Feature 003/T21–T23: executor de primitivas e absorção de escudo.


func test_damage_area_hits_enemies_in_radius() -> void:
	var player := Node2D.new()
	add_child_autofree(player)
	player.global_position = Vector2.ZERO
	var near := _enemy_at(Vector2(2.0, 0.0))
	var far := _enemy_at(Vector2(9.0, 0.0))
	var executor := AbilityExecutor.new(player)
	executor.execute({
		"primitives": [{
			"type": "damage_area",
			"params": {"shape": "circle", "radius": 5.0, "damage": 30.0, "element": "physical"},
		}],
	}, Vector2.ZERO, Vector2.RIGHT)
	assert_eq(near.get_node("Health").health, 70.0, "inimigo dentro do raio recebe dano")
	assert_eq(far.get_node("Health").health, 100.0, "inimigo fora do raio intacto")


func test_cone_only_hits_forward() -> void:
	var player := Node2D.new()
	add_child_autofree(player)
	player.global_position = Vector2.ZERO
	var front := _enemy_at(Vector2(3.0, 0.0))
	var behind := _enemy_at(Vector2(-3.0, 0.0))
	var executor := AbilityExecutor.new(player)
	executor.execute({
		"primitives": [{
			"type": "damage_area",
			"params": {"shape": "cone", "radius": 4.0, "angle": 80.0,
				"damage": 20.0, "element": "physical"},
		}],
	}, Vector2.ZERO, Vector2.RIGHT)
	assert_eq(front.get_node("Health").health, 80.0, "cone atinge à frente")
	assert_eq(behind.get_node("Health").health, 100.0, "cone ignora atrás")


func test_shield_absorbs_before_health() -> void:
	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(player)
	await get_tree().process_frame
	var max_health: float = player.health.max_health
	player.grant_shield(50.0, 5.0)
	var hurtbox: Hurtbox = player.get_node("Hurtbox")
	hurtbox.receive_hit(20.0, null)
	assert_eq(player.shield_hp, 30.0, "escudo absorve 20")
	assert_eq(player.health.health, max_health, "vida intacta sob escudo")
	hurtbox.receive_hit(40.0, null)
	assert_eq(player.shield_hp, 0.0, "escudo esgotado")
	assert_eq(player.health.health, max_health - 10.0, "excedente atinge a vida")


func _enemy_at(pos: Vector2) -> Node2D:
	var enemy := Node2D.new()
	enemy.global_position = pos
	var health := HealthComponent.new()
	health.name = "Health"
	enemy.add_child(health)
	var hurt := (load("res://scenes/combat/hurtbox.tscn") as PackedScene).instantiate()
	hurt.name = "Hurtbox"
	enemy.add_child(hurt)
	add_child_autofree(enemy)
	enemy.add_to_group("enemy")
	health.setup(100.0)
	return enemy
