extends RefCounted
## O que as magias do Necromancer mudam em cada golpe: Pacto de Sangue (mais dano e dano repartido), Correntes do Abismo (o golpe
## passa aos outros presos) e Cegueira (o primeiro golpe dói mais). Vale na máquina de quem lançou. monster_p3.gd e player_p6.gd
## chamam daqui; as magias estão em necro_golpes2.gd. Sem tipos do jogo aqui, para não criar dependência circular.

const PACTO_RITMO := 1.25          # invocações andam e batem mais rápido
const PACTO_REPARTE := 0.5         # do dano que o jogador levaria, dividido entre as invocações
static var _passando := false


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
	return PACTO_RITMO if p != null and p.pacto_t > 0.0 else 1.0


## Golpe de verdade (não o que veio da rede) prestes a cair em m. Devolve o dano com os bônus.
static func golpe(m, n: int, by, veneno: bool) -> int:
	if _passando:
		return n
	var p = jogador(by)
	if p == null:
		return n
	if p.pacto_t > 0.0:
		n = int(round(n * (1.0 + p.pacto_x)))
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
