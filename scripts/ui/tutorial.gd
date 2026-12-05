extends CanvasLayer
## Mini menu de tutorial mostrando os controles — abre/fecha com a ação
## `tutorial` (F1 / D-Pad ↑), botão "?" ou Esc. O GameFlow é quem alterna
## (e pausa o mundo); aqui fica só a UI.
##
## Linhas declaradas em CONTROLS: [ação, teclado/rato, gamepad] — o texto
## espelha o input-map real do project.godot (contrato input-map.md).

signal toggle_requested

const CONTROLS := [
	["Ação", "Teclado / Rato", "Gamepad"],
	["Mover", "Clique direito (segurar)", "Analógico esq."],
	["Ataque básico", "Clique esq. ou J", "X"],
	["Ataque pesado", "Shift + K", "Y"],
	["Esquiva (i-frames)", "Espaço ou L", "B"],
	["Bloquear", "X (segurar)", "LB (segurar)"],
	["Habilidades 1–3", "Q / W / E", "RB / D-pad ← →"],
	["Ultimate", "R", "Analógico esq. (clique)"],
	["Frasco de cura", "1", "D-pad ↓"],
	["Interagir (saída)", "F", "A"],
	["Árvore de habilidades", "T", "Select"],
	["Abrir/fechar este menu", "F1 ou Esc", "D-pad ↑"],
]

const COLOR_HEADER := Color(1.0, 0.84, 0.3)
const COLOR_ACTION := Color(1, 1, 1)
const COLOR_KEY := Color(0.78, 0.8, 0.88)

@onready var popup: Control = $Popup
@onready var rows: GridContainer = $Popup/Center/Panel/VBox/Rows
@onready var close_button: Button = $Popup/Center/Panel/VBox/CloseButton
@onready var toggle_button: Button = $ToggleButton


func _ready() -> void:
	popup.visible = false
	toggle_button.pressed.connect(_on_toggle_pressed)
	close_button.pressed.connect(_on_toggle_pressed)
	_build_rows()


## O botão de controles só aparece no jogo; some atrás dos menus grandes.
func _process(_delta: float) -> void:
	toggle_button.visible = not _menu_open()


func _menu_open() -> bool:
	if popup.visible:
		return true
	var parent := get_parent()
	if parent == null:
		return false
	for name in ["CharacterPlan", "SkillTree", "GameOver", "RouteChoice"]:
		var screen := parent.get_node_or_null(name)
		if screen != null and screen.visible:
			return true
	return false


func is_open() -> bool:
	return popup.visible


func open() -> void:
	popup.visible = true


func close() -> void:
	popup.visible = false


func _on_toggle_pressed() -> void:
	toggle_requested.emit()


func _build_rows() -> void:
	for row_index in range(CONTROLS.size()):
		var row: Array = CONTROLS[row_index]
		for col in range(row.size()):
			var label := Label.new()
			label.text = str(row[col])
			label.set("theme_override_font_sizes/font_size", 16 if row_index == 0 else 17)
			if row_index == 0:
				label.modulate = COLOR_HEADER
			else:
				label.modulate = COLOR_ACTION if col == 0 else COLOR_KEY
			rows.add_child(label)
