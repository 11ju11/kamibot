extends Node

# Autoload que guarda as habilidades escolhidas na tela de selecao.
# 3 slots, um por cor (amarelo, vermelho, verde).
# So entra habilidade da mesma cor do slot.

# Lista de todas as habilidades do jogo.
# "ready" = ja implementada. As nao prontas aparecem como "em breve" na UI.
const ABILITIES := [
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
		"desc": "Bloqueia projeteis e armadilhas (ex.: lasers/espinhos na frente). Segue o mouse. Segure botao direito. Consome energia enquanto ativo.",
	},
	{
		"id": "invisibilidade",
		"name": "INVISIBILIDADE",
		"color": "vermelho",
		"ready": true,
		"desc": "Fica invisivel e passa despercebido por cameras e inimigos. Segure Q. Consome energia enquanto ativo. Bala ja disparada ainda acerta.",
	},
	{
		"id": "morph",
		"name": "MORPH BALL",
		"color": "verde",
		"ready": true,
		"desc": "Vira uma bolinha para passar em lugares apertados. Anda mais devagar nesse modo. Aperte C para alternar.",
	},
]

const COLORS := {
	"amarelo": Color(1.0, 0.78, 0.15),
	"vermelho": Color(1.0, 0.32, 0.26),
	"verde": Color(0.35, 0.92, 0.4),
}

# um slot por cor: cor -> id da habilidade ("" = vazio)
var equipped := {
	"amarelo": "",
	"vermelho": "",
	"verde": "",
}

# true quando o jogo foi iniciado pela tela de selecao.
# ao rodar Game.tscn direto (F6) fica false e usa TEST_LOADOUT.
var came_from_menu := false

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
var tutorial_mode := false

# gancho e dash usam o mesmo botao, entao no tutorial cada area libera so um deles.
# "" = nenhum dos dois, "grapple" ou "dash"
var tutorial_yellow := ""


func can_use(id: String) -> bool:
	if tutorial_mode:
		# no tutorial tudo fica liberado, menos o amarelo que depende da area
		if id == "grapple" or id == "dash":
			return tutorial_yellow == id
		return get_ability(id).size() > 0
	if not came_from_menu:
		return TEST_LOADOUT.values().has(id)
	return is_equipped(id)


func is_equipped(id: String) -> bool:
	return id != "" and equipped.values().has(id)


# equipa no slot da cor dela. se ja estava equipada, desequipa.
func toggle(id: String) -> void:
	var ability := get_ability(id)
	if ability.is_empty():
		return
	if equipped[ability.color] == id:
		equipped[ability.color] = ""
	else:
		equipped[ability.color] = id # troca a habilidade da mesma cor


func has_any_equipped() -> bool:
	for id in equipped.values():
		if id != "":
			return true
	return false


func get_color(color_name: String) -> Color:
	return COLORS.get(color_name, Color.WHITE)


func get_ability(id: String) -> Dictionary:
	for ability in ABILITIES:
		if ability.id == id:
			return ability
	return {}
