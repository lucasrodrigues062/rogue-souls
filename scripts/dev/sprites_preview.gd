extends Node2D
## Preview de arte (T068): todos os modelos sprite + chão texturizado em
## pose variada, para verificação visual rápida. Rodar em janela:
##   godot --path . res://scenes/dev/sprites_preview.tscn
## A IA dos inimigos é congelada para que as poses escolhidas aqui não
## sejam sobrescritas; os one-shots (ataque) são re-acionados num loop.

const RE_TRIGGER := 0.5 ## período de re-acionamento dos golpes (s)

const POSES := {
	"ghoul": "walk", # andar (loop natural)
	"brute": "windup", # frame 0 do golpe (pose de carregamento)
	"hound": "attack", # pounce (re-acionado em loop)
	"warden": "walk", # andar do golem
}
const FACING_SCREEN := {
	"ghoul": Vector2(1, 0), # direita
	"brute": Vector2(-1, 0), # esquerda
	"hound": Vector2(0, -1), # cima
	"warden": Vector2(0, 1), # baixo
}

var _retrigger: float = 0.0
var _capture_path := ""
var _capture_frames := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture_path = arg.substr(10)
			_capture_frames = 200 # ~3.3 s de animação antes de exportar
		elif arg.begins_with("--zoom="):
			var z := float(arg.substr(7))
			var cam := get_node_or_null("Camera") as Camera2D
			if cam != null and z > 0.0:
				cam.zoom = Vector2(z, z)
	for node in get_tree().get_nodes_in_group("enemy"):
		node.set_physics_process(false) # congela a IA para posar
		var id: String = node.enemy_id
		var visual := node.get_node("Visual") as ActorVisual
		if visual == null:
			continue
		if FACING_SCREEN.has(id):
			visual.facing = Iso.unproject(FACING_SCREEN[id])
		if POSES.has(id):
			visual.set_state(POSES[id])
		# HP parcial para a barra de vida aparecer no preview (T069)
		var hp: HealthComponent = node.get_node("Health")
		if id == "warden":
			hp.take_damage(180.0)
		elif id == "ghoul":
			hp.take_damage(25.0)
		print("[preview] ", id, " facing=", visual.facing, " -> ", visual.debug_info())
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var pv := players[0].get_node("Visual") as ActorVisual
		if pv != null:
			pv.facing = Iso.unproject(Vector2(0, 1)) # encara a câmera
			pv.set_state("attack")
			print("[preview] player facing=", pv.facing, " -> ", pv.debug_info())


func _process(delta: float) -> void:
	if _capture_path != "":
		_capture_frames -= 1
		if _capture_frames <= 0:
			var img := get_viewport().get_texture().get_image()
			img.save_png(_capture_path)
			get_tree().quit()
			return
	_retrigger -= delta
	if _retrigger > 0.0:
		return
	_retrigger = RE_TRIGGER
	var hound := _visual_of("hound")
	if hound != null:
		hound.set_state("attack")
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var pv := players[0].get_node("Visual") as ActorVisual
		if pv != null:
			pv.set_state("attack")


func _visual_of(id: String) -> ActorVisual:
	for node in get_tree().get_nodes_in_group("enemy"):
		if node.enemy_id == id:
			return node.get_node("Visual") as ActorVisual
	return null
