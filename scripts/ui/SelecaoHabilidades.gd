extends Control

# Tela de escolher a habilidade antes de entrar no jogo.
# Cada caixa e uma cor (amarelo / vermelho / verde) e sai uma linha do robo ate ela.
# Tem 1 slot por cor: escolher outra da mesma cor troca. Clicar de novo na mesma desequipa.

const CENA_JOGO = "res://scenes/gameplay/Game.tscn"
const CENA_MENU = "res://scenes/ui/MainMenu.tscn"

const COR_ROBO = Color(0.35, 1.0, 0.5)

# altura "base" que usei pra desenhar o robo, o resto escala em cima disso
const ALTURA_BASE = 648.0

# de qual parte do robo sai a linha de cada caixa (coordenada do robo, sem escala)
const PONTO_LINHA = {
	"amarelo": Vector2(-66, -100),  # ombro esquerdo
	"vermelho": Vector2(30, -150),  # cabeca
	"verde": Vector2(22, 100),  # perna direita
}

@onready var desenho: Control = $Desenho
@onready var caixas := {
	"amarelo": $CaixaAmarela,
	"vermelho": $CaixaVermelha,
	"verde": $CaixaVerde,
}
@onready var listas := {
	"amarelo": %ListaAmarela,
	"vermelho": %ListaVermelha,
	"verde": %ListaVerde,
}
@onready var lista_slots: VBoxContainer = %ListaSlots
@onready var label_descricao: Label = %LabelDescricao
@onready var botao_jogar: Button = %BotaoJogar
@onready var botao_voltar: Button = %BotaoVoltar

var botoes := {}  # id da habilidade -> Button
var labels_slot := {}  # cor -> Label do slot na caixa de info


func _ready() -> void:
	# o robo e as linhas sao desenhados no node Desenho (fica atras das caixas e na frente do fundo)
	desenho.draw.connect(_desenhar)
	resized.connect(desenho.queue_redraw)
	for caixa in caixas.values():
		caixa.item_rect_changed.connect(desenho.queue_redraw)

	montar_listas()
	montar_slots()
	botao_jogar.pressed.connect(_on_jogar)
	botao_voltar.pressed.connect(_on_voltar)
	atualizar_tela()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_voltar()


func montar_listas() -> void:
	for hab in Loadout.HABILIDADES:
		var botao := Button.new()
		botao.flat = true
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.add_theme_font_size_override("font_size", 18)
		botao.add_theme_color_override("font_hover_color", Loadout.cor(hab.cor))
		botao.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))

		if not hab.pronta:
			botao.disabled = true

		botao.pressed.connect(_on_habilidade_clicada.bind(hab.id))
		botao.mouse_entered.connect(mostrar_descricao.bind(hab))
		botao.focus_entered.connect(mostrar_descricao.bind(hab))

		listas[hab.cor].add_child(botao)
		botoes[hab.id] = botao


func montar_slots() -> void:
	for nome_cor in Loadout.equipadas:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 18)
		lista_slots.add_child(label)
		labels_slot[nome_cor] = label


func atualizar_tela() -> void:
	for hab in Loadout.HABILIDADES:
		var botao: Button = botoes[hab.id]
		var equipada: bool = Loadout.esta_equipada(hab.id)

		var texto: String = ("[x] " if equipada else "[ ] ") + hab.nome
		if not hab.pronta:
			texto += "  (em breve)"
		botao.text = texto

		if equipada:
			botao.add_theme_color_override("font_color", Loadout.cor(hab.cor))
			botao.add_theme_color_override("font_focus_color", Loadout.cor(hab.cor))
		else:
			botao.add_theme_color_override("font_color", Color.WHITE)
			botao.add_theme_color_override("font_focus_color", Color.WHITE)

	for nome_cor in labels_slot:
		var label: Label = labels_slot[nome_cor]
		var id: String = Loadout.equipadas[nome_cor]
		if id == "":
			label.text = "- vazio"
			label.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
		else:
			label.text = "- " + Loadout.buscar(id).nome
			label.add_theme_color_override("font_color", Loadout.cor(nome_cor))

	label_descricao.text = "Escolha até uma habilidade de cada cor."

	# precisa de pelo menos uma equipada pra jogar
	botao_jogar.disabled = not Loadout.tem_alguma_equipada()
	desenho.queue_redraw()


func mostrar_descricao(hab: Dictionary) -> void:
	label_descricao.text = hab.desc


func _on_habilidade_clicada(id: String) -> void:
	Loadout.alternar(id)
	atualizar_tela()
	mostrar_descricao(Loadout.buscar(id))


func _on_jogar() -> void:
	Loadout.veio_do_menu = true
	get_tree().change_scene_to_file(CENA_JOGO)


func _on_voltar() -> void:
	get_tree().change_scene_to_file(CENA_MENU)


# ---------------- desenho ----------------

func _desenhar() -> void:
	var escala := desenho.size.y / ALTURA_BASE
	var centro := desenho.size * Vector2(0.5, 0.55)

	# linhas primeiro pra ficarem atras do robo
	for nome_cor in caixas:
		desenhar_linha(nome_cor, centro, escala)
	desenhar_robo(centro, escala)


func desenhar_linha(nome_cor: String, centro: Vector2, escala: float) -> void:
	var caixa: Control = caixas[nome_cor]
	var r := caixa.get_rect()
	var origem: Vector2 = centro + PONTO_LINHA[nome_cor] * escala

	# a linha chega na lateral da caixa que ta virada pro robo, na altura do titulo
	var caixa_na_esquerda := r.get_center().x < origem.x
	var destino := Vector2(r.end.x if caixa_na_esquerda else r.position.x, r.position.y + 22 * escala)
	var cotovelo := destino + Vector2(40 * escala if caixa_na_esquerda else -40 * escala, 0)

	var cor := Loadout.cor(nome_cor)
	var largura := 2.0
	# a linha fica mais forte quando o slot dessa cor ta ocupado
	if Loadout.equipadas[nome_cor] == "":
		cor.a = 0.5
	else:
		largura = 3.0

	desenho.draw_polyline(PackedVector2Array([origem, cotovelo, destino]), cor, largura, true)
	desenho.draw_circle(origem, 4 * escala, cor)
	desenho.draw_rect(Rect2(destino - Vector2(4, 4) * escala, Vector2(8, 8) * escala), cor)


func desenhar_robo(centro: Vector2, escala: float) -> void:
	# robo provisorio feito so de linha, depois troca pelo sprite de verdade
	var pecas := [
		[Vector2(-28, -172), Vector2(28, -172), Vector2(32, -128), Vector2(-32, -128)],  # cabeca
		[Vector2(-8, -128), Vector2(8, -128), Vector2(8, -116), Vector2(-8, -116)],  # pescoco
		[Vector2(-52, -116), Vector2(52, -116), Vector2(42, -24), Vector2(-42, -24)],  # tronco
		[Vector2(-38, -24), Vector2(38, -24), Vector2(32, -4), Vector2(-32, -4)],  # quadril
	]
	# bracos e pernas: faz o lado esquerdo e espelha
	var lado_esquerdo := [
		[Vector2(-76, -112), Vector2(-54, -112), Vector2(-58, -60), Vector2(-76, -60)],  # braco
		[Vector2(-78, -56), Vector2(-58, -56), Vector2(-62, -8), Vector2(-80, -8)],  # antebraco
		[Vector2(-32, -2), Vector2(-8, -2), Vector2(-10, 62), Vector2(-32, 62)],  # coxa
		[Vector2(-34, 66), Vector2(-10, 66), Vector2(-12, 132), Vector2(-34, 132)],  # canela
		[Vector2(-42, 136), Vector2(-8, 136), Vector2(-8, 150), Vector2(-42, 150)],  # pe
	]
	for peca in lado_esquerdo:
		pecas.append(peca)
		var espelhada := []
		for p in peca:
			espelhada.append(Vector2(-p.x, p.y))
		pecas.append(espelhada)

	for peca in pecas:
		desenhar_peca(peca, centro, escala)

	# visor
	var visor := Rect2(centro + Vector2(-20, -160) * escala, Vector2(40, 14) * escala)
	desenho.draw_rect(visor, Color(COR_ROBO, 0.75))
	# antena
	desenho.draw_line(centro + Vector2(0, -172) * escala, centro + Vector2(0, -188) * escala, COR_ROBO, 2.0)
	desenho.draw_circle(centro + Vector2(0, -192) * escala, 5 * escala, COR_ROBO)
	# nucleo no peito
	desenho.draw_circle(centro + Vector2(0, -72) * escala, 13 * escala, Color(COR_ROBO, 0.25))
	desenho.draw_arc(centro + Vector2(0, -72) * escala, 13 * escala, 0, TAU, 24, COR_ROBO, 2.0)
	# maos
	for lado in [-1, 1]:
		desenho.draw_arc(centro + Vector2(70 * lado, 4) * escala, 8 * escala, 0, TAU, 16, COR_ROBO, 2.0)


func desenhar_peca(pontos: Array, centro: Vector2, escala: float) -> void:
	var pts := PackedVector2Array()
	for p in pontos:
		pts.append(centro + p * escala)
	desenho.draw_colored_polygon(pts, Color(COR_ROBO, 0.12))
	pts.append(pts[0])  # fecha o contorno
	desenho.draw_polyline(pts, COR_ROBO, 2.0)
