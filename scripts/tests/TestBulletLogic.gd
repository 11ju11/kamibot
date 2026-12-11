extends Sprite2D

var velocity := Vector2.ZERO
@onready var despawn_timer: Timer = $DespawnTimer


func _ready() -> void:
	despawn_timer.start()


func _process(_delta: float) -> void:
	position += velocity

	if despawn_timer.is_stopped():
		queue_free()


func _on_area_2d_area_entered(area: Area2D) -> void:
	if area.is_in_group("Player") or area.is_in_group("Shield"):
		queue_free()
