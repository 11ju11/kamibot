extends Area2D

# Espinhos no chao. O DamageDetection do player ja enxerga a layer 2, entao o primeiro
# dano quando encosta vem de la (igual a bala). Aqui so cuida de machucar de novo
# se o player ficar parado em cima.
# Dash imortal passa direto porque o TomarDano e o Empurrar ja checam o Imortal.
# Tambem joga o player pra cima e pra longe (knockback).

@export var IntervaloDano = 1.0 # segundos entre um dano e outro se continuar em cima
@export var ForcaKnockback = Vector2(200, -176) # x pra longe do espinho, y pra cima

@onready var TimerDano: Timer = $TimerDano


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("Player"):
		return
	EmpurrarPlayer(area.get_parent())
	if TimerDano.is_stopped():
		TimerDano.start(IntervaloDano)


func _on_area_exited(_area: Area2D) -> void:
	if PlayerEmCima() == null:
		TimerDano.stop()


func _on_timer_dano_timeout() -> void:
	var area = PlayerEmCima()
	if area == null:
		TimerDano.stop()
		return
	# quem tem o TomarDano e o pai do DamageDetection (o player mesmo)
	area.get_parent().TomarDano()
	EmpurrarPlayer(area.get_parent())


# empurra pro lado que o player ta em relacao ao meio do espinho
func EmpurrarPlayer(player) -> void:
	var Lado = sign(player.global_position.x - global_position.x)
	if Lado == 0:
		Lado = -sign(player.velocity.x) if player.velocity.x != 0 else -1.0
	player.Empurrar(Vector2(ForcaKnockback.x * Lado, ForcaKnockback.y))


func PlayerEmCima():
	for area in get_overlapping_areas():
		if area.is_in_group("Player"):
			return area
	return null
