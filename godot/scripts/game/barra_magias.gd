extends RefCounted
## A ordem das magias na barra: cada fileira é um braço da espiral. A de baixo é a do ataque principal; o que não couber vai para a de cima de todas.
## É só o ponto de partida: o jogador arrasta como quiser e nada volta sozinho para o lugar.
## Sem class_name: quem usa faz preload.

const Teclas := preload("res://scripts/game/teclas.gd")
const Progressao := preload("res://scripts/game/progressao.gd")
## Braço de cada fileira, de baixo para cima. No Necromancer é a posição em Necromante.BRACOS (Morte, Sangue, Escuridão e Invocação).
const LINHAS := {"arcanista": ["fogo", "vento", "luz"], "druida": ["agua", "natureza", "luz"], "necromancer": [2, 3, 1, 0]}


## Fileira da magia nesta classe, ou -1 (o Cataclismo não é de braço nenhum).
static func linha(id: String, vocacao: String) -> int:
	if not LINHAS.has(vocacao) or id == Pilares.CATACLISMO:
		return -1
	if vocacao == "necromancer":
		var bracos: Array = load("res://scripts/game/necromante.gd").BRACOS
		for i in bracos.size():
			if (bracos[i].prontas as Array).has(id) or (bracos[i].prim as Array).has(id):
				return (LINHAS.necromancer as Array).find(i)
		return -1
	var el := id.get_slice(":", 0)
	var pid := ""
	if el == "prim" or el == "mont":
		for k: String in Pilares.PILARES:
			if (Pilares.PILARES[k].prim as Array).has(id) or str(Pilares.PILARES[k].central) == id:
				pid = k
	elif el == "fus":
		pid = id.get_slice("@", 1) if id.contains("@") else str(Pilares.VOCACOES[vocacao].kit)
		pid = "natureza" if pid == "terra" else pid
	else:
		pid = Pilares.do_elemento(el)
	return (LINHAS[vocacao] as Array).find(pid)


## Casa vazia para uma magia: na fileira do braço dela; cheia, na de cima de todas; cheia também, a próxima descendo. -1 = não há.
static func casa_para(barra: Array, id: String, vocacao: String) -> int:
	if not LINHAS.has(vocacao):
		return barra.find("")
	var ordem := [linha(id, vocacao), 3, 2, 1, 0]
	for f: int in ordem:
		if f < 0:
			continue
		for c: int in Teclas.fileira(f):
			if c < barra.size() and str(barra[c]) == "":
				return c
	return -1


## A barra arrumada com estas magias, cada fileira na ordem em que elas abrem.
static func arrumar(ids: Array, vocacao: String) -> Array:
	var barra := []
	barra.resize(Teclas.CASAS)
	barra.fill("")
	var l := ids.filter(func(x): return str(x) != "")
	var nv := {}
	for id in l:
		nv[id] = Progressao.nivel(str(id), vocacao, str(Pilares.VOCACOES[vocacao].kit) if LINHAS.has(vocacao) else "") * 100 + l.find(id)
	l.sort_custom(func(a, b): return nv[a] < nv[b])
	for id in l:
		var c := casa_para(barra, str(id), vocacao)
		if c >= 0:
			barra[c] = str(id)
	return barra
