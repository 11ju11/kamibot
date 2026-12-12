extends Node

# Autoload que guarda as habilidades escolhidas na tela de selecao.
# 3 slots, um por cor (amarelo, vermelho, verde).
# So entra habilidade da mesma cor do slot.

const COLORS := {
	"amarelo": Color(1.0, 0.78, 0.15),
	"vermelho": Color(1.0, 0.32, 0.26),
	"verde": Color(0.35, 0.92, 0.4),
}

const COLOR_ORDER: Array[String] = ["amarelo", "vermelho", "verde"]

# Lista de todas as habilidades do jogo.
# "ready" = ja implementada. As nao prontas aparecem como "em breve" na UI.
const ABILITIES: Array[Dictionary] = [
	{
		"id": "grapple",
		"name": "GANCHO",
		"color": "amarelo",
		"ready": true,
		"desc": "Se pendura pelo cenario e puxa o jogador. Mira com o mouse e segura E ou botao esquerdo.",
	},
	{
		"id": "dash",
		"name": "DASH INVENCIVEL",
		"color": "amarelo",
		"ready": true,
		"desc": "Dash invencivel na direcao do mouse (botao esquerdo ou E). Atordoa inimigos atravessados.",
	},
	{
		"id": "escudo",
		"name": "ESCUDO",
		"color": "vermelho",
		"ready": true,
		"desc": "Bloqueia projeteis e armadilhas (ex.: lasers/espinhos na frente). Segue o mouse. Segure botao direito. Faz o tempo passar mais rapido.",
	},
	{
		"id": "invisibilidade",
		"name": "INVISIBILIDADE",
		"color": "vermelho",
		"ready": true,
		"desc": "Fica invisivel e passa despercebido por cameras e inimigos. Segure Q. Faz o tempo passar mais rapido. Bala ja disparada ainda acerta.",
	},
	{
		"id": "morph",
		"name": "MORPH BALL",
		"color": "verde",
		"ready": true,
		"desc": "Vira uma bolinha para passar em lugares apertados. Anda mais devagar nesse modo. Aperte C para alternar.",
	},
]

# um slot por cor: cor -> id da habilidade ("" = vazio)
var equipped: Dictionary = {
	"amarelo": "",
	"vermelho": "",
	"verde": "",
}

# true quando o jogo foi iniciado pela tela de selecao.
# ao rodar Game.tscn direto (F6) fica false e usa TEST_LOADOUT.
var came_from_menu: bool = false

# loadout usado quando roda Game.tscn direto no F6.
# grapple e dash usam o mesmo botao, entao teste um por vez.
const TEST_LOADOUT := {
	"amarelo": "grapple",
	"vermelho": "escudo",
	"verde": "morph",
}

# --- tutorial ---
# so fica true enquanto a cena do tutorial estiver aberta (Tutorial.gd liga e desliga).
# no jogo normal isso nunca muda, entao o loadout escolhido continua valendo.
var tutorial_mode: bool = false

# gancho e dash usam o mesmo botao, entao no tutorial cada area libera so um deles.
# "" = nenhum dos dois, "grapple" ou "dash"
var tutorial_yellow: String = ""


func get_ability(id: String) -> Dictionary:
	for ability: Dictionary in ABILITIES:
		if str(ability.get("id", "")) == id:
			return ability
	return {}


func get_color(color_name: String) -> Color:
	return COLORS.get(color_name, Color.WHITE)


func is_equipped(id: String) -> bool:
	for color_name: String in COLOR_ORDER:
		if str(equipped.get(color_name, "")) == id:
			return true
	return false


func can_use(id: String) -> bool:
	if tutorial_mode:
		# no tutorial tudo fica liberado, menos o amarelo que depende da area
		if id == "grapple" or id == "dash":
			return tutorial_yellow == id
		return not get_ability(id).is_empty()
	if not came_from_menu:
		for color_name: String in COLOR_ORDER:
			if str(TEST_LOADOUT.get(color_name, "")) == id:
				return true
		return false
	return is_equipped(id)


func has_any_equipped() -> bool:
	for color_name: String in COLOR_ORDER:
		if str(equipped.get(color_name, "")) != "":
			return true
	return false


func toggle(id: String) -> bool:
	# returns true if selection changed
	var ability: Dictionary = get_ability(id)
	if ability.is_empty():
		return false
	var color_name: String = str(ability.get("color", ""))
	if color_name == "":
		return false

	var current: String = str(equipped.get(color_name, ""))
	if current == id:
		equipped[color_name] = ""
		return true

	equipped[color_name] = id
	return true


func clear() -> void:
	for color_name: String in COLOR_ORDER:
		equipped[color_name] = ""


func count() -> int:
	var total: int = 0
	for color_name: String in COLOR_ORDER:
		if str(equipped.get(color_name, "")) != "":
			total += 1
	return total
