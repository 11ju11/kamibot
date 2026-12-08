extends Control

# Menu principal. Por enquanto so tem o botao de comecar,
# os outros (opcoes, sair...) a gente coloca depois.

const CENA_SELECAO = "res://Scenes/SelecaoHabilidades.tscn"

@onready var botao_comecar: Button = %BotaoComecar


func _ready() -> void:
	botao_comecar.pressed.connect(_on_comecar)
	botao_comecar.grab_focus()  # da pra apertar enter direto


func _on_comecar() -> void:
	get_tree().change_scene_to_file(CENA_SELECAO)
