extends CanvasLayer
## HUD: vida, stamina, frascos, feedback de dano (FR-008, FR-021).

var _player: Node = null
var _flash_tween: Tween = null
var _stamina_tween: Tween = null

@onready var health_bar: ProgressBar = $Margin/VBox/HealthBar
@onready var stamina_bar: ProgressBar = $Margin/VBox/StaminaBar
@onready var flask_label: Label = $Margin/VBox/FlaskLabel
@onready var flash: ColorRect = $Flash
@onready var class_icon: TextureRect = $ClassMargin/ClassIcon


func _ready() -> void:
	flash.modulate.a = 0.0
	_find_player()
	if _player != null:
		_bind_player(_player)


func _find_player() -> void:
	# Prefer the Player sibling inside the same room/arena scene (avoids
	# grabbing a not-yet-freed player from a previous room).
	var parent := get_parent()
	if parent != null:
		var sibling := parent.get_node_or_null("Player")
		if sibling != null:
			_player = sibling
			return
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_player = players[0]


func _bind_player(player: Node) -> void:
	var health: HealthComponent = player.get_node("Health")
	var stamina: StaminaComponent = player.get_node("Stamina")
	health_bar.max_value = health.max_health
	health_bar.value = health.health
	stamina_bar.max_value = stamina.max_stamina
	stamina_bar.value = stamina.stamina
	health.health_changed.connect(func(current: float, _max: float) -> void:
		health_bar.value = current)
	stamina.stamina_changed.connect(func(current: float, _max: float) -> void:
		stamina_bar.value = current)
	health.died.connect(func(_v: Node) -> void: _on_player_hit(999.0))
	player.get_node("Hurtbox").damaged.connect(_on_player_hit)
	player.flask_used.connect(_on_flask_used)
	stamina.exhausted.connect(_on_stamina_exhausted)
	if player.has_signal("class_changed"):
		player.class_changed.connect(_on_class_changed)
		_on_class_changed(str(player.get("class_id")))
	_update_flasks(player.flask_charges)


## Crest da classe derivada no HUD (quando houver ícone).
func _on_class_changed(class_id: String) -> void:
	var crest := IconCatalog.crest(class_id)
	class_icon.texture = crest
	class_icon.visible = crest != null


## Feedback de stamina insuficiente (T069): piscada vermelha na barra.
func _on_stamina_exhausted() -> void:
	if _stamina_tween != null:
		_stamina_tween.kill()
	stamina_bar.modulate = Color(1.0, 0.35, 0.35)
	_stamina_tween = create_tween()
	_stamina_tween.tween_property(stamina_bar, "modulate", Color.WHITE, 0.4)


func _on_player_hit(_amount: float, _source: Node = null, _element: String = "physical") -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	flash.modulate.a = 0.45
	_flash_tween = create_tween()
	_flash_tween.tween_property(flash, "modulate:a", 0.0, 0.35)


func _on_flask_used(remaining: int) -> void:
	_update_flasks(remaining)


func _update_flasks(count: int) -> void:
	flask_label.text = "Frascos: %d" % count
