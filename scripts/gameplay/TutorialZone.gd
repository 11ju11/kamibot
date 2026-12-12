extends Area2D

# Area do tutorial. So guarda os dados do trecho: dica do painel,
# objetivo da parte de baixo da tela e o que o botao amarelo faz.
# Quem ve em qual area o player esta e o Tutorial.gd (pelo centro do player),
# porque com body_entered o player ficava preso na area errada na divisa.
# O tamanho da area e o CollisionShape2D filho (RectangleShape2D), da pra ajustar no editor.

@export var titulo := ""
@export_multiline var texto := ""
# texto fixo embaixo da tela, ex: "PARTE 1: MORPH BALL  -  aperte C"
@export var objetivo := ""
# cor do objetivo, segue a cor da habilidade
@export_enum("branco", "amarelo", "vermelho", "verde") var cor: String = "branco"
# manter = nao mexe no botao amarelo, nenhum = desliga gancho e dash
@export_enum("manter", "grapple", "dash", "nenhum") var amarelo: String = "manter"


func _ready() -> void:
	# nao precisa detectar nada pela fisica
	monitoring = false
	monitorable = false


# true se o ponto (posicao global) ta dentro do retangulo da area
func contem(ponto: Vector2) -> bool:
	var forma := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if forma == null or not (forma.shape is RectangleShape2D):
		return false
	var local := forma.to_local(ponto)
	var metade: Vector2 = (forma.shape as RectangleShape2D).size / 2.0
	return absf(local.x) <= metade.x and absf(local.y) <= metade.y
