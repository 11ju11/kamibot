extends CharacterBody2D

@export var State = "Normal" #"Normal, Jumping, JumpingAfterGrapple, LetGoOfGrapple"

@onready var GraplingLogic: Node2D = $GraplingHookLogic
@onready var Dash: Node = $Dash
@onready var DamageDetection: Area2D = $DamageDetection
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var Imortal = false # fica true durante o dash
var _current_anim := ""


@onready var jump_coyote: Timer = $JumpCoyote
@onready var jump_buffer: Timer = $JumpBuffer
const JumpBufferTime = 0.15 #seccondsd
const JumpCoyoteTIme = 0.15 #secconds
var IsOnFloor = false
var WasOnFLoor = false


const HorizontalMaxSpeed = 300
const HorizontalAceleration = 40
const HorizontalDeceleration = 100
const GraplingHorizontalAceleration = 100

const JumpVelocity = -245
const MaximumGrapleLaunchVelocity = -600
const PastMaximumGrapleLaunchVelocityPenalty = 0.7

const Gravity = 300
const HeavyGravity = Gravity * 3
const HeavyGravityApplySpeed = JumpVelocity * 0.9



func _physics_process(delta: float) -> void:

	# durante o dash ignora gravidade e controle, so vai reto
	if Dash.dashing:
		velocity = Dash.velocidade_dash()
		move_and_slide()
		_update_animation()
		return

	# Gravity
	if not is_on_floor():
		if ((velocity.y > HeavyGravityApplySpeed) and not GraplingLogic.Attatched) or State == "JumpingAfterGrapple" or State == "LetGoOfGrapple":
			velocity.y += HeavyGravity * delta
			#print("Applying HEAVY grav")
		else:
			velocity.y += Gravity * delta
			#print("Applying Normal grav")

	# Handle Jump
	
	if Input.is_action_just_pressed("Jump"):
		if is_on_floor() or not jump_coyote.is_stopped() or GraplingLogic.Attatched:
			
			if GraplingLogic.Attatched:
				jump()
				GraplingLogic.Detatch()
				State = "JumpingAfterGrapple"
				ApplyGravityPenaltyAfterGrapple()
			else:
				velocity.y = 0
				jump()
		else:
			jump_buffer.start(JumpBufferTime)
			State = 'Jumping'
	elif Input.is_action_just_released("Jump") and not is_on_floor() and velocity.y < 0:
		velocity.y /= 3
	
	#print(State)
	
	if is_on_floor():
		IsOnFloor = true
		State = "Normal"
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
	if not GraplingLogic.Attatched:
		if direction:
			if abs(velocity.x) <= HorizontalMaxSpeed:
				velocity.x = move_toward(velocity.x, direction * HorizontalMaxSpeed, HorizontalAceleration)
			else:
				velocity.x = move_toward(velocity.x, direction * HorizontalMaxSpeed, HorizontalAceleration/4)
		else:
			velocity.x = move_toward(velocity.x, 0.0, HorizontalDeceleration)
	else:
		velocity.x += direction * GraplingHorizontalAceleration * delta
	move_and_slide()
	_update_animation()


# ---- animacao (sprite do Ewo vindo do projeto kami-bot) ----
func _update_animation() -> void:
	var next := "idle"
	if Dash.dashing:
		next = "roll"
	elif not is_on_floor():
		next = "jump"
	elif abs(velocity.x) > 15.0:
		next = "run"

	if next != _current_anim:
		_current_anim = next
		if anim.sprite_frames != null and anim.sprite_frames.has_animation(next):
			anim.play(next)

	if velocity.x < -1.0:
		anim.flip_h = true
	elif velocity.x > 1.0:
		anim.flip_h = false


func jump():
	velocity.y += JumpVelocity
	jump_coyote.stop()
	jump_buffer.stop()
	State = "Jumping"




func ApplyGravityPenaltyAfterGrapple():
	if velocity.y < MaximumGrapleLaunchVelocity:
					print("applied penalty")
					velocity.y = clamp(velocity.y * PastMaximumGrapleLaunchVelocityPenalty, MaximumGrapleLaunchVelocity, 99999999999)


# ---- dano ----
# ainda nao tem barra de vida, entao por enquanto so printa
# o contador e pra saber qual hit foi quando ta testando hitbox

var DanosTomados = 0

func TomarDano() -> void:
	if Imortal:
		return
	DanosTomados += 1
	print("tomei dano " + str(DanosTomados))


func SetImortal(valor: bool) -> void:
	Imortal = valor
	modulate.a = 0.5 if Imortal else 1.0 # so pra dar pra ver no teste enquanto nao tem animacao

	# se o dash acabou ainda dentro de algo que machuca, toma o dano na hora
	if not Imortal and DamageDetection.has_overlapping_areas():
		TomarDano()


# sinal do DamageDetection (ligado no Player.tscn)
func _on_damage_detection_area_entered(_area: Area2D) -> void:
	TomarDano()
