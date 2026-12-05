extends CanvasLayer
## HUD com a arte da folha de UI: retrato da classe + vida/mana/stamina e a
## barra de habilidades (ícones do kit da classe derivada).

## Posições (razão do tamanho da barra) dos slots na arte da ability bar.
const SLOTS := [
	{ "slot": "s1", "x": 0.235, "y": 0.645, "size": 46 },
	{ "slot": "s2", "x": 0.347, "y": 0.645, "size": 46 },
	{ "slot": "s3", "x": 0.465, "y": 0.645, "size": 46 },
	{ "slot": "ult", "x": 0.650, "y": 0.645, "size": 68 },
	{ "slot": "passive", "x": 0.797, "y": 0.645, "size": 42 },
]
const CREST_SLOT := { "x": 0.115, "y": 0.630, "size": 58 }
const ABILITY_FALLBACK_SIZE := Vector2(700, 197)

var _player: Node = null
var _boss_node: Node = null
var _flash_tween: Tween = null
var _stamina_tween: Tween = null

@onready var health_bar: TextureProgressBar = $PlayerFrame/HealthBar
@onready var mana_bar: TextureProgressBar = $PlayerFrame/ManaBar
@onready var stamina_bar: TextureProgressBar = $PlayerFrame/StaminaBar
@onready var portrait_crest: TextureRect = $PlayerFrame/Crest
@onready var ability_icons: Control = $AbilityBar/Icons
@onready var flask_label: Label = $FlaskLabel
@onready var boss_bar: TextureProgressBar = $BossBar
@onready var flash: ColorRect = $Flash


func _ready() -> void:
	flash.modulate.a = 0.0
	boss_bar.visible = false
	_find_player()
	if _player != null:
		_bind_player(_player)
	call_deferred("_bind_boss")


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
	_bind_mana(player)
	health.died.connect(func(_v: Node) -> void: _on_player_hit(999.0))
	player.get_node("Hurtbox").damaged.connect(_on_player_hit)
	player.flask_used.connect(_on_flask_used)
	stamina.exhausted.connect(_on_stamina_exhausted)
	if player.has_signal("class_changed"):
		player.class_changed.connect(_on_class_changed)
		_on_class_changed(str(player.get("class_id")))
	_update_flasks(player.flask_charges)


func _bind_mana(player: Node) -> void:
	var mana := player.get_node_or_null("Mana") as ManaComponent
	if mana == null:
		mana_bar.visible = false
		return
	mana_bar.max_value = mana.max_mana
	mana_bar.value = mana.mana
	mana.mana_changed.connect(func(current: float, _max: float) -> void:
		mana_bar.value = current)


## Barra do chefe (arte da folha): aparece quando há um nó no grupo "boss".
func _bind_boss() -> void:
	bind_boss_to(get_tree().get_first_node_in_group("boss"))


## Liga a barra a um chefe específico (a arena spawna o chefe numa onda).
func bind_boss_to(boss: Node) -> void:
	if boss == null or boss == _boss_node:
		return
	var health := boss.get_node_or_null("Health") as HealthComponent
	if health == null:
		return
	_boss_node = boss
	boss_bar.max_value = health.max_health
	boss_bar.value = health.health
	boss_bar.visible = true
	health.health_changed.connect(func(current: float, _max: float) -> void:
		boss_bar.value = current)
	health.died.connect(func(_victim: Node) -> void:
		boss_bar.visible = false)


## Retrato + ícones do kit da classe derivada na barra de habilidades.
func _on_class_changed(class_id: String) -> void:
	var crest := IconCatalog.crest(class_id)
	portrait_crest.texture = crest
	portrait_crest.visible = crest != null
	for child in ability_icons.get_children():
		child.queue_free()
	var bar_size := ability_icons.size
	if bar_size.x <= 1.0:
		bar_size = ABILITY_FALLBACK_SIZE
	_add_slot_icon(crest, CREST_SLOT, bar_size)
	for entry in SLOTS:
		var tex := IconCatalog.skill_icon(class_id, str(entry["slot"]))
		_add_slot_icon(tex, entry, bar_size)


func _add_slot_icon(tex: Texture2D, entry: Dictionary, bar_size: Vector2) -> void:
	if tex == null:
		return
	var px := float(entry["size"])
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = Vector2(px, px)
	rect.position = Vector2(
		bar_size.x * float(entry["x"]) - px * 0.5,
		bar_size.y * float(entry["y"]) - px * 0.5)
	ability_icons.add_child(rect)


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
