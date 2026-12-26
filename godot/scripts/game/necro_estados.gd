extends RefCounted
## O que as magias do Necromancer mudam em cada golpe: Pacto de Sangue (mais dano e dano repartido), Correntes do Abismo (o golpe
## passa aos outros presos) e Cegueira (o primeiro golpe dói mais). Vale na máquina de quem lançou. monster_p3.gd e player_p6.gd
## chamam daqui; as magias estão em necro_golpes2.gd. Sem tipos do jogo aqui, para não criar dependência circular.

const PACTO_RITMO := 1.25          # invocações andam e batem mais rápido
const PACTO_REPARTE := 0.5         # do dano que o jogador levaria, dividido entre as invocações
const MANTO_ROUBO := 0.10           # do dano, limitado a uma parte da vida máxima por meio segundo
const MANTO_TETO := 0.05
const MURALHA_BARRA := 0.40        # do dano que chegaria a quem está dentro
const NOITE_X := 2.0               # Noite Eterna: o grupo bate em dobro
const FORCA_TETO := 3.5            # o grupo não passa disto, por mais bônus que juntem (medido contra o chefe final)
const GRUPO_X := 1.8               # as invocações ficam mais fortes do nível 72 ao 252, até este tanto
const PODRE_ABRE := 1.35           # quem apodrece perde a defesa: tudo dói mais
const Papeis := preload("res://scripts/game/papeis.gd")
static var _passando := false
static var _equip := {}            # jogador -> [até quando vale, multiplicador]
static var _sede := {}             # jogador -> [vida roubada, lugar de quem apanhou, tempo]


## O jogador por trás de quem bateu (ele mesmo, a invocação dele ou a alma que segue a invocação).
static func jogador(quem):
	for i in 4:
		if quem == null or not is_instance_valid(quem):
			return null
		if quem.get("pacto_t") != null:
			return quem
		quem = quem.get("owner_p")
	return null


static func ritmo(quem) -> float:
	var p = jogador(quem)
	if p == null:
		return 1.0
	var x := (PACTO_RITMO if p.pacto_t > 0.0 else 1.0) * Papeis.ritmo(p)
	if quem != p and float(p.nbuf.get("trono", 0.0)) > 0.0:      # do trono, o rei manda sem descanso
		x *= float(p.nval.get("trono", TRONO_RITMO))
	return x


## Golpe de verdade (não o que veio da rede) prestes a cair em m. Devolve o dano com os bônus.
static func golpe(m, n: int, by, veneno: bool) -> int:
	if _passando:
		return n
	var p = jogador(by)
	if p == null:
		return n
	if p.pacto_t > 0.0 or not p.nbuf.is_empty():
		n = int(round(n * forca(p)))
	if by != p:
		n = int(round(n * equip(p) * lerpf(1.0, GRUPO_X, clampf((p.level - 72) / 180.0, 0.0, 1.0))))
	if by != p and not veneno and m.has_meta("marca"):
		n = _marcado(p, m, n)
	n = Papeis.golpe(p, m, n, veneno)
	if podre(m):
		n = int(round(n * float(m.get_meta("podre")[1])))
	if m.has_meta("hemo") and is_instance_valid(m.get_meta("hemo")):
		m.get_meta("hemo").junta(n)
	if by != p and not veneno and float(p.nbuf.get("exercito", 0.0)) > 0.0 and p.has_meta("exercito") and is_instance_valid(p.get_meta("exercito")):
		p.get_meta("exercito").bate(m, int(n * float(p.nval.get("exercito", 0.0))))
	if float(p.nbuf.get("manto", 0.0)) > 0.0:
		var se: Array = _sede.get_or_add(p.get_instance_id(), [0.0, Vector2.ZERO, 0.0])
		se[0] += n * MANTO_ROUBO
		se[1] = m.global_position
	if by == p and not veneno and m.has_meta("cego_golpe"):
		var c: Array = m.get_meta("cego_golpe")
		m.remove_meta("cego_golpe")
		if Time.get_ticks_msec() < int(c[1]):
			n = int(round(n * float(c[0])))
			load("res://scripts/world/necro_magias2_fx.gd").golpe_cego(m)
	if m.has_meta("elo"):
		var cena = m.get_meta("elo")
		if not is_instance_valid(cena):
			m.remove_meta("elo")
		else:
			var parte := maxi(1, int(round(n * float(cena.get_meta("parte", 0.25)))))
			_passando = true
			for o in cena.presos():
				if o != m and is_instance_valid(o) and not o.dead:
					o.take_damage(parte, by)
			_passando = false
			cena.pulsar(m)
	return n


## Quanto o grupo inteiro bate a mais agora (1 = nada).
static func forca(p) -> float:
	var x := 1.0 + Papeis.forca(p)
	if p.pacto_t > 0.0:
		x += p.pacto_x
	for nome in ["manto", "fome", "banquete", "lua", "avatar", "coracao"]:
		if float(p.nbuf.get(nome, 0.0)) > 0.0:
			x += float(p.nval.get(nome, 0.0))
	return minf(FORCA_TETO, x * (NOITE_X if noite(p) else 1.0))


## O equipamento do Necromancer vale também para as invocações, na mesma conta das magias dele (player_p2.gd, spell_power).
static func equip(p) -> float:
	if str(p.get("vocacao")) != "necromancer":
		return 1.0
	var c: Array = _equip.get(p.get_instance_id(), [0, 1.0])      # refaz a conta uma vez por segundo, não a cada golpe
	if Time.get_ticks_msec() >= int(c[0]):
		var g: Dictionary = p.gear()
		c = [Time.get_ticks_msec() + 1000, 1.0 + (float(g.get("magia", 0)) + float(g.get("fogo", 0))) / 100.0]
		_equip[p.get_instance_id()] = c
	return float(c[1]) * p.gm_dano


static func noite(p) -> bool:
	return float(p.nbuf.get("noite", 0.0)) > 0.0


static func podre(m) -> bool:
	return m.has_meta("podre") and Time.get_ticks_msec() < int(m.get_meta("podre")[0])


## Na Noite Eterna as magias de ataque saem outra vez, mais fracas. Ficam de fora as que marcam um alvo só: repetidas, apagariam a primeira.
static func repete(p, id: String, s: Dictionary) -> bool:
	return noite(p) and Spells.is_attack(s) and not id in ["necro:marca", "necro:hemorragia", "necro:podridao", "necro:correntes", "necro:cegueira", "necro:costelas", "necro:corvos", "necro:praga"]


## Dano já medido, que não passa de novo pelos bônus (o estouro da Hemorragia).
static func bruto(m, n: int, by) -> void:
	var antes := _passando
	_passando = true
	m.take_damage(n, by)
	_passando = antes


## Marca Rubra: as invocações do dono da marca batem o dobro no condenado.
static func _marcado(p, m, n: int) -> int:
	var cena = m.get_meta("marca")
	if not is_instance_valid(cena):
		m.remove_meta("marca")
		return n
	if cena.dono != p:
		return n
	cena.golpe()
	return n * 2


## Conta o tempo dos bônus e entrega a vida roubada pelo Manto da Noite.
static func passa(p, delta: float) -> void:
	for k in p.nbuf.keys():
		p.nbuf[k] = float(p.nbuf[k]) - delta
		if p.nbuf[k] <= 0.0:
			p.nbuf.erase(k)
	var se: Array = _sede.get(p.get_instance_id(), [])
	if se.is_empty():
		return
	se[2] += delta
	if se[2] < 0.5:
		return
	_sede.erase(p.get_instance_id())
	if se[0] < 1.0 or p.dead:
		return
	if p.hp < p.max_hp:
		p._heal(minf(se[0], p.max_hp * MANTO_TETO))
		if p.has_meta("manto") and is_instance_valid(p.get_meta("manto")):
			p.get_meta("manto").bebe(se[1])
	for a in load("res://scripts/game/necro_golpes.gd").exercito(p):
		a.hp = minf(a.max_hp, a.hp + minf(se[0], a.max_hp * MANTO_TETO))


const AVATAR_BARRA := 0.5
const TRONO_BARRA := 0.5
const TRONO_RITMO := 3.0            # as invocações agem três vezes mais rápido


## O Avatar da Morte barra metade do dano e não morre enquanto durar. Muralha de Ossos: quem está dentro do anel (o jogador e as invocações dele) apanha menos.
static func protege(quem, n: int) -> int:
	var p = jogador(quem)
	if p != null and p == quem and float(p.nbuf.get("avatar", 0.0)) > 0.0:
		n = clampi(int(round(n * (1.0 - AVATAR_BARRA))), 0, maxi(0, int(p.hp) - 1))
		if n <= 0:
			return 0
	if p != null and p == quem and float(p.nbuf.get("trono", 0.0)) > 0.0:
		n = maxi(1, int(round(n * (1.0 - TRONO_BARRA))))
	if p == null or float(p.nbuf.get("muralha", 0.0)) <= 0.0 or Rules.gdist(p.global_position, quem.global_position) > float(p.nval.get("muralha", 0.0)) + 0.6:
		return n
	if p.has_meta("muralha") and is_instance_valid(p.get_meta("muralha")):
		p.get_meta("muralha").golpe(quem.last_attacker.global_position if quem != p and is_instance_valid(quem.get("last_attacker")) else quem.global_position + Vector2(randf_range(-9, 9), randf_range(-9, 9)))
	return maxi(1, int(round(n * (1.0 - MURALHA_BARRA))))


## Um monstro morreu nesta máquina: avisa a Fome das Trevas de cada jogador daqui.
static func morreu(m) -> void:
	for p in m.get_tree().get_nodes_in_group("player"):
		if p.get("nbuf") != null and not p.nbuf.is_empty():
			load("res://scripts/game/necro_golpes3.gd").morreu(p, m)


## Metade do dano vai para as invocações, por igual; elas nunca morrem por isso. Devolve o que sobra para o jogador.
static func repartir(p, n: int) -> int:
	if p.pacto_t <= 0.0 or n < 2:
		return n
	var l: Array = load("res://scripts/game/necro_golpes.gd").exercito(p)
	if l.is_empty():
		return n
	var parte := n * PACTO_REPARTE
	for a in l:
		a.hp = maxf(1.0, a.hp - parte / l.size())
	var cena = p.get_meta("pacto") if p.has_meta("pacto") else null
	if is_instance_valid(cena):
		cena.golpe()
	return maxi(1, n - int(parte))
