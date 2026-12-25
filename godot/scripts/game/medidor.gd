class_name Medidor
extends RefCounted
## Dano e cura do personagem (e das invocações): por segundo nos últimos 5 s,
## média de dano no último minuto, o maior DPS já atingido em cada janela,
## e o maior golpe e a maior cura desde que entrou no mundo.

const JANELA := 5.0
const MINUTO := 60.0

static var maior_hit := 0
static var maior_cura := 0
static var max_dps := 0
static var max_minuto := 0
static var max_hps := 0
static var _dano: Array = []
static var _cura: Array = []
static var _frac := 0.0
static var detalhe := false       # só no teste de dano: soma por quem causou (lugar do código)
static var origem := {}


## O golpe é do jogador local, ou de uma invocação dele.
static func meu(by: Node) -> bool:
	if by == null or not is_instance_valid(by):
		return false
	if by.is_in_group("player"):
		return true
	var dono = by.get("owner_p")
	return dono != null and is_instance_valid(dono) and dono.is_in_group("player")


## aliado: o golpe veio de uma invocação, de um morto levantado ou de um chefe possuído.
static func dano(n: int, aliado := false) -> void:
	if n <= 0:
		return
	_dano.append([Time.get_ticks_msec(), n, aliado])
	if detalhe:
		var de := []
		for f in get_stack().slice(1):
			if not (str(f.source).contains("monster") or f.function in ["_bate", "avisa", "bruto"]) and de.size() < 2:
				de.append("%s:%d" % [str(f.source).get_file().get_basename(), f.line])
		var o: Array = origem.get_or_add(">".join(de), [0, 0.0, 0])
		o[0] += 1
		o[1] += float(n)
		o[2] = maxi(o[2], n)
	if n > maior_hit:
		maior_hit = n


## Um número de cura (magia, poção ou invocação). Conta também o que passou da vida cheia.
static func cura(n: int) -> void:
	if n <= 0:
		return
	_cura.append([Time.get_ticks_msec(), n])
	if n > maior_cura:
		maior_cura = n


## Bênção e outras curas contínuas: entram na cura por segundo, não no recorde de um golpe.
static func cura_continua(v: float) -> void:
	if v <= 0.0:
		return
	_frac += v
	var n := int(_frac)
	if n <= 0:
		return
	_frac -= float(n)
	_cura.append([Time.get_ticks_msec(), n])


static func dps() -> int:
	var n := _soma(_dano, JANELA, MINUTO)
	if n > max_dps:
		max_dps = n
	return n


## A parte do DPS de 5 s que veio dos aliados.
static func dps_aliados() -> int:
	return _soma(_dano, JANELA, MINUTO, true)


## Dano por segundo contando o minuto inteiro (o total dos últimos 60 s dividido por 60).
static func dps_minuto() -> int:
	var n := _soma(_dano, MINUTO, MINUTO)
	if n > max_minuto:
		max_minuto = n
	return n


static func hps() -> int:
	var n := _soma(_cura, JANELA, JANELA)
	if n > max_hps:
		max_hps = n
	return n


## `guardar` é quanto tempo a lista fica na memória. O dano guarda 1 minuto
## mesmo quando a conta pedida é a dos últimos 5 s.
static func _soma(lista: Array, janela: float, guardar: float, so_aliados := false) -> int:
	var agora := Time.get_ticks_msec()
	var corte := agora - int(janela * 1000.0)
	var guarda := agora - int(guardar * 1000.0)
	var soma := 0
	var vivos: Array = []
	for e in lista:
		var t := int(e[0])
		if t < guarda:
			continue
		vivos.append(e)
		if t >= corte and (not so_aliados or e[2]):
			soma += int(e[1])
	lista.clear()
	lista.append_array(vivos)
	return int(round(float(soma) / janela))


static func zerar() -> void:
	maior_hit = 0
	maior_cura = 0
	max_dps = 0
	max_minuto = 0
	max_hps = 0
	_dano.clear()
	_cura.clear()
	_frac = 0.0


## 12345 vira "12.345".
static func texto(n: int) -> String:
	var neg := n < 0
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3, 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if neg else "") + s + out


static func teste() -> bool:
	zerar()
	dano(100)
	dano(40)
	cura(25)
	cura_continua(0.4)
	cura_continua(0.7)
	var ok := maior_hit == 100 and maior_cura == 25
	ok = ok and dps() == int(round(140.0 / JANELA))
	ok = ok and hps() == int(round(26.0 / JANELA))
	ok = ok and dps_minuto() == int(round(140.0 / MINUTO))
	_dano.append([Time.get_ticks_msec() - 9000, 9999])
	ok = ok and dps() == int(round(140.0 / JANELA)) and maior_hit == 100
	ok = ok and dps_minuto() == int(round(10139.0 / MINUTO))
	_dano.append([Time.get_ticks_msec() - 70000, 5000])
	ok = ok and dps_minuto() == int(round(10139.0 / MINUTO))
	dano(0)
	cura(-3)
	ok = ok and maior_hit == 100 and maior_cura == 25
	ok = ok and texto(1234567) == "1.234.567" and texto(0) == "0"
	ok = ok and max_dps == int(round(140.0 / JANELA))
	ok = ok and max_hps == int(round(26.0 / JANELA))
	ok = ok and max_minuto == int(round(10139.0 / MINUTO))
	var pico5 := max_dps
	var pico60 := max_minuto
	for e in _dano:
		e[0] = Time.get_ticks_msec() - 80000
	ok = ok and dps() == 0 and dps_minuto() == 0 and max_dps == pico5 and max_minuto == pico60
	zerar()
	ok = ok and maior_hit == 0 and maior_cura == 0 and max_dps == 0 and max_minuto == 0 and max_hps == 0
	ok = ok and dps() == 0 and hps() == 0 and dps_minuto() == 0 and _frac == 0.0
	return ok
