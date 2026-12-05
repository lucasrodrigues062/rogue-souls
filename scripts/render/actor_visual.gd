class_name ActorVisual
extends Node2D
## Visual isométrico de um ator (pesquisa R1): é filho do corpo físico
## (CharacterBody2D, espaço lógico), sincroniza sua posição com a projeção
## iso do corpo e ordena profundidade via `z_index` no corpo (chave
## (x + y) * 4; o chão fica em z -1000 e sempre desenha abaixo dos atores).
##
## Dois modos de apresentação:
##  - greybox (padrão, sem folha configurada): cilindro projetado desenhado
##    em `_draw` — fallback para testes e cenas sem arte;
##  - sprite (após `configure(SheetRegistry.spec_for(id))`): Sprite2D com
##    animação por estado (idle/walk/attack/windup/hurt/death) e direção
##    escolhida pela projeção iso de `facing`. Escala 1 texel = 1 px de tela
##    (`size_mult / Iso.ZOOM`), filtro nearest, pés alinhados na origem do
##    ator; sombra elíptica no lugar do cilindro.
##
## Contrato de tint preservado: os controladores continuam atribuindo
## `color`, `facing` e `size_mult`. `color` vira modulate quando difere da
## cor base capturada em `_ready` (telegraf amarelo, fase 2 roxo, morte
## cinza); a cor base mantém o sprite sem tinta.

@export var radius: float = 0.6 ## raio de pegada (unidades lógicas)
@export var height: float = 1.6 ## altura do corpo acima do chão
@export var size_mult: float = 1.0

@export var color: Color = Color.WHITE:
	set(value):
		color = value
		_apply_tint()
		queue_redraw()

## Direção lógica do ator (marca de facing projetada).
var facing: Vector2 = Vector2(0, 1):
	set(value):
		facing = value
		queue_redraw()

const DEFAULT_CELL := Vector2(64, 64)
const FEET_FRAC := 0.9 ## fração da célula (de cima) onde os pés tocam o chão
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.3)

var _spec: Dictionary = {}
var _attack_alt: bool = false
var _state: String = "idle"
var _locomotion: String = "idle"
var _busy: bool = false
var _frame: int = 0
var _frame_t: float = 0.0
var _sprite: Sprite2D = null
var _base_tint: Color = Color.WHITE
var _flash_left: float = 0.0
var _iframes: bool = false
var _anim_t: float = 0.0
var _health: HealthComponent = null
var _sprite_top: float = -4.0
var _painted: Dictionary = {} # spec pintada (estilo Hades)
var _painted_anim: String = "idle"
var _painted_texts: Array = []
var _painted_frame: int = 0
var _painted_t: float = 0.0
var _painted_fps: float = 8.0
var _painted_loop: bool = true
var _painted_manual: bool = false


func _ready() -> void:
	# garante desenho inicial mesmo sem mudanças de property
	_base_tint = color
	_apply_tint()
	queue_redraw()


## Configura a folha do ator (SheetRegistry.spec_for). Espec vazia volta ao
## modo greybox.
func configure(spec: Dictionary) -> void:
	_spec = spec
	_state = "idle"
	_locomotion = "idle"
	_busy = false
	_frame = 0
	_frame_t = 0.0
	_ensure_sprite()
	if _sprite != null:
		_sprite.visible = not spec.is_empty()
	_apply_tint()
	queue_redraw()


## Usa a folha de ataque alternativa (estocada) quando true.
func set_attack_alt(alt: bool) -> void:
	_attack_alt = alt


## Configura o modo "pintado" (estilo Hades) a partir de um manifest da
## classe (PaintedSpecs.for_class). Mantém estado/tint/flash/i-frames.
func configure_painted(spec: Dictionary) -> void:
	if spec.is_empty():
		return
	_painted = spec
	_spec = {}
	_state = "idle"
	_locomotion = "idle"
	_busy = false
	_ensure_sprite()
	if _sprite != null:
		_sprite.visible = true
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_sprite.region_enabled = false
	_paint_anim("idle")
	_apply_tint()
	queue_redraw()


## Toca uma animação pintada explicitamente (preview/skills). Enquanto o
## modo manual estiver ativo, o estado do ator não sobrescreve a animação.
func play_painted(anim_name: String) -> void:
	_painted_manual = true
	_paint_anim(anim_name)


## Avança o estado visual.
##  - "idle"/"walk": locomoção — nunca interrompem um one-shot em curso;
##  - "windup": prende o frame 0 do golpe (pose de carregamento);
##  - "attack"/"hurt"/"death": one-shots; com `force=false` só aplicam se
##    nada estiver tocando (dano leve durante o golpe não desmonta a anim).
func set_state(next: String, force: bool = true) -> void:
	if next == "idle" or next == "walk":
		_locomotion = next
		if _busy:
			return
		if _state != next:
			_state = next
			_frame = 0
			_frame_t = 0.0
		return
	if not force and _busy:
		return
	_state = next
	_frame = 0
	_frame_t = 0.0
	_busy = true
	_painted_manual = false


func _process(delta: float) -> void:
	var body := get_parent() as Node2D
	if body == null:
		return
	position = Iso.project(body.global_position) - body.global_position
	# ordenação de profundidade isométrica: z_index = altura projetada
	# (chave (x + y) / 2 × 8; contentor y-sort desempata empates)
	body.z_index = int(round((body.global_position.x + body.global_position.y) * 4.0))
	_update_sprite(delta)
	_anim_t += delta
	var was_flashing := _flash_left > 0.0
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
	if was_flashing or _iframes:
		_refresh_modulate()


func _draw() -> void:
	if (not _spec.is_empty() or not _painted.is_empty()) and _sprite != null:
		# modo sprite: sombra elíptica no plano do chão
		var sr := radius * size_mult * sqrt(2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, sr, SHADOW_COLOR)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if _health != null and not _health.is_dead and _health.health < _health.max_health:
			_draw_health_bar()
		return
	var r := radius * size_mult
	var h := height * size_mult
	# projeção de círculo = elipse 2:1 alinhada (rx = r·√2, ry = rx / 2)
	var rx := r * sqrt(2.0)
	# elipse de base primeiro (metade de trás fica coberta pelo corpo)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, rx, color.darkened(0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# corpo
	draw_rect(Rect2(-rx, -h, rx * 2.0, h), color, true)
	# elipse de topo (tampa do cilindro)
	draw_set_transform(Vector2(0.0, -h), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, rx, color.lightened(0.15))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# bico de facing: ponto na borda da elipse na direção lógica projetada
	var f := facing
	if f.length_squared() > 0.0001:
		var nose := Iso.project(f.normalized() * r)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_circle(nose, r * 0.3, color.darkened(0.45))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- modo sprite -----------------------------------------------------------

func _ensure_sprite() -> void:
	if _sprite != null or not is_inside_tree():
		return
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.region_enabled = true
	_sprite.centered = true
	add_child(_sprite)


func _apply_tint() -> void:
	_refresh_modulate()


## Modulate consolidado: tint de estado (telegraf/fase/morte), flash branco
## de acerto e piscada de i-frames na esquiva (T069).
func _refresh_modulate() -> void:
	if _sprite == null or not is_node_ready():
		return
	var tint := Color.WHITE if color.is_equal_approx(_base_tint) else color
	if _flash_left > 0.0:
		tint = Color(tint.r * 1.9, tint.g * 1.9, tint.b * 1.9, tint.a)
	if _iframes:
		tint.a *= 0.45 + 0.55 * absf(sin(_anim_t * 34.0))
	_sprite.modulate = tint


## Flash branco curto ao levar/levar acerto (juice — T069).
func flash_hit(duration: float = 0.08) -> void:
	_flash_left = maxf(_flash_left, duration)
	_refresh_modulate()


## Piscada de invencibilidade durante a esquiva (T069).
func set_iframes(active: bool) -> void:
	if _iframes == active:
		return
	_iframes = active
	_refresh_modulate()


## Liga a barra de vida flutuante acima do sprite (inimigos — T069).
func bind_health(health: HealthComponent) -> void:
	_health = health
	if _health != null and not _health.health_changed.is_connected(_on_health_changed):
		_health.health_changed.connect(_on_health_changed)
	queue_redraw()


func _on_health_changed(_current: float, _max_value: float) -> void:
	queue_redraw()


## Cópia fantasma do sprite atual que desvanece (rastro da esquiva — T069).
func spawn_afterimage(alpha: float = 0.3) -> void:
	if _sprite == null or not is_inside_tree():
		return
	if _spec.is_empty() and _painted.is_empty():
		return
	var root := get_tree().current_scene
	if root == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.texture
	ghost.flip_h = _sprite.flip_h
	ghost.centered = _sprite.centered
	ghost.offset = _sprite.offset
	ghost.scale = _sprite.scale
	if _painted.is_empty():
		ghost.region_enabled = true
		ghost.region_rect = _sprite.region_rect
		ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		ghost.region_enabled = false
		ghost.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var tint := Color.WHITE if color.is_equal_approx(_base_tint) else color
	tint.a = alpha
	ghost.modulate = tint
	root.add_child(ghost)
	ghost.global_position = global_position
	var body := get_parent() as Node2D
	ghost.z_index = (body.z_index if body != null else 0) - 1
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tween.tween_callback(ghost.queue_free)


func _draw_health_bar() -> void:
	var ratio := clampf(_health.ratio(), 0.0, 1.0)
	var w := 1.6 * size_mult
	var h := 0.16 * size_mult
	var y := _sprite_top - 0.3 * size_mult
	var bg := Rect2(-w * 0.5, y, w, h)
	draw_rect(bg, Color(0.04, 0.04, 0.06, 0.85), true)
	draw_rect(Rect2(-w * 0.5 + 0.03 * size_mult, y + 0.03 * size_mult,
			(w - 0.06 * size_mult) * ratio, h - 0.06 * size_mult),
			Color(0.86, 0.18, 0.16), true)
	draw_rect(bg, Color(0.0, 0.0, 0.0, 0.9), false, 0.03 * size_mult)


## Estado → spec (windup usa a pose do golpe; idle usa o frame parado da
## caminhada; attack_alt = folha de estocada quando equipada).
func _resolve_spec() -> Dictionary:
	var key := _state
	match key:
		"windup":
			key = "attack"
		"idle":
			key = "walk"
	if key == "attack" and _attack_alt and _spec.has("attack_alt"):
		key = "attack_alt"
	return _spec.get(key, {})


## Entrada da direção atual na spec (int puro ou dict com row/cell/x0/flip).
func _row_entry(spec: Dictionary) -> Dictionary:
	var rows: Variant = spec.get("rows", {})
	if not (rows is Dictionary):
		return {}
	var dirs := rows as Dictionary
	var dir := _direction()
	var entry: Variant = dirs.get(dir, dirs.get("any", dirs.get("down", null)))
	if entry == null:
		return {}
	if entry is Dictionary:
		return entry as Dictionary
	return {"row": int(entry)}


## Direção de tela da marca de facing: projeta e usa o eixo dominante
## (os sprites são desenhados em espaço de tela — research R1).
func _direction() -> String:
	var s := Iso.project(facing)
	if absf(s.x) >= absf(s.y):
		return "right" if s.x >= 0.0 else "left"
	return "down" if s.y >= 0.0 else "up"


## Debug: estado/direção/linha atuais (usado pelo preview de arte).
func debug_info() -> Dictionary:
	var entry := _row_entry(_resolve_spec()) if not _spec.is_empty() else {}
	return {
		"state": _state,
		"dir": _direction(),
		"row": int(entry.get("row", -1)),
		"frame": _frame,
		"hp": _health.health if _health != null else -1.0,
		"max": _health.max_health if _health != null else -1.0
	}


func _update_sprite(delta: float) -> void:
	if not _painted.is_empty():
		_update_painted_sprite(delta)
		return
	if _sprite == null or _spec.is_empty():
		return
	var spec := _resolve_spec()
	if spec.is_empty():
		return
	var entry := _row_entry(spec)
	if entry.is_empty():
		return
	var cell: Vector2 = entry.get("cell", DEFAULT_CELL)
	var frames: int = maxi(int(entry.get("frames", spec.get("frames", 1))), 1)
	var x0: int = int(entry.get("x0", 0))
	var row: int = int(entry.get("row", 0))
	var flip: bool = bool(entry.get("flip", false))
	if _frame >= frames:
		_frame = 0	# avanço de animação (idle/windup prendem o frame 0)
	if _state != "idle" and _state != "windup" and frames > 1:
		_frame_t += delta
		var spf := 1.0 / maxf(float(spec.get("fps", 10.0)), 0.01)
		while _frame_t >= spf:
			_frame_t -= spf
			_frame += 1
			if _frame >= frames:
				if _state == "attack" or _state == "hurt":
					# one-shot terminou → volta à locomoção; o último frame
					# do golpe fica na tela mais um frame (return sem trocar
					# a região) e o próximo frame já é da locomoção
					_frame = 0
					_state = _locomotion
					_busy = false
					return
				if _state == "death":
					_frame = frames - 1 # congela no chão
					break
				_frame = 0
	_sprite.texture = spec.get("sheet", null)
	_sprite.region_rect = Rect2(x0 + _frame * cell.x, row * cell.y, cell.x, cell.y)
	_sprite.flip_h = flip
	_sprite.offset = Vector2(0.0, (0.5 - FEET_FRAC) * cell.y)
	_sprite.scale = Vector2(size_mult, size_mult) / Iso.ZOOM
	# topo da célula inteira (acima da cabeça, inclusive padding) — base da barra
	var new_top := -cell.y * (size_mult / Iso.ZOOM)
	if not is_equal_approx(new_top, _sprite_top):
		_sprite_top = new_top
		queue_redraw() # reposiciona a barra de vida


# --- modo pintado (estilo Hades) -------------------------------------------

func _painted_anim_for(state_name: String) -> String:
	var anims: Dictionary = _painted.get("animations", {})
	if anims.has(state_name):
		return state_name
	match state_name:
		"walk":
			return "run" if anims.has("run") else "idle"
		"windup":
			return "attack" if anims.has("attack") else "idle"
		"attack":
			return "attack" if anims.has("attack") else "idle"
		"hurt":
			return "hurt" if anims.has("hurt") else "idle"
		"death":
			return "death" if anims.has("death") else "idle"
	return "idle"


func _paint_anim(anim_name: String) -> void:
	var anims: Dictionary = _painted.get("animations", {})
	if not anims.has(anim_name):
		anim_name = "idle"
	if not anims.has(anim_name):
		return
	var anim: Dictionary = anims[anim_name]
	_painted_anim = anim_name
	_painted_texts = anim.get("textures", [])
	_painted_fps = float(anim.get("fps", 8.0))
	_painted_loop = bool(anim.get("loop", true))
	_painted_frame = 0
	_painted_t = 0.0
	_apply_painted_frame()


func _apply_painted_frame() -> void:
	if _sprite == null or _painted_texts.is_empty():
		return
	_painted_frame = clampi(_painted_frame, 0, _painted_texts.size() - 1)
	_sprite.texture = _painted_texts[_painted_frame]
	var anim: Dictionary = _painted.get("animations", {}).get(_painted_anim, {})
	var canvas: Array = anim.get("canvas", [256, 256])
	var px := 0.0
	var height_units := float(_painted.get("height_units", 0.0))
	if height_units > 0.0:
		# altura visual declarada (ex.: chefe de 3 m) — independe do size_mult
		var source_px := float(_painted.get("source_height_px", float(canvas[1])))
		px = height_units / maxf(source_px, 1.0)
	else:
		px = float(_painted.get("units_per_px", 0.0185)) * size_mult
	_sprite.scale = Vector2(px, px)
	_sprite.offset = Vector2(0.0, -(float(canvas[1]) * 0.5 - 6.0))
	_sprite.flip_h = Iso.project(facing).x < 0.0
	_sprite_top = -float(canvas[1]) * px


func _update_painted_sprite(delta: float) -> void:
	if _sprite == null or _painted.is_empty():
		return
	var anim_name := _painted_anim if _painted_manual else _painted_anim_for(_state)
	if anim_name != _painted_anim:
		_paint_anim(anim_name)
		return
	var hold := (not _painted_manual) and _state == "windup"
	if not hold and _painted_texts.size() > 1:
		_painted_t += delta
		var step := 1.0 / maxf(_painted_fps, 0.01)
		while _painted_t >= step:
			_painted_t -= step
			_painted_frame += 1
			if _painted_frame >= _painted_texts.size():
				if _painted_manual:
					_painted_frame = 0 if _painted_loop else _painted_texts.size() - 1
				elif _state == "death":
					_painted_frame = _painted_texts.size() - 1
					break
				elif _state == "attack" or _state == "hurt":
					_state = _locomotion
					_busy = false
					_painted_frame = 0
					return
				else:
					_painted_frame = 0
	elif not hold and _painted_texts.size() == 1 and (_state == "attack" or _state == "hurt"):
		# one-shot de frame único (ex.: dano do inimigo) termina por tempo
		_painted_t += delta
		if _painted_t >= maxf(1.0 / maxf(_painted_fps, 0.01), 0.2):
			_state = _locomotion
			_busy = false
			_painted_t = 0.0
			return
	_apply_painted_frame()
