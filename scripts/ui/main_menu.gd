extends Control
## Menu inicial: fundo pintado, logo e botões da folha de UI.
## Novo Jogo / Continuar carregam a cena principal (GameFlow); Sair encerra.
## A tela de confirmação evita apagar uma tentativa em andamento sem querer.

const GAME_SCENE := "res://scenes/main/main.tscn"

@onready var _play_button: Button = $Menu/PlayButton
@onready var _continue_button: Button = $Menu/ContinueButton
@onready var _help_button: Button = $Menu/HelpButton
@onready var _quit_button: Button = $Menu/QuitButton
@onready var _confirm: Control = $Confirm
@onready var _help_panel: Control = $HelpPanel

var _has_active_run: bool = false


func _ready() -> void:
	_has_active_run = _detect_active_run()
	_continue_button.disabled = not _has_active_run
	_play_button.pressed.connect(_on_play_pressed)
	_continue_button.pressed.connect(_on_continue_pressed)
	_help_button.pressed.connect(_on_help_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	$Confirm/Panel/VBox/ConfirmStartButton.pressed.connect(_on_confirm_start)
	$Confirm/Panel/VBox/CancelButton.pressed.connect(_close_confirm)
	$HelpPanel/Panel/VBox/CloseHelpButton.pressed.connect(_close_help)
	_confirm.visible = false
	_help_panel.visible = false
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	call_deferred("_focus_first")


func _focus_first() -> void:
	_play_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _confirm.visible:
		get_viewport().set_input_as_handled()
		_close_confirm()
	elif _help_panel.visible:
		get_viewport().set_input_as_handled()
		_close_help()


# --- botões do menu ---------------------------------------------------------

func _on_play_pressed() -> void:
	if _has_active_run:
		_open_confirm()
	else:
		_start_new_run()


func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_help_pressed() -> void:
	_help_panel.visible = true
	_help_panel.modulate.a = 0.0
	create_tween().tween_property(_help_panel, "modulate:a", 1.0, 0.18)
	$HelpPanel/Panel/VBox/CloseHelpButton.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _open_confirm() -> void:
	_confirm.visible = true
	_confirm.modulate.a = 0.0
	create_tween().tween_property(_confirm, "modulate:a", 1.0, 0.18)
	$Confirm/Panel/VBox/ConfirmStartButton.grab_focus()


func _close_confirm() -> void:
	_confirm.visible = false
	_play_button.grab_focus()


func _close_help() -> void:
	_help_panel.visible = false
	_play_button.grab_focus()


func _on_confirm_start() -> void:
	_confirm.visible = false
	_start_new_run()


# --- fluxo ------------------------------------------------------------------

## Nova tentativa: zera só o `active_run`, preservando a progressão permanente.
func _start_new_run() -> void:
	_clear_active_run()
	get_tree().change_scene_to_file(GAME_SCENE)


func _clear_active_run() -> void:
	var save := SaveManager.load_game()
	var progress: Dictionary = save.get("progress", SaveManager.default_progress())
	SaveManager.save_game({"progress": progress, "active_run": {}})


func _detect_active_run() -> bool:
	var save := SaveManager.load_game()
	var active: Variant = save.get("active_run", {})
	if not (active is Dictionary):
		return false
	var data := active as Dictionary
	return not data.is_empty() and str(data.get("state", "")) == "in_progress"
