extends Node

# Simple global SFX player. Loads small wavs from assets/audio.

var _players: Array[AudioStreamPlayer] = []
const MAX_PLAYERS: int = 8

var jump: AudioStream = load("res://assets/audio/jump.wav")
var dash: AudioStream = load("res://assets/audio/dash.wav")
var hurt: AudioStream = load("res://assets/audio/hurt.wav")
var shield: AudioStream = load("res://assets/audio/shield.wav")
var morph: AudioStream = load("res://assets/audio/morph.wav")
var explosion: AudioStream = load("res://assets/audio/explosion.wav")
var menu: AudioStream = load("res://assets/audio/menu.wav")
var land: AudioStream = load("res://assets/audio/land.wav")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in range(MAX_PLAYERS):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)


func _play(stream: AudioStream, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	if stream == null:
		return
	var p: AudioStreamPlayer = _get_free_player()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func _get_free_player() -> AudioStreamPlayer:
	for p: AudioStreamPlayer in _players:
		if not p.playing:
			return p
	return _players[0]


func play_jump() -> void:
	_play(jump, -8.0, 1.0)


func play_dash() -> void:
	_play(dash, -6.0, 1.0)


func play_hurt() -> void:
	_play(hurt, -5.0, 1.0)


func play_shield() -> void:
	_play(shield, -10.0, 1.0)


func play_morph() -> void:
	_play(morph, -8.0, 1.0)


func play_explosion() -> void:
	_play(explosion, -4.0, 1.0)


func play_menu() -> void:
	_play(menu, -10.0, 1.0)


func play_land() -> void:
	_play(land, -12.0, 1.0)