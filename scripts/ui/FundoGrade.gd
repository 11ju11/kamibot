@tool
extends Control

# Fundo quadriculado estilo monitor antigo, usado no menu e na tela de habilidades.
# Tem @tool so pra aparecer no editor tambem.

@export var cor_fundo := Color(0.03, 0.06, 0.1)
@export var cor_grade := Color(0.18, 0.55, 0.7, 0.10)
@export var cor_grade_forte := Color(0.25, 0.8, 0.95, 0.06)
@export var tamanho_quadrado := 32


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), cor_fundo)
	# soft vignette bands
	draw_rect(Rect2(0, 0, size.x, size.y * 0.18), Color(0.08, 0.2, 0.28, 0.10))
	draw_rect(Rect2(0, size.y * 0.82, size.x, size.y * 0.18), Color(0.0, 0.0, 0.0, 0.12))

	var x := 0.0
	var i := 0
	while x <= size.x:
		var c := cor_grade_forte if i % 4 == 0 else cor_grade
		draw_line(Vector2(x, 0), Vector2(x, size.y), c, 1.0)
		x += tamanho_quadrado
		i += 1

	var y := 0.0
	var j := 0
	while y <= size.y:
		var c2 := cor_grade_forte if j % 4 == 0 else cor_grade
		draw_line(Vector2(0, y), Vector2(size.x, y), c2, 1.0)
		y += tamanho_quadrado
		j += 1
