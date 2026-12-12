extends Sprite2D

var velocity: Vector2 = Vector2.ZERO
@onready var despawn_timer: Timer = $DespawnTimer


func _ready() -> void:
	despawn_timer.start()


func _process(delta: float) -> void:
	var motion: Vector2 = velocity * delta * 60.0
	if _hit_world(motion):
		queue_free()
		return
	position += motion

	if despawn_timer.is_stopped():
		queue_free()


func _hit_world(motion: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position
	var to := global_position + motion
	var query := PhysicsRayQueryParameters2D.create(from, to, 1) # world/walls/platforms
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)
	return not hit.is_empty()


func _on_area_2d_area_entered(area: Area2D) -> void:
	if area.is_in_group("Player") or area.is_in_group("Shield"):
		queue_free()