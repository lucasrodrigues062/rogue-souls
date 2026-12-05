extends Node2D
## Greybox arena for US1 validation (playtests P1-P4).

func _ready() -> void:
	# US1 standalone path: wire player death to the main game flow (SC-004).
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var player: Node = players[0]
		if player.has_signal("player_died") and not player.player_died.is_connected(_on_player_died):
			player.player_died.connect(_on_player_died)


func _on_player_died() -> void:
	var flow := get_tree().current_scene
	if flow != null and flow.has_method("on_player_died"):
		flow.on_player_died()
