extends CanvasLayer

const MENU_SCENE := "res://scenes/ui/MainMenu.tscn"

@onready var overlay: Control = $Overlay
@onready var title_label: Label = $Overlay/Center/Panel/VBox/Title
@onready var resume_button: Button = $Overlay/Center/Panel/VBox/ResumeButton
@onready var restart_button: Button = $Overlay/Center/Panel/VBox/RestartButton
@onready var menu_button: Button = $Overlay/Center/Panel/VBox/MenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.visible = false
	if title_label:
		title_label.text = "MENU DE PAUSA"
	resume_button.pressed.connect(_resume)
	restart_button.pressed.connect(_restart)
	menu_button.pressed.connect(_go_to_menu)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	if get_tree().paused:
		_resume()
	else:
		_pause()


func open_pause() -> void:
	if not get_tree().paused:
		_pause()


func close_pause() -> void:
	if get_tree().paused:
		_resume()


func _pause() -> void:
	if has_node("/root/Sound"):
		get_node("/root/Sound").play_menu()
	get_tree().paused = true
	overlay.visible = true
	resume_button.grab_focus()


func _resume() -> void:
	if has_node("/root/Sound"):
		get_node("/root/Sound").play_menu()
	get_tree().paused = false
	overlay.visible = false


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _go_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)
