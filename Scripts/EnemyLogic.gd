extends CharacterBody2D
@onready var WalkTilHere: Area2D = $"../WalkTilHere"
@onready var ConeOfVision: Area2D = $ConeOfVision

const Speed = 100.0
var Direction = 1.0

func _process(_delta: float) -> void:
	WalkTilHere.position.y = position.y
	
	
func _physics_process(delta: float) -> void:
	#if Input.is_action_just_pressed("Jump"): #debug stuff
		#velocity.y -= 400
		
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
		velocity.x = lerp(velocity.x, 0.0, 0.3)
	else:
		if Direction == 1:
			velocity.x = lerp(velocity.x, Speed, 0.1)
			
		else:
			velocity.x = lerp(velocity.x, -Speed, 0.1)
			
	move_and_slide()


func _on_walk_til_here_area_exited(area: Area2D) -> void:
	if area.is_in_group("Enemy"):
		Direction *= -1
		ConeOfVision.scale.x  *= -1


func _on_cone_of_vision_area_entered(_area: Area2D) -> void:
	print('SeenPlayer')
