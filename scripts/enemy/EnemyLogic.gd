extends CharacterBody2D

@onready var walk_range: Area2D = $"../WalkTilHere"
@onready var vision_cone: Area2D = $ConeOfVision
@onready var aggro_range: Area2D = $AgroRange
@onready var vision_visual: Polygon2D = $ConeOfVision/Polygon2D
@onready var spawn: Node2D = $".."
@onready var enemy: CharacterBody2D = $"."
@onready var attack_cooldown: Timer = $"../AttackCooldown"
@onready var anim: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")

var inside_walk_range: bool = true
var target_player: Node2D = null
var state: String = "Searching" # Searching / Attacking

const BULLET_SCENE := preload("uid://pajnn35va7x3")
const SPEED := 100.0
var direction: float = 1.0


func _ready() -> void:
	if anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation("walk"):
		anim.play("walk")


func _process(_delta: float) -> void:
	walk_range.position.y = position.y


func _physics_process(delta: float) -> void:
	if not inside_walk_range:
		_orient_self()

	# if player becomes invisible while being chased, lose sight
	if state == "Attacking" and _is_target_invisible():
		_lose_target()
	# if player becomes visible again while already inside the cone, area_entered won't fire
	elif state == "Searching" and vision_cone.monitoring:
		for area in vision_cone.get_overlapping_areas():
			if area.is_in_group("Player") and not _is_area_invisible(area):
				_on_cone_of_vision_area_entered(area)
				break

	if state == "Searching":
		_apply_movement(delta)
	elif state == "Attacking":
		if not _is_target_invisible():
			if attack_cooldown.is_stopped():
				_shoot_at_target()

			if inside_walk_range and target_player != null:
				direction = signf(target_player.global_position.x - global_position.x)

		_apply_movement(delta)

	_update_visuals()
	move_and_slide()


func _update_visuals() -> void:
	# Sprite art is "andando_para_esquerda"; flip when moving right.
	if anim != null:
		if absf(direction) > 0.01:
			anim.flip_h = direction > 0.0
		if anim.sprite_frames != null and anim.sprite_frames.has_animation("walk") and not anim.is_playing():
			anim.play("walk")


func _apply_movement(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
		velocity.x = lerpf(velocity.x, 0.0, 0.3)
	else:
		velocity.x = lerpf(velocity.x, direction * SPEED, 0.1)


func _shoot_at_target() -> void:
	var bullet = BULLET_SCENE.instantiate()
	bullet.position = enemy.global_position
	var angle_to_player: float = bullet.get_angle_to(target_player.global_position)
	bullet.velocity = Vector2(cos(angle_to_player), sin(angle_to_player)) * 3.0
	get_parent().get_parent().add_child(bullet)
	attack_cooldown.start()


func _orient_self() -> void:
	if enemy.position.x > 0.0:
		direction = -1.0
		vision_cone.scale.x = -1
	elif enemy.position.x < 0.0:
		direction = 1.0
		vision_cone.scale.x = 1


func _on_walk_til_here_area_exited(area: Area2D) -> void:
	if area.is_in_group("Enemy"):
		inside_walk_range = false


func _on_walk_til_here_area_entered(area: Area2D) -> void:
	if area.is_in_group("Enemy"):
		inside_walk_range = true


func _on_cone_of_vision_area_entered(area: Area2D) -> void:
	if _is_area_invisible(area):
		return
	target_player = area
	state = "Attacking"
	vision_visual.hide()
	vision_cone.set_deferred("monitoring", false)
	aggro_range.set_deferred("monitoring", true)


func _on_agro_range_area_exited(_area: Area2D) -> void:
	_lose_target()


func _lose_target() -> void:
	state = "Searching"
	target_player = null
	vision_visual.show()
	vision_cone.set_deferred("monitoring", true)
	# deferred because this can run during AgroRange's signal callback
	aggro_range.set_deferred("monitoring", false)
	_orient_self()


func _is_target_invisible() -> bool:
	return _is_area_invisible(target_player)


func _is_area_invisible(area: Node) -> bool:
	if area == null:
		return true
	var owner_node: Node = area.get_parent() if area.get_parent() != null else area
	if owner_node.has_method("is_invisible"):
		return owner_node.is_invisible()
	return owner_node.is_in_group("Invisible")
