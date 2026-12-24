extends RefCounted
## Fases dos chefes (vida) e o círculo de aviso no chão.
## Sem class_name: quem usa faz preload. O dano do estouro só roda no jogo
## que hospeda os monstros; o convidado recebe o mesmo desenho pela rede.

const BossMagia := preload("res://scripts/game/boss_magia.gd")
const LIMIAR_2 := 66
const LIMIAR_3 := 33
const ESPERA_2 := 7.0
const ESPERA_3 := 6.0
const AVISO := 1.2
const RAIO := 1.45
const PRIMEIRO := 0.45


static func pct(hp: float, max_hp: float) -> int:
	return clampi(int(round(100.0 * hp / maxf(max_hp, 1.0))), 0, 100)


## 1 = 100% a 66%, 2 = abaixo de 66%, 3 = abaixo de 33%. O percentual é o mesmo
## que a rede manda (vida inteira de 0 a 100), então os dois lados concordam.
static func fase_de(hp: float, max_hp: float) -> int:
	var p := pct(hp, max_hp)
	if p < LIMIAR_3:
		return 3
	if p < LIMIAR_2:
		return 2
	return 1


static func cor_de(el: String) -> Color:
	if el != "" and Spellbook.ELEMENTS.has(el):
		var d: Dictionary = Spellbook.ELEMENTS[el]
		return d.cor
	return Color(0.9, 0.12, 0.1)


## Mais de 1 = anda mais rápido.
static func mult_andar(fase: int) -> float:
	if fase >= 3:
		return 1.32
	if fase >= 2:
		return 1.2
	return 1.0


## Menos de 1 = o golpe normal sai mais cedo.
static func mult_golpe(fase: int) -> float:
	if fase >= 3:
		return 0.7
	if fase >= 2:
		return 0.82
	return 1.0


static func eh_chefe(m) -> bool:
	return m != null and is_instance_valid(m) and m.boss and not m.reserva and not bool(m.info.get("dummy", false))


static func atualizar(m) -> void:
	if not eh_chefe(m) or m.dead:
		return
	if pct(m.hp, m.max_hp) >= 100:
		if m.fase != 1 or m._ajudantes_chamados:
			reiniciar(m)
		return
	var nova := fase_de(m.hp, m.max_hp)
	var antes: int = m.fase
	if nova == antes:
		return
	m.fase = nova
	m._fase_vista = nova
	if nova >= 2 and antes < 2:
		_anunciar(m, 2)
		m._fase_cd = PRIMEIRO
	if nova >= 3 and antes < 3:
		_anunciar(m, 3)
		m._fase_cd = PRIMEIRO
		chamar(m)


static func tick(m, delta: float) -> void:
	atualizar(m)
	if not eh_chefe(m) or m.dead or m.fase < 2:
		return
	if m.foe == null or not is_instance_valid(m.foe) or bool(m.foe.get("dead")):
		return
	m._fase_cd -= delta
	if m._fase_cd > 0.0:
		return
	m._fase_cd = ESPERA_3 if m.fase >= 3 else ESPERA_2
	soltar(m)


## Vida cheia, morte ou reaparecimento: fase 1 e os ajudantes somem.
static func reiniciar(m) -> void:
	if m == null or not is_instance_valid(m):
		return
	m.fase = 1
	m._fase_vista = 1
	m._fase_cd = 0.0
	m.golpe_estado = {}
	m._ajudantes_chamados = false
	for h in m.reservas:
		guardar(h)


## Convidado: a fase segue a vida que chegou do anfitrião (só o aviso na tela).
static func espelhar(m) -> void:
	if not eh_chefe(m):
		return
	if m.dead or pct(m.hp, m.max_hp) >= 100:
		m.fase = 1
		m._fase_vista = 1
		if m.dead or pct(m.hp, m.max_hp) >= 100:
			m._ajudantes_chamados = false
		return
	var nova := fase_de(m.hp, m.max_hp)
	if nova >= 2 and m._fase_vista < 2:
		_anunciar(m, 2)
	if nova >= 3 and m._fase_vista < 3:
		_anunciar(m, 3)
	m.fase = nova
	m._fase_vista = nova


static func _anunciar(m, fase: int) -> void:
	var nome := str(m.display_name)
	var txt := "%s ficou furioso!" % nome if fase < 3 else "%s chama reforços!" % nome
	var cor := cor_de(str(m.info.get("el", "")))
	CombatText.add(m.global_position + Vector2(0, -110.0 * float(m.info.get("scale", 1.0))), txt, cor.lightened(0.2), true)


static func chamar(m) -> void:
	if m._ajudantes_chamados:
		return
	m._ajudantes_chamados = true
	var qtd := 2 + (int(m.idx) % 2)
	var n := 0
	for h in m.reservas:
		if n >= qtd:
			break
		if not is_instance_valid(h):
			continue
		_acordar(m, h, n, qtd)
		n += 1


static func _acordar(chefe, h, i: int, qtd: int) -> void:
	var ang := TAU * (float(i) + 0.5) / float(maxi(qtd, 1))
	var base: Vector2 = chefe.global_position
	var gp := Iso.to_grid(base) + Vector2(cos(ang), sin(ang)) * 1.7
	var pos := Iso.to_screen(gp)
	if Actor.walkable.is_valid() and not Actor.walkable.call(pos):
		pos = h.home
	h.global_position = pos
	h.home = pos
	h.velocity = Vector2.ZERO
	h.reserva_ativa = true
	h.dead = false
	h.hp = h.max_hp
	h.foe = chefe.foe
	h.visible = true
	h._revive_visual()


static func guardar(h) -> void:
	if h == null or not is_instance_valid(h):
		return
	h.reserva_ativa = false
	h.foe = null
	h.dead = true
	h.hp = 0.0
	h.velocity = Vector2.ZERO
	h.visible = false
	h._death_t = 0.0
	if h._col:
		h._col.set_deferred("disabled", true)


static func soltar(m) -> void:
	if m.foe == null or not is_instance_valid(m.foe):
		return
	var pai: Node = m.get_parent()
	if pai == null:
		return
	var alvo: Vector2 = m.foe.global_position
	var pontos: Array = [alvo]
	if m.fase >= 3:
		var g := Iso.to_grid(alvo)
		pontos.append(Iso.to_screen(g + Vector2(2.0, 0.15)))
		pontos.append(Iso.to_screen(g + Vector2(-1.05, 1.7)))
	var el := str(m.info.get("el", ""))
	if float(m._busy) <= 0.0 and m.has_method("play_action"):
		m.play_action("attack", 0.35)
	for p in pontos:
		var q: Vector2 = p
		por(pai, q, el, m, false)
	if m is Monster:
		avisar_rede(pontos, el, RAIO, AVISO, Color(0, 0, 0, 0), str(m.mtype))


## Desenho que o convidado recebe. Não fere ninguém: o dano já foi no anfitrião.
static func avisos_rede(world: Node, e: Dictionary) -> void:
	if world == null:
		return
	var xs: Array = e.get("x", [])
	var ys: Array = e.get("y", [])
	var el := str(e.get("el", ""))
	var n := mini(mini(xs.size(), ys.size()), 24)
	var raio := clampf(float(e.get("r", RAIO)), 0.3, 6.0)
	var dur := clampf(float(e.get("d", AVISO)), 0.2, 4.0)
	var cor := Color.from_string(str(e.get("c", "")), Color(0, 0, 0, 0))
	for i in n:
		var x: float = float(xs[i])
		var y: float = float(ys[i])
		por(world, Vector2(x, y), el, null, true, raio, dur, cor, {"chefe": str(e.get("m", ""))})


## Círculo de aviso com tamanho, tempo, cor e efeito próprios (golpes dos chefes).
static func por(pai: Node, pos: Vector2, el: String, dono, so_visual: bool, raio := RAIO, dur := AVISO, cor := Color(0, 0, 0, 0), sk: Dictionary = {}) -> void:
	var n := Aviso.new()
	n.raio = raio
	n.dur = dur
	n.cor = cor if cor.a > 0.0 else cor_de(el)
	var de_aliado = dono.get("cor_aviso") if dono != null else null
	if de_aliado is Color:
		n.cor = de_aliado      # golpe de chefe dominado: violeta, não é perigo para o jogador
	n.sk = sk
	n.el = el
	n.dono = dono
	n.so_visual = so_visual
	pai.add_child(n)
	n.global_position = pos


static func avisar_rede(pontos: Array, el: String, raio := RAIO, dur := AVISO, cor := Color(0, 0, 0, 0), chefe := "") -> void:
	var net := NetSync.inst
	if net == null or not net.enabled or not net.is_host or not net.net_ready:
		return
	var xs: Array = []
	var ys: Array = []
	for p in pontos:
		var q: Vector2 = p
		xs.append(snappedf(q.x, 0.1))
		ys.append(snappedf(q.y, 0.1))
	var msg := {"t": "bao", "x": xs, "y": ys, "el": el, "r": raio, "d": dur}
	if cor.a > 0.0:
		msg["c"] = cor.to_html()
	if chefe != "":
		msg["m"] = chefe
	for id in net.remotes:
		net.send_to(str(id), msg)


## Elipse isométrica no chão. Estoura e fere quem ainda estiver dentro.
class Aviso:
	extends Node2D
	var dono: Node2D
	var raio := 1.45
	var dur := 1.2
	var cor := Color(0.9, 0.12, 0.1)
	var el := ""
	var so_visual := false
	var sk: Dictionary = {}
	var _t := 0.0
	var _feito := false

	func _ready() -> void:
		add_to_group("aviso_chefe")
		z_index = -4
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t < dur or _feito:
			return
		_feito = true
		estourar()
		queue_free()

	func estourar() -> void:
		var pai := get_parent()
		var tema := el if el in ["fogo", "lava", "agua", "gelo", "vento", "terra", "natureza", "raio"] else "fogo"
		var chefe := str(sk.get("chefe", ""))
		if dono != null and is_instance_valid(dono):
			chefe = str(dono.mtype)
		if pai != null:
			if BossMagia.tem(chefe):
				# um estouro grande desenha a marca no chão; os de um anel saem leves
				BossMagia.explodir(pai, global_position, raio * 0.8, chefe, raio < 1.3)
			else:
				SpellArt.impact(pai, global_position, tema, true)
		if pai != null and raio >= 1.2:
			AnimeArt.area(pai, global_position, raio * 90.5, tema, 1)  # o golpe no visual das magias (o aviso no chão vem antes)
		if so_visual or dono == null or not is_instance_valid(dono) or dono.dead:
			return
		if dono.has_method("_atingir_aviso"):
			dono._atingir_aviso(global_position, raio, sk)

	func _elipse(dist: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		var c := Iso.to_grid(global_position)
		for i in 24:
			var ang := TAU * float(i) / 24.0
			pts.append(Iso.to_screen(c + Vector2(cos(ang), sin(ang)) * dist) - global_position)
		return pts

	func _draw() -> void:
		var k := clampf(_t / maxf(dur, 0.01), 0.0, 1.0)
		var a := 0.55 + 0.45 * clampf(_t / 0.12, 0.0, 1.0)
		var cheio := _elipse(raio * (0.42 + 0.58 * k))
		ElemArt.poly(self, cheio, Color(cor, (0.18 + 0.34 * k) * a))
		var borda := _elipse(raio)
		borda.append(borda[0])
		ElemArt.polyline(self, borda, Color(cor.lightened(0.22), 0.92 * a), 2.4)
		var interno := _elipse(maxf(0.12, raio * (1.0 - k)))
		interno.append(interno[0])
		ElemArt.polyline(self, interno, Color(Color.WHITE, 0.5 * a * (1.0 - k * 0.7)), 1.5)
