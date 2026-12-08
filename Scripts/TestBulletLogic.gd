extends Sprite2D
var Velocity = Vector2.ZERO
@onready var DespawnTimer: Timer = $DespawnTimer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	DespawnTimer.start()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	
	position += Velocity
	
	if DespawnTimer.is_stopped():
		queue_free()

func _on_area_2d_area_entered(area: Area2D) -> void:
	print('Bullet Hit shield')
	
	if area.get_collision_layer_value(4) or area.get_collision_layer_value(2):
		queue_free()
