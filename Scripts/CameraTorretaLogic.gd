extends Node2D

# Camera de seguranca presa na parede. Fica varrendo de um lado pro outro igual o cone do
# inimigo, e quando ve o player vira torreta: para de varrer, mira nele e atira.
# Pra colocar na fase e so girar a cena pra apontar pra fora da parede (o cone sai pro +x).
# Respeita a invisibilidade igual o inimigo normal.
# Nao enxerga atraves de parede: antes de ver/continuar vendo, solta um raio ate o player.
# Por enquanto nao da pra destruir ela.

@onready var Cabeca: Node2D = $Cabeca
@onready var ConeOfVision: Area2D = $Cabeca/ConeOfVision
@onready var VisualConeOfvision: Polygon2D = $Cabeca/ConeOfVision/Polygon2D
@onready var SaidaTiro: Marker2D = $Cabeca/SaidaTiro
@onready var Olho: Marker2D = $Olho
@onready var AgroRange: Area2D = $AgroRange
@onready var AttackCooldown: Timer = $AttackCooldown

const BulletScene = preload("uid://pajnn35va7x3")

@export var AnguloVarredura = 45.0 # graus pra cada lado procurando
@export var VelocidadeVarredura = 40.0 # graus por segundo procurando
@export var LimiteMira = 85.0 # ate onde a cabeca gira mirando, pra nao mirar pra dentro da parede
@export var VelocidadeMira = 200.0 # graus por segundo seguindo o player
@export var TempoEntreTiros = 1.0
@export var TempoAntesDoPrimeiroTiro = 0.4 # da um tempinho pro player reagir quando e visto
@export var VelocidadeBala = 3.0

var State = "Searching" #Attacking
var Player
var SentidoVarredura = 1.0


func _physics_process(delta: float) -> void:
	# mesma logica do inimigo pra invisibilidade
	if State == "Attacking" and not (PlayerVisivel(Player) and TemVisao(Player)):
		PerderPlayer()
	elif State == "Searching":
		for area in ConeOfVision.get_overlapping_areas():
			if area.is_in_group("Player") and PlayerVisivel(area) and TemVisao(area):
				AcharPlayer(area)
				break

	if State == "Searching":
		Cabeca.rotation_degrees += SentidoVarredura * VelocidadeVarredura * delta
		if abs(Cabeca.rotation_degrees) >= AnguloVarredura:
			Cabeca.rotation_degrees = clamp(Cabeca.rotation_degrees, -AnguloVarredura, AnguloVarredura)
			SentidoVarredura *= -1
	elif State == "Attacking":
		# to_local pra funcionar mesmo com a camera girada na parede
		var Alvo = to_local(Player.global_position).angle()
		Alvo = clamp(Alvo, deg_to_rad(-LimiteMira), deg_to_rad(LimiteMira))
		Cabeca.rotation = rotate_toward(Cabeca.rotation, Alvo, deg_to_rad(VelocidadeMira) * delta)

		if AttackCooldown.is_stopped():
			Atirar()
			AttackCooldown.start(TempoEntreTiros)


# a bala sai pra onde a cabeca ta apontando, se o player passar do limite ela erra mesmo
func Atirar():
	var instance = BulletScene.instantiate()
	instance.position = SaidaTiro.global_position
	instance.Velocity = Vector2.RIGHT.rotated(Cabeca.global_rotation) * VelocidadeBala
	get_parent().add_child(instance)


func AcharPlayer(area):
	Player = area
	State = "Attacking"
	VisualConeOfvision.hide()
	AgroRange.set_deferred("monitoring", true)
	AttackCooldown.start(TempoAntesDoPrimeiroTiro)


func PerderPlayer():
	State = "Searching"
	Player = null
	VisualConeOfvision.show()
	# deferred porque isso pode rodar dentro do sinal do AgroRange, ai o godot nao deixa mudar direto
	AgroRange.set_deferred("monitoring", false)
	AttackCooldown.stop()
	# volta a varrer de onde parou, sem dar pulo
	Cabeca.rotation_degrees = clamp(Cabeca.rotation_degrees, -AnguloVarredura, AnguloVarredura)


func _on_agro_range_area_exited(area: Area2D) -> void:
	if area == Player:
		PerderPlayer()


# o Player aqui e a area DamageDetection, quem tem o Invisivel e o pai dela (o player mesmo)
func PlayerVisivel(area) -> bool:
	if area == null:
		return false
	var dono = area.get_parent()
	return not ("Invisivel" in dono and dono.Invisivel)


# raio do olho ate o player, se bater em algo da layer 1 (parede/chao) no meio nao ve
# o olho fica fixo no corpo e nao na cabeca, senao o raio muda quando ela gira pra mirar
# e a camera fica achando e perdendo o player toda hora perto de quina
# o corpo do player tambem e layer 1, entao tira ele da conta
func TemVisao(area) -> bool:
	var Raio = PhysicsRayQueryParameters2D.create(Olho.global_position, area.global_position, 1)
	Raio.exclude = [area.get_parent().get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(Raio).is_empty()
