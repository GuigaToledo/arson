extends RefCounted
## O farm do Necromancer (25/12/2026): a colheita de almas, o osso que cada chefe deixa e o que sai das covas do
## Cemitério Velho (world/cova.gd). Tudo vira fragmento, runa ou joia de sangue, osso e sombra (game/runas.gd, game/joalheria.gd).
## Estado em player.colheita: {"n": almas no frasco, "nv": soma dos níveis delas, "covas": {número: noite em que foi aberta}}.
## Sem class_name: quem usa faz preload.

const Registro := preload("res://scripts/game/registro.gd")
const Posses := preload("res://scripts/game/posses.gd")
const CHEIO := 60.0            # almas para encher um frasco
const VALE := [1.0, 4.0, 25.0] # comum, elite, chefe
const DO_FRASCO := 4           # fragmentos que um frasco cheio rende no altar
const PARA_LAPIDAR := 2        # frascos para lapidar uma joia sombria
const CHANCE_JOIA := 0.08      # de uma cova guardar uma joia já pronta
const CHANCE_MORTO := 0.30     # de alguém se levantar da cova
const JOIAS := {"rubi_sangue": "sangue", "perola_osso": "osso", "onix_sombra": "sombra"}
## Nível mínimo do chefe cujo osso serve numa runa gigante de cada grau (entre o 90 e o 260 não há chefe próprio).
const NIVEL_OSSO := [0, 10, 40, 60, 70, 80, 250, 300, 350, 400, 450]
const MORTOS := ["zumbi", "esqueleto_guerreiro", "carnical", "fantasma"]


static func eh_dele(pl) -> bool:
	return pl != null and str(pl.get("vocacao")) == "necromancer"


## Uma criatura morreu e o Necromancer ganhou a experiência: a alma vai para o frasco. Sem nenhuma invocação de pé, metade escapa.
static func matou(pl, tipo: String, nivel: int, elite: bool) -> void:
	if not eh_dele(pl) or tipo == "" or tipo == "boneco":
		return
	var chefe: bool = Monster.TYPES[tipo].get("chefe", false)
	var q: float = VALE[2 if chefe else (1 if elite else 0)]
	if not _tem_invocacao(pl):
		q *= 0.5
	juntar(pl, q, nivel)
	if chefe:
		var osso := "ossochefe_" + tipo
		if Loot.DATA.has(osso) and pl.add_loot(osso):
			CombatText.add(pl.global_position + Vector2(0, -145), Loot.nome(osso), Color(0.9, 0.82, 0.62), true)


static func _tem_invocacao(pl) -> bool:
	for s in pl.get_tree().get_nodes_in_group("summons"):
		if s.get("owner_p") == pl and not s.dead:
			return true
	return false


static func juntar(pl, q: float, nivel: int) -> void:
	var c: Dictionary = pl.colheita
	c["n"] = float(c.get("n", 0.0)) + q
	c["nv"] = float(c.get("nv", 0.0)) + q * nivel
	while float(c.n) >= CHEIO:
		var grau: int = load("res://scripts/game/runas.gd").grau_do_nivel(int(round(float(c.nv) / float(c.n))))
		if not pl.add_loot("almas_%d" % grau):
			c["nv"] = float(c.nv) * CHEIO / float(c.n)
			c["n"] = CHEIO          # sem espaço na mochila: o frasco espera cheio
			return
		c["nv"] = float(c.nv) * (1.0 - CHEIO / float(c.n))
		c["n"] = float(c.n) - CHEIO
		CombatText.add(pl.global_position + Vector2(0, -160), "Frasco de almas cheio!", Color(0.45, 1.0, 0.7), true)
		Registro.add("aviso", "Você encheu um %s. Leve ao altar do Cemitério Velho." % Loot.nome("almas_%d" % grau))


static func frasco_texto(pl) -> String:
	return "Frasco em uso: %d de %d almas" % [int(pl.colheita.get("n", 0.0)), int(CHEIO)]


## Derrama um frasco no altar: vira fragmentos do elemento dele.
static func derramar(pl, el: String, grau: int) -> String:
	var frag := "frag_%s_%d" % [el, grau]
	if Posses.quantos(pl, "almas_%d" % grau) < 1:
		return "Falta: 1 × %s." % Loot.nome("almas_%d" % grau)
	if not Posses.trocar(pl, 0, {"almas_%d" % grau: 1}, func(): return pl.add_loot(frag, DO_FRASCO)):
		return "Sem espaço na mochila."
	return "As almas viraram %d × %s." % [DO_FRASCO, Loot.nome(frag)]


## O osso de chefe mais barato que serve numa runa gigante deste grau ("" = não tem).
static func osso_para(pl, grau: int) -> String:
	var melhor := ""
	for k: String in Loot.DATA:
		if k.begins_with("ossochefe_") and serve(k, grau) and Posses.quantos(pl, k) > 0:
			if melhor == "" or Loot.preco(k) < Loot.preco(melhor):
				melhor = k
	return melhor


static func serve(osso: String, grau: int) -> bool:
	return int(Loot.DATA[osso].get("chefe", 0)) >= int(NIVEL_OSSO[grau])


## A pedra comum mais barata que ele tem, para lapidar ("" = nenhuma).
static func pedra_bruta(pl) -> String:
	for g: String in load("res://scripts/game/joalheria.gd").COMUNS:
		if Posses.quantos(pl, "gema_" + g) > 0:
			return "gema_" + g
	return ""


static func frascos(pl) -> int:
	var n := 0
	for g in range(1, 11):
		n += Posses.quantos(pl, "almas_%d" % g)
	return n


static func falta_lapidar(pl) -> String:
	if not eh_dele(pl):
		return "só o Necromancer sabe lapidar estas joias"
	if not pl.ferramentas.has("kit_joalheiro"):
		return "precisa do kit de joalheiro (Borin vende)"
	if frascos(pl) < PARA_LAPIDAR:
		return "%d frascos de almas de qualquer grau" % PARA_LAPIDAR
	if pedra_bruta(pl) == "":
		return "1 pedra comum, das rochas"
	return ""


static func lapidar(pl, joia: String) -> String:
	var por_que := falta_lapidar(pl)
	if por_que != "":
		return "Falta: %s." % por_que
	var gasta := {pedra_bruta(pl): 1}
	var resta := PARA_LAPIDAR
	for g in range(1, 11):       # os frascos mais fracos primeiro
		var usa := mini(resta, Posses.quantos(pl, "almas_%d" % g))
		if usa > 0:
			gasta["almas_%d" % g] = usa
			resta -= usa
	if not Posses.trocar(pl, 0, gasta, func(): return pl.add_loot("gema_" + joia)):
		return "Sem espaço na mochila."
	pl.ganhar_profissao("joalheria", "Joalheria", 60)
	pl.save()
	return "Você lapidou: %s." % Loot.nome("gema_" + joia)


# ------------------------------------------------------------ noite e covas
static func noite() -> bool:
	return WorldTime.fase() >= WorldTime.fracao_dia()


## Minutos reais até escurecer.
static func falta_noite() -> int:
	return maxi(1, ceili((WorldTime.fracao_dia() - WorldTime.fase()) * WorldTime.ciclo() / 60.0))


static func aberta(pl, n: int) -> bool:
	return int(pl.colheita.get("covas", {}).get(str(n), -1)) == WorldTime.dia_total()


static func marcar(pl, n: int) -> void:
	var hoje := WorldTime.dia_total()
	var c: Dictionary = pl.colheita.get("covas", {})
	for k in c.keys():
		if int(c[k]) != hoje:
			c.erase(k)
	c[str(n)] = hoje
	pl.colheita["covas"] = c


## Abriu uma cova: fragmentos sombrios, às vezes uma joia, algumas almas e, às vezes, quem estava lá dentro.
static func desenterrar(pl, onde: Vector2) -> void:
	var Run = load("res://scripts/game/runas.gd")
	var grau: int = Run.grau_do_nivel(pl.level)
	juntar(pl, 6.0, pl.level)
	pl.add_loot("osso", randi_range(1, 3))
	var frag: String = Run.frag(Run.SOMBRIOS.pick_random(), grau)
	var q := randi_range(2, 3)
	if pl.add_loot(frag, q):
		CombatText.add(onde + Vector2(0, -70), "+%d %s" % [q, Loot.nome(frag)], Loot.cor(frag).lightened(0.3))
	if randf() < CHANCE_JOIA:
		var j := "gema_" + str(JOIAS.keys().pick_random())
		if pl.add_loot(j):
			CombatText.add(onde + Vector2(0, -95), Loot.nome(j) + "!", Loot.cor(j).lightened(0.3), true)
	if randf() < CHANCE_MORTO:
		acordar(pl, onde)


## Alguém se levanta: um morto elite do nível de quem cavou. Jogando junto, quem hospeda o mundo é que cria a criatura.
static func acordar(pl, onde: Vector2) -> void:
	CombatText.add(onde + Vector2(0, -110), "Os mortos acordaram!", Color(0.6, 1.0, 0.7), true)
	var rede = NetSync.inst
	if rede != null and rede.enabled:
		rede.send({"t": "cova", "x": onde.x, "y": onde.y})
	else:
		erguer(pl.get_parent(), onde, pl.level)


static var _seq := 0


static func erguer(mundo: Node, onde: Vector2, nivel: int) -> Monster:
	var m := Monster.new().configure(str(MORTOS.pick_random()), onde + Vector2(0, 26), true, 999, maxi(1, nivel))
	m.info = m.info.duplicate(true)
	m.gm_unico = true
	_seq += 1
	m.idx = 300000 + _seq
	m.name = "Cova_%d" % _seq
	mundo.add_child(m)
	return m
