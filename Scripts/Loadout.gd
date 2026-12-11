extends Node

# Autoload que guarda as habilidades escolhidas na tela de selecao.
# Sao 3 slots, um de cada cor (amarelo, vermelho, verde).
# So entra habilidade da mesma cor do slot, entao nunca tem duas da mesma cor equipadas.

# lista de todas as habilidades do jogo
# "pronta" = ja tem codigo funcionando, as que nao tem aparecem como "em breve"
const HABILIDADES = [
	{
		"id": "grapple",
		"nome": "GRAPPLING HOOK",
		"cor": "amarelo",
		"pronta": true,
		"desc": "Se pendura pelo cenário e puxa inimigos. Mira com o mouse e segura E ou o botão esquerdo.",
	},
	{
		"id": "dash",
		"nome": "DASH IMORTAL",
		"cor": "amarelo",
		"pronta": true,
		"desc": "Dash invencível na direção do mouse (botão esquerdo ou E). Atordoar os inimigos que você atravessar: em breve.",
	},
	{
		"id": "escudo",
		"nome": "ESCUDO",
		"cor": "vermelho",
		"pronta": true,
		"desc": "Bloqueia projéteis e armadilhas (lazer etc). Segue o mouse, segura o botão direito.",
	},
	{
		"id": "invisibilidade",
		"nome": "INVISIBILIDADE",
		"cor": "vermelho",
		"pronta": true,
		"desc": "Some por 3 segundos e os inimigos param de te ver (botão direito). Bala já atirada ainda acerta. Vale pras câmeras também.",
	},
	{
		"id": "morph",
		"nome": "MORPH BALL",
		"cor": "verde",
		"pronta": false,
		"desc": "Vira uma bola pra passar em lugares apertados, mas anda mais devagar.",
	},
]

const CORES = {
	"amarelo": Color(1.0, 0.78, 0.15),
	"vermelho": Color(1.0, 0.32, 0.26),
	"verde": Color(0.35, 0.92, 0.4),
}

# um slot por cor: cor -> id da habilidade ("" = slot vazio)
var equipadas := {
	"amarelo": "",
	"vermelho": "",
	"verde": "",
}

# fica true quando o jogo e iniciado pela tela de selecao.
# se rodar a cena Game direto no editor (F6) continua false e usa o EQUIPADAS_TESTE
var veio_do_menu := false

# o que fica equipado quando roda o Game direto pelo F6.
# o grapple e o dash usam o mesmo botao, entao so da pra testar um de cada vez:
# troca "grapple" por "dash" aqui pra testar o dash
# mesma coisa no vermelho: troca "escudo" por "invisibilidade" (os dois usam o botao direito)
const EQUIPADAS_TESTE = {
	"amarelo": "grapple",
	"vermelho": "escudo",
	"verde": "",
}


func pode_usar(id: String) -> bool:
	if not veio_do_menu:
		return EQUIPADAS_TESTE.values().has(id)
	return esta_equipada(id)


func esta_equipada(id: String) -> bool:
	return id != "" and equipadas.values().has(id)


# equipa no slot da cor dela. se ja tava equipada, desequipa
func alternar(id: String) -> void:
	var hab := buscar(id)
	if hab.is_empty():
		return
	if equipadas[hab.cor] == id:
		equipadas[hab.cor] = ""
	else:
		equipadas[hab.cor] = id  # troca a que tava antes nessa cor


func tem_alguma_equipada() -> bool:
	for id in equipadas.values():
		if id != "":
			return true
	return false


func cor(nome_cor: String) -> Color:
	return CORES.get(nome_cor, Color.WHITE)


func buscar(id: String) -> Dictionary:
	for hab in HABILIDADES:
		if hab.id == id:
			return hab
	return {}
