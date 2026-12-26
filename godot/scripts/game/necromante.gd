extends RefCounted
## Magias próprias do Necromancer (em teste). Aqui: a lista de todas, Levantar os Mortos e o Chamado do Abismo, uma magia só, de 12 níveis,
## que traz TODAS as invocações já abertas. Regras do dono em docs/classes-plano.md.
## Sem class_name: quem usa faz preload ou load (Spells também lê daqui).

const Registro := preload("res://scripts/game/registro.gd")
const Progressao := preload("res://scripts/game/progressao.gd")
const G := preload("res://scripts/game/necro_golpes.gd")      # regras das magias dos níveis 12 a 36
const OSSO := "necro:osso"
const GOLE := "necro:gole"
const MORTOS := "necro:mortos"
const CHAMADO := "necro:chamado"
## Mago Esqueleto (nível 32): dois deles, com magia própria, fora do Chamado e do limite do grupo (game/mago_esqueleto.gd).
const MAGOS := "necro:magos"
const DUPLA := ["mago1", "mago2"]
## O que cada nível do Chamado traz. "legiao" = mais um nível do Ceifador, com um grupo maior; "chefe" não vem pronto: é a
## vaga de um chefe erguido com Levantar os Mortos.
const ORDEM := ["ceifador", "legiao", "legiao", "legiao", "legiao", "legiao", "legiao", "legiao", "legiao", "chefe", "chefe", "rei"]
## Monstros comuns de pé (almas do Ceifador e mortos levantados) em cada nível do Ceifador; o primeiro é antes dele. No fim são
## 18 comuns, 2 chefes, o Ceifador e o Rei: os mesmos 22 de quando os oito elementos eram do Necromancer.
const GRUPO := [2, 4, 6, 8, 10, 12, 13, 15, 16, 18]
const ALCANCE := 8.0               # quadrados até o corpo
const COR := Color(0.62, 0.35, 1.0)
const COR_OSSO := Color(0.86, 0.80, 0.68)
const COR_SOMBRA := Color(0.50, 0.34, 0.95)
const COR_SANGUE := Color(0.9, 0.16, 0.2)
## Lança e Gole têm os números do ataque e da cura de nível 1 das outras classes. "morte" e "sangue" não são elementos dos
## pilares: nenhum monstro resiste nem é fraco a eles, e não queimam, congelam ou molham.
const SPELLS := {
	OSSO: {"nome": "Lança de Osso", "tier": 1, "type": "single", "els": ["morte"], "mana": 12, "cd": 0.9, "base": 26.0, "perL": 4.0, "range": 7.0,
		"kind": "Morte · alvo único", "color": COR_OSSO, "desc": "Ossos trançados se juntam na ponta do cajado, envoltos em chamas negras, perseguem o inimigo e se estilhaçam nele."},
	GOLE: {"nome": "Gole de Sangue", "tier": 1, "type": "heal", "els": ["sangue"], "mana": 25, "cd": 1.5, "base": 45.0, "perL": 6.0,
		"kind": "Sangue · cura", "color": Color(0.9, 0.16, 0.2), "desc": "O sangue do inimigo mais perto (ou o do chão, se não houver nenhum) corre até você e fecha as suas feridas e as das suas invocações."},
	MORTOS: {"nome": "Levantar os Mortos", "tier": 5, "mana": 40, "cd": 4.0, "kind": "Invocação", "color": COR_OSSO,
		"desc": "Mãos de osso puxam os corpos caídos por perto, de nível até o seu, e eles voltam como sombras ao seu lado, com os próprios golpes e a força do nível que tinham. O Ceifador aumenta o grupo, de 2 até 18 monstros comuns; chefes pedem as vagas do Chamado do Abismo. Com o grupo cheio, corpo de nível maior toma o lugar do mais fraco."},
	"necro:armadura": {"nome": "Armadura de Ossos", "tier": 3, "type": "armadura", "els": ["morte"], "mana": 30, "cd": 2.0,
		"color": COR_OSSO, "desc": "Costelas, vértebras e placas de osso se fecham sobre o seu corpo. A sua vida máxima dobra enquanto estiver vestida. Lance de novo para tirar. Funciona junto com o Escudo de Osso."},
	"necro:provocar": {"nome": "Provocação", "tier": 4, "type": "apoio", "ef": "provocar", "els": ["escuridao"], "mana": 30, "cd": 12.0, "radius": 7.0,
		"color": COR, "desc": "Um urro do abismo: os monstros em volta, chefes também, largam quem estiverem atacando e vêm atrás de você por alguns segundos."},
	G.ESCUDO: {"nome": "Escudo de Osso", "tier": 3, "type": "shield", "els": ["morte"], "mana": 35, "cd": 8.0, "base": 40.0, "perL": 8.0, "dur": 60.0,
		"kind": "Morte · escudo", "color": COR_OSSO, "desc": "Seis crânios saltam da terra e giram em volta de você. Eles seguram todo o dano, gastando 1 de mana por ponto, até a mana acabar. Lance de novo para desligar."},
	G.ESPINHOS: {"nome": "Espinhos de Osso", "tier": 4, "type": "line", "els": ["morte"], "mana": 30, "cd": 3.0, "base": 30.0, "perL": 4.5, "range": 7.0,
		"kind": "Morte · linha", "color": COR_OSSO, "desc": "O chão racha até o alvo e espinhos de osso rompem em fila, cada vez maiores, erguendo por um instante todos no caminho."},
	G.GARRAS: {"nome": "Garras da Sombra", "tier": 4, "type": "single", "els": ["escuridao"], "mana": 30, "cd": 5.0, "base": 62.0, "perL": 8.5, "range": 8.0,
		"kind": "Escuridão · alvo único", "color": COR_SOMBRA, "desc": "A sua sombra se solta do corpo, corre até o inimigo, cresce atrás dele, rasga três vezes e volta para você."},
	G.SANGRIA: {"nome": "Sangria", "tier": 4, "type": "single", "els": ["sangue"], "mana": 28, "cd": 6.0, "base": 52.0, "perL": 7.5, "range": 7.0,
		"kind": "Sangue · alvo único", "color": COR_SANGUE, "desc": "Um corte que não fecha: o inimigo sangra em seis pulsos e parte do sangue volta voando e cura você."},
	G.MEDO: {"nome": "Medo", "tier": 4, "type": "cc", "els": ["escuridao"], "mana": 35, "cd": 10.0, "base": 14.0, "perL": 2.0, "range": 4.0, "radius": 4.5,
		"kind": "Escuridão · controle", "color": COR_SOMBRA, "desc": "Um rosto de sombra se ergue atrás de você e grita. Os inimigos em volta fogem apavorados; chefes não fogem, mas ficam mais fracos aos seus golpes."},
	G.LANCA: {"nome": "Lança de Sangue", "tier": 4, "type": "line", "els": ["sangue"], "mana": 35, "cd": 4.0, "base": 36.0, "perL": 5.2, "range": 8.0,
		"kind": "Sangue · linha", "color": COR_SANGUE, "desc": "Uma lança de sangue atravessa todos em linha reta, e de cada um deles o sangue volta para curar você."},
	MAGOS: {"nome": "Mago Esqueleto", "tier": 5, "mana": 65, "cd": 4.0, "els": ["morte"], "kind": "Invocação · morte", "color": COR_OSSO,
		"desc": "Dois magos esqueletos rompem do chão e lutam de longe: arrancam o próprio crânio e o arremessam em chamas verdes. A explosão fere em volta e envenena para sempre: 1% da vida por segundo (0,2% nos chefes; em outro jogador, por 8 segundos). Quem morre envenenado estoura e passa o veneno a quem está perto. Se um monstro encosta, eles fogem. Mortos, voltam em 10 segundos. Com os dois de pé, usar de novo dispensa."},
	G.TRANSFUSAO: {"nome": "Transfusão", "tier": 4, "type": "transfusao", "els": ["sangue"], "mana": 20, "cd": 15.0,
		"kind": "Sangue · cura do exército", "color": COR_SANGUE, "desc": "Veias saem do seu peito até cada invocação ferida: você perde até 30% da vida e todas recuperam boa parte da delas."},
	G.CORVOS: {"nome": "Revoada de Corvos", "tier": 4, "type": "line", "els": ["escuridao"], "mana": 35, "cd": 8.0, "base": 42.0, "perL": 6.0, "range": 5.0,
		"kind": "Escuridão · movimento", "color": COR_SOMBRA, "desc": "Você se desfaz em corvos, atravessa os inimigos rasgando cada um e volta a ser você do outro lado. Enquanto voa, nada o fere."},
	G.CASULO: {"nome": "Casulo de Sangue", "tier": 4, "type": "casulo", "els": ["sangue"], "mana": 45, "cd": 20.0, "base": 60.0, "perL": 8.0, "radius": 2.6,
		"kind": "Sangue · proteção", "color": COR_SANGUE, "desc": "O sangue do chão sobe e vira cristal em volta de você. Por 3 segundos nada o fere, mas você não sai do lugar; depois ele estilhaça e fere quem estiver perto."},
	G.PRAGA: {"nome": "Praga", "tier": 4, "type": "single", "els": ["morte"], "mana": 35, "cd": 7.0, "base": 78.0, "perL": 10.5, "range": 8.0,
		"kind": "Morte · alvo único", "color": COR_OSSO, "desc": "Um enxame de gafanhotos e moscas sai do cajado, cobre o inimigo e o devora por 6 segundos. Se ele morrer, o enxame pula para dois vizinhos e recomeça."},
	G.CORRENTES: {"nome": "Correntes do Abismo", "tier": 6, "type": "cc", "els": ["escuridao"], "mana": 45, "cd": 14.0, "base": 30.0, "perL": 4.0, "range": 8.0, "radius": 3.2,
		"kind": "Escuridão · controle", "color": COR_SOMBRA, "desc": "Correntes saem do chão e ligam até seis inimigos por 8 segundos. Parte do dano que um deles levar de você ou das suas invocações passa para todos os outros."},
	G.CRANIOS: {"nome": "Crânios em Chamas", "tier": 6, "type": "area", "els": ["morte"], "mana": 60, "cd": 5.0, "base": 25.0, "perL": 3.3, "range": 9.0, "radius": 1.3,
		"kind": "Morte · área", "color": COR_OSSO, "desc": "Seis crânios em chamas saem do cajado, perseguem os inimigos mais perto e explodem neles, ferindo também quem estiver em volta."},
	G.PACTO: {"nome": "Pacto de Sangue", "tier": 5, "type": "pacto", "els": ["sangue"], "mana": 40, "cd": 25.0, "dur": 12.0,
		"kind": "Sangue · fortalece o exército", "color": COR_SANGUE, "desc": "Você corta a mão e dá 15% da vida. Por 12 segundos você e as suas invocações batem mais forte e mais rápido, e metade do dano que você levar é repartida entre elas. Os jogadores do seu grupo também batem mais forte."},
	G.CEGUEIRA: {"nome": "Cegueira", "tier": 6, "type": "cc", "els": ["escuridao"], "mana": 50, "cd": 16.0, "base": 20.0, "perL": 2.6, "range": 7.0, "radius": 3.0,
		"kind": "Escuridão · controle", "color": COR_SOMBRA, "desc": "Uma cúpula de escuridão engole a área. Quem está dentro perde você de vista e vaga perdido, e o seu primeiro golpe em cada um causa o dobro de dano. Chefes não se perdem, mas ficam mais fracos."},
	G.COSTELAS: {"nome": "Prisão de Costelas", "tier": 6, "type": "single", "els": ["morte"], "mana": 45, "cd": 9.0, "base": 100.0, "perL": 13.5, "range": 8.0,
		"kind": "Morte · alvo único", "color": COR_OSSO, "desc": "As costelas do inimigo rasgam o peito, cravam no chão e o prendem, apertando mais quatro vezes. Se ele morrer preso, levanta como seu servo (até o seu nível e dentro das vagas do grupo)."},
	G.MANTO: {"nome": "Manto da Noite", "tier": 5, "type": "manto", "els": ["escuridao"], "mana": 60, "cd": 28.0, "dur": 16.0,
		"kind": "Escuridão · fortalece o grupo", "color": COR_SOMBRA, "desc": "Asas de sombra rasgam as suas costas e as de cada invocação. Por 16 segundos todos batem mais forte e parte de todo o dano volta como vida para você e elas. Os jogadores do seu grupo também batem mais forte."},
	G.HEMORRAGIA: {"nome": "Hemorragia", "tier": 6, "type": "single", "els": ["sangue"], "mana": 50, "cd": 11.0, "base": 120.0, "perL": 16.0, "range": 8.0,
		"kind": "Sangue · alvo único", "color": COR_SANGUE, "desc": "Abre um ferimento que incha a cada golpe seu e das suas invocações. Depois de 8 segundos, ou quando o inimigo cai, todo o sangue guardado estoura nele e em quem estiver em volta."},
	G.MARCA: {"nome": "Marca Rubra", "tier": 6, "type": "single", "els": ["sangue"], "mana": 45, "cd": 16.0, "base": 70.0, "perL": 9.0, "range": 9.0,
		"kind": "Sangue · condena um inimigo", "color": COR_SANGUE, "desc": "Um coração arrancado bate em cima do condenado por 14 segundos: as suas invocações causam o dobro de dano nele. Se ele morre, o coração salta para outro inimigo."},
	G.MURALHA: {"nome": "Muralha de Ossos", "tier": 6, "type": "muralha", "els": ["morte"], "mana": 60, "cd": 20.0, "base": 110.0, "perL": 14.5, "radius": 2.5, "dur": 10.0,
		"kind": "Morte · proteção", "color": COR_OSSO, "desc": "Uma espinha dorsal gigante rasga o chão e gira em volta do grupo por 10 segundos: corta quem encosta nela e barra 40% do dano que chegaria a quem está dentro."},
	G.MARE: {"nome": "Maré Rubra", "tier": 6, "type": "area", "els": ["sangue"], "mana": 80, "cd": 12.0, "base": 62.0, "perL": 8.2, "range": 8.0, "radius": 8.0,
		"kind": "Sangue · área em volta", "color": COR_SANGUE, "desc": "O sangue do chão se ergue numa onda que varre a tela inteira, e tudo o que ela arranca volta para curar você e as suas invocações."},
	G.OLHO: {"nome": "Olho do Vazio", "tier": 6, "type": "area", "els": ["escuridao"], "mana": 90, "cd": 18.0, "base": 150.0, "perL": 20.0, "range": 8.0, "radius": 5.0, "dur": 6.0,
		"kind": "Escuridão · área", "color": COR_SOMBRA, "desc": "O céu rasga e um olho colossal se abre. Por 6 segundos o olhar dele queima os inimigos, passando de um para o outro."},
	G.FOME: {"nome": "Fome das Trevas", "tier": 6, "type": "fome", "els": ["escuridao"], "mana": 70, "cd": 40.0, "dur": 30.0,
		"kind": "Escuridão · fortalece o grupo", "color": COR_SOMBRA, "desc": "A escuridão abre a boca debaixo do grupo. Cada inimigo morto por perto é engolido e deixa as suas invocações maiores e o grupo mais forte, até dez vezes."},
	G.PODRIDAO: {"nome": "Toque da Decomposição", "tier": 6, "type": "single", "els": ["morte"], "mana": 70, "cd": 13.0, "base": 190.0, "perL": 25.0, "range": 8.0,
		"kind": "Morte · contagia", "color": COR_OSSO, "desc": "A carne do inimigo apodrece viva por 10 segundos: ele perde a defesa, tudo dói mais nele, e a podridão salta para quem encostar, até oito inimigos."},
	G.CEMITERIO: {"nome": "Cemitério", "tier": 6, "type": "area", "els": ["morte"], "mana": 90, "cd": 20.0, "base": 230.0, "perL": 30.0, "range": 8.0, "radius": 3.5, "dur": 12.0,
		"kind": "Morte · área", "color": COR_OSSO, "desc": "Seis lápides rasgam o chão. Por 12 segundos esqueletos saem das covas sem parar, correm até um inimigo, golpeiam e se desmontam."},
	G.BANQUETE: {"nome": "Banquete Carmesim", "tier": 6, "type": "banquete", "els": ["sangue"], "mana": 80, "cd": 30.0, "dur": 14.0,
		"kind": "Sangue · cura e fortalece", "color": COR_SANGUE, "desc": "Bocarras se abrem debaixo dos corpos e os devoram. Você e as invocações voltam a ter a vida cheia, e o grupo, com os outros jogadores, bate mais forte por 14 segundos, mais a cada corpo comido."},
	G.CEIFA: {"nome": "Ceifa Rubra", "tier": 6, "type": "area", "els": ["sangue"], "mana": 85, "cd": 11.0, "base": 165.0, "perL": 22.0, "range": 3.2, "radius": 3.6,
		"kind": "Sangue · área em volta", "color": COR_SANGUE, "desc": "Uma foice colossal de sangue endurecido dá duas voltas à sua volta. Quem fica com menos de um quarto da vida é ceifado na hora; em chefes, o golpe dói o dobro."},
	G.PROCISSAO: {"nome": "Procissão dos Mortos", "tier": 6, "type": "line", "els": ["escuridao"], "mana": 95, "cd": 15.0, "base": 260.0, "perL": 34.0, "range": 9.0,
		"kind": "Escuridão · linha", "color": COR_SOMBRA, "desc": "Um carro fúnebre de ossos, puxado por cavalos mortos, rasga o véu a galope, atropela tudo no caminho e some do outro lado, com os mortos correndo atrás do caixão."},
	G.NOITE: {"nome": "Noite Eterna", "tier": 6, "type": "noite", "els": ["escuridao"], "mana": 120, "cd": 55.0, "dur": 18.0,
		"kind": "Escuridão · fortalece o grupo", "color": COR_SOMBRA, "desc": "A treva fecha o céu e olhos se abrem nela. Por 18 segundos o grupo bate em dobro e as suas magias de ataque se repetem sozinhas. De noite o efeito é seu de graça, do anoitecer ao amanhecer."},
	CHAMADO: {"nome": "Chamado do Abismo", "tier": 5, "mana": 100, "cd": 10.0, "kind": "Invocação · 12 níveis", "color": COR,
		"desc": "Traz o Ceifador. Cada nível o deixa mais forte e aumenta o grupo de mortos que luta com você, de 4 até 18; depois vêm duas vagas de chefe e o Rei do Abismo. Com todos de pé, usar de novo os dispensa."},
}

## Braços da espiral (docs/classes-plano.md). "breve" = nome e nível já na tabela, magia ainda não existe; nomes provisórios.
const RETRATOS := ["ceifador", "natureza", "agua", "vento", "fogo", "terra", "gelo", "raio", "lava", "rei"]
const BRACOS := [
	{"nome": "Invocação", "cor": Color(0.62, 0.35, 1.0), "prontas": [MORTOS, CHAMADO, MAGOS, "mont:cavalo"], "breve": [], "prim": ["prim:ascensao", G.EXERCITO, G.FUSAO, G.TRONO]},
	{"nome": "Escuridão", "cor": Color(0.36, 0.42, 0.95), "prontas": [G.GARRAS, "necro:provocar", G.MEDO, G.CORVOS, G.CORRENTES, G.CEGUEIRA, G.MANTO, G.OLHO, G.FOME, G.PROCISSAO, G.NOITE], "prim": [G.ECLIPSE], "breve": []},
	{"nome": "Morte", "cor": Color(0.86, 0.80, 0.68), "prontas": [OSSO, "necro:armadura", G.ESCUDO, G.ESPINHOS, G.PRAGA, G.CRANIOS, G.COSTELAS, G.MURALHA, G.PODRIDAO, G.CEMITERIO], "prim": ["prim:dizimo", G.AVATAR, G.JULGAMENTO, G.DRAGAO], "breve": []},
	{"nome": "Sangue", "cor": Color(0.88, 0.12, 0.18), "prontas": [GOLE, G.SANGRIA, G.LANCA, G.TRANSFUSAO, G.CASULO, G.PACTO, G.HEMORRAGIA, G.MARCA, G.MARE, G.BANQUETE, G.CEIFA], "prim": [G.LUA, G.CORACAO], "breve": []},
]


## Runas do braço, na ordem da espiral: {id, k, cor, nome, desc, nivel}. k: "n" magia própria, "i" uma
## invocação do Chamado, "b" em breve, "p" primordial.
static func runas(braco: int) -> Array:
	var b: Dictionary = BRACOS[braco]
	var out := []
	for id: String in b.prontas:
		out.append({"id": id, "k": "n", "cor": Spells.get_spell(id, "fogo").color})
	if braco == 0:
		for i in ORDEM.size():
			var q: String = ORDEM[i]
			var vaga := ORDEM.slice(0, i + 1).count("chefe")
			var nome := "Ceifador" if q == "ceifador" else ("Rei do Abismo" if q == "rei" else ("%dª vaga de chefe" % vaga if q == "chefe" else "Ceifador nível %d" % (i + 1)))
			var desc: String = {"ceifador": "Caça com a foice: um golpe dele basta para a alma da criatura ir para a lanterna, um pouco antes de o corpo sumir (se você não levantar antes). Quando solta, elas lutam ao seu lado, sempre as de maior nível. Com o Gole de Sangue ele cura a si mesmo e às almas dele. O grupo vai a %d mortos." % GRUPO[1],
				"rei": "Corta com fogo a distância, solta magia negra em área, cura-se com sangue e possui um chefe caído.",
				"chefe": "Levantar os Mortos passa a aceitar mais um chefe, com os golpes dele."}.get(q, "O Ceifador e as almas dele ficam mais fortes, e o grupo de mortos cresce para %d." % GRUPO[mini(i + 1, 9)])
			out.append({"id": "necro:inv%d" % (i + 1), "k": "i", "cor": COR, "nome": nome, "desc": desc,
				"nivel": Progressao.NIVEIS_CHAMADO[i], "grau": i + 1})
	for x: Array in b.breve:
		out.append({"id": "necro:breve%d%s" % [braco, x[0]], "k": "b", "cor": b.cor, "nome": x[0], "nivel": x[1],
			"desc": "Nome provisório. A magia ainda não existe no jogo."})
	for id: String in b.prim:
		out.append({"id": id, "k": "p", "cor": Spells.get_spell(id, "fogo").color})
	return out


static func spell(id: String) -> Dictionary:
	if not SPELLS.has(id):
		return {}
	var s: Dictionary = SPELLS[id].duplicate()
	s.merge({"id": id, "type": "necro", "els": ["fogo"], "base": 0.0, "perL": 0.0})
	s.curto = Spells.short(str(s.nome))
	return s


## Texto do que falta abrir, para o Grimório.
static func proxima(nivel_pl: int) -> String:
	var g := Progressao.grau(CHAMADO, "necromancer", "", nivel_pl)
	if g >= ORDEM.size():
		return ""
	var q: String = ORDEM[g]
	return "%s no nível %d" % [{"ceifador": "Ceifador", "rei": "Rei do Abismo", "chefe": "vaga de chefe"}.get(q, "grupo de %d" % GRUPO[mini(g + 1, 9)]), Progressao.nivel(CHAMADO, "necromancer", "", g + 1)]


static func _vivo(a) -> bool:
	return is_instance_valid(a) and not a.dead


static func lancar(p: Player, id: String, s: Dictionary) -> void:
	if p.recarga(id) > 0.0:
		return
	var quais := DUPLA if id == MAGOS else _abertas(p)
	if id != MORTOS and _dispensar(p, quais):
		p.cds[id] = 1.0
		return
	if id != MORTOS and p._chamando <= 0 and _faltam(p, quais).is_empty() and not _caidas(p, quais).is_empty():
		p._msg("Volta em %d s" % ceili(_caidas(p, quais).map(func(q): return espera(p, q)).min()), COR.lightened(0.3))
		return
	if p.mp < float(s.mana):
		p._msg("Mana insuficiente", Color(0.5, 0.7, 1))
		return
	if not (_levantar(p) if id == MORTOS else _chamar(p, quais, str(s.nome))):
		return
	p.cancelar_retorno("Retorno cancelado: você lançou uma magia")
	p.mp -= float(s.mana)
	p.cds[id] = float(s.cd)
	p.cds[p.Recargas.chave(id, s)] = p.Recargas.TEMPO[p.Recargas.grupo(id, s)]
	p.skill_gain("fogo", float(s.mana))      # o nível mágico é um só
	p.play_action("cast", 0.45)


# ------------------------------------------------------------ Chamado do Abismo
static func _abertas(p: Player) -> Array:
	return ORDEM.slice(0, p.spell_up(CHAMADO)).filter(func(q): return q == "ceifador" or q == "rei")


static func _faltam(p: Player, quais := _abertas(p)) -> Array:
	return quais.filter(func(q): return not _vivo(p.summons.get(q)) and espera(p, q) <= 0.0)


## Segundos até a invocação morta em combate poder voltar.
static func espera(p: Player, q: String) -> float:
	return maxf(0.0, (int(p.summons_volta.get(q, 0)) - Time.get_ticks_msec()) / 1000.0)


static func _caidas(p: Player, quais := _abertas(p)) -> Array:
	return quais.filter(func(q): return not _vivo(p.summons.get(q)) and espera(p, q) > 0.0)


## Passados os 10 segundos, as que morreram voltam sozinhas, cada uma na sua hora e sem gastar mana.
static func _voltar(p: Player) -> void:
	if p.dead or p._chamando > 0:
		return
	var todas := []
	if p.bar.has(CHAMADO) and p.spell_unlocked(CHAMADO):
		todas.append_array(_abertas(p))
	if p.bar.has(MAGOS) and p.spell_unlocked(MAGOS):
		todas.append_array(DUPLA)
	for q in todas:
		if p.summons_volta.has(q) and espera(p, q) <= 0.0 and not _vivo(p.summons.get(q)):
			p._chamando += 1
			_nascer(p, q, todas.find(q), todas.size())
			return                            # uma por vez, para não travar a tela


static func _dispensar(p: Player, quais := _abertas(p)) -> bool:
	if p.auto_cast or p._chamando > 0 or not _faltam(p, quais).is_empty() or not _caidas(p, quais).is_empty() or quais.is_empty():
		return false
	for q in quais:
		var sm = p.summons.get(q)
		p.summons.erase(q)
		if is_instance_valid(sm):
			SpellFx.burst(p.get_parent(), sm.global_position + Vector2(0, -40), 30, 90.0, 0.6, 0.08, sm.color.lightened(0.4), sm.color)
			sm.queue_free()
	p._msg("Invocações dispensadas", COR.lightened(0.3))
	return true


static func _chamar(p: Player, todas := _abertas(p), nome := "Chamado do Abismo") -> bool:
	if p._chamando > 0:
		return false
	atualizar(p)
	var faltam := _faltam(p, todas)
	if faltam.is_empty():
		return false
	p._chamando = faltam.size()
	for i in faltam.size():                  # uma de cada vez: carregar todas no mesmo quadro travaria a tela
		p.get_tree().create_timer(0.15 + 0.35 * i).timeout.connect(_nascer.bind(p, faltam[i], todas.find(faltam[i]), todas.size()))
	p._msg("%s: %d" % [nome, faltam.size()], COR.lightened(0.3))
	return true


static func _nascer(p, q: String, i: int, n: int) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	p._chamando = maxi(0, p._chamando - 1)
	if p.dead or _vivo(p.summons.get(q)):
		return
	var g: int = p.spell_up(CHAMADO)
	var sm: Summon
	match q:
		"ceifador": sm = load("res://scripts/game/ceifador.gd").criar(p, g)
		"rei": sm = load("res://scripts/game/rei_abismo.gd").criar(p, g)
		"mago1", "mago2": sm = load("res://scripts/game/mago_esqueleto.gd").criar(p, p.spell_up(MAGOS))
	if sm == null:
		return
	var onde: Vector2 = p.global_position + Vector2.from_angle(TAU * i / maxf(2.0, n) + 0.5) * Vector2(150.0, 85.0)
	if Actor.walkable.is_valid() and not Actor.walkable.call(onde):
		onde = p.global_position + (onde - p.global_position) * 0.25
	sm.position = onde
	p.get_parent().add_child(sm)
	p.summons[q] = sm
	p.summons_volta.erase(q)


## O nível da magia mudou: Ceifador e Rei que já estão de pé acompanham.
static func atualizar(p: Player) -> void:
	for q in ["ceifador", "rei"]:
		var sm = p.summons.get(q)
		if _vivo(sm) and sm.nivel_magia != p.spell_up(CHAMADO):
			sm.nivel_magia = maxi(1, p.spell_up(CHAMADO))
			sm._recalc()
	for q in DUPLA:
		var sm = p.summons.get(q)
		if _vivo(sm) and sm.nivel_magia != p.spell_up(MAGOS):
			sm.nivel_magia = maxi(1, p.spell_up(MAGOS))
			sm._recalc()


# ------------------------------------------------------------ Levantar os Mortos
static func comuns(p: Player) -> int:
	return int(GRUPO[mini(p.spell_up(CHAMADO), GRUPO.size() - 1)])


static func vagas_de_chefe(p: Player) -> int:
	return ORDEM.slice(0, p.spell_up(CHAMADO)).count("chefe")


static func _de_pe(p: Player) -> Array:
	p.sombras = p.sombras.filter(_vivo)
	return p.sombras


static func _almas(p: Player) -> Array:
	var c = p.summons.get("ceifador")
	return c.aliados.filter(_vivo) if _vivo(c) else []


## Quantos do grupo valem tanto quanto um monstro deste nível (contando quem ainda sobe da cova). No empate fica quem já
## está; só a alma do Ceifador passa à frente de um morto levantado.
static func melhores(p: Player, nivel: int, tipo: int, alma := false) -> int:
	if Time.get_ticks_msec() - int(p._subiu_ms) > 12000:      # a cova que sumiu antes de alguém ficar de pé não segura vaga
		p._subindo = [[], []]
	var piso := nivel + (1 if alma else 0)
	var n: int = _de_pe(p).filter(func(a): return int(a.boss) == tipo and a.nivel >= piso).size() + p._subindo[tipo].filter(func(v): return v >= piso).size()
	return n if tipo == 1 else n + _almas(p).filter(func(a): return a.nivel >= nivel).size()


## O grupo guarda os de maior nível: cabe quem ocupa uma vaga livre ou é mais forte do que alguém que já está nele.
static func cabe(p: Player, nivel: int, tipo: int) -> bool:
	return melhores(p, nivel, tipo) < (vagas_de_chefe(p) if tipo == 1 else comuns(p))


static func _corpos(p: Player) -> Array:
	var M := load("res://scripts/game/morto_vivo.gd")
	var l: Array = p.get_tree().get_nodes_in_group("monsters").filter(func(m): return m.dead and M.pode(p, m, ALCANCE))
	l.sort_custom(func(a, b):
		if a.level != b.level:
			return a.level > b.level
		return p.global_position.distance_squared_to(a.global_position) < p.global_position.distance_squared_to(b.global_position))
	return l


static func _levantar(p: Player) -> bool:
	var corpos := _corpos(p)
	if corpos.is_empty():
		var alto := p.get_tree().get_nodes_in_group("monsters").filter(func(m): return m.dead and m.visible and not m.has_meta("levantado") and m.level > p.level and Rules.gdist(p.global_position, m.global_position) <= ALCANCE)
		p._msg("Nenhum corpo por perto que você possa levantar" if alto.is_empty() else "Corpo de nível %d: forte demais para o seu nível" % alto[0].level, COR_OSSO)
		return false
	var resta := 2 * p.spell_up(MORTOS)      # 2 corpos por uso no nível 1, 10 no 5
	var n := 0
	for m in corpos:
		var tipo := 1 if m.boss else 0
		if resta <= 0 or not cabe(p, m.level, tipo):
			continue
		if load("res://scripts/game/morto_vivo.gd").levantar(p, m, _de_pe_agora.bind(p, tipo, m.level)):
			p._subindo[tipo].append(m.level)
			p._subiu_ms = Time.get_ticks_msec()
			resta -= 1
			n += 1
	if n == 0:
		p._msg("Sem vaga: chefes pedem o Chamado do Abismo nível 10" if vagas_de_chefe(p) == 0 and corpos.all(func(m): return m.boss)
			else "Seu grupo já é mais forte: só entra corpo de nível maior", COR_OSSO)
	return n > 0


## Prisão de Costelas: quem morreu preso levanta na hora, sem cova, com as mesmas regras de vaga e nível. false = ainda não dá.
static func servo(p: Player, m: Monster) -> bool:
	var M = load("res://scripts/game/morto_vivo.gd")
	if p.dead or not M.pode(p, m, 40.0) or not cabe(p, m.level, 1 if m.boss else 0):
		return false
	p.sombras.append(M.de_pe(p, m))
	aparar(p)
	return true


static func _de_pe_agora(a, p, tipo: int, nivel: int) -> void:
	if not is_instance_valid(p):
		return
	p._subindo[tipo].erase(nivel)
	if a != null:
		p.sombras.append(a)
		aparar(p)


## Alguém entrou no grupo: passou do limite, sai o de menor nível (no empate, o morto levantado antes da alma).
static func aparar(p) -> void:
	if not is_instance_valid(p) or not p is Player:
		return
	var chefes: Array = _de_pe(p).filter(func(a): return a.boss)
	var almas := _almas(p)
	for par in [[p.sombras.filter(func(a): return not a.boss) + almas, comuns(p)], [chefes, vagas_de_chefe(p)]]:
		var l: Array = par[0]
		while l.size() > par[1]:
			var sai = l[0]
			for a in l:
				if a.nivel < sai.nivel:
					sai = a
			l.erase(sai)
			p.sombras.erase(sai)
			var entrou = l.filter(func(a): return a.nivel > sai.nivel)
			if not entrou.is_empty():
				Registro.add("aviso", "%s de nível %d saiu do grupo: entrou um mais forte (nível %d)." % [str(sai.info.get("name", sai.display_name)), sai.nivel, entrou.map(func(a): return a.nivel).max()])
			if sai in almas:
				sai.mestre.aliados.erase(sai)
			sai.sumir()


# ------------------------------------------------------------ automático (opção de invocar sozinho)
static func automatico(p: Player) -> void:
	var agora := Time.get_ticks_msec()
	if agora < p._necro_ate:
		return
	p._necro_ate = agora + 500
	_voltar(p)
	p.auto_cast = true
	for id in [CHAMADO, MAGOS, G.CASULO, MORTOS, G.PACTO, G.NOITE, G.MANTO, G.BANQUETE, G.FOME, G.MURALHA, G.TRANSFUSAO]:
		if not p.bar.has(id) or not p.spell_unlocked(id) or p.recarga(id) > 0.0 or p.mp < float(SPELLS[id].mana):
			continue
		if id == CHAMADO or id == MAGOS:
			if p._chamando > 0 or _faltam(p, DUPLA if id == MAGOS else _abertas(p)).is_empty():
				continue
		elif id == G.CASULO or id == G.PACTO:
			if not load("res://scripts/game/necro_golpes2.gd").vale(p, id):
				continue
		elif G.NOVAS.has(id):
			if not load("res://scripts/game/necro_golpes3.gd").vale(p, id):
				continue
		elif G.NOVAS4.has(id):
			if not load("res://scripts/game/necro_golpes4.gd").vale(p, id):
				continue
		elif id == G.TRANSFUSAO:
			if p._action_time > 0.0 or not G.vale_transfundir(p):
				continue
		else:
			if not _corpos(p).any(func(m): return cabe(p, m.level, int(m.boss))):
				continue
		p.cast_spell(id)
		break
	p.auto_cast = false


## Símbolo da magia na barra e no Grimório: a mão de osso e a caveira do próprio jogo.
const ICONES := [G.ESCUDO, G.ESPINHOS, G.GARRAS, G.SANGRIA, G.MEDO, G.LANCA, MAGOS, G.TRANSFUSAO, G.CORVOS, G.CASULO, G.PRAGA, G.CORRENTES, G.CRANIOS, G.PACTO,
	G.CEGUEIRA, G.COSTELAS, G.MANTO, G.HEMORRAGIA, G.MARCA, G.MURALHA, G.MARE, G.OLHO, G.FOME, G.PODRIDAO, G.CEMITERIO, G.BANQUETE, G.CEIFA, G.PROCISSAO, G.NOITE,
	G.LUA, G.EXERCITO, G.AVATAR, G.CORACAO, G.ECLIPSE, G.JULGAMENTO, G.DRAGAO, G.FUSAO, G.TRONO]      # ordem da folha
static var _imagens := {}          # sem guardar, a imagem é solta antes de aparecer (fica um quadrado branco)


static func _imagem(nome: String) -> Texture2D:
	if not _imagens.has(nome):
		_imagens[nome] = load("res://assets/vf/magia/%s.webp" % nome)
	return _imagens[nome]


static func icone(n: CanvasItem, r: Rect2, id: String, cinza: bool) -> void:
	var nova := ICONES.find(id)
	if nova >= 0:
		n.draw_texture_rect_region(_imagem("necro_icones"), r, Rect2(nova * 96, 0, 96, 96), Color(0.42, 0.42, 0.45) if cinza else Color.WHITE)
		return
	if id == OSSO:
		n.draw_texture_rect_region(_imagem("necro_lanca"), r, Rect2(45, 521, 72, 72), Color(0.42, 0.42, 0.42) if cinza else Color(1.5, 1.42, 1.25))
		return
	var quad := -1
	if id.begins_with("necro:inv"):
		quad = RETRATOS.find(str(ORDEM[int(id.trim_prefix("necro:inv")) - 1]).replace("legiao", "ceifador"))
	elif id == GOLE or id.begins_with("necro:breve3"):
		quad = 10
	if quad >= 0:
		n.draw_texture_rect_region(_imagem("necro_retratos"), r, Rect2(quad * 96, 0, 96, 96), Color(0.42, 0.42, 0.45) if cinza else Color(1.3, 1.3, 1.3))
		var g := int(id.trim_prefix("necro:inv")) if id.begins_with("necro:inv") else 0
		if g > 1 and ORDEM[g - 1] == "legiao":      # quantos mortos o grupo passa a ter
			var ft := ThemeDB.fallback_font
			var tam := int(r.size.y * 0.42)
			var txt := str(GRUPO[g])
			var onde := r.end - Vector2(ft.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + r.size.x * 0.06, r.size.y * 0.08)
			n.draw_string_outline(ft, onde, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, 0.95))
			n.draw_string(ft, onde, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.6, 0.6, 0.6) if cinza else Color(0.93, 0.86, 1.0))
		return
	var mao := id == MORTOS or id.begins_with("necro:breve2")
	var tex := _imagem("necro_maos" if mao else "ceifador_alma")
	n.draw_texture_rect_region(tex, r, Rect2(1322, 540, 172, 172) if mao else Rect2(128, 0, 128, 128), Color(0.4, 0.4, 0.4) if cinza else Color(1.25, 1.2, 1.15))
