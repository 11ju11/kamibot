extends Area2D

# Floor spikes. The player's DamageDetection already handles the first touch (layer 2),
# this handles knockback and repeated damage while standing on top.
# o dano repetido fica limitado pela invencibilidade do player (INVENCIVEL_TEMPO)

@export var knockback_force := Vector2(200.0, -300.0)


func _physics_process(_delta: float) -> void:
	var area := _get_player_area_on_top()
	if area == null:
		return
	var player := area.get_parent()
	if not player.has_method("is_in_knockback") or player.is_in_knockback():
		return
	# encostou ou caiu de volta no espinho: sempre empurra, mas so da dano se nao tiver invencivel
	if player.pode_tomar_dano():
		player.take_damage()
	_apply_knockback(player)


func _apply_knockback(player: Node) -> void:
	if player == null:
		return
	if player.has_method("apply_knockback"):
		# joga pro lado de onde o player veio, so usa o centro do espinho se ele tava parado
		var vx: float = float(player.velocity.x) if "velocity" in player else 0.0
		var side := -signf(vx) if absf(vx) > 10.0 else signf(player.global_position.x - global_position.x)
		if side == 0.0:
			side = -1.0
		player.apply_knockback(Vector2(knockback_force.x * side, knockback_force.y))


func _get_player_area_on_top() -> Area2D:
	for area in get_overlapping_areas():
		if area.is_in_group("Player"):
			return area
	return null
