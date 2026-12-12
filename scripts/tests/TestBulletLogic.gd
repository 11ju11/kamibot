extends Sprite2D

var velocity: Vector2 = Vector2.ZERO
@onready var despawn_timer: Timer = $DespawnTimer


func _ready() -> void:
	despawn_timer.start()


func _physics_process(delta: float) -> void:
	var motion: Vector2 = velocity * delta * 60.0
	if motion.length() <= 0.001:
		if despawn_timer.is_stopped():
			queue_free()
		return

	# Check hit along movement (prevents tunneling through player/walls).
	var hit := _get_hit(motion)
	if not hit.is_empty():
		var collider: Variant = hit.get("collider")
		if collider is Node:
			var n := collider as Node
			if _is_shield_node(n):
				queue_free()
				return
			if _is_player_node(n):
				_damage_player_if_possible(n)
				queue_free()
				return
			if _is_enemy_node(n):
				# ignore shooter/enemies
				pass
			else:
				queue_free()
				return
		else:
			queue_free()
			return

	global_position += motion

	if despawn_timer.is_stopped():
		queue_free()


func _get_hit(motion: Vector2) -> Dictionary:
	var space := get_world_2d().direct_space_state
	var from := global_position
	var to := global_position + motion

	# 1) Areas first (shield/player damage area) so shield blocks before body/world fallback quirks.
	var q_area := PhysicsRayQueryParameters2D.create(from, to, 10) # layers 2 (player/hazards) + 8 (shield)
	q_area.collide_with_areas = true
	q_area.collide_with_bodies = false
	var area_hit := space.intersect_ray(q_area)
	if not area_hit.is_empty():
		return area_hit

	# 2) World bodies (walls/floor/platforms), but ignore character bodies.
	var q_world := PhysicsRayQueryParameters2D.create(from, to, 1)
	q_world.collide_with_areas = false
	q_world.collide_with_bodies = true
	var world_hit := space.intersect_ray(q_world)
	if not world_hit.is_empty():
		var c: Variant = world_hit.get("collider")
		if c is Node:
			var cn := c as Node
			if not _is_enemy_node(cn) and not _is_player_node(cn):
				return world_hit
		else:
			return world_hit

	# 3) Player body fallback (if player body is on a layer not caught above)
	var q_body := PhysicsRayQueryParameters2D.create(from, to, 0x7fffffff)
	q_body.collide_with_areas = false
	q_body.collide_with_bodies = true
	var body_hit := space.intersect_ray(q_body)
	if not body_hit.is_empty():
		var body: Variant = body_hit.get("collider")
		if body is Node and _is_player_node(body as Node):
			return body_hit

	return {}


func _on_area_2d_area_entered(area: Area2D) -> void:
	if area == null:
		return
	if _is_shield_node(area):
		queue_free()
		return
	if area.is_in_group("Player") or _is_player_node(area):
		_damage_player_if_possible(area)
		queue_free()


func _on_area_2d_body_entered(body: Node) -> void:
	if body == null:
		return
	if _is_player_node(body):
		_damage_player_if_possible(body)
		queue_free()
		return
	if _is_enemy_node(body):
		return
	# wall/floor/platform body
	queue_free()


func _is_shield_node(node: Node) -> bool:
	return node != null and (node.is_in_group("Shield") or node.name == "Shield")


func _is_player_node(node: Node) -> bool:
	if node == null:
		return false
	if node.is_in_group("Player") or node.name == "Player":
		return true
	var p := node.get_parent()
	return p != null and (p.is_in_group("Player") or p.name == "Player")


func _is_enemy_node(node: Node) -> bool:
	if node == null:
		return false
	if node.is_in_group("Enemy"):
		return true
	var p := node.get_parent()
	return p != null and p.is_in_group("Enemy")


func _damage_player_if_possible(node: Node) -> void:
	var player := _find_player_node(node)
	if player == null:
		return
	# Respect active shield (front-facing), same idea as PlayerScript.
	if _is_blocked_by_shield(player):
		return
	if player.has_method("take_damage"):
		player.call("take_damage")


func _find_player_node(node: Node) -> Node:
	var cur: Node = node
	var guard: int = 0
	while cur != null and guard < 6:
		if cur.is_in_group("Player") and cur.has_method("take_damage"):
			return cur
		if cur.name == "Player" and cur.has_method("take_damage"):
			return cur
		cur = cur.get_parent()
		guard += 1
	# Fallback: search by group in scene
	var tree := get_tree()
	if tree != null:
		for n in tree.get_nodes_in_group("Player"):
			if n != null and n.has_method("take_damage"):
				return n
	return null


func _is_blocked_by_shield(player: Node) -> bool:
	if player == null:
		return false
	var shield_node: Node = player.get_node_or_null("Shield")
	if shield_node == null:
		return false
	if not shield_node.has_method("is_active"):
		return false
	if not bool(shield_node.call("is_active")):
		return false
	# Direction check (mirror PlayerScript logic)
	if not (player is Node2D) or not (shield_node is Node2D):
		return true
	var player_2d := player as Node2D
	var shield_2d := shield_node as Node2D
	var shield_dir := Vector2.RIGHT.rotated(shield_2d.global_rotation)
	var hit_dir: Vector2 = global_position - player_2d.global_position
	if hit_dir.length() == 0.0:
		return true
	return shield_dir.dot(hit_dir.normalized()) > 0.2