extends CanvasLayer

# In-game HUD: menu button (Esc also works) and kamikaze timer.
# Kept as a separate scene (HudMenu.tscn) so it can be reused in any level.

@onready var menu_button: Button = $BotaoMenu
@onready var pause_menu: CanvasLayer = get_node_or_null("PauseMenu")
@onready var timer_label: Label = get_node_or_null("EnergyPanel/VBox/Screen/EnergyLabel")
@onready var timer_sub_label: Label = get_node_or_null("EnergyPanel/VBox/SubLabel")
@onready var fast_label: Label = get_node_or_null("EnergyPanel/VBox/TopRow/FastLabel")
@onready var status_label: Label = get_node_or_null("EnergyPanel/VBox/TopRow/StatusLabel")
@onready var timer_panel: Control = get_node_or_null("EnergyPanel")
@onready var fx_layer: Control = get_node_or_null("TimerFx")

var _player: Node = null
var _last_time_left: float = -1.0
var _pulse_time: float = 0.0
var _ability_fx_accum: float = 0.0


func _ready() -> void:
	if menu_button:
		menu_button.pressed.connect(_open_pause_menu)
	_resolve_player()
	_update_timer_bar(0.0)


func _resolve_player() -> void:
	_player = null
	var nodes: Array[Node] = get_tree().get_nodes_in_group("Player")
	for n: Node in nodes:
		if n != null and ("time_left" in n):
			_player = n
			return
	if get_tree().current_scene != null:
		var found: Node = get_tree().current_scene.find_child("Player", true, false)
		if found != null and ("time_left" in found):
			_player = found


func _process(delta: float) -> void:
	_update_timer_bar(delta)


func _update_timer_bar(delta: float) -> void:
	if _player == null or not is_instance_valid(_player) or not ("time_left" in _player):
		_resolve_player()
	if _player == null:
		return
	if not ("time_left" in _player):
		return

	var time_left: float = float(_player.time_left)
	var max_time: float = float(_player.TIME_MAX) if "TIME_MAX" in _player else 180.0

	var using_ability: bool = _player.has_method("is_using_ability") and _player.is_using_ability()
	var low_time: bool = time_left <= 30.0

	# label
	if timer_label:
		timer_label.text = _format_time(time_left)
		if low_time:
			timer_label.modulate = Color(1.0, 0.38, 0.32, 1.0)
		elif using_ability:
			timer_label.modulate = Color(1.0, 0.86, 0.35, 1.0)
		else:
			timer_label.modulate = Color(0.72, 1.0, 0.78, 1.0)

	if timer_sub_label:
		if using_ability:
			timer_sub_label.text = "DRENO RAPIDO x1.8"
			timer_sub_label.modulate = Color(1.0, 0.78, 0.35, 0.95)
		else:
			timer_sub_label.text = "TEMPO ATE DETONACAO"
			timer_sub_label.modulate = Color(0.72, 0.9, 0.82, 0.75)

	if status_label:
		status_label.text = "KAMIBOT CRONO"
		status_label.modulate = Color(0.65, 0.85, 0.75, 0.8)

	# fast indicator (>>)
	if fast_label:
		if using_ability:
			fast_label.visible = true
			var blink: float = 0.35 + (sin(_pulse_time * 14.0) * 0.5 + 0.5) * 0.65
			fast_label.modulate = Color(1.0, 0.82, 0.25, blink)
			fast_label.text = ">>"
		else:
			fast_label.visible = false

	# subtle pulse on timer panel when ability is active
	_pulse_time += delta
	if timer_panel:
		if using_ability:
			var pulse: float = 1.0 + sin(_pulse_time * 10.0) * 0.02
			timer_panel.scale = Vector2(pulse, pulse)
			timer_panel.modulate = Color(1.0, 0.98, 0.92, 1.0)
		elif low_time:
			var warn_pulse: float = 1.0 + sin(_pulse_time * 6.0) * 0.015
			timer_panel.scale = Vector2(warn_pulse, warn_pulse)
			timer_panel.modulate = Color(1.0, 0.94, 0.94, 1.0)
		else:
			timer_panel.scale = Vector2.ONE
			timer_panel.modulate = Color(1, 1, 1, 1)

	# periodic small fx while ability drains faster (visual feedback)
	if using_ability and fx_layer != null and not get_tree().paused:
		_ability_fx_accum += delta
		if _ability_fx_accum >= 0.35:
			_ability_fx_accum = 0.0
			_spawn_floating_text(">>", Color(1.0, 0.82, 0.25, 0.95), Vector2(128, 24), 16)
	else:
		_ability_fx_accum = 0.0

	# damage popups emitted by player
	if "pending_time_popups" in _player:
		var popups: Array = _player.pending_time_popups
		while popups.size() > 0:
			var p_var: Variant = popups.pop_front()
			if p_var is Dictionary:
				var p: Dictionary = p_var as Dictionary
				var text: String = str(p.get("text", "-1s"))
				var color: Color = p.get("color", Color(1, 0.4, 0.35, 1)) as Color
				_spawn_floating_text(text, color, Vector2(92, 34), 24)
				_shake_panel()

	_last_time_left = time_left
	if max_time <= 0.0:
		pass


func _format_time(seconds_left: float) -> String:
	var total: int = int(ceil(maxf(seconds_left, 0.0)))
	var mins: int = int(total / 60.0)
	var secs: int = total % 60
	var centis: int = int(floor((maxf(seconds_left, 0.0) - floorf(maxf(seconds_left, 0.0))) * 100.0))
	# show mm:ss:cc for a stopwatch feel
	return "%02d:%02d.%02d" % [mins, secs, centis]


func _spawn_floating_text(text: String, color: Color, start_offset: Vector2, font_size: int) -> void:
	if fx_layer == null:
		return
	var label := Label.new()
	label.text = text
	label.position = start_offset
	label.modulate = color
	label.z_index = 20
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	fx_layer.add_child(label)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", start_offset.y - 28.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.set_parallel(false)
	tween.tween_callback(label.queue_free)


func _shake_panel() -> void:
	if timer_panel == null:
		return
	var base_pos := Vector2(12, 12)
	var tween: Tween = create_tween()
	tween.tween_property(timer_panel, "position", base_pos + Vector2(5, 0), 0.03)
	tween.tween_property(timer_panel, "position", base_pos + Vector2(-4, 0), 0.04)
	tween.tween_property(timer_panel, "position", base_pos + Vector2(2, 0), 0.04)
	tween.tween_property(timer_panel, "position", base_pos, 0.04)


func _unhandled_input(_event: InputEvent) -> void:
	# ESC/menu is handled by PauseMenu.
	pass


func _open_pause_menu() -> void:
	if pause_menu != null and pause_menu.has_method("open_pause"):
		pause_menu.call("open_pause")

