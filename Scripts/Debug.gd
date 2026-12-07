extends Node2D
@onready var player: CharacterBody2D = $Player

const BulletScene = preload("uid://pajnn35va7x3")
var rng = RandomNumberGenerator.new()
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("DebugAction1"):
		var instance = BulletScene.instantiate() #instantiates the buççet scene
		
		var RandomAngle = rng.randf_range(0,TAU) #spawns the buller 300 units away from the player at a random angle
		instance.position = player.global_position + (Vector2(300,300) * Vector2(cos(RandomAngle),sin(RandomAngle))) 
		
		var AngleToPlayer = instance.get_angle_to(player.get_global_position()) #Adds a speed of 1 to the bullet in the direction of the player
		instance.Velocity = Vector2(cos(AngleToPlayer),sin(AngleToPlayer)) * Vector2(1,1)
		
		add_child(instance)
