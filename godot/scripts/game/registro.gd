extends RefCounted
## O que aparece no chat da tela: jogadores, falas dos NPCs, itens, saque e experiência.
## Sem class_name: quem usa faz preload.

const MAXIMO := 80
const CORES := {"jogador": "ffffff", "npc": "f2d9a0", "item": "ffc04d", "saque": "9fd98a", "xp": "9fc8ff", "aviso": "ff9d6b", "servidor": "ff5f4a", "gm": "c79bff"}

static var linhas: Array = []
## Sobe a cada linha nova (o chat redesenha só quando muda).
static var versao := 0


static func add(tipo: String, texto: String) -> void:
	# os colchetes não podem virar comandos do texto formatado
	var limpo := texto.replace("[", "[lb]").replace("\n", " ")
	linhas.append("[color=#%s]%s[/color]" % [CORES.get(tipo, "ffffff"), limpo])
	if linhas.size() > MAXIMO:
		linhas.remove_at(0)
	versao += 1


static func limpar() -> void:
	linhas.clear()
	versao += 1
