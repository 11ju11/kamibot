extends Node2D

@onready var hit_area: Area2D = $Area2D
@onready var sprite: Sprite2D = $Sprite2D
@onready var player = get_parent()

# Temporary shield: blocks projectiles/lasers. Follows the mouse. Hold right click.
# Abilities make the kamikaze timer drain faster (handled in PlayerScript).

var active: bool = false


func _ready() -> void:
	# red shield color
	if sprite:
		sprite.modulate = Color(1.0, 0.25, 0.2, 0.85)
	_set_active(false)


func _process(_delta: float) -> void:
	look_at(get_global_mouse_position())

	if not Loadout.can_use("escudo"):
		if active:
			_set_active(false)
		return

	var wants_active: bool = Input.is_action_pressed("Shield")
	if wants_active:
		_set_active(true)
	else:
		_set_active(false)


func _set_active(value: bool) -> void:
	var was_active: bool = active
	active = value
	if hit_area:
		hit_area.set_deferred("monitoring", value)
		hit_area.monitorable = value
	visible = value
	if value and not was_active and has_node("/root/Sound"):
		get_node("/root/Sound").play_shield()


func shield_up() -> void:
	_set_active(true)


func shield_down() -> void:
	_set_active(false)


func is_active() -> bool:
	return active


func _on_area_2d_area_entered(_area: Area2D) -> void:
	# projectiles despawn themselves when hitting the "Shield" group
	pass
