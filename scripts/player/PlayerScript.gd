extends CharacterBody2D

@export var State := "Normal" # "Normal, Jumping, JumpingAfterGrapple, LetGoOfGrapple"

@onready var grapple_logic = $GraplingHookLogic
@onready var dash = $Dash
@onready var damage_detection: Area2D = $DamageDetection
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var shield = $Shield
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var damage_shape: CollisionShape2D = $DamageDetection/CollisionShape2D

var is_immortal: bool = false # true during dash
var _current_anim: String = ""

# --- timer (kamikaze countdown) ---
const TIME_MAX: float = 180.0 # 3 minutes
var time_left: float = TIME_MAX
const ABILITY_TIME_DRAIN_MULT: float = 1.8 # time passes faster while using abilities
var pending_time_popups: Array[Dictionary] = [] # { "text": "-2s", "color": Color(...) }
var _time_up: bool = false

# --- invisibility (red) ---
var invisible: bool = false

# --- morph ball (green) ---
var morphed: bool = false
const MORPH_SPEED_MULT: float = 0.45
const BASE_SPRITE_SCALE: float = 0.078
const MORPH_SPRITE_SCALE: float = 0.078
var _normal_collision_shape: Shape2D
var _normal_damage_shape: Shape2D
var _morph_collision_shape: Shape2D
var _morph_damage_shape: Shape2D

@onready var jump_coyote: Timer = $JumpCoyote
@onready var jump_buffer: Timer = $JumpBuffer
const JUMP_BUFFER_TIME: float = 0.15
const JUMP_COYOTE_TIME: float = 0.15
var is_on_floor_now: bool = false
var was_on_floor: bool = false

# knockback (e.g. spikes). briefly disables horizontal input so the push is not cancelled.
var knockback_time_left: float = 0.0
var knockback_dir: float = 0.0
var _knockback_keep_dir_left: float = 0.0
const KNOCKBACK_MIN_TIME: float = 0.15 # tempo minimo antes do chao cancelar o empurrao
const KNOCKBACK_MAX_TIME: float = 0.6
const KNOCKBACK_KEEP_DIR_TIME: float = 0.3 # janela pra manter o lado do empurrao entre espinhos vizinhos

# invencibilidade depois de tomar dano, o player fica piscando
var invencivel_time_left: float = 0.0
const INVENCIVEL_TEMPO: float = 1.0
const INVENCIVEL_PISCA: float = 0.08

const HORIZONTAL_MAX_SPEED: float = 300.0
const HORIZONTAL_ACCELERATION: float = 40.0
const HORIZONTAL_DECELERATION: float = 100.0
const GRAPPLE_HORIZONTAL_ACCELERATION: float = 100.0

const JUMP_VELOCITY: float = -245.0
const MAX_GRAPPLE_LAUNCH_VELOCITY: float = -600.0
const PAST_MAX_GRAPPLE_LAUNCH_PENALTY: float = 0.7

const GRAVITY: float = 300.0
const HEAVY_GRAVITY: float = GRAVITY * 3.0
const HEAVY_GRAVITY_APPLY_SPEED: float = JUMP_VELOCITY * 0.9


func _ready() -> void:
	add_to_group("Player")
	_normal_collision_shape = collision_shape.shape
	_normal_damage_shape = damage_shape.shape
	# smaller collision shapes so the morph ball can fit through tight gaps
	var morph_collision := CapsuleShape2D.new()
	morph_collision.radius = 5.0
	morph_collision.height = 10.0
	_morph_collision_shape = morph_collision
	var morph_damage := RectangleShape2D.new()
	morph_damage.size = Vector2(8, 8)
	_morph_damage_shape = morph_damage
	anim.scale = Vector2(BASE_SPRITE_SCALE, BASE_SPRITE_SCALE)
	anim.rotation = 0.0


func _physics_process(delta: float) -> void:
	invencivel_time_left = maxf(invencivel_time_left - delta, 0.0)
	_update_abilities(delta)
	_update_timer(delta)

	# during dash ignore gravity and input, just move in dash direction
	if dash.dashing:
		velocity = dash.get_dash_velocity()
		move_and_slide()
		_update_animation()
		return

	_knockback_keep_dir_left = maxf(_knockback_keep_dir_left - delta, 0.0)
	if knockback_time_left > 0.0:
		knockback_time_left = maxf(knockback_time_left - delta, 0.0)
		_knockback_keep_dir_left = KNOCKBACK_KEEP_DIR_TIME
		# o empurrao so acaba quando cai no chao, antes acabava no ar e a desaceleracao matava o x
		if is_on_floor() and KNOCKBACK_MAX_TIME - knockback_time_left >= KNOCKBACK_MIN_TIME:
			knockback_time_left = 0.0

	# Gravity
	if not is_on_floor():
		if ((velocity.y > HEAVY_GRAVITY_APPLY_SPEED) and not grapple_logic.attached) or State == "JumpingAfterGrapple" or State == "LetGoOfGrapple":
			velocity.y += HEAVY_GRAVITY * delta
		else:
			velocity.y += GRAVITY * delta

	# Jump
	if Input.is_action_just_pressed("Jump"):
		if is_on_floor() or not jump_coyote.is_stopped() or grapple_logic.attached:
			if grapple_logic.attached:
				jump()
				grapple_logic.detach()
				State = "JumpingAfterGrapple"
				apply_gravity_penalty_after_grapple()
			else:
				velocity.y = 0.0
				jump()
		else:
			jump_buffer.start(JUMP_BUFFER_TIME)
			State = "Jumping"
	elif Input.is_action_just_released("Jump") and not is_on_floor() and velocity.y < 0.0 and knockback_time_left <= 0.0:
		# soltar o pulo nao corta o empurrao do espinho, senao quem fica apertando pulo cai de volta
		velocity.y /= 3.0

	if is_on_floor():
		is_on_floor_now = true
		State = "Normal"
	else:
		is_on_floor_now = false

	if is_on_floor_now and not was_on_floor and not jump_buffer.is_stopped():
		if Input.is_action_pressed("Jump"):
			jump()
		else:
			jump()
			velocity.y /= 3.0
	if not is_on_floor_now and was_on_floor and velocity.y >= 0.0:
		jump_coyote.start(JUMP_COYOTE_TIME)

	was_on_floor = is_on_floor_now

	# Horizontal movement
	var direction: float = Input.get_axis("Left", "Right")
	var speed_mult: float = MORPH_SPEED_MULT if morphed else 1.0
	var max_speed: float = HORIZONTAL_MAX_SPEED * speed_mult
	var accel: float = HORIZONTAL_ACCELERATION * speed_mult
	if knockback_time_left > 0.0:
		# no comeco do empurrao ignora o input, depois deixa controlar no ar (sem frear sozinho)
		# senao nao da pra sair de um buraco cheio de espinho
		if KNOCKBACK_MAX_TIME - knockback_time_left >= KNOCKBACK_MIN_TIME and direction:
			velocity.x = move_toward(velocity.x, direction * max_speed, accel)
	elif not grapple_logic.attached:
		if direction:
			if absf(velocity.x) <= max_speed:
				velocity.x = move_toward(velocity.x, direction * max_speed, accel)
			else:
				velocity.x = move_toward(velocity.x, direction * max_speed, accel / 4.0)
		else:
			velocity.x = move_toward(velocity.x, 0.0, HORIZONTAL_DECELERATION)
	else:
		velocity.x += direction * GRAPPLE_HORIZONTAL_ACCELERATION * delta
	move_and_slide()
	# bateu na parede durante o empurrao: o proximo empurrao vai pro outro lado, senao fica pulando contra a parede
	if knockback_time_left > 0.0 and is_on_wall():
		knockback_dir = signf(get_wall_normal().x)
	_update_animation()


# ---- animation ----
func _update_animation() -> void:
	var next_anim: String = "idle"

	if morphed:
		next_anim = "morph_ball"
	elif dash.dashing:
		next_anim = "dash"
	elif not is_on_floor():
		if velocity.y < 0.0:
			next_anim = "jump"
		else:
			next_anim = "fall"
	elif absf(velocity.x) > 15.0:
		# andando (arte atual = andando_olhando_para_direita_*)
		next_anim = "walk"

	# morph transition: play once when entering morph
	if morphed and _current_anim != "morph" and _current_anim != "morph_ball":
		_current_anim = "morph"
		if anim.sprite_frames != null and anim.sprite_frames.has_animation("morph"):
			anim.play("morph")
			return

	if next_anim != _current_anim:
		# don't interrupt morph transition until it finishes
		if _current_anim == "morph" and anim.is_playing():
			return
		_current_anim = next_anim
		if anim.sprite_frames != null and anim.sprite_frames.has_animation(next_anim):
			anim.play(next_anim)

	_sync_anim_speed(_current_anim)

	# keep sprite upright in morph mode (no rotation/spin)
	anim.rotation = 0.0

	# flip: dash faces mouse direction; other anims face movement
	if dash.dashing:
		var mouse_dir: float = global_position.direction_to(get_global_mouse_position()).x
		if absf(mouse_dir) > 0.01:
			# dash art is drawn facing left; flip when aiming right
			anim.flip_h = mouse_dir > 0.0
	elif morphed:
		# keep orientation stable while rolling (rotation carries the motion)
		anim.flip_h = false
	elif velocity.x < -1.0:
		anim.flip_h = true
	elif velocity.x > 1.0:
		anim.flip_h = false


func jump() -> void:
	velocity.y += JUMP_VELOCITY
	jump_coyote.stop()
	jump_buffer.stop()
	State = "Jumping"
	if has_node("/root/Sound"):
		get_node("/root/Sound").play_jump()


func apply_gravity_penalty_after_grapple() -> void:
	if velocity.y < MAX_GRAPPLE_LAUNCH_VELOCITY:
		velocity.y = clampf(velocity.y * PAST_MAX_GRAPPLE_LAUNCH_PENALTY, MAX_GRAPPLE_LAUNCH_VELOCITY, 99999999999.0)


# ---- abilities (shield/invisibility/morph) ----

func _update_abilities(delta: float) -> void:
	_update_invisibility(delta)
	_update_morph()
	_update_ability_visuals()


func _update_invisibility(_delta: float) -> void:
	if not Loadout.can_use("invisibilidade"):
		if invisible:
			_set_invisible(false)
		return
	var wants_invisible: bool = Input.is_action_pressed("Invisibility") and time_left > 0.0
	if wants_invisible:
		_set_invisible(true)
	else:
		_set_invisible(false)


func _set_invisible(value: bool) -> void:
	if invisible == value:
		return
	invisible = value
	# enemies/cameras can check this group or the method below
	if invisible:
		if not is_in_group("Invisible"):
			add_to_group("Invisible")
	else:
		if is_in_group("Invisible"):
			remove_from_group("Invisible")


func _update_morph() -> void:
	if not Loadout.can_use("morph"):
		if morphed:
			_set_morphed(false)
		return
	if Input.is_action_just_pressed("Morph"):
		if morphed:
			if _can_unmorph():
				_set_morphed(false)
		else:
			_set_morphed(true)


func _can_unmorph() -> bool:
	# make sure the normal collision shape fits before standing back up.
	# shift the test upward by the size difference so floor contact doesn't block unmorph.
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = _normal_collision_shape

	var up_offset: float = 0.0
	var normal_rect: Rect2 = _normal_collision_shape.get_rect()
	var morph_rect: Rect2 = _morph_collision_shape.get_rect()
	up_offset = maxf(normal_rect.size.y - morph_rect.size.y, 0.0)

	var test_transform: Transform2D = global_transform
	test_transform.origin.y -= up_offset
	params.transform = test_transform
	params.collide_with_bodies = true
	params.collide_with_areas = false
	params.exclude = [self.get_rid()]
	var result: Array = space.intersect_shape(params, 1)
	return result.is_empty()


func _set_morphed(value: bool) -> void:
	morphed = value
	if morphed:
		collision_shape.shape = _morph_collision_shape
		damage_shape.shape = _morph_damage_shape
		# keep the small ball sitting on the ground (normal collision bottom = +13)
		collision_shape.position.y = 8.0
		damage_shape.position.y = 8.0
		# reset visual state so morph transition animation plays
		_current_anim = ""
	else:
		collision_shape.shape = _normal_collision_shape
		damage_shape.shape = _normal_damage_shape
		collision_shape.position.y = 0.0
		damage_shape.position.y = 0.0
		_current_anim = ""
	anim.scale = Vector2(BASE_SPRITE_SCALE, BASE_SPRITE_SCALE)
	anim.rotation = 0.0


func _get_horizontal_max_speed() -> float:
	return HORIZONTAL_MAX_SPEED * (MORPH_SPEED_MULT if morphed else 1.0)


func _sync_anim_speed(anim_name: String) -> void:
	# Keep locomotion animation visually in step with movement speed.
	match anim_name:
		"walk", "run":
			var speed_ratio: float = clampf(absf(velocity.x) / maxf(_get_horizontal_max_speed(), 1.0), 0.35, 1.4)
			anim.speed_scale = speed_ratio
		"morph_ball":
			var speed_ratio_morph: float = clampf(absf(velocity.x) / maxf(_get_horizontal_max_speed(), 1.0), 0.2, 1.2)
			anim.speed_scale = speed_ratio_morph
		"dash":
			anim.speed_scale = 1.1
		_:
			anim.speed_scale = 1.0


func _update_timer(delta: float) -> void:
	if _time_up:
		return
	var drain: float = delta
	if is_using_ability():
		drain *= ABILITY_TIME_DRAIN_MULT
	time_left = maxf(time_left - drain, 0.0)
	if time_left <= 0.0:
		_time_up = true
		_on_time_up()


func _on_time_up() -> void:
	# Kamikaze timer expired: restart the level.
	get_tree().call_deferred("reload_current_scene")


func has_time() -> bool:
	return time_left > 0.0


func is_using_ability() -> bool:
	var shield_active: bool = shield != null and shield.has_method("is_active") and shield.is_active()
	return invisible or shield_active


func is_invisible() -> bool:
	return invisible


func _update_ability_visuals() -> void:
	# visual priority: invisible > dash/immortal > morph > normal
	if invisible:
		modulate.a = 0.25
	elif is_immortal:
		modulate.a = 0.5
	else:
		modulate.a = 1.0

	anim.modulate = Color.WHITE
	if invencivel_time_left > 0.0 and int(invencivel_time_left / INVENCIVEL_PISCA) % 2 == 0:
		anim.modulate.a = 0.3


# ---- damage / knockback ----
# no health bar yet, so we just count hits for testing

var damage_taken_count: int = 0

func take_damage() -> void:
	if not pode_tomar_dano():
		return
	damage_taken_count += 1
	invencivel_time_left = INVENCIVEL_TEMPO
	var penalty: int = randi_range(1, 3)
	_apply_time_penalty(penalty)
	if has_node("/root/Sound"):
		get_node("/root/Sound").play_hurt()
	print("took damage " + str(damage_taken_count) + " (-" + str(penalty) + "s)")


func _apply_time_penalty(seconds: int) -> void:
	if _time_up:
		return
	time_left = maxf(time_left - float(seconds), 0.0)
	pending_time_popups.append({
		"text": "-" + str(seconds) + "s",
		"color": Color(1.0, 0.35, 0.3, 1.0)
	})
	if time_left <= 0.0:
		_time_up = true
		_on_time_up()


func apply_knockback(force: Vector2) -> void:
	if is_immortal:
		return
	# se acabou de ser empurrado mantem o mesmo lado, senao dois espinhos colados
	# ficam jogando o player de um pro outro e ele nunca sai
	if knockback_dir != 0.0 and _knockback_keep_dir_left > 0.0:
		force.x = absf(force.x) * knockback_dir
	knockback_dir = signf(force.x)
	_knockback_keep_dir_left = KNOCKBACK_KEEP_DIR_TIME
	velocity.x = force.x
	velocity.y = minf(velocity.y, force.y) # nao corta o pulo se ele pulou bem em cima do espinho
	knockback_time_left = KNOCKBACK_MAX_TIME
	jump_coyote.stop()
	State = "Jumping"


func pode_tomar_dano() -> bool:
	return not is_immortal and invencivel_time_left <= 0.0


func is_in_knockback() -> bool:
	return knockback_time_left > 0.0


func set_immortal(value: bool) -> void:
	is_immortal = value
	# dash cancela o empurrao, senao sobra empurrao travando o input quando o dash acaba
	if is_immortal:
		knockback_time_left = 0.0
	_update_ability_visuals()

	# if dash ended while overlapping a hazard, take damage immediately
	if not is_immortal and damage_detection.has_overlapping_areas():
		take_damage()


# DamageDetection signal (connected in Player.tscn)
func _on_damage_detection_area_entered(area: Area2D) -> void:
	# shield blocks projectiles/hazards coming from the shield side
	if shield != null and shield.has_method("is_active") and shield.is_active() and _is_hit_blocked_by_shield(area):
		return
	take_damage()


func _is_hit_blocked_by_shield(area: Area2D) -> bool:
	var shield_dir: Vector2 = Vector2.RIGHT.rotated(shield.rotation)
	var hit_dir: Vector2 = (area.global_position - global_position)
	if hit_dir.length() < 0.001:
		return true
	return shield_dir.dot(hit_dir.normalized()) > 0.2
