extends Area2D

# Floor spikes. The player's DamageDetection already handles the first touch (layer 2),
# this handles repeated damage while standing on top and applies knockback.

@export var damage_interval := 1.0
@export var knockback_force := Vector2(200.0, -176.0)

@onready var damage_timer: Timer = $TimerDano


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("Player"):
		return
	_apply_knockback(area.get_parent())
	if damage_timer.is_stopped():
		damage_timer.start(damage_interval)


func _on_area_exited(_area: Area2D) -> void:
	if _get_player_area_on_top() == null:
		damage_timer.stop()


func _on_timer_dano_timeout() -> void:
	var area := _get_player_area_on_top()
	if area == null:
		damage_timer.stop()
		return
	var player := area.get_parent()
	if player.has_method("take_damage"):
		player.take_damage()
	_apply_knockback(player)


func _apply_knockback(player: Node) -> void:
	if player == null:
		return
	if player.has_method("apply_knockback"):
		var side := signf(player.global_position.x - global_position.x)
		if side == 0.0:
			var vx: float = float(player.velocity.x) if "velocity" in player else 0.0
			side = -signf(vx) if vx != 0.0 else -1.0
		player.apply_knockback(Vector2(knockback_force.x * side, knockback_force.y))


func _get_player_area_on_top() -> Area2D:
	for area in get_overlapping_areas():
		if area.is_in_group("Player"):
			return area
	return null
