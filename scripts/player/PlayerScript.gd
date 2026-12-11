extends CharacterBody2D

@export var State := "Normal" # "Normal, Jumping, JumpingAfterGrapple, LetGoOfGrapple"

@onready var grapple_logic = $GraplingHookLogic
@onready var dash = $Dash
@onready var damage_detection: Area2D = $DamageDetection
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var shield = $Shield
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var damage_shape: CollisionShape2D = $DamageDetection/CollisionShape2D

var is_immortal := false # true during dash
var _current_anim := ""

# --- energy (used by shield and invisibility) ---
const ENERGY_MAX := 100.0
var energy: float = ENERGY_MAX
const ENERGY_REGEN_PER_SEC := 30.0

# --- invisibility (red) ---
var invisible := false
const INVIS_DRAIN_PER_SEC := 40.0

# --- morph ball (green) ---
var morphed := false
const MORPH_SPEED_MULT := 0.45
const BASE_SPRITE_SCALE := 0.078
const MORPH_SPRITE_SCALE := 0.078
var _normal_collision_shape: Shape2D
var _normal_damage_shape: Shape2D
var _morph_collision_shape: Shape2D
var _morph_damage_shape: Shape2D

@onready var jump_coyote: Timer = $JumpCoyote
@onready var jump_buffer: Timer = $JumpBuffer
const JUMP_BUFFER_TIME := 0.15
const JUMP_COYOTE_TIME := 0.15
var is_on_floor_now := false
var was_on_floor := false

# knockback (e.g. spikes). briefly disables horizontal input so the push is not cancelled.
var knockback_time_left := 0.0
const KNOCKBACK_DURATION := 0.25

const HORIZONTAL_MAX_SPEED := 300.0
const HORIZONTAL_ACCELERATION := 40.0
const HORIZONTAL_DECELERATION := 100.0
const GRAPPLE_HORIZONTAL_ACCELERATION := 100.0

const JUMP_VELOCITY := -245.0
const MAX_GRAPPLE_LAUNCH_VELOCITY := -600.0
const PAST_MAX_GRAPPLE_LAUNCH_PENALTY := 0.7

const GRAVITY := 300.0
const HEAVY_GRAVITY := GRAVITY * 3.0
const HEAVY_GRAVITY_APPLY_SPEED := JUMP_VELOCITY * 0.9


func _ready() -> void:
	_normal_collision_shape = collision_shape.shape
	_normal_damage_shape = damage_shape.shape
	# smaller collision shapes so the morph ball can fit through tight gaps
	_morph_collision_shape = CapsuleShape2D.new()
	_morph_collision_shape.radius = 5.0
	_morph_collision_shape.height = 10.0
	_morph_damage_shape = RectangleShape2D.new()
	_morph_damage_shape.size = Vector2(8, 8)
	anim.scale = Vector2(BASE_SPRITE_SCALE, BASE_SPRITE_SCALE)


func _physics_process(delta: float) -> void:
	_update_abilities(delta)

	# during dash ignore gravity and input, just move in dash direction
	if dash.dashing:
		velocity = dash.get_dash_velocity()
		move_and_slide()
		_update_animation()
		return

	knockback_time_left = maxf(knockback_time_left - delta, 0.0)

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
	elif Input.is_action_just_released("Jump") and not is_on_floor() and velocity.y < 0.0:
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
	var direction := Input.get_axis("Left", "Right")
	var speed_mult: float = MORPH_SPEED_MULT if morphed else 1.0
	var max_speed := HORIZONTAL_MAX_SPEED * speed_mult
	var accel := HORIZONTAL_ACCELERATION * speed_mult
	if knockback_time_left > 0.0:
		pass # keep knockback impulse; don't let walk input cancel it immediately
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
	_update_animation()


# ---- animation ----
func _update_animation() -> void:
	var next_anim := "idle"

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

	# flip: dash faces mouse direction; other anims face movement
	if dash.dashing:
		var mouse_dir := global_position.direction_to(get_global_mouse_position()).x
		if absf(mouse_dir) > 0.01:
			# dash art is drawn facing left; flip when aiming right
			anim.flip_h = mouse_dir > 0.0
	elif velocity.x < -1.0:
		anim.flip_h = true
	elif velocity.x > 1.0:
		anim.flip_h = false


func jump() -> void:
	velocity.y += JUMP_VELOCITY
	jump_coyote.stop()
	jump_buffer.stop()
	State = "Jumping"


func apply_gravity_penalty_after_grapple() -> void:
	if velocity.y < MAX_GRAPPLE_LAUNCH_VELOCITY:
		velocity.y = clampf(velocity.y * PAST_MAX_GRAPPLE_LAUNCH_PENALTY, MAX_GRAPPLE_LAUNCH_VELOCITY, 99999999999.0)


# ---- abilities (shield/invisibility/morph) ----

func _update_abilities(delta: float) -> void:
	_update_invisibility(delta)
	_update_morph()
	_regen_energy(delta)
	_update_ability_visuals()


func _update_invisibility(delta: float) -> void:
	if not Loadout.can_use("invisibilidade"):
		if invisible:
			_set_invisible(false)
		return
	var wants_invisible: bool = Input.is_action_pressed("Invisibility") and energy > 0.0
	if wants_invisible:
		_set_invisible(true)
		energy = maxf(energy - INVIS_DRAIN_PER_SEC * delta, 0.0)
		if energy <= 0.0:
			_set_invisible(false)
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
	var space := get_world_2d().direct_space_state
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = _normal_collision_shape

	var up_offset := 0.0
	var normal_rect := _normal_collision_shape.get_rect()
	var morph_rect := _morph_collision_shape.get_rect()
	up_offset = maxf(normal_rect.size.y - morph_rect.size.y, 0.0)

	var test_transform := global_transform
	test_transform.origin.y -= up_offset
	params.transform = test_transform
	params.collide_with_bodies = true
	params.collide_with_areas = false
	params.exclude = [self.get_rid()]
	var result := space.intersect_shape(params, 1)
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


func _get_horizontal_max_speed() -> float:
	return HORIZONTAL_MAX_SPEED * (MORPH_SPEED_MULT if morphed else 1.0)


func _sync_anim_speed(anim_name: String) -> void:
	# Keep locomotion animation visually in step with movement speed.
	match anim_name:
		"walk", "run":
			var speed_ratio := clampf(absf(velocity.x) / maxf(_get_horizontal_max_speed(), 1.0), 0.35, 1.4)
			anim.speed_scale = speed_ratio
		"morph_ball":
			var speed_ratio := clampf(absf(velocity.x) / maxf(_get_horizontal_max_speed(), 1.0), 0.2, 1.2)
			anim.speed_scale = speed_ratio
		"dash":
			anim.speed_scale = 1.1
		_:
			anim.speed_scale = 1.0


func _regen_energy(delta: float) -> void:
	# regenerate only when not actively draining energy
	var is_draining: bool = invisible or (shield != null and shield.has_method("is_active") and shield.is_active())
	if not is_draining:
		energy = minf(energy + ENERGY_REGEN_PER_SEC * delta, ENERGY_MAX)


func consume_energy(amount: float) -> bool:
	# used by shield (per-second drain). returns whether energy remains.
	if energy <= 0.0:
		energy = 0.0
		return false
	energy = maxf(energy - amount, 0.0)
	return energy > 0.0


func has_energy() -> bool:
	return energy > 0.0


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


# ---- damage / knockback ----
# no health bar yet, so we just count hits for testing

var damage_taken_count := 0

func take_damage() -> void:
	if is_immortal:
		return
	damage_taken_count += 1
	print("took damage " + str(damage_taken_count))


func apply_knockback(force: Vector2) -> void:
	if is_immortal:
		return
	velocity = force
	knockback_time_left = KNOCKBACK_DURATION
	jump_coyote.stop()
	State = "Jumping"


func set_immortal(value: bool) -> void:
	is_immortal = value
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
