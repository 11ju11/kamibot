extends CanvasLayer

# In-game HUD: menu button (Esc also works) and energy bar.
# Kept as a separate scene (HudMenu.tscn) so it can be reused in any level.

const MENU_SCENE := "res://scenes/ui/MainMenu.tscn"

@onready var menu_button: Button = $BotaoMenu
@onready var energy_bar: ProgressBar = get_node_or_null("EnergyPanel/VBox/EnergyBar")
@onready var energy_label: Label = get_node_or_null("EnergyPanel/VBox/EnergyLabel")

var _player: Node = null


func _ready() -> void:
	menu_button.pressed.connect(return_to_menu)
	_player = get_tree().get_first_node_in_group("Player")
	if _player == null:
		_player = get_tree().current_scene.find_child("Player", true, false)
	_update_energy_bar()


func _process(_delta: float) -> void:
	_update_energy_bar()


func _update_energy_bar() -> void:
	if _player == null or energy_bar == null:
		return
	if "energy" in _player:
		energy_bar.value = _player.energy
		energy_bar.max_value = _player.ENERGY_MAX
		var is_draining := false
		if _player.has_method("is_invisible") and _player.is_invisible():
			is_draining = true
		var player_shield: Node = _player.get("shield")
		if player_shield != null and player_shield.has_method("is_active") and player_shield.is_active():
			is_draining = true
		var fill := energy_bar.get_theme_stylebox("fill")
		if fill is StyleBoxFlat:
			var fill_sb := (fill as StyleBoxFlat).duplicate() as StyleBoxFlat
			fill_sb.bg_color = Color(1.0, 0.45, 0.35, 0.95) if is_draining else Color(0.35, 0.9, 1.0, 0.95)
			energy_bar.add_theme_stylebox_override("fill", fill_sb)
		energy_bar.modulate = Color(1, 1, 1, 1)
		if energy_label:
			energy_label.modulate = Color(1.0, 0.75, 0.7, 0.95) if is_draining else Color(0.82, 0.93, 1.0, 0.9)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		return_to_menu()


func return_to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)
