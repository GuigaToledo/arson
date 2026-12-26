extends RefCounted
## Recargas em grupo, como no Tibia: cada magia tem a sua recarga e também ocupa o grupo dela por um instante.
## Enquanto o grupo descansa, nenhuma outra magia dele sai, mas as dos outros grupos saem: dá para curar entre dois ataques.
##   ataque  2 s: magias de dano e de controle, e todas as invocações
##   cura    1 s: tudo de Luz e de Sangue
##   apoio   2 s: escudos, bênçãos, transformações e deslocamento
##   poção   1 s: poções de vida e de mana (não prende nenhuma magia)
## O tempo do grupo fica em Player.cds com a chave "g:<grupo>", então tudo o que acelera ou zera recargas vale para ele.
## Sem class_name: quem usa faz preload.

static var TEMPO := {"ataque": 2.0, "cura": 1.0, "apoio": 2.0, "pocao": 1.0}
const NOME := {"ataque": "Ataque", "cura": "Cura", "apoio": "Apoio", "pocao": "Poção"}
const COR := {"ataque": Color(0.95, 0.36, 0.22), "cura": Color(0.55, 0.95, 0.55), "apoio": Color(0.50, 0.72, 1.0), "pocao": Color(0.95, 0.75, 0.35)}
const TEXTO := {
	"ataque": "Magias de dano, controle e invocações dividem 2 s de espera.",
	"cura": "Magias de Luz e de Sangue dividem 1 s de espera. Não prendem os ataques.",
	"apoio": "Escudos, bênçãos e deslocamento dividem 2 s de espera.",
	"pocao": "Uma poção por segundo. Não prende nenhuma magia.",
}
## Primordiais que não ferem ninguém por si: fortalecem, protegem ou deslocam.
const PRIM_APOIO := ["fenda", "escudo", "voar", "dragao", "coruja", "aceleracao", "eco", "transposicao", "silencio"]
## Quanto tempo antes de o grupo abrir o jogo já aceita a próxima magia (ela sai sozinha na hora certa).
const FILA := 0.6

static var _grupos := {}


static func grupo(id: String, s: Dictionary) -> String:
	var tipo := str(s.get("type", ""))
	var guarda := id + tipo      # a mesma casa pode ser outra magia em outra classe (game/papeis.gd)
	if _grupos.has(guarda):
		return _grupos[guarda]
	var g := "ataque"
	var els: Array = s.get("els", [])
	if tipo == "apoio" or tipo == "armadura" or id.begins_with("mont:") or (id.begins_with("prim:") and PRIM_APOIO.has(id.trim_prefix("prim:"))):
		g = "apoio"
	elif tipo == "summon" or tipo == "necro":
		g = "ataque"
	elif els.has("luz") or els.has("sangue") or ["heal", "hot", "chainheal"].has(tipo):
		g = "cura"
	elif ["shield", "buff", "manto", "noite", "fome", "muralha", "spirit", "immortal", "retorno"].has(tipo):
		g = "apoio"
	_grupos[guarda] = g
	return g


static func chave(id: String, s: Dictionary) -> String:
	return "g:" + grupo(id, s)


## Segundos que faltam para a magia poder sair: a recarga dela ou a do grupo, a que for maior.
static func falta(cds: Dictionary, id: String, s: Dictionary) -> float:
	return maxf(float(cds.get(id, 0.0)), float(cds.get(chave(id, s), 0.0)) if not s.is_empty() else 0.0)


## Quanto falta, de 0 a 1, para o desenho da casa: do grupo, se é ele que prende; senão, da própria magia.
static func fracao(cds: Dictionary, id: String, s: Dictionary) -> float:
	var minha := float(cds.get(id, 0.0))
	var dele := float(cds.get(chave(id, s), 0.0))
	if minha <= 0.0 and dele <= 0.0:
		return 0.0
	return clampf(minha / maxf(float(s.get("cd", 1.0)), 0.1) if minha >= dele else dele / maxf(float(TEMPO[grupo(id, s)]), 0.1), 0.0, 1.0)


## A recarga da própria magia nunca é menor que a do grupo dela.
static func minima(id: String, s: Dictionary) -> float:
	var cd := float(s.get("cd", 0.0))
	return cd if cd <= 0.0 else maxf(cd, float(TEMPO[grupo(id, s)]))


## Força das magias de dano: com menos magias por segundo, cada uma bate mais. Medido com --teste-dano para o dano total por segundo
## ficar igual ao de antes da mudança em cada faixa de nível.
static var FORCA := {
	"": [[1, 2.5], [500, 2.5]],
	"arcanista": [[1, 2.6], [40, 3.6], [120, 2.7], [250, 2.3], [310, 3.9], [344, 3.5], [350, 1.6], [375, 1.4], [500, 1.05]],
	"druida": [[1, 2.6], [40, 3.2], [120, 2.4], [250, 3.9], [310, 3.9], [344, 4.2], [350, 15.3], [375, 15.2], [500, 10.0]],
	"necromancer": [[1, 1.8], [40, 1.6], [120, 0.5], [250, 0.36], [344, 0.33], [350, 1.95], [420, 1.25], [500, 0.73]],
	"aliados": [[1, 1.0], [40, 1.0], [120, 0.25], [250, 0.24], [344, 0.24], [350, 1.4], [420, 0.89], [500, 0.52]],      # invocações do Necromancer
}
## Papéis (26/12): contra o chefe final, já com os reforços de cada um, Arcanista 200, Necromancer 150 (com os aliados) e Druida 100.


static func forca(vocacao: String, nivel: int) -> float:
	var pontos: Array = FORCA.get(vocacao, FORCA[""])
	for i in range(1, pontos.size()):
		if nivel <= int(pontos[i][0]):
			return lerpf(float(pontos[i - 1][1]), float(pontos[i][1]), clampf(inverse_lerp(float(pontos[i - 1][0]), float(pontos[i][0]), float(nivel)), 0.0, 1.0))
	return float(pontos[-1][1])
