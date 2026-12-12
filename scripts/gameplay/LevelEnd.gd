extends Area2D

@export_file("*.tscn") var victory_scene_path: String = "res://scenes/ui/VictoryScreen.tscn"

var _triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if _triggered:
		return
	if not (body is CharacterBody2D):
		return
	if not body.is_in_group("Player") and body.name != "Player":
		return
	_triggered = true
	if victory_scene_path != "" and ResourceLoader.exists(victory_scene_path):
		get_tree().call_deferred("change_scene_to_file", victory_scene_path)
