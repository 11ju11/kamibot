extends CharacterBody2D

@onready var jump_coyote: Timer = $JumpCoyote
@onready var jump_buffer: Timer = $JumpBuffer
const JumpBufferTime = 0.15 #secconds
const JumpCoyoteTIme = 0.15 #secconds
var IsOnFloor = false
var WasOnFLoor = false

const HorizontalMaxSpeed = 300
const HorizontalAceleration = 40
const HorizontalDeceleration = 80

const JumpVelocity = -245

const Gravity = 300
const HeavyGravity = Gravity * 3
const HeavyGravityApplySpeed = JumpVelocity * 0.9

func _physics_process(delta: float) -> void:
	print("Coyote: "+ str(jump_coyote.time_left) + "\nBuffer: "+ str(jump_buffer.time_left) + "\n")
	# Gravity
	if not is_on_floor():
		if velocity.y > HeavyGravityApplySpeed:
			velocity.y += HeavyGravity * delta
		else:
			velocity.y += Gravity * delta





	# Handle Jump
	
	
	
	if Input.is_action_just_pressed("Jump"):
		if is_on_floor() or not jump_coyote.is_stopped():
			if not jump_coyote.is_stopped():
				velocity.y = 0
			jump()
		else:
			jump_buffer.start(JumpBufferTime)
	elif Input.is_action_just_released("Jump") and not is_on_floor() and velocity.y < 0:
		velocity.y /= 3
	
	if is_on_floor():
		IsOnFloor = true
	else:
		IsOnFloor = false
	
	if IsOnFloor and not WasOnFLoor and not jump_buffer.is_stopped():
		if Input.is_action_pressed("Jump"):
			jump()
		else:
			jump()
			velocity.y /= 3
	if not IsOnFloor and WasOnFLoor and velocity.y >=0:
		jump_coyote.start(JumpCoyoteTIme)
	
	WasOnFLoor = IsOnFloor

	# Horizontal Movement
	var direction := Input.get_axis("Left", "Right")
	if direction and abs(velocity.x) <= HorizontalMaxSpeed:
		velocity.x += direction * HorizontalAceleration
	else:
		velocity.x = move_toward(velocity.x, 0, HorizontalDeceleration)

	move_and_slide()
	
	
func jump():
	velocity.y += JumpVelocity
	jump_coyote.stop()
	jump_buffer.stop()






func _on_area_2d_area_entered(area: Area2D) -> void: #função para detectar dano (colide com objetos na layer 2)
	if area.collision_layer == 2:
		pass
