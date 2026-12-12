extends Node2D

# Wall-mounted security camera/turret. Sweeps side to side, and when it sees the player
# it aims and shoots. Respects invisibility and line-of-sight (walls block vision).

@onready var head: Node2D = $Cabeca
@onready var vision_cone: Area2D = $Cabeca/ConeOfVision
@onready var vision_visual: Polygon2D = $Cabeca/ConeOfVision/Polygon2D
@onready var muzzle: Marker2D = $Cabeca/SaidaTiro
@onready var eye: Marker2D = $Olho
@onready var aggro_range: Area2D = $AgroRange
@onready var attack_cooldown: Timer = $AttackCooldown

const BULLET_SCENE := preload("uid://pajnn35va7x3")

@export var sweep_angle := 45.0
@export var sweep_speed := 40.0
@export var aim_limit := 85.0
@export var aim_speed := 200.0
@export var fire_interval := 1.0
@export var first_shot_delay := 0.4
@export var bullet_speed := 3.0

var state := "Searching" # Searching / Attacking
var target_player: Node2D = null
var sweep_direction := 1.0


func _physics_process(delta: float) -> void:
	if state == "Attacking" and not (_is_player_visible(target_player) and _has_line_of_sight(target_player)):
		_lose_player()
	elif state == "Searching":
		for area in vision_cone.get_overlapping_areas():
			if area.is_in_group("Player") and _is_player_visible(area) and _has_line_of_sight(area):
				_acquire_player(area)
				break

	if state == "Searching":
		head.rotation_degrees += sweep_direction * sweep_speed * delta
		if absf(head.rotation_degrees) >= sweep_angle:
			head.rotation_degrees = clampf(head.rotation_degrees, -sweep_angle, sweep_angle)
			sweep_direction *= -1.0
	elif state == "Attacking":
		var target_angle: float = to_local(target_player.global_position).angle()
		target_angle = clampf(target_angle, deg_to_rad(-aim_limit), deg_to_rad(aim_limit))
		head.rotation = rotate_toward(head.rotation, target_angle, deg_to_rad(aim_speed) * delta)

		if attack_cooldown.is_stopped():
			_shoot()
			attack_cooldown.start(fire_interval)


func _shoot() -> void:
	var bullet = BULLET_SCENE.instantiate()
	bullet.position = muzzle.global_position
	bullet.velocity = Vector2.RIGHT.rotated(head.global_rotation) * bullet_speed
	get_parent().add_child(bullet)


func _acquire_player(area: Node2D) -> void:
	target_player = area
	state = "Attacking"
	vision_visual.hide()
	aggro_range.set_deferred("monitoring", true)
	attack_cooldown.start(first_shot_delay)


func _lose_player() -> void:
	state = "Searching"
	target_player = null
	vision_visual.show()
	# deferred because this can run from AgroRange signal
	aggro_range.set_deferred("monitoring", false)
	attack_cooldown.stop()
	head.rotation_degrees = clampf(head.rotation_degrees, -sweep_angle, sweep_angle)


func _on_agro_range_area_exited(area: Area2D) -> void:
	if area == target_player:
		_lose_player()


func _is_player_visible(area: Node) -> bool:
	if area == null:
		return false
	var owner_node := area.get_parent()
	if owner_node == null:
		return false
	if owner_node.has_method("is_invisible"):
		return not owner_node.is_invisible()
	return not owner_node.is_in_group("Invisible")


func _has_line_of_sight(area: Node2D) -> bool:
	if area == null:
		return false
	var from_pos: Vector2 = eye.global_position if eye != null else global_position
	var query := PhysicsRayQueryParameters2D.create(from_pos, area.global_position, 1) # world/tiles only
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var exclude: Array[RID] = []
	var owner_node := area.get_parent()
	if owner_node is CollisionObject2D:
		exclude.append((owner_node as CollisionObject2D).get_rid())
	if area is CollisionObject2D:
		exclude.append((area as CollisionObject2D).get_rid())
	query.exclude = exclude
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()
