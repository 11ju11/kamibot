extends CanvasLayer

# Botao no canto da tela pra voltar pro menu principal (Esc tambem funciona).
# Ta numa cena separada (HudMenu.tscn) pra dar pra jogar em qualquer fase.

const CENA_MENU = "res://scenes/ui/MainMenu.tscn"

@onready var botao: Button = $BotaoMenu


func _ready() -> void:
	botao.pressed.connect(voltar_pro_menu)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		voltar_pro_menu()


func voltar_pro_menu() -> void:
	get_tree().change_scene_to_file(CENA_MENU)
