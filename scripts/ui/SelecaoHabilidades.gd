extends Control

# Tela de selecao de habilidades antes de entrar no jogo.
# Cada caixa e uma cor (amarelo / vermelho / verde) com uma linha ate o robo.
# Um slot por cor: clicar em outra da mesma cor troca; clicar na mesma desequipa.

const GAME_SCENE := "res://scenes/gameplay/Game.tscn"
const MENU_SCENE := "res://scenes/ui/MainMenu.tscn"

const ROBOT_COLOR := Color(0.35, 1.0, 0.5)
const BASE_HEIGHT := 648.0

# Ponto de onde a linha sai do robo (coordenadas locais do desenho).
const LINE_POINT := {
	"amarelo": Vector2(-66, -100), # ombro esquerdo
	"vermelho": Vector2(30, -150), # cabeca
	"verde": Vector2(22, 100), # perna direita
}

@onready var drawing: Control = $Desenho
@onready var boxes := {
	"amarelo": $CaixaAmarela,
	"vermelho": $CaixaVermelha,
	"verde": $CaixaVerde,
}
@onready var lists := {
	"amarelo": %ListaAmarela,
	"vermelho": %ListaVermelha,
	"verde": %ListaVerde,
}
@onready var slot_list: VBoxContainer = %ListaSlots
@onready var description_label: Label = %LabelDescricao
@onready var play_button: Button = %BotaoJogar
@onready var back_button: Button = %BotaoVoltar

var buttons := {} # id da habilidade -> Button
var slot_labels := {} # cor -> Label


func _ready() -> void:
	drawing.draw.connect(_draw_robot_ui)
	resized.connect(drawing.queue_redraw)
	for box in boxes.values():
		box.item_rect_changed.connect(drawing.queue_redraw)

	_build_lists()
	_build_slots()
	play_button.pressed.connect(_on_play)
	back_button.pressed.connect(_on_back)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back()


func _build_lists() -> void:
	for ability in Loadout.ABILITIES:
		var button := Button.new()
		button.flat = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 18)
		button.add_theme_color_override("font_hover_color", Loadout.get_color(ability.color))
		button.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))
		button.disabled = not ability.ready

		button.pressed.connect(_on_ability_clicked.bind(ability.id))
		button.mouse_entered.connect(_show_description.bind(ability))
		button.focus_entered.connect(_show_description.bind(ability))

		lists[ability.color].add_child(button)
		buttons[ability.id] = button


func _build_slots() -> void:
	for color_name in Loadout.equipped:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 18)
		slot_list.add_child(label)
		slot_labels[color_name] = label


func _refresh() -> void:
	for ability in Loadout.ABILITIES:
		var button: Button = buttons[ability.id]
		var equipped := Loadout.is_equipped(ability.id)

		var button_text: String = ("[x] " if equipped else "[ ] ") + str(ability.name)
		if not ability.ready:
			button_text += "  (em breve)"
		button.text = button_text

		if equipped:
			button.add_theme_color_override("font_color", Loadout.get_color(ability.color))
			button.add_theme_color_override("font_focus_color", Loadout.get_color(ability.color))
		else:
			button.add_theme_color_override("font_color", Color.WHITE)
			button.add_theme_color_override("font_focus_color", Color.WHITE)

	for color_name in slot_labels:
		var label: Label = slot_labels[color_name]
		var id: String = Loadout.equipped[color_name]
		if id == "":
			label.text = "- vazio"
			label.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
		else:
			label.text = "- " + Loadout.get_ability(id).name
			label.add_theme_color_override("font_color", Loadout.get_color(color_name))

	description_label.text = ""
	play_button.disabled = not Loadout.has_any_equipped()
	drawing.queue_redraw()


func _show_description(ability: Dictionary) -> void:
	description_label.text = str(ability.desc)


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
	var scale_factor := drawing.size.y / BASE_HEIGHT
	var center := drawing.size * Vector2(0.5, 0.55)

	# desenha linhas primeiro para ficarem atras do robo
	for color_name in boxes:
		_draw_line_to_box(color_name, center, scale_factor)
	_draw_robot(center, scale_factor)


func _draw_line_to_box(color_name: String, center: Vector2, scale_factor: float) -> void:
	var box: Control = boxes[color_name]
	var rect := box.get_rect()
	var origin: Vector2 = center + LINE_POINT[color_name] * scale_factor

	# linha chega no lado da caixa virado para o robo
	var box_on_left := rect.get_center().x < origin.x
	var destination_x: float = rect.end.x if box_on_left else rect.position.x
	var destination := Vector2(destination_x, rect.position.y + 22.0 * scale_factor)
	var elbow_offset: float = 40.0 * scale_factor if box_on_left else -40.0 * scale_factor
	var elbow := destination + Vector2(elbow_offset, 0.0)

	var line_color := Loadout.get_color(color_name)
	var width := 2.0
	if Loadout.equipped[color_name] == "":
		line_color.a = 0.5
	else:
		width = 3.0

	drawing.draw_polyline(PackedVector2Array([origin, elbow, destination]), line_color, width, true)
	drawing.draw_circle(origin, 4.0 * scale_factor, line_color)
	drawing.draw_rect(Rect2(destination - Vector2(4, 4) * scale_factor, Vector2(8, 8) * scale_factor), line_color)


func _draw_robot(center: Vector2, scale_factor: float) -> void:
	# robo placeholder desenhado com linhas (pode trocar por sprite depois)
	var parts := [
		[Vector2(-28, -172), Vector2(28, -172), Vector2(32, -128), Vector2(-32, -128)], # cabeca
		[Vector2(-8, -128), Vector2(8, -128), Vector2(8, -116), Vector2(-8, -116)], # pescoco
		[Vector2(-52, -116), Vector2(52, -116), Vector2(42, -24), Vector2(-42, -24)], # tronco
		[Vector2(-38, -24), Vector2(38, -24), Vector2(32, -4), Vector2(-32, -4)], # quadril
	]
	var left_side := [
		[Vector2(-76, -112), Vector2(-54, -112), Vector2(-58, -60), Vector2(-76, -60)], # braco
		[Vector2(-78, -56), Vector2(-58, -56), Vector2(-62, -8), Vector2(-80, -8)], # antebraco
		[Vector2(-32, -2), Vector2(-8, -2), Vector2(-10, 62), Vector2(-32, 62)], # coxa
		[Vector2(-34, 66), Vector2(-10, 66), Vector2(-12, 132), Vector2(-34, 132)], # canela
		[Vector2(-42, 136), Vector2(-8, 136), Vector2(-8, 150), Vector2(-42, 150)], # pe
	]
	for part in left_side:
		parts.append(part)
		var mirrored := []
		for point in part:
			mirrored.append(Vector2(-point.x, point.y))
		parts.append(mirrored)

	for part in parts:
		_draw_part(part, center, scale_factor)

	# visor
	var visor := Rect2(center + Vector2(-20, -160) * scale_factor, Vector2(40, 14) * scale_factor)
	drawing.draw_rect(visor, Color(ROBOT_COLOR, 0.75))
	# antena
	drawing.draw_line(center + Vector2(0, -172) * scale_factor, center + Vector2(0, -188) * scale_factor, ROBOT_COLOR, 2.0)
	drawing.draw_circle(center + Vector2(0, -192) * scale_factor, 5.0 * scale_factor, ROBOT_COLOR)
	# nucleo
	drawing.draw_circle(center + Vector2(0, -72) * scale_factor, 13.0 * scale_factor, Color(ROBOT_COLOR, 0.25))
	drawing.draw_arc(center + Vector2(0, -72) * scale_factor, 13.0 * scale_factor, 0.0, TAU, 24, ROBOT_COLOR, 2.0)
	# maos
	for side in [-1, 1]:
		drawing.draw_arc(center + Vector2(70 * side, 4) * scale_factor, 8.0 * scale_factor, 0.0, TAU, 16, ROBOT_COLOR, 2.0)


func _draw_part(points: Array, center: Vector2, scale_factor: float) -> void:
	var pts := PackedVector2Array()
	for point in points:
		pts.append(center + point * scale_factor)
	drawing.draw_colored_polygon(pts, Color(ROBOT_COLOR, 0.12))
	pts.append(pts[0])
	drawing.draw_polyline(pts, ROBOT_COLOR, 2.0)
