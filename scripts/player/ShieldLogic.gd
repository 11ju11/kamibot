extends Node2D

@onready var hit_area: Area2D = $Area2D
@onready var sprite: Sprite2D = $Sprite2D
@onready var player: CharacterBody2D = get_parent()

# Temporary shield: blocks projectiles/lasers. Follows the mouse. Hold right click.
# Drains player energy while active.
const DRAIN_PER_SEC := 50.0

var active := false


func _ready() -> void:
	# red shield color
	if sprite:
		sprite.modulate = Color(1.0, 0.25, 0.2, 0.85)
	hide()


func _process(delta: float) -> void:
	look_at(get_global_mouse_position())

	if not Loadout.can_use("escudo"):
		if active:
			shield_down()
		return

	var wants_active := Input.is_action_pressed("Shield")
	if wants_active and player.has_energy():
		if not active:
			shield_up()
		# drain energy while held
		if not player.consume_energy(DRAIN_PER_SEC * delta):
			shield_down()
	else:
		if active:
			shield_down()


func shield_up() -> void:
	active = true
	hit_area.set_deferred("monitoring", true)
	hit_area.monitorable = true
	show()


func shield_down() -> void:
	active = false
	hit_area.set_deferred("monitoring", false)
	hit_area.monitorable = false
	hide()


func is_active() -> bool:
	return active


func _on_area_2d_area_entered(_area: Area2D) -> void:
	# projectiles despawn themselves when hitting the "Shield" group
	pass
