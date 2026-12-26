extends RefCounted
## Papel de cada classe (pedido de 26/12/2026): o Druida é o único que cura os outros, o Necromancer aguenta e o Arcanista fortalece
## o dano do grupo. As magias que mudaram ficam nas mesmas casas da espiral (mesmos ids), por isso as barras salvas continuam valendo.
## Todas têm a armadura no nível 8 (dobra a vida, até tirar) e o escudo de mana no 44 (1 de mana por 1 de dano, até a mana acabar).
## Bônus de grupo: nbuf["a:nome"] = segundos, nval["a:nome"] = valor. Sem class_name e sem tipos do jogo: quem usa faz preload.

const ARMADURAS := {"fogo:3": "fogo", "natureza:3": "natureza", "necro:armadura": "morte"}
const VIDA_ARMADURA := 2.0
const VIDA_NECRO := 2.0            # o tanque
const MANA := 2.0                  # de todas as classes
const PVP_ARMADURA := 1.5          # contra jogadores a armadura vale metade do que vale contra monstros
const PVP_MANA := 2.0              # e o escudo gasta o dobro
const CURA_GRUPO := 1.4            # curas em grupo do Druida
const LONGE := 14.0                # quadrados até onde um bônus de grupo chega
const SEIVA_PARTE := 0.4           # do dano, dividido entre os ligados
const SEIVA_TETO := 0.05           # da vida máxima, por golpe dividido
## Bônus que podem vir de outro jogador -> o valor máximo aceito.
const BENS := {"incand": 0.25, "brasa": 0.35, "guerra": 0.25, "fenix": 0.15, "ruina": 1.0, "sobrecarga": 0.6, "seiva": 0.05, "pacto": 0.6,
	"manto": 0.6, "fome": 0.6, "banquete": 0.8, "noite": 1.0}
const NOMES := {"incand": "Arma Incandescente", "brasa": "Solo em Brasa", "guerra": "Bênção de Guerra", "fenix": "Fênix de Guerra", "ruina": "Hora da Ruína",
	"sobrecarga": "Sobrecarga", "seiva": "Seiva Compartilhada", "pacto": "Pacto de Sangue", "manto": "Manto da Noite", "fome": "Fome das Trevas",
	"banquete": "Banquete Carmesim", "noite": "Noite Eterna"}
## Os que somam no dano (os outros têm conta própria).
const FORCA := ["incand", "brasa", "guerra", "fenix", "ruina", "pacto", "manto", "fome", "banquete", "noite"]
const CRITICO := 0.10              # chance de crítico da Bênção de Guerra (o golpe dói o dobro)
const FOGO := Color(1.0, 0.5, 0.15)
const RAIO := Color(0.7, 0.65, 1.0)
const SEIVA := Color(0.45, 0.95, 0.4)

const ARCANISTA := {
	"luz:3": {"nome": "Arma Incandescente", "type": "apoio", "ef": "incand", "els": ["fogo"], "color": FOGO, "mana": 40, "cd": 20.0, "dur": 60.0,
		"desc": "As armas do grupo pegam fogo: por 1 minuto você e os aliados do grupo causam mais dano."},
	"luz:4": {"nome": "Solo em Brasa", "type": "apoio", "ef": "brasa", "els": ["fogo"], "color": FOGO, "mana": 55, "cd": 25.0, "dur": 12.0, "radius": 4.0,
		"desc": "O chão racha e arde por 12 segundos. Quem do grupo lutar em cima dele bate bem mais forte."},
	"luz:2": {"nome": "Bênção de Guerra", "type": "apoio", "ef": "guerra", "els": ["luz"], "mana": 60, "cd": 60.0, "dur": 60.0,
		"desc": "Por 1 minuto o grupo causa mais dano e tem 10% de chance de acertar um golpe crítico, que dói o dobro."},
	"luz:5": {"nome": "Fênix de Guerra", "type": "apoio", "ef": "fenix", "els": ["fogo"], "color": FOGO, "mana": 70, "cd": 60.0, "dur": 60.0, "base": 24.0, "perL": 3.2, "range": 8.0,
		"desc": "Uma fênix voa com você por 1 minuto: mergulha nos inimigos a cada 2 segundos e aumenta o dano do grupo."},
	"lava:3": {"nome": "Sobrecarga", "type": "apoio", "ef": "sobrecarga", "els": ["lava"], "mana": 70, "cd": 45.0, "dur": 10.0,
		"desc": "A energia transborda: por 10 segundos as magias do grupo saem e recarregam mais rápido."},
	"raio:3": {"nome": "Marca do Trovão", "type": "apoio", "ef": "trovao", "els": ["raio"], "mana": 60, "cd": 20.0, "dur": 12.0, "range": 9.0,
		"desc": "Um raio marca o alvo por 12 segundos: ele recebe mais dano de todos."},
	"prim:renasc": {"nome": "Hora da Ruína", "kind": "Fogo · grupo", "ef": "ruina", "els": ["fogo", "lava"], "color": FOGO, "mana": 200, "cd": 180.0, "dur": 15.0,
		"desc": "O céu arde por 15 segundos e o grupo inteiro bate em dobro."},
}
const DRUIDA := {
	"luz:1": {"grupo": true, "desc": "Cura muito você e, junto, o aliado do grupo que estiver na sua tela com a menor porcentagem de vida."},
	"luz:2": {"desc": "Cura você e os aliados em 7% da vida máxima por segundo, durante 1 minuto."},
	"luz:3": {"base": 28.0 * CURA_GRUPO, "perL": 4.0 * CURA_GRUPO},
	"luz:4": {"base": 35.0 * CURA_GRUPO, "perL": 5.0 * CURA_GRUPO, "ring": 4.5},
	"terra:3": {"nome": "Seiva Compartilhada", "type": "apoio", "ef": "seiva", "els": ["natureza"], "color": SEIVA, "mana": 60, "cd": 30.0, "dur": 15.0,
		"desc": "Raízes ligam o grupo por 15 segundos: parte do dano que um levar é dividida entre todos, e a seiva cura cada um aos poucos."},
	"gelo:3": {"nome": "Chuva da Vida", "type": "apoio", "ef": "chuva", "els": ["agua"], "mana": 80, "cd": 25.0, "dur": 10.0, "radius": 5.0, "base": 16.0, "perL": 2.4,
		"desc": "Chove por 10 segundos: a água cura quem do grupo estiver embaixo e lava veneno, lentidão e os outros males."},
	"prim:escudo": {"nome": "Árvore da Vida", "kind": "Natureza · grupo", "ef": "arvore", "els": ["natureza", "luz"], "color": SEIVA, "mana": 200, "cd": 120.0, "dur": 20.0, "radius": 7.0,
		"base": 40.0, "perL": 6.0, "desc": "Uma árvore gigante brota e fica 20 segundos. Levanta quem caiu por perto e cura 6% da vida de cada aliado por segundo."},
}


static func do_druida(classe: String) -> bool:
	return classe == "agua" or classe == "terra"


## Aplica o papel da classe numa magia do catálogo (spells.gd). `classe` é o kit: "fogo" e "vento" são do Arcanista, "agua" e "terra" do Druida.
static func troca(id: String, classe: String, s: Dictionary) -> Dictionary:
	if s.is_empty():
		return s
	if id in ["fogo:3", "natureza:3"]:
		s.merge({"type": "armadura", "mana": 30, "cd": 2.0}, true)
		s.nome = "Armadura de Magma" if id == "fogo:3" else "Casca de Árvore"
		s["desc"] = "%s A sua vida máxima dobra enquanto estiver vestido. Lance de novo para tirar. Funciona junto com o escudo de mana." % \
			("Placas de rocha com lava nas frestas cobrem o seu corpo." if id == "fogo:3" else "Uma armadura de casca e raízes cresce sobre o seu corpo.")
	elif id in ["vento:3", "agua:3"]:
		s["desc"] = DESC_MANA % ("Um redemoinho com raios gira à sua volta" if id == "vento:3" else "Uma bolha d'água fecha à sua volta")
	else:
		var d: Dictionary = (DRUIDA if do_druida(classe) else ARCANISTA).get(id, {})
		if id in ["lava:3", "raio:3"]:
			d = ARCANISTA[id]
		elif id in ["terra:3", "gelo:3"]:
			d = DRUIDA[id]
		if d.is_empty():
			return s
		if str(d.get("type", "")) == "apoio":
			s.erase("ring")
		s.merge(d, true)
	return s


const DESC_MANA := "%s e segura todo o dano, gastando 1 de mana por ponto, até a mana acabar. Lance de novo para desligar."


static func descricao(id: String, classe: String) -> String:
	return str(Spells.get_spell(id, classe).get("desc", ""))


# ------------------------------------------------------------ bônus de grupo
static func tem(p, q: String) -> bool:
	return float(p.nbuf.get("a:" + q, 0.0)) > 0.0


static func valor(p, q: String) -> float:
	return float(p.nval.get("a:" + q, 0.0)) if tem(p, q) else 0.0


## Liga o bônus em p. O mais forte ganha quando dois jogadores mandam o mesmo.
static func bem(p, q: String, x: float, dura: float) -> void:
	if not BENS.has(q):
		return
	p.nval["a:" + q] = maxf(clampf(x, 0.0, BENS[q]), valor(p, q))
	p.nbuf["a:" + q] = maxf(clampf(dura, 0.0, 60.0), float(p.nbuf.get("a:" + q, 0.0)))


static func forca(p) -> float:
	var x := 0.0
	for q in FORCA:
		x += valor(p, q)
	return x


static func ritmo(p) -> float:
	return 1.0 + valor(p, "sobrecarga")


## Outros jogadores do meu grupo por perto (de pé; com `caidos`, também os que esperam ajuda).
static func do_grupo(p, r := LONGE, caidos := false) -> Array:
	if str(p.grupo) == "":
		return []
	return p.get_tree().get_nodes_in_group("remote_players").filter(func(rp): return str(rp.grupo) == str(p.grupo) and (not rp.dead or (caidos and int(rp.caido) > 0)) \
		and Rules.gdist(p.global_position, rp.global_position) <= r)


static func _manda(p, rp, e: Dictionary) -> void:
	if NetSync.inst:
		e.merge({"t": "ally", "to": rp.uid, "de": p.display_name})
		NetSync.inst.send(e)


## Manda o bônus a quem é do grupo e está perto (sem ligar em mim).
static func espalha(p, q: String, x: float, dura: float, r := LONGE) -> void:
	for rp in do_grupo(p, r):
		_manda(p, rp, {"k": "bem", "q": q, "x": snappedf(x, 0.001), "d": snappedf(dura, 0.1)})


## Chegou de um amigo.
static func recebe(p, e: Dictionary) -> void:
	match str(e.get("k", "")):
		"bem":
			var q := str(e.get("q", ""))
			if BENS.has(q):
				if not tem(p, q):
					p._msg("%s de %s" % [NOMES[q], str(e.get("de", "amigo"))], Color(1.0, 0.85, 0.5))
				bem(p, q, float(e.get("x", 0.0)), float(e.get("d", 0.0)))
		"limpa":
			limpa(p)
		"dor":
			if tem(p, "seiva") and not p.dead:
				p.hp = maxf(1.0, p.hp - clampf(float(e.get("n", 0.0)), 0.0, p.max_hp * SEIVA_TETO))


static func limpa(p) -> void:
	p.debuffs.clear()


## O aliado do grupo na minha tela com a menor porcentagem de vida (null = ninguém ferido).
static func mais_ferido(p) -> Node2D:
	var tela: Rect2 = p.get_viewport_rect()
	var para: Transform2D = p.get_viewport().get_canvas_transform()
	var melhor: Node2D = null
	for rp in do_grupo(p, 60.0):
		if int(rp.hp_pct) >= 100 or not tela.has_point(para * rp.global_position):
			continue
		if melhor == null or rp.hp_pct < melhor.hp_pct:
			melhor = rp
	return melhor


# ------------------------------------------------------------ armadura e escudo de mana
static func vestir(p, qual: String) -> void:
	var fr: float = p.hp / maxf(1.0, p.max_hp)
	p.armadura = qual
	p._recalc()
	p.hp = p.max_hp * fr


## Dano que vai para a mana. Devolve o que sobra para a vida. `preco`: mana por ponto de dano.
static func na_mana(p, n: float, preco := 1.0) -> float:
	preco *= p.shield_preco
	var ab := minf(n, p.mp / preco)
	p.mp -= ab * preco
	p.shield_hp = p.mp
	CombatText.add(p.global_position + Vector2(0, -78), "mana -%d" % int(ab * preco), Color(0.45, 0.65, 1.0))
	if p.mp < 1.0:
		p._break_shield()
	return n - ab


## Seiva Compartilhada: os ligados dividem parte do golpe. Sozinho, as raízes seguram essa parte.
static func reparte(p, n: int) -> int:
	if not tem(p, "seiva") or n < 2:
		return n
	var parte := n * SEIVA_PARTE
	var l := do_grupo(p)
	for rp in l:
		_manda(p, rp, {"k": "dor", "n": snappedf(parte / (l.size() + 1), 0.1)})
	return maxi(1, n - int(parte * (l.size() / float(l.size() + 1) if not l.is_empty() else 0.5)))


## A cada quadro, no personagem desta máquina.
static func passa(p, delta: float) -> void:
	if tem(p, "seiva") and not p.dead and p.hp < p.max_hp:
		p.hp = minf(p.max_hp, p.hp + p.max_hp * valor(p, "seiva") * delta)


## Golpe prestes a cair num monstro: marca do trovão e crítico da Bênção de Guerra.
static func golpe(p, m, n: int, veneno: bool) -> int:
	if m.has_meta("trovao"):
		var c: Array = m.get_meta("trovao")
		if Time.get_ticks_msec() < int(c[0]):
			n = int(round(n * float(c[1])))
		else:
			m.remove_meta("trovao")
	if not veneno and tem(p, "guerra") and randf() < CRITICO:
		n *= 2
		CombatText.add(m.global_position + Vector2(0, -108), "crítico!", Color(1.0, 0.8, 0.25))
	return n


# ------------------------------------------------------------ lançar
static func lancar(p, id: String, s: Dictionary, aim: Vector2, pw: float, msg: Dictionary) -> bool:
	var g := float(maxi(1, p.spell_up(id)))
	var dura := float(s.get("dur", 10.0))
	var Fx = load("res://scripts/world/papeis_fx.gd")
	var pai: Node = p.get_parent()
	match str(s.get("ef", "")):
		"incand": _grupo(p, "incand", 0.10 + 0.02 * g, dura)
		"guerra": _grupo(p, "guerra", 0.08 + 0.02 * g, dura)
		"sobrecarga": _grupo(p, "sobrecarga", 0.25 + 0.05 * g, dura)
		"seiva": _grupo(p, "seiva", 0.01 + 0.004 * g, dura)
		"ruina": _grupo(p, "ruina", 1.0, dura)
		"fenix":
			_grupo(p, "fenix", 0.05 + 0.01 * g, dura)
			_repete(p, "fenix", dura, 2.0, func(): _mergulho(p, pw, s))
		"brasa":
			var onde: Vector2 = p.global_position
			var x := 0.15 + 0.03 * g
			_repete(p, "brasa", dura, 0.5, func():
				if Rules.gdist(p.global_position, onde) <= float(s.radius):
					bem(p, "brasa", x, 0.8)
				for rp in do_grupo(p, 60.0):
					if Rules.gdist(rp.global_position, onde) <= float(s.radius):
						_manda(p, rp, {"k": "bem", "q": "brasa", "x": x, "d": 1.2}))
		"chuva":
			var onde: Vector2 = p.global_position
			_repete(p, "chuva", dura, 1.0, func():
				if Rules.gdist(p.global_position, onde) <= float(s.radius):
					limpa(p)
					p._heal(Rules.roll(pw))
				for sm in p.summons.values():
					if is_instance_valid(sm) and Rules.gdist(sm.global_position, onde) <= float(s.radius):
						sm.heal(pw)
				for rp in do_grupo(p, 60.0):
					if Rules.gdist(rp.global_position, onde) <= float(s.radius):
						_manda(p, rp, {"k": "limpa"})
						_cura(p, rp, Rules.roll(pw)))
		"arvore":
			var onde: Vector2 = p.global_position
			_repete(p, "arvore", dura, 1.0, func():
				if Rules.gdist(p.global_position, onde) <= float(s.radius):
					p._heal(maxf(pw * 0.3, p.max_hp * 0.06))
				for sm in p.summons.values():
					if is_instance_valid(sm) and Rules.gdist(sm.global_position, onde) <= float(s.radius):
						sm.heal(sm.max_hp * 0.06)
				for rp in do_grupo(p, 60.0, true):
					if Rules.gdist(rp.global_position, onde) > float(s.radius):
						continue
					if int(rp.caido) > 0:
						_manda(p, rp, {"k": "renasc", "n": int(p.max_hp * 0.3)})
					else:
						_cura(p, rp, maxf(pw * 0.3, p.max_hp * 0.06)))
		"trovao":
			var alvo: Node2D = p.foe if p._alive_foe() else p._nearest_to(aim, 3.0, {})
			if alvo == null:
				alvo = p._nearest_to(p.global_position, float(s.range), {})
			if alvo == null or Rules.gdist(p.global_position, alvo.global_position) > float(s.range) + 0.5:
				p._msg("Nenhum alvo ao alcance")
				return false
			msg["ti"] = int(alvo.get("idx")) if alvo.get("idx") != null else -1
			msg["g"] = int(g)
			trovao(alvo, g, dura)
			Fx.mostra(pai, p, "trovao", dura, {"alvo": alvo})
			return true
		"provocar":
			var n := 0
			for m in p._monsters():
				if Rules.gdist(p.global_position, m.global_position) <= float(s.radius):
					m.efeito_necro("provocar", 5.0 + g, p)
					n += 1
			Fx.mostra(pai, p, "provocar", 1.2, {"raio": float(s.radius)})
			if n == 0:
				p._msg("Nenhum monstro por perto ouviu")
			return true
		_:
			return false
	Fx.mostra(pai, p, str(s.ef), dura, {"raio": float(s.get("radius", 0.0)), "grupo": do_grupo(p)})
	return true


static func trovao(m, g: float, dura: float) -> void:
	m.set_meta("trovao", [Time.get_ticks_msec() + int(dura * 1000.0), 1.10 + 0.02 * g])


static func _grupo(p, q: String, x: float, dura: float) -> void:
	bem(p, q, x, dura)
	espalha(p, q, x, dura)


static func _cura(p, rp, n: float) -> void:
	_manda(p, rp, {"k": "heal", "n": int(n)})
	Medidor.cura(int(n))


## Repete `fn` a cada `passo` segundos por `dura`. Lançar de novo troca a anterior; some se quem lançou morrer.
static func _repete(p, nome: String, dura: float, passo: float, fn: Callable) -> void:
	var chave := "rep_" + nome
	if p.has_meta(chave) and is_instance_valid(p.get_meta(chave)):
		p.get_meta(chave).queue_free()
	var t := Timer.new()
	t.wait_time = passo
	p.set_meta(chave, t)
	p.add_child(t)
	var falta := [int(round(dura / passo))]
	t.timeout.connect(func():
		falta[0] -= 1
		if falta[0] < 0 or p.dead:
			t.queue_free()
			return
		fn.call())
	t.start()


static func _mergulho(p, pw: float, s: Dictionary) -> void:
	var alvo: Node2D = p.foe if p._alive_foe() else null
	if alvo == null or Rules.gdist(p.global_position, alvo.global_position) > float(s.range) + 1.0 or Rules.is_safe(p.global_position):
		return
	load("res://scripts/world/papeis_fx.gd").mergulho(p.get_parent(), p, alvo, func():
		if is_instance_valid(alvo) and is_instance_valid(p) and not alvo.dead:
			alvo.take_damage(Rules.roll(pw, float(alvo.info.def)), p, false, ["fogo"]))


# ------------------------------------------------------------ automático
## Ajuda automática: liga o que falta em luta, cura e levanta quem precisa. Devolve true se lançou.
static func auto(p) -> bool:
	if p.photo_mode and "--teste-papeis" in OS.get_cmdline_user_args():
		return false
	var luta: bool = p._alive_foe()
	var ids: Array = {"arcanista": ["prim:renasc", "lava:3", "raio:3", "luz:5", "luz:2", "luz:3", "luz:4"], "druida": ["prim:escudo", "gelo:3", "terra:3"],
		"necromancer": ["necro:provocar"]}.get(str(p.vocacao) if str(p.vocacao) != "" else ("druida" if do_druida(p.classe) else "arcanista"), [])
	for id: String in ids:
		if not p.spell_unlocked(id) or p.recarga(id) > 0.0:
			continue
		var s := Spells.get_spell(id, p.classe)
		if p.mp < float(s.mana):
			continue
		var quer := false
		match str(s.ef):
			"trovao": quer = luta and not p.foe.has_meta("trovao")
			"brasa": quer = luta and not tem(p, "brasa") and p.velocity.length() < 5.0
			"seiva": quer = luta and not tem(p, "seiva") and (p.hp < p.max_hp * 0.8 or _feridos(p, 80) > 0)
			"chuva": quer = p.hp < p.max_hp * 0.6 or _feridos(p, 65) > 0
			"arvore": quer = p.hp < p.max_hp * 0.35 or _feridos(p, 40) > 1 or do_grupo(p, float(s.radius), true).any(func(q): return int(q.caido) > 0)
			"provocar": quer = luta and not do_grupo(p).is_empty() and p.foe.has_method("jogador_alvo") and p.foe.jogador_alvo() != p
			_: quer = luta and not tem(p, str(s.ef))
		if quer:
			p.cast_spell(id)
			if p.recarga(id) > 0.0:
				return true
	return false


static func _feridos(p, pct: int) -> int:
	return do_grupo(p).filter(func(q): return int(q.hp_pct) < pct).size()


# ------------------------------------------------------------ ícones (ferramentas/sprites3d/papeis_icones.py)
const ICONES := ["fogo:3", "natureza:3", "necro:armadura", "necro:provocar", "incand", "brasa", "guerra", "fenix", "lava:3", "raio:3", "ruina", "terra:3", "gelo:3", "arvore"]
static var _folha: Texture2D


static func icone(n: CanvasItem, r: Rect2, id: String, classe: String, cinza: bool) -> bool:
	var i := ICONES.find(id)
	if i < 0 and (id.begins_with("luz:") or id in ["prim:renasc", "prim:escudo"]):
		i = ICONES.find(str((DRUIDA if do_druida(classe) else ARCANISTA).get(id, {}).get("ef", "-")))
	if i < 0:
		return false
	if _folha == null:
		_folha = load("res://assets/vf/magia/papeis_icones.webp")
	n.draw_texture_rect_region(_folha, r, Rect2(i * 96, 0, 96, 96), Color(0.42, 0.42, 0.45) if cinza else Color.WHITE)
	return true
