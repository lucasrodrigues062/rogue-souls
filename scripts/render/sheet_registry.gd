class_name SheetRegistry
extends RefCounted
## Registro de folhas de sprite por ator (T068 — modelos pixel art no lugar
## do greybox). `ActorVisual.configure(spec_for(id))` recebe a especificação:
##
##   { "walk": spec, "attack": spec, "attack_alt": spec?, "hurt": spec?,
##     "death": spec? }
##
## spec = { "sheet": Texture2D, "fps": float, "frames": int,
##          "rows": { dir -> int | entry } }
## dir ∈ "up" | "left" | "down" | "right" | "any" (sem direção; fallback de
## direção ausente: "any" → "down"). entry opcional:
##   { "row": int, "frames": int, "cell": Vector2, "x0": int, "flip": bool }
##
## Layouts usados:
##  - LPC universal (skeleton/orc, 832x1344, 64px): walk 8-11, slash 12-15,
##    hurt 20 (frame 1 da walk = parado — ver README do kit LPC).
##  - player_* (folhas compostas do kit LPC): linhas 0-3 = up/left/down/right.
##  - wolf1 (640x384): frente/costas em células 32x64 (x0 0 / 160), perfil
##    direito em 64x64 (x0 320, linhas 0-2); lado esquerdo = flip_h.
##    Linhas perfil: 0 morte, 1 ataque, 2 andar. Front/back: 1 dano,
##    2 andar, 3 morte, 4 ataque.
##  - golem (448x256, 7x4): r0/r1 andar frente/lado, r2/r3 ataque frente/
##    lado (o lado nativo encara à esquerda → flip para a direita).

const SKEL := preload("res://assets/sprites/skeleton.png")
const ORC := preload("res://assets/sprites/orc.png")
const WOLF := preload("res://assets/sprites/wolf1.png")
const GOLEM := preload("res://assets/sprites/golem.png")
const P_WALK := preload("res://assets/sprites/player_walk.png")
const P_SLASH := preload("res://assets/sprites/player_slash.png")
const P_THRUST := preload("res://assets/sprites/player_thrust.png")
const P_HURT := preload("res://assets/sprites/player_hurt.png")

const PLAYER_DIRS := {"up": 0, "left": 1, "down": 2, "right": 3}


## Especificação do ator (id de enemies.json ou "player"); vazio = greybox.
static func spec_for(id: String) -> Dictionary:
	match id:
		"player":
			return _player()
		"ghoul":
			return _lpc(SKEL)
		"brute":
			return _lpc(ORC)
		"hound":
			return _hound()
		"warden":
			return _warden()
	return {}


static func _player() -> Dictionary:
	return {
		"walk": {"sheet": P_WALK, "fps": 9.0, "frames": 9, "rows": PLAYER_DIRS},
		"attack": {"sheet": P_SLASH, "fps": 14.0, "frames": 6, "rows": PLAYER_DIRS},
		"attack_alt": {"sheet": P_THRUST, "fps": 14.0, "frames": 8, "rows": PLAYER_DIRS},
		"hurt": {"sheet": P_HURT, "fps": 16.0, "frames": 6, "rows": {"any": 0}}
	}


static func _lpc(sheet: Texture2D) -> Dictionary:
	return {
		"walk": {"sheet": sheet, "fps": 9.0, "frames": 9,
			"rows": {"up": 8, "left": 9, "down": 10, "right": 11}},
		"attack": {"sheet": sheet, "fps": 14.0, "frames": 6,
			"rows": {"up": 12, "left": 13, "down": 14, "right": 15}},
		"hurt": {"sheet": sheet, "fps": 16.0, "frames": 6, "rows": {"any": 20}}
	}


static func _hound() -> Dictionary:
	var front := {"cell": Vector2(32, 64), "x0": 0}
	var back := {"cell": Vector2(32, 64), "x0": 160}
	var side := {"cell": Vector2(64, 32), "x0": 320}
	return {
		"walk": {"sheet": WOLF, "fps": 8.0, "rows": {
			"up": _entry(back, 2, 4),
			"down": _entry(front, 2, 4),
			"right": _entry(side, 2, 5),
			"left": _entry(side, 2, 5, true)
		}},
		"attack": {"sheet": WOLF, "fps": 10.0, "rows": {
			"up": _entry(back, 4, 5),
			"down": _entry(front, 4, 5),
			"right": _entry(side, 1, 5),
			"left": _entry(side, 1, 5, true)
		}},
		"hurt": {"sheet": WOLF, "fps": 14.0, "rows": {"any": _entry(front, 1, 4)}},
		"death": {"sheet": WOLF, "fps": 8.0, "rows": {
			"up": _entry(back, 3, 5),
			"down": _entry(front, 3, 5),
			"right": _entry(side, 0, 4),
			"left": _entry(side, 0, 4, true)
		}}
	}


static func _warden() -> Dictionary:
	return {
		"walk": {"sheet": GOLEM, "fps": 8.0, "frames": 7, "rows": {
			"up": 0, "down": 0, "left": 1, "right": {"row": 1, "flip": true}}},
		"attack": {"sheet": GOLEM, "fps": 9.0, "frames": 7, "rows": {
			"up": 2, "down": 2, "left": 3, "right": {"row": 3, "flip": true}}}
	}


## Monta uma entrada de direção a partir de um base (cell/x0) + row/frames.
static func _entry(base: Dictionary, row: int, frames: int, flip: bool = false) -> Dictionary:
	var e := base.duplicate()
	e["row"] = row
	e["frames"] = frames
	if flip:
		e["flip"] = true
	return e
