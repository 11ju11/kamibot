extends Node2D
@onready var Area_2d: Area2D = $Area2D



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	hide()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:

	look_at(get_global_mouse_position())
	if not Loadout.pode_usar("escudo"):
		return
	if Input.is_action_just_pressed("Shield"):
		ShieldUp()
	if Input.is_action_just_released("Shield"):
		ShieldDown()
	


func ShieldUp():
	Area_2d.monitoring = true
	Area_2d.monitorable = true
	show()

func ShieldDown():
	Area_2d.monitoring = false
	Area_2d.monitorable = false
	hide()
	
	
	


func _on_area_2d_area_entered(area: Area2D) -> void:
	#print('ShieldHitBullet')
	pass
