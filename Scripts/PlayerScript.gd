extends CharacterBody2D

const HorizontalMaxSpeed = 300
const HorizontalAceleration = 40
const HorizontalDeceleration = 40

const JumpVelocity = -245

const Gravity = 300
const HeavyGravity = Gravity * 3
const HeavyGravityApplySpeed = JumpVelocity * 0.9

func _physics_process(delta: float) -> void:
	print("test")
	# Gravity
	if not is_on_floor():
		if velocity.y > HeavyGravityApplySpeed:
			velocity.y += HeavyGravity * delta
		else:
			velocity.y += Gravity * delta





	# Handle Jump
	if Input.is_action_just_pressed("Jump") and is_on_floor():
		velocity.y += JumpVelocity
	elif Input.is_action_just_released("Jump") and not is_on_floor() and velocity.y < 0:
		velocity.y /= 3





	# Horizontal Movement
	var direction := Input.get_axis("Left", "Right")
	if direction and abs(velocity.x) <= HorizontalMaxSpeed:
		velocity.x += direction * HorizontalAceleration
	else:
		velocity.x = move_toward(velocity.x, 0, HorizontalDeceleration)

	move_and_slide()
