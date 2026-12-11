extends Node2D

@onready var player: CharacterBody2D = $Player

const BULLET_SCENE := preload("uid://pajnn35va7x3")
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	pass


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("DebugAction1"):
		var bullet = BULLET_SCENE.instantiate()
		var random_angle: float = rng.randf_range(0.0, TAU)
		bullet.position = player.global_position + (Vector2(300, 300) * Vector2(cos(random_angle), sin(random_angle)))

		var angle_to_player: float = bullet.get_angle_to(player.global_position)
		bullet.velocity = Vector2(cos(angle_to_player), sin(angle_to_player))

		add_child(bullet)
