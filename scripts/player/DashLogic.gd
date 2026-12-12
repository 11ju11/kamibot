extends Node

# Invincible dash: moves toward the mouse when the "Graple" action is pressed.
# Player is immortal during dash and returns to normal when it ends.

@onready var player: CharacterBody2D = get_parent()

const SPEED := 900.0
const DURATION := 0.18 # seconds
const COOLDOWN := 0.35 # minimum time between dashes
const POST_DASH_VELOCITY_KEEP := 0.35 # how much dash velocity remains after dash ends

var dashing := false
var direction := Vector2.ZERO
var dash_time_left := 0.0
var cooldown_time_left := 0.0
var has_charge := true # one dash charge, restored on floor


func _physics_process(delta: float) -> void:
	cooldown_time_left = maxf(cooldown_time_left - delta, 0.0)

	if dashing:
		dash_time_left -= delta
		if dash_time_left <= 0.0:
			_end_dash()
		return

	if player.is_on_floor():
		has_charge = true

	if Loadout.can_use("dash") and Input.is_action_just_pressed("Graple"):
		_start_dash()


func _start_dash() -> void:
	if cooldown_time_left > 0.0 or not has_charge:
		return

	direction = player.global_position.direction_to(player.get_global_mouse_position())
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT

	dashing = true
	has_charge = false
	dash_time_left = DURATION
	player.set_immortal(true)
	if has_node("/root/Sound"):
		get_node("/root/Sound").play_dash()


func _end_dash() -> void:
	dashing = false
	cooldown_time_left = COOLDOWN
	player.velocity *= POST_DASH_VELOCITY_KEEP
	player.set_immortal(false)


# Called by the player each frame while dashing.
func get_dash_velocity() -> Vector2:
	return direction * SPEED
