@tool
extends Control

# Fundo quadriculado estilo monitor antigo, usado no menu e na tela de habilidades.
# Tem @tool so pra aparecer no editor tambem.

@export var cor_fundo := Color(0.035, 0.045, 0.14)
@export var cor_grade := Color(0.16, 0.22, 0.5, 0.35)
@export var tamanho_quadrado := 32


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), cor_fundo)

	var x := 0.0
	while x <= size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), cor_grade, 1.0)
		x += tamanho_quadrado

	var y := 0.0
	while y <= size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), cor_grade, 1.0)
		y += tamanho_quadrado
