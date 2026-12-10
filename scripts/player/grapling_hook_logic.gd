extends Node2D

@onready var player: CharacterBody2D = $".."

@onready var RayCast: RayCast2D = $GraplingRayCast
@onready var Rope: Line2D = $Rope

var Attatched = false 

@export var RestLenght = 40 #tamanho da cordad 
@export var Stiffness = 30   # o K na equação da mola 
@export var Damping = 2
var ForceModifier = Vector2(0.9,1.1)
var target: Vector2


func _ready() -> void:
	# esconde a linha de mira se o jogador nao escolheu o grapple
	$GraplingRayCast/Line2D.visible = Loadout.pode_usar("grapple")



func _physics_process(delta: float) -> void:
	#print("Attatched:" +  str(Attatched))
	RayCast.look_at(get_global_mouse_position())
	
	# so funciona se o grapple estiver equipado no slot (ver Loadout.gd)
	if Loadout.pode_usar("grapple"):
		if Input.is_action_just_pressed("Graple"):
			Attach()
		if Input.is_action_just_released("Graple"):
			Detatch()
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
	if Attatched:
		Grapple_Logic(delta)
		Update_Rope()





func Attach(): 
	if RayCast.is_colliding():
		target = RayCast.get_collision_point()
		RestLenght = player.global_position.distance_to(target) /2
		Attatched = true 
		Rope.show()
func Detatch():
	Attatched = false 
	Rope.hide()
	player.State = "LetGoOfGrapple"
	player.ApplyGravityPenaltyAfterGrapple()

func Grapple_Logic(delta):
	var TargetDirection = player.global_position.direction_to(target)
	var TargetDistance = player.global_position.distance_to(target)
	
	var Displacement = TargetDistance - RestLenght # o X na equação da mola 

	var Force = Vector2.ZERO
	if Displacement > 0 :
	
		var SpringForceMagnitude = Stiffness * Displacement # Força a ser aplicada no player 
		var SpringForce = TargetDirection * SpringForceMagnitude #
		
		var VelocityDot = player.velocity.dot(TargetDirection) #multiplicação de vetores.  #Aponta a velocidade do player para a direção do target
		var damping = -Damping * VelocityDot * TargetDirection # Vai diminuiindo a velocidade do player para normalizar sua posição em relação ao ponto com o tempo
		Force =  (SpringForce + damping) * ForceModifier
		
		#print("TargetDirection:" +  str(TargetDirection))
		#print("TargetDistance:" +  str(TargetDistance))
		#print("Displacement:" +  str(Displacement))
		#print("SpringForceMagnitude:" +  str(SpringForceMagnitude))
		#print("SpringForce:" +  str(SpringForce))
		#print("VelocityDot:" +  str(VelocityDot))
		#print("Force:" +  str(Force))
		#print("PlayerVelocity:" +  str(player.velocity))
		
		
		
		#print("\n")
		player.velocity += Force * delta


	
func Update_Rope(): 
	Rope.set_point_position(1, to_local(target))
