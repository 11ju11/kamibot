extends Node

# Invisibilidade: aperta o botao direito (mesma acao "Shield" do escudo, os dois sao vermelhos
# entao nunca tao equipados juntos) e fica invisivel por um tempo.
# Invisivel = os inimigos nao te enxergam e quem tava te atacando perde voce de vista.
# Bala que ja foi atirada continua machucando, invisivel nao e imortal.
# Apertar de novo enquanto ta invisivel cancela antes do tempo.

@onready var player: CharacterBody2D = get_parent()

const DURACAO = 3.0  # segundos invisivel
const RECARGA = 5.0  # conta a partir de quando a invisibilidade acaba

var invisivel := false
var tempo_restante := 0.0
var tempo_recarga := 0.0


func _physics_process(delta: float) -> void:
	tempo_recarga = max(tempo_recarga - delta, 0.0)

	if invisivel:
		tempo_restante -= delta
		if tempo_restante <= 0:
			ficar_visivel()

	if not Loadout.pode_usar("invisibilidade"):
		return
	if Input.is_action_just_pressed("Shield"):
		if invisivel:
			ficar_visivel()
		else:
			ficar_invisivel()


func ficar_invisivel() -> void:
	if tempo_recarga > 0:
		return
	invisivel = true
	tempo_restante = DURACAO
	player.SetInvisivel(true)


func ficar_visivel() -> void:
	invisivel = false
	tempo_recarga = RECARGA
	player.SetInvisivel(false)
