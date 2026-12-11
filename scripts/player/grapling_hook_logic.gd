extends Node2D

@onready var player: CharacterBody2D = $".."
@onready var ray_cast: RayCast2D = $GraplingRayCast
@onready var rope: Line2D = $Rope

var attached := false

@export var rest_length := 40.0
@export var stiffness := 30.0
@export var damping := 2.0
var force_modifier := Vector2(0.9, 1.1)
var target: Vector2


func _ready() -> void:
	# hide aim line when grapple is not equipped
	$GraplingRayCast/Line2D.visible = Loadout.can_use("grapple")


func _physics_process(delta: float) -> void:
	ray_cast.look_at(get_global_mouse_position())

	# only works when grapple is equipped (see Loadout.gd)
	if Loadout.can_use("grapple"):
		if Input.is_action_just_pressed("Graple"):
			attach()
		if Input.is_action_just_released("Graple"):
			detach()

	if attached:
		_apply_grapple_force(delta)
		_update_rope()


func attach() -> void:
	if ray_cast.is_colliding():
		target = ray_cast.get_collision_point()
		rest_length = player.global_position.distance_to(target) / 2.0
		attached = true
		rope.show()


func detach() -> void:
	attached = false
	rope.hide()
	player.State = "LetGoOfGrapple"
	player.apply_gravity_penalty_after_grapple()


func _apply_grapple_force(delta: float) -> void:
	var target_direction := player.global_position.direction_to(target)
	var target_distance := player.global_position.distance_to(target)

	var displacement := target_distance - rest_length

	if displacement > 0.0:
		var spring_force_magnitude := stiffness * displacement
		var spring_force := target_direction * spring_force_magnitude

		var velocity_dot := player.velocity.dot(target_direction)
		var damping_force := -damping * velocity_dot * target_direction
		var force: Vector2 = (spring_force + damping_force) * force_modifier

		player.velocity += force * delta


func _update_rope() -> void:
	rope.set_point_position(1, to_local(target))
