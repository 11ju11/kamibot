extends Control

# Menu inicial no estilo do projeto kami-bot (fundo pixel art + SubViewport).
# "Novo jogo" abre a selecao de habilidades feita pelo Gustavo e, de la, o Game.
# "Continuar" fica desabilitado porque ainda nao existe sistema de save.

const CENA_SELECAO = "res://scenes/ui/SelecaoHabilidades.tscn"
const CENA_TUTORIAL = "res://scenes/gameplay/Tutorial.tscn"

@onready var ui_viewport: SubViewport = $PixelView/UIViewport
@onready var new_game: Button = $PixelView/UIViewport/UI/NewGameButton
@onready var tutorial: Button = $PixelView/UIViewport/UI/TutorialButton
@onready var continue_game: Button = $PixelView/UIViewport/UI/ContinueButton
@onready var controls: Button = $PixelView/UIViewport/UI/ControlsButton
@onready var quit: Button = $PixelView/UIViewport/UI/QuitButton

var _buttons: Array[Button] = []
var _controls_overlay: Control = null


func _ready() -> void:
	# garantia: voltou pro menu, o modo tutorial nao pode vazar pro jogo normal
	Loadout.tutorial_mode = false
	Loadout.tutorial_yellow = ""

	_buttons = [new_game, continue_game, tutorial, controls, quit]

	new_game.pressed.connect(_new_game)
	tutorial.pressed.connect(_open_tutorial)
	continue_game.pressed.connect(_continue_game)
	controls.pressed.connect(_open_controls)
	quit.pressed.connect(get_tree().quit)

	# Ainda nao ha progresso salvo para retomar.
	continue_game.disabled = true

	for button in _buttons:
		button.mouse_entered.connect(_focus_button.bind(button))


func _new_game() -> void:
	get_tree().change_scene_to_file(CENA_SELECAO)


func _open_tutorial() -> void:
	get_tree().change_scene_to_file(CENA_TUTORIAL)


func _continue_game() -> void:
	get_tree().change_scene_to_file(CENA_SELECAO)


func _open_controls() -> void:
	if _controls_overlay != null:
		_close_controls()
		return

	var overlay := Control.new()
	overlay.name = "ControlsOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.color = Color(0.0, 0.0, 0.0, 0.82)
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.06, 0.09, 0.98)
	style.border_color = Color(0.25, 0.82, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	var title := Label.new()
	title.text = "CONTROLES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.72, 0.28))
	column.add_child(title)

	var body := Label.new()
	body.text = "Mover ................ A / D\nPular ................ W / Espaco\nGancho ............... E / Botao esquerdo\nEscudo ............... Botao direito (segurar)\nDash (se equipado) ... E / Botao esquerdo\nInvisibilidade ....... Q (segurar)\nMorph Ball ........... C (alternar)\nVoltar ao menu ....... Esc"
	body.add_theme_font_size_override("font_size", 18)
	body.add_theme_color_override("font_color", Color(0.82, 0.92, 1.0))
	column.add_child(body)

	var close := Button.new()
	close.text = "FECHAR"
	close.custom_minimum_size = Vector2(0, 40)
	close.pressed.connect(_close_controls)
	column.add_child(close)

	_controls_overlay = overlay
	add_child(overlay)
	close.grab_focus()


func _close_controls() -> void:
	if _controls_overlay == null:
		return
	_controls_overlay.queue_free()
	_controls_overlay = null
	controls.grab_focus()


func _focus_button(button: Button) -> void:
	if button.disabled or button.has_focus():
		return
	button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _controls_overlay != null:
			_close_controls()
			get_viewport().set_input_as_handled()
			return

	if _controls_overlay != null:
		return

	# Ativa o botao focado. Os botoes vivem num SubViewport, entao o Enter
	# nao chega neles pelo viewport principal.
	if event.is_action_pressed("ui_accept"):
		var focused := ui_viewport.gui_get_focus_owner()
		if focused is Button and not (focused as Button).disabled:
			(focused as Button).pressed.emit()
			get_viewport().set_input_as_handled()
		return

	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var step := 0
	match key.physical_keycode:
		KEY_W, KEY_UP, KEY_A, KEY_LEFT:
			step = -1
		KEY_S, KEY_DOWN, KEY_D, KEY_RIGHT:
			step = 1
	if step == 0:
		return
	_move_focus(step)
	get_viewport().set_input_as_handled()


func _move_focus(step: int) -> void:
	var index := _buttons.find(ui_viewport.gui_get_focus_owner())
	if index == -1:
		# Sem selecao inicial: descer/avancar comeca no primeiro botao e
		# subir/voltar comeca no ultimo.
		index = -1 if step > 0 else 0
	for _i in range(_buttons.size()):
		index = wrapi(index + step, 0, _buttons.size())
		var button := _buttons[index]
		if not button.disabled:
			button.grab_focus()
			return
