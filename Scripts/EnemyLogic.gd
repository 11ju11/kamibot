extends CharacterBody2D
@onready var WalkTilHere: Area2D = $"../WalkTilHere"
@onready var ConeOfVision: Area2D = $ConeOfVision
@onready var AgroRange: Area2D = $AgroRange
@onready var VisualConeOfvision: Polygon2D = $ConeOfVision/Polygon2D
@onready var Spawn: Node2D = $".."
@onready var Enemy: CharacterBody2D = $"."
var InsideWalkRange = true
var Player
var State ="Searching" #Attacking

@onready var AttackCooldown: Timer = $"../AttackCooldown"

const BulletScene = preload("uid://pajnn35va7x3")

const Speed = 100.0
var Direction = 1.0

func _process(_delta: float) -> void:
	WalkTilHere.position.y = position.y
	
func _physics_process(delta: float) -> void:
	#if Input.is_action_just_pressed("Jump"): #debug stuff
		#velocity.y -= 400
	if InsideWalkRange == false:
		OrientYourself()
	
	# invisibilidade: se o player sumiu enquanto eu atacava, perco ele de vista
	if State == "Attacking" and not PlayerVisivel(Player):
		PerderPlayer()
	# se ele ficou visivel de novo ja dentro do cone o area_entered nao dispara, entao confere aqui
	elif State == "Searching" and ConeOfVision.monitoring:
		for area in ConeOfVision.get_overlapping_areas():
			if area.is_in_group("Player") and PlayerVisivel(area):
				_on_cone_of_vision_area_entered(area)
				break
	
	
	if State == 'Searching':
	# Add the gravity.
		if not is_on_floor():
			velocity += get_gravity() * delta
			velocity.x = lerp(velocity.x, 0.0, 0.3)
		else:
			if Direction == 1:
				velocity.x = lerp(velocity.x, Speed, 0.1)
				
			else:
				velocity.x = lerp(velocity.x, -Speed, 0.1)
	elif State == "Attacking":
		
		if AttackCooldown.is_stopped(): #solta bala a cada 1 segundo
			
			var instance = BulletScene.instantiate() #instantiates the buççet scene
			
			instance.position = Enemy.global_position
			
			var AngleToPlayer = instance.get_angle_to(Player.get_global_position()) #Adds a speed of 1 to the bullet in the direction of the player
			instance.Velocity = Vector2(cos(AngleToPlayer),sin(AngleToPlayer)) * Vector2(3,3)
			
			get_parent().get_parent().add_child(instance)
			AttackCooldown.start()
		
		if InsideWalkRange :
			Direction = sign(Player.global_position.x - global_position.x)
		
		if not is_on_floor():
			velocity += get_gravity() * delta
			velocity.x = lerp(velocity.x, 0.0, 0.3)
		else:
			if Direction == 1:
				velocity.x = lerp(velocity.x, Speed, 0.1)
				
			else:
				velocity.x = lerp(velocity.x, -Speed, 0.1)
		
	move_and_slide()


func OrientYourself():
	if Enemy.position.x > 0: 
		Direction = -1
		ConeOfVision.scale.x  = -1
	elif Enemy.position.x < 0:
		Direction = 1
		ConeOfVision.scale.x  = 1

func _on_walk_til_here_area_exited(area: Area2D) -> void:
	if area.is_in_group("Enemy"):
		InsideWalkRange = false
func _on_walk_til_here_area_entered(area: Area2D) -> void:
	if area.is_in_group("Enemy"):
		InsideWalkRange = true

func _on_cone_of_vision_area_entered(area: Area2D) -> void:
	if not PlayerVisivel(area):
		return
	
	Player = area
	State = "Attacking"
	VisualConeOfvision.hide()
	ConeOfVision.monitoring = false
	AgroRange.monitoring = true
	


func _on_agro_range_area_exited(_area: Area2D) -> void:
	PerderPlayer()


func PerderPlayer():
	State = "Searching"
	
	VisualConeOfvision.show()
	ConeOfVision.monitoring = true
	AgroRange.monitoring = false
	OrientYourself()


# o Player aqui e a area DamageDetection, quem tem o Invisivel e o pai dela (o player mesmo)
func PlayerVisivel(area) -> bool:
	if area == null:
		return false
	var dono = area.get_parent()
	return not ("Invisivel" in dono and dono.Invisivel)
