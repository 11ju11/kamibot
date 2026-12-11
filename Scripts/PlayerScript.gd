extends CharacterBody2D

@export var State = "Normal" #"Normal, Jumping, JumpingAfterGrapple, LetGoOfGrapple"

@onready var GraplingLogic: Node2D = $GraplingHookLogic
@onready var Dash: Node = $Dash
@onready var DamageDetection: Area2D = $DamageDetection

var Imortal = false # fica true durante o dash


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
		return

	TempoSemControle = max(TempoSemControle - delta, 0.0)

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
	if TempoSemControle > 0:
		pass # levou knockback, deixa o empurrao agir sem o input atrapalhar
	elif not GraplingLogic.Attatched:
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


# knockback (espinhos por enquanto). Trava o controle horizontal um pouquinho
# senao o move_toward do andar mata o empurrao em 2 frames
var TempoSemControle = 0.0
const TempoKnockback = 0.25

func Empurrar(forca: Vector2) -> void:
	if Imortal:
		return
	velocity = forca
	TempoSemControle = TempoKnockback
	jump_coyote.stop()
	State = "Jumping"


func SetImortal(valor: bool) -> void:
	Imortal = valor
	AtualizarTransparencia()

	# se o dash acabou ainda dentro de algo que machuca, toma o dano na hora
	if not Imortal and DamageDetection.has_overlapping_areas():
		TomarDano()


# ---- invisibilidade ----
# o inimigo olha essa variavel pra saber se enxerga o player

var Invisivel = false

func SetInvisivel(valor: bool) -> void:
	Invisivel = valor
	AtualizarTransparencia()


# so pra dar pra ver no teste enquanto nao tem animacao
# invisivel fica mais apagado que o dash pra nao confundir os dois
func AtualizarTransparencia() -> void:
	if Invisivel:
		modulate.a = 0.2
	elif Imortal:
		modulate.a = 0.5
	else:
		modulate.a = 1.0


# sinal do DamageDetection (ligado no Player.tscn)
func _on_damage_detection_area_entered(_area: Area2D) -> void:
	TomarDano()
