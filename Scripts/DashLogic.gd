extends Node

# Dash invencivel: vai na direcao do mouse quando aperta o botao esquerdo (mesma acao "Graple" do grapple).
# Durante o dash o player fica imortal, quando acaba perde a imortalidade.
# Ainda falta: stunar os inimigos que atravessar e a animacao.

@onready var player: CharacterBody2D = get_parent()

const VELOCIDADE = 900.0
const DURACAO = 0.18  # segundos, da uns 160px de distancia
const RECARGA = 0.35  # tempo minimo entre um dash e outro
const VELOCIDADE_QUE_SOBRA = 0.35  # quanto da velocidade do dash continua depois que ele acaba

var dashing := false
var direcao := Vector2.ZERO
var tempo_dash := 0.0
var tempo_recarga := 0.0
var tem_carga := true  # 1 dash por vez, recarrega quando encosta no chao


func _physics_process(delta: float) -> void:
	tempo_recarga = max(tempo_recarga - delta, 0.0)

	if dashing:
		tempo_dash -= delta
		if tempo_dash <= 0:
			terminar_dash()
		return

	if player.is_on_floor():
		tem_carga = true

	if Loadout.pode_usar("dash") and Input.is_action_just_pressed("Graple"):
		comecar_dash()


func comecar_dash() -> void:
	if tempo_recarga > 0 or not tem_carga:
		return

	direcao = player.global_position.direction_to(player.get_global_mouse_position())
	if direcao == Vector2.ZERO:
		direcao = Vector2.RIGHT  # mouse em cima do player, vai pra direita mesmo

	dashing = true
	tem_carga = false
	tempo_dash = DURACAO
	player.SetImortal(true)


func terminar_dash() -> void:
	dashing = false
	tempo_recarga = RECARGA
	player.velocity *= VELOCIDADE_QUE_SOBRA
	player.SetImortal(false)


# chamado pelo player todo frame enquanto ta no dash
func velocidade_dash() -> Vector2:
	return direcao * VELOCIDADE
