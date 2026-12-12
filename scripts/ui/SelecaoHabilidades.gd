extends Control

# Tela de selecao de habilidades antes de entrar no jogo.
# Cada caixa e uma cor (amarelo / vermelho / verde) com uma linha ate o robo.
# Um slot por cor: clicar em outra da mesma cor troca; clicar na mesma desequipa.

const GAME_SCENE := "res://scenes/gameplay/Game.tscn"
const MENU_SCENE := "res://scenes/ui/MainMenu.tscn"

const ROBOT_COLOR := Color(0.35, 1.0, 0.5)
const BASE_HEIGHT := 648.0

# Ponto de onde a linha chega no robo (offset local a partir do centro do sprite).
const LINE_POINT := {
	"amarelo": Vector2(-42, -40), # ombro esquerdo
	"vermelho": Vector2(10, -70), # cabeca
	"verde": Vector2(18, 55), # perna direita
}

@onready var drawing: Control = $Desenho
@onready var robot_sprite: AnimatedSprite2D = $RoboSprite
@onready var boxes: Dictionary = {
	"amarelo": $CaixaAmarela,
	"vermelho": $CaixaVermelha,
	"verde": $CaixaVerde,
}
@onready var lists: Dictionary = {
	"amarelo": %ListaAmarela,
	"vermelho": %ListaVermelha,
	"verde": %ListaVerde,
}
@onready var slot_list: VBoxContainer = %ListaSlots
@onready var description_label: Label = %LabelDescricao
@onready var play_button: Button = %BotaoJogar
@onready var back_button: Button = %BotaoVoltar

var buttons: Dictionary = {} # id da habilidade -> Button
var slot_labels: Dictionary = {} # cor -> Label


func _ready() -> void:
	drawing.draw.connect(_draw_robot_ui)
	resized.connect(_on_resized)
	for box: Control in boxes.values():
		box.item_rect_changed.connect(drawing.queue_redraw)

	_setup_robot_sprite()
	_build_lists()
	_build_slots()
	play_button.pressed.connect(_on_play)
	back_button.pressed.connect(_on_back)
	_refresh()


func _on_resized() -> void:
	_layout_robot_sprite()
	drawing.queue_redraw()


func _setup_robot_sprite() -> void:
	if robot_sprite == null:
		return
	var frames: SpriteFrames = load("res://assets/characters/player/player_frames.tres") as SpriteFrames
	if frames != null:
		robot_sprite.sprite_frames = frames
		if frames.has_animation("idle"):
			robot_sprite.play("idle")
	_layout_robot_sprite()


func _layout_robot_sprite() -> void:
	if robot_sprite == null:
		return
	var center: Vector2 = size * Vector2(0.5, 0.55)
	robot_sprite.position = center
	var scale_factor: float = clampf(size.y / BASE_HEIGHT, 0.6, 1.4)
	var s: float = 0.30 * scale_factor
	robot_sprite.scale = Vector2(s, s)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back()


func _build_lists() -> void:
	for ability: Dictionary in Loadout.ABILITIES:
		var button := Button.new()
		button.flat = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 18)
		button.add_theme_color_override("font_hover_color", Loadout.get_color(str(ability.get("color", ""))))
		button.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))
		button.disabled = not bool(ability.get("ready", false))

		button.pressed.connect(_on_ability_clicked.bind(str(ability.get("id", ""))))
		button.mouse_entered.connect(_show_description.bind(ability))
		button.focus_entered.connect(_show_description.bind(ability))

		var color_name: String = str(ability.get("color", ""))
		var list_node: VBoxContainer = lists[color_name]
		list_node.add_child(button)
		buttons[str(ability.get("id", ""))] = button


func _build_slots() -> void:
	for color_name: String in Loadout.COLOR_ORDER:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 18)
		slot_list.add_child(label)
		slot_labels[color_name] = label


func _refresh() -> void:
	for ability: Dictionary in Loadout.ABILITIES:
		var ability_id: String = str(ability.get("id", ""))
		var button: Button = buttons[ability_id]
		var equipped_now: bool = Loadout.is_equipped(ability_id)

		var button_text: String = ("[x] " if equipped_now else "[ ] ") + str(ability.get("name", ""))
		if not bool(ability.get("ready", false)):
			button_text += "  (em breve)"
		button.text = button_text

		var color_name: String = str(ability.get("color", ""))
		if equipped_now:
			button.add_theme_color_override("font_color", Loadout.get_color(color_name))
			button.add_theme_color_override("font_focus_color", Loadout.get_color(color_name))
		else:
			button.add_theme_color_override("font_color", Color.WHITE)
			button.add_theme_color_override("font_focus_color", Color.WHITE)

	for color_name: String in Loadout.COLOR_ORDER:
		var label: Label = slot_labels[color_name]
		var id: String = str(Loadout.equipped.get(color_name, ""))
		if id == "":
			label.text = "- vazio"
			label.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
		else:
			var ability: Dictionary = Loadout.get_ability(id)
			label.text = "- " + str(ability.get("name", id))
			label.add_theme_color_override("font_color", Loadout.get_color(color_name))

	description_label.text = ""
	play_button.disabled = not Loadout.has_any_equipped()
	drawing.queue_redraw()


func _show_description(ability: Dictionary) -> void:
	description_label.text = str(ability.get("desc", ""))


func _on_ability_clicked(id: String) -> void:
	Loadout.toggle(id)
	_refresh()
	_show_description(Loadout.get_ability(id))


func _on_play() -> void:
	Loadout.came_from_menu = true
	Loadout.tutorial_mode = false
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_back() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


# ---------------- desenho ----------------

func _draw_robot_ui() -> void:
	var scale_factor: float = clampf(size.y / BASE_HEIGHT, 0.6, 1.4)
	var center: Vector2 = size * Vector2(0.5, 0.55)
	if robot_sprite != null:
		center = robot_sprite.position

	# desenha linhas/setas das caixas ate o robo
	for color_name: String in boxes.keys():
		_draw_line_to_box(color_name, center, scale_factor)


func _draw_line_to_box(color_name: String, center: Vector2, scale_factor: float) -> void:
	var box: Control = boxes[color_name] as Control
	var rect: Rect2 = box.get_rect()
	var target: Vector2 = center + (LINE_POINT[color_name] as Vector2) * scale_factor

	# linha sai do lado da caixa virado para o robo e vai ate o sprite
	var box_on_left: bool = rect.get_center().x < target.x
	var start_x: float = rect.end.x if box_on_left else rect.position.x
	var start := Vector2(start_x, rect.position.y + 22.0 * scale_factor)
	var elbow_offset: float = 40.0 * scale_factor if box_on_left else -40.0 * scale_factor
	var elbow := start + Vector2(elbow_offset, 0.0)

	var line_color: Color = Loadout.get_color(color_name)
	var width: float = 2.0
	var alpha: float = 0.55
	if str(Loadout.equipped.get(color_name, "")) != "":
		alpha = 1.0
		width = 3.0
	line_color.a = alpha

	var points := PackedVector2Array([start, elbow, target])
	drawing.draw_polyline(points, line_color, width, true)
	drawing.draw_circle(start, 4.0 * scale_factor, line_color)
	_draw_arrow_head(target, (target - elbow).normalized(), line_color, scale_factor)


func _draw_arrow_head(tip: Vector2, direction: Vector2, color: Color, scale_factor: float) -> void:
	if direction.length() < 0.001:
		direction = Vector2.RIGHT
	var side: Vector2 = Vector2(-direction.y, direction.x)
	var size_arrow: float = 10.0 * scale_factor
	var p1: Vector2 = tip - direction * size_arrow + side * (size_arrow * 0.55)
	var p2: Vector2 = tip - direction * size_arrow - side * (size_arrow * 0.55)
	drawing.draw_colored_polygon(PackedVector2Array([tip, p1, p2]), color)
