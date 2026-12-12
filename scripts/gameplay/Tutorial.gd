extends Node2D

# Cena do tutorial. Aqui todas as habilidades ficam liberadas (so nessa cena),
# e cada TutorialZone da fase mostra a dica do trecho no painel de cima.
# Gancho e dash dividem o botao, entao quem decide qual funciona e a area.

const COR_BORDA := Color(0.25, 0.82, 1.0)
const COR_TITULO := Color(1.0, 0.72, 0.28)
const COR_TEXTO := Color(0.82, 0.92, 1.0)

@onready var player: CharacterBody2D = $Player
@onready var zonas: Node = $Zonas

var _titulo: Label
var _texto: Label
var _objetivo: Label
var _zona_atual: Node = null


func _ready() -> void:
	Loadout.tutorial_mode = true
	Loadout.tutorial_yellow = ""
	_criar_painel()
	_criar_objetivo()


func _exit_tree() -> void:
	# saiu do tutorial (menu, reiniciar...), volta o loadout pro normal
	Loadout.tutorial_mode = false
	Loadout.tutorial_yellow = ""


func _physics_process(_delta: float) -> void:
	# ve em qual area o centro do player esta. fora de todas, fica na ultima
	for zona in zonas.get_children():
		if zona.has_method("contem") and zona.contem(player.global_position):
			if zona != _zona_atual:
				_zona_atual = zona
				entrar_zona(zona)
			return


func entrar_zona(zona: Node) -> void:
	if zona.titulo != "" or zona.texto != "":
		_titulo.text = zona.titulo
		_texto.text = zona.texto

	if zona.objetivo != "":
		_objetivo.text = zona.objetivo
		_objetivo.add_theme_color_override("font_color", Loadout.get_color(zona.cor))

	if zona.amarelo != "manter":
		var novo: String = "" if zona.amarelo == "nenhum" else zona.amarelo
		if novo != Loadout.tutorial_yellow:
			# se trocar enquanto ta pendurado, solta o gancho senao ele fica preso
			if novo != "grapple" and player.grapple_logic.attached:
				player.grapple_logic.detach()
			Loadout.tutorial_yellow = novo


# painel de dicas no topo da tela, feito por codigo pra nao depender de cena extra
func _criar_painel() -> void:
	var camada := CanvasLayer.new()
	camada.name = "PainelTutorial"
	camada.layer = 9 # abaixo do HudMenu (10) pra pausa ficar por cima
	add_child(camada)

	var painel := PanelContainer.new()
	painel.anchor_left = 0.5
	painel.anchor_right = 0.5
	painel.offset_left = -330.0
	painel.offset_right = 330.0
	painel.offset_top = 12.0
	painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.03, 0.06, 0.09, 0.9)
	estilo.border_color = COR_BORDA
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	estilo.set_content_margin_all(12)
	painel.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 4)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(coluna)

	_titulo = _novo_label(20, COR_TITULO)
	_texto = _novo_label(15, COR_TEXTO)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(_titulo)
	coluna.add_child(_texto)


# objetivo da parte atual, fixo embaixo da tela
func _criar_objetivo() -> void:
	var camada := CanvasLayer.new()
	camada.name = "ObjetivoTutorial"
	camada.layer = 9
	add_child(camada)

	_objetivo = _novo_label(26, Color.WHITE)
	_objetivo.anchor_left = 0.0
	_objetivo.anchor_right = 1.0
	_objetivo.anchor_top = 1.0
	_objetivo.anchor_bottom = 1.0
	_objetivo.offset_top = -64.0
	_objetivo.offset_bottom = -24.0
	_objetivo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objetivo.add_theme_constant_override("outline_size", 6)
	_objetivo.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.06))
	camada.add_child(_objetivo)


func _novo_label(tamanho: int, cor: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", tamanho)
	label.add_theme_color_override("font_color", cor)
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
