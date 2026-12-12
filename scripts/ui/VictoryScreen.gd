extends Control

const MENU_SCENE := "res://scenes/ui/MainMenu.tscn"

@onready var menu_button: Button = %MenuButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	get_tree().paused = false
	if menu_button:
		menu_button.pressed.connect(_go_menu)
		menu_button.grab_focus()
	if quit_button:
		quit_button.pressed.connect(_quit_game)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		_go_menu()


func _go_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


func _quit_game() -> void:
	get_tree().quit()
