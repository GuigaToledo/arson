extends RefCounted
## A assinatura visual de cada chefe: o formato e as cores das explosões, ondas e estouros dele.
## Só desenho (o dano continua em monster_p2 / boss_phases). Sem class_name: quem usa faz preload.

const SpellArt := preload("res://scripts/world/spell_art.gd")

## Muitos efeitos ao mesmo tempo (anéis de avisos) não somam: acima disto o novo não é desenhado.
const MAXIMO := 16

## chefe -> [forma, cor principal, cor de destaque]
const ESTILOS := {
	"rei_goblin": ["bombas", "ff8c22", "ffe27a"], "zugra_xama": ["almas", "ff9a3c", "ffe9a0"],
	"slime_rei": ["gosma", "63e04a", "d6ff9a"],
	"golem_ancestral": ["rocha", "a8865a", "58e0d0"], "dragao_pedra": ["rocha", "8d8478", "e8c478"],
	"colosso_da_memoria": ["rocha", "8a7aa6", "d2b8ff"], "gorr_ogro": ["rocha", "8c6a48", "d9b27a"],
	"brontar_gigante": ["rocha", "9a8f80", "ffd27a"], "polifemo": ["rocha", "a57b52", "ff5522"],
	"ogro_de_gelo_negro": ["gelo", "3c5a86", "9ad0ff"],
	"lich_mortecinza": ["almas", "8a45d8", "8dffb0"], "lamento_coroado": ["almas", "5a7ad8", "e6d27a"],
	"morwen_das_trevas": ["almas", "7a2a6e", "ff6ad0"],
	"capitao_korvo": ["sombra", "6b5a86", "c9a8ff"], "malakar_caido": ["sombra", "4a1c58", "ff3355"],
	"senhor_das_sombras": ["sombra", "301048", "b060ff"], "lamina_sem_rosto": ["sombra", "3a3a48", "e8e8f2"],
	"chefe_orc": ["laminas", "d86a22", "ffd9a0"], "lorde_orc": ["laminas", "e02a12", "ffb060"],
	"capitao_grumak": ["laminas", "7a9a3a", "e6ffb0"], "carrasco_etereo": ["laminas", "48c8c0", "e8ffff"],
	"guardiao_labirinto": ["laminas", "b08a3a", "fff0b0"], "minotauro_do_caos": ["laminas", "b83a86", "ffd0f0"],
	"guardiao_do_eco": ["laminas", "4a8ae0", "d0e8ff"],
	"matriarca_uivante": ["lua", "9ac4ff", "ffffff"], "fenrir_sombrio": ["lua", "7a5ad8", "ff4444"],
	"matriarca_ressonante": ["lua", "62d8c8", "e8fff8"], "lobo_da_entropia": ["lua", "d85a9a", "ffe0f0"],
	"rainha_aracnidea": ["acido", "b8c0a8", "ffffff"], "rainha_ankheg": ["acido", "a8d82a", "f2ff9a"],
	"dragao_verde": ["acido", "46c83a", "c8ff6a"],
	"morwen_carmesim": ["espinhos", "3f8a2c", "e0304a"],
	"dragao_rubro": ["meteoro", "ff4a1a", "ffd060"], "dragao_obsidiana": ["meteoro", "7a2a8a", "ff7a2a"],
	"ignarion": ["meteoro", "ff2a08", "ffee80"], "dragao_anciao": ["meteoro", "e8b020", "fff6c0"],
	"eco_primordial": ["meteoro", "28c8e8", "e0ffff"],
	"dragao_vendaval": ["raio", "5ab0ff", "f0fbff"],
	"dragao_glacial": ["gelo", "56b8ff", "eaffff"], "skoll_inverno": ["gelo", "8ab0ff", "ffffff"],
	"hrimnir_geleira": ["gelo", "3ad0e0", "e0ffff"], "jotun_picos": ["gelo", "7896d8", "f0f4ff"],
	"tita_do_gelo_eterno": ["gelo", "2a7ae0", "bfe8ff"], "senhor_da_nevasca": ["gelo", "a8c8e8", "ffffff"],
	"gigante_da_geleira": ["gelo", "4ae0c0", "e8fff8"], "serpe_do_inverno": ["gelo", "7a6ae8", "dcd8ff"],
	"azghul_caldeira": ["demonio", "ff3a10", "ffb030"], "vorash_arauto": ["demonio", "c01858", "ff8a60"],
	"arauto_sanguineo": ["demonio", "d00818", "ff6a6a"],
	"colosso_magma": ["magma", "ff5a08", "ffd040"], "forjador_das_erupcoes": ["magma", "ff8a10", "fff090"],
	"colosso_prismatico": ["cristal", "4ad8ff", "ff8ae8"], "rainha_cristalina": ["cristal", "b07aff", "e8ffff"],
	"relojoeiro_partido": ["relogio", "c89a3a", "fff0c0"], "vigia_dos_segundos": ["relogio", "5ac8a8", "e0fff0"],
	"guardiao_temporal": ["relogio", "6a8aff", "ffe08a"],
	"avatar_do_caos": ["caos", "ff3a8a", "40ffd0"], "omega_o_fim": ["caos", "e8e0ff", "ff2a3a"],
}

static var _vivos := 0


static func tem(mtype: String) -> bool:
	return ESTILOS.has(mtype)


## Explosão do chefe em `pos`, com raio em tiles. `leve` = um dos muitos estouros de um anel.
static func explodir(pai: Node, pos: Vector2, raio: float, mtype: String, leve := false) -> void:
	if pai == null or not ESTILOS.has(mtype) or _vivos >= MAXIMO:
		return
	var e: Array = ESTILOS[mtype]
	var forma := str(e[0])
	var d := {"r": clampf(48.0 * raio, 30.0, 170.0), "c": Color(str(e[1])), "h": Color(str(e[2])),
		"n": 5 if leve else clampi(int(6.0 + raio * 4.0), 7, 18), "p": []}
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 24:  # sorteios fixos do efeito: ângulo, distância, atraso, variação
		d.p.append([TAU * (i + rng.randf() * 0.8) / maf(d.n), sqrt(rng.randf()), rng.randf() * 0.3, rng.randf()])
	var vida := 0.85 if leve else 1.25
	var chao := func(n, k: float): _chao(n, k, forma, d)
	var ar := func(n, k: float): _ar(n, k, forma, d)
	var aditivo := forma in ["raio", "lua", "relogio", "caos"]
	_vivos += 1
	var no = SpellArt.fx(pai, pos, vida, ar, aditivo)
	no.tree_exited.connect(func(): _vivos -= 1)
	if not leve:
		SpellArt.fx(pai, pos, vida * 1.5, chao, false, -1)


static func maf(n: int) -> float:
	return float(maxi(1, n))


static func _elipse(r: float, n := 26, fase := 0.0, ondas := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n + fase
		var rr := r * (1.0 + ondas * sin(a * 5.0 + fase * 3.0))
		pts.append(Vector2(cos(a) * rr, sin(a) * rr * 0.5))
	return pts


static func _borda(n: CanvasItem, pts: PackedVector2Array, cor: Color, larg: float) -> void:
	var f := pts.duplicate()
	f.append(f[0])
	n.draw_polyline(f, cor, larg)


static func _poli(n: CanvasItem, pts: Array, cor: Color) -> void:
	var v := PackedVector2Array(pts)
	if not Geometry2D.triangulate_polygon(v).is_empty():
		n.draw_colored_polygon(v, cor)


static func _ponto(q: Array, r: float) -> Vector2:
	return Vector2(cos(q[0]), sin(q[0]) * 0.5) * r * float(q[1])


## Ponta que sai do chão (gelo, rocha, cristal): face clara, face escura e fio de luz.
static func _estaca(n: CanvasItem, p: Vector2, alt: float, larg: float, cor: Color, luz: Color, torto: float, a: float) -> void:
	var topo := p + Vector2(torto, -alt)
	var meio := p + Vector2(0, larg * 0.35)
	_poli(n, [p + Vector2(-larg, 0), topo, meio], Color(cor.lerp(luz, 0.35), a))
	_poli(n, [meio, topo, p + Vector2(larg, 0)], Color(cor.darkened(0.4), a))
	n.draw_line(meio, topo, Color(luz, a * 0.9), 1.4)


## Marca no chão, atrás dos personagens.
static func _chao(n: CanvasItem, k: float, forma: String, d: Dictionary) -> void:
	var r: float = d.r
	var c: Color = d.c
	var h: Color = d.h
	var a := clampf((1.0 - k) * 2.0, 0.0, 1.0) * clampf(k * 8.0, 0.0, 1.0)
	var abre := 1.0 - pow(1.0 - minf(1.0, k * 4.0), 3.0)
	match forma:
		"gosma", "acido", "sombra", "magma":
			var base := c.darkened(0.55) if forma != "acido" else c.darkened(0.3)
			n.draw_colored_polygon(_elipse(r * abre, 30, 0.4, 0.09), Color(base, 0.62 * a))
			n.draw_colored_polygon(_elipse(r * 0.66 * abre, 30, 1.9, 0.12), Color(c, (0.55 if forma == "magma" else 0.3) * a))
			_borda(n, _elipse(r * abre, 30, 0.4, 0.09), Color(h, 0.6 * a), 2.0)
		"gelo", "cristal":
			n.draw_colored_polygon(_elipse(r * abre), Color(h, 0.2 * a))
			for i in 9:
				var v := Vector2.from_angle(TAU * i / 9.0 + 0.3) * r * abre
				n.draw_line(v * 0.15 * Vector2(1, 0.5), v * Vector2(1, 0.5), Color(h, 0.55 * a), 1.3)
		"rocha", "laminas", "meteoro", "bombas":
			n.draw_colored_polygon(_elipse(r * 0.75 * abre, 24, 1.0, 0.14), Color(0.07, 0.05, 0.04, 0.5 * a))
			for q: Array in (d.p as Array).slice(0, 9):
				var meio := Vector2(cos(q[0]), sin(q[0]) * 0.5) * r * 0.5 * abre + Vector2(q[3] - 0.5, 0) * 16.0
				var fim := Vector2(cos(q[0]), sin(q[0]) * 0.5) * r * abre * (0.75 + 0.4 * float(q[1]))
				n.draw_polyline(PackedVector2Array([Vector2.ZERO, meio, fim]), Color(c.darkened(0.55), 0.8 * a), 3.0)
		"demonio":
			var pts := PackedVector2Array()
			for i in 6:
				var ang := TAU * (i * 2 % 5) / 5.0 + k * 1.2 - PI / 2.0
				pts.append(Vector2(cos(ang), sin(ang) * 0.5) * r * abre)
			n.draw_colored_polygon(_elipse(r * abre), Color(0.08, 0.0, 0.0, 0.4 * a))
			n.draw_polyline(pts, Color(c, a), 3.0)
			_borda(n, _elipse(r * abre), Color(h, 0.8 * a), 2.5)
			_borda(n, _elipse(r * 1.12 * abre), Color(c, 0.55 * a), 1.5)
		"espinhos", "almas", "raio", "lua", "relogio", "caos":
			n.draw_colored_polygon(_elipse(r * abre), Color(c.darkened(0.6), 0.34 * a))
			_borda(n, _elipse(r * abre), Color(c, 0.6 * a), 2.0)


## O que acontece no ar, na frente dos personagens.
static func _ar(n, k: float, forma: String, d: Dictionary) -> void:
	var r: float = d.r
	var c: Color = d.c
	var h: Color = d.h
	var q: Array = d.p
	var num: int = d.n
	var fim := clampf((1.0 - k) * 2.6, 0.0, 1.0)
	match forma:
		"meteoro":
			for i in num:
				var t: float = clampf((k - float(q[i][2]) * 0.9) / 0.34, 0.0, 1.0)
				var alvo := _ponto(q[i], r)
				if t > 0.0 and t < 1.0:
					var p: Vector2 = alvo + Vector2(90, -250) * (1.0 - t)
					n.draw_line(p + Vector2(34, -95), p, Color(c, 0.35), 9.0)
					n.draw_line(p + Vector2(20, -55), p, Color(h, 0.75), 5.0)
					n.draw_circle(p, 6.0 + 4.0 * float(q[i][3]), c.darkened(0.45))
					n.draw_circle(p + Vector2(-2, 2), 3.5, h)
				elif t >= 1.0:
					var u := clampf((k - float(q[i][2]) * 0.9 - 0.34) / 0.3, 0.0, 1.0)
					if u < 1.0:
						n.draw_colored_polygon(_elipse(10.0 + 30.0 * u, 14), Color(c, 0.6 * (1.0 - u)))
						n.draw_circle(alvo + Vector2(0, -8 - 18 * u), 10.0 * (1.0 - u), Color(h, 1.0 - u))
						for j in 4:
							var ang := PI + PI * (j + 0.5) / 4.0
							n.draw_circle(alvo + Vector2(cos(ang) * 34.0 * u, sin(ang) * 46.0 * u + 30.0 * u * u), 2.6 * (1.0 - u), h)
		"gelo", "cristal", "rocha":
			var ordem := []
			for i in num + 3:
				var dist: float = float(q[i][1]) if i < num else 0.12 * (i - num)
				ordem.append([Vector2(cos(q[i][0]), sin(q[i][0]) * 0.5) * r * dist, dist, float(q[i][3]), i])
			ordem.sort_custom(func(x, y): return x[0].y < y[0].y)
			for o: Array in ordem:
				var t := clampf((k - float(o[1]) * 0.28) * 7.0, 0.0, 1.0)
				if t <= 0.0:
					continue
				var alt: float = (26.0 + 52.0 * (1.0 - float(o[1])) + 18.0 * float(o[2])) * t * clampf((1.0 - k) * 3.5, 0.0, 1.0)
				var cor := c
				if forma == "cristal" and int(o[3]) % 3 == 0:
					cor = h.darkened(0.15)
				_estaca(n, o[0], alt, 7.0 + 6.0 * float(o[2]), cor, h, (float(o[2]) - 0.5) * 16.0, 0.95 * fim)
				if forma == "cristal" and t >= 1.0 and int(o[3]) % 4 == 0:
					n.draw_line(o[0] + Vector2(0, -alt), o[0] + Vector2(0, -alt - 120.0), Color(h, 0.35 * fim), 3.0)
			for i in num:
				var p := _ponto(q[i], r * (0.4 + k))
				if forma == "rocha":
					p += Vector2(0, -90.0 * sin(PI * minf(1.0, k * 1.7)) * (0.4 + float(q[i][3])))
					var s := 3.0 + 4.0 * float(q[i][3])
					_poli(n, [p + Vector2(-s, 0), p + Vector2(0, -s), p + Vector2(s, -s * 0.2), p + Vector2(s * 0.3, s * 0.8)], Color(c.darkened(0.2), fim))
				else:
					p += Vector2(sin(k * 9.0 + q[i][0]) * 8.0, -20.0 - 70.0 * k * float(q[i][3]))
					n.draw_circle(p, 2.2, Color(h, fim))
		"raio":
			var passo := int(n.t * 16.0)
			var rng := RandomNumberGenerator.new()
			for i in mini(num, 9):
				var t := k - float(q[i][2]) * 1.6
				if t < 0.0 or t > 0.3:
					continue
				var alvo := _ponto(q[i], r)
				rng.seed = passo * 31 + i
				var pts := PackedVector2Array()
				for j in 9:
					var f := j / 8.0
					pts.append(alvo + Vector2(rng.randf_range(-18, 18) * (1.0 - f) * (1.0 if j else 0.0), -260.0 * (1.0 - f)))
				var a := 1.0 - t / 0.3
				n.draw_polyline(pts, Color(c, 0.6 * a), 10.0)
				n.draw_polyline(pts, Color(h, a), 3.0)
				n.draw_circle(alvo, 16.0 * a, Color(h, 0.7 * a))
				for j in 4:
					var v := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(18, 40)
					n.draw_line(alvo, alvo + v * Vector2(1, 0.5), Color(c, a), 2.0)
		"acido", "gosma":
			for i in num + 4:
				var t := fmod(k * (1.3 + float(q[i][3])) + float(q[i][2]) * 3.0, 1.0)
				var p := _ponto(q[i], r * 0.9) + Vector2(0, -58.0 * t)
				var s := (3.0 + 8.0 * float(q[i][3])) * (0.4 + t * 0.6)
				if t < 0.82:
					n.draw_circle(p, s, Color(c, 0.6 * fim))
					n.draw_circle(p + Vector2(-s * 0.3, -s * 0.35), s * 0.28, Color(h, 0.95 * fim))
				else:
					n.draw_arc(p, s * (1.0 + (t - 0.82) * 5.0), 0, TAU, 12, Color(h, (1.0 - t) * 5.0 * fim), 1.6)
			if forma == "gosma":
				for i in num:
					var u := minf(1.0, k * 1.8)
					var p := _ponto(q[i], r * 1.25 * u) + Vector2(0, -110.0 * sin(PI * u) * (0.3 + float(q[i][3])))
					n.draw_circle(p, 5.0 * fim + 1.0, Color(c.lightened(0.1), fim))
		"sombra":
			for i in mini(num, 11):
				var base := _ponto(q[i], r * 0.95)
				var alt := (50.0 + 60.0 * float(q[i][3])) * sin(PI * clampf(k * 1.15 - float(q[i][2]) * 0.4, 0.0, 1.0))
				var lado := []
				var outro := []
				for j in 7:
					var f := j / 6.0
					var p := base + Vector2(sin(f * 4.0 + n.t * 7.0 + q[i][0]) * 12.0 * f, -alt * f)
					var w := 7.0 * (1.0 - f) + 0.6
					lado.append(p + Vector2(-w, 0))
					outro.push_front(p + Vector2(w, 0))
				_poli(n, lado + outro, Color(c.darkened(0.35), 0.92))
				n.draw_polyline(PackedVector2Array(lado), Color(h, 0.65 * fim), 1.5)
			for i in 6:
				var p := _ponto(q[i + 12], r * 0.8) + Vector2(0, -20.0 - 40.0 * float(q[i + 12][3]))
				var a := fim * absf(sin(n.t * 5.0 + i))
				n.draw_circle(p + Vector2(-4, 0), 2.2, Color(h, a))
				n.draw_circle(p + Vector2(4, 0), 2.2, Color(h, a))
		"almas":
			for i in mini(num, 9):
				var t := clampf(k * 1.3 - float(q[i][2]) * 0.6, 0.0, 1.0)
				if t <= 0.0:
					continue
				var a := sin(PI * minf(t, 0.999)) * 0.95
				var cauda := PackedVector2Array()
				var p := Vector2.ZERO
				for j in 6:
					var u := maxf(0.0, t - (5 - j) * 0.045)
					var ang: float = q[i][0] + u * 5.0
					p = Vector2(cos(ang) * r * (0.25 + 0.75 * u), sin(ang) * r * 0.4 * (0.25 + 0.75 * u) - 130.0 * u)
					cauda.append(p)
				n.draw_polyline(cauda, Color(c, 0.55 * a), 6.0)
				n.draw_circle(p, 8.0, Color(h, a))
				n.draw_rect(Rect2(p + Vector2(-4.5, 4), Vector2(9, 6)), Color(h, a))
				n.draw_circle(p + Vector2(-3, 0), 2.3, Color(0.05, 0.0, 0.08, a))
				n.draw_circle(p + Vector2(3, 0), 2.3, Color(0.05, 0.0, 0.08, a))
		"espinhos":
			for i in mini(num, 12):
				var t := clampf(k * 3.0 - float(q[i][2]), 0.0, 1.0)
				var base := _ponto(q[i], r)
				var alt := (44.0 + 40.0 * float(q[i][3])) * t * clampf((1.0 - k) * 3.0, 0.0, 1.0)
				var curva := -signf(base.x + 0.01) * 26.0
				var pts := PackedVector2Array()
				for j in 8:
					var f := j / 7.0
					pts.append(base + Vector2(curva * f * f, -alt * sin(f * 2.2)))
				n.draw_polyline(pts, c.darkened(0.45), 6.0)
				n.draw_polyline(pts, c, 3.0)
				for j in [2, 4, 6]:
					var p := pts[j]
					var s := 7.0 * (1.0 if j % 4 == 0 else -1.0)
					_poli(n, [p + Vector2(0, -3), p + Vector2(s, -5), p + Vector2(0, 3)], c.lightened(0.25))
				n.draw_circle(pts[7], 4.0 * t, h)
			for i in num:
				var p := _ponto(q[i], r * (0.5 + k)) + Vector2(sin(k * 8.0 + i) * 12.0, -90.0 * (1.0 - k) * float(q[i][3]) - 10.0)
				_poli(n, [p + Vector2(-4, 0), p + Vector2(0, -2.5), p + Vector2(4, 0), p + Vector2(0, 2.5)], Color(h, fim))
		"magma":
			for i in mini(num, 8):
				var t := clampf(k * 2.2 - float(q[i][2]) * 1.4, 0.0, 1.0)
				if t <= 0.0 or t >= 1.0:
					continue
				var base := _ponto(q[i], r * 0.85)
				var alt := (70.0 + 70.0 * float(q[i][3])) * sin(PI * t)
				var w := 9.0 + 6.0 * float(q[i][3])
				for camada: Array in [[1.0, Color(c.darkened(0.25), 0.9)], [0.6, Color(c, 0.95)], [0.28, Color(h, 1.0)]]:
					var e: float = camada[0]
					_poli(n, [base + Vector2(-w * e, 0), base + Vector2(-w * e * 0.55, -alt * 0.6 * e), base + Vector2(sin(n.t * 20.0 + i) * 3.0, -alt * (0.6 + 0.4 * e)),
						base + Vector2(w * e * 0.55, -alt * 0.6 * e), base + Vector2(w * e, 0)], camada[1])
			for i in num:
				var u := clampf(k * 1.4 - float(q[i][2]), 0.0, 1.0)
				if u > 0.0 and u < 1.0:
					var p := _ponto(q[i], r * (0.2 + u)) + Vector2(0, -120.0 * sin(PI * u) * (0.4 + float(q[i][3])))
					n.draw_circle(p, 5.0, c)
					n.draw_circle(p, 2.4, h)
		"demonio":
			for i in 5:
				var ang := TAU * i / 5.0 + k * 1.2 - PI / 2.0
				var base := Vector2(cos(ang), sin(ang) * 0.5) * r
				var t := clampf(k * 3.0 - i * 0.12, 0.0, 1.0)
				var alt := 105.0 * t * fim
				for camada: Array in [[1.0, Color(c.darkened(0.2), 0.75)], [0.62, Color(c, 0.9)], [0.3, Color(h, 1.0)]]:
					var e: float = camada[0]
					var bal := sin(n.t * 14.0 + i * 2.0 + e * 5.0) * 6.0
					_poli(n, [base + Vector2(-13 * e, 0), base + Vector2(-9 * e + bal, -alt * 0.5 * e), base + Vector2(bal * 0.5, -alt * e),
						base + Vector2(9 * e + bal, -alt * 0.45 * e), base + Vector2(13 * e, 0)], camada[1])
			for i in num:
				var p := _ponto(q[i], r) + Vector2(0, -130.0 * fmod(k * 1.4 + float(q[i][2]) * 3.0, 1.0))
				n.draw_circle(p, 2.4, Color(h, fim))
		"laminas":
			for i in clampi(num / 2, 3, 7):
				var ang: float = k * (9.0 + 3.0 * float(q[i][3])) + q[i][0]
				var rr: float = r * (0.3 + 0.75 * float(q[i][1]))
				var alt := -18.0 - 55.0 * float(q[i][3])
				var fora := []
				var dentro := []
				for j in 11:
					var f := j / 10.0
					var a2 := ang - 1.6 * (1.0 - f)
					var u := Vector2(cos(a2), sin(a2) * 0.5)
					fora.append(u * rr + Vector2(0, alt))
					dentro.push_front(u * (rr - 17.0 * sin(PI * f) * f) + Vector2(0, alt))
				_poli(n, fora + dentro.slice(1, 10), Color(c, 0.75 * fim))
				n.draw_polyline(PackedVector2Array(fora), Color(h, fim), 2.2)
			for i in num:
				var p := _ponto(q[i], r * (0.3 + k * 1.2)) + Vector2(0, -30.0 * float(q[i][3]))
				n.draw_line(p, p * 1.12 + Vector2(0, -5), Color(h, fim), 1.6)
		"lua":
			var lua := Vector2(0, -150.0 - 14.0 * k)
			var fora := []
			for i in 17:
				var a2 := -PI * 0.75 + PI * 1.5 * i / 16.0
				fora.append(lua + Vector2.from_angle(a2) * 30.0)
			for i in 17:
				var a2 := PI * 0.75 - PI * 1.5 * i / 16.0
				fora.append(lua + Vector2(-11, 0) + Vector2.from_angle(a2) * Vector2(19, 21.5))
			_poli(n, fora.slice(0, 17) + fora.slice(18, 33), Color(h, 0.9 * fim))
			for onda in 3:
				var u := fmod(k * 1.6 + onda / 3.0, 1.0)
				_borda(n, _elipse(r * (0.25 + u)), Color(c, (1.0 - u) * fim), 3.0)
			var t := clampf(k * 4.0, 0.0, 1.0)
			for i in 3:
				var x := (i - 1) * r * 0.3
				var a0 := Vector2(x - r * 0.35, -r * 0.7)
				n.draw_line(a0, a0.lerp(Vector2(x + r * 0.3, 8), t), Color(c, 0.55 * fim), 7.0)
				n.draw_line(a0, a0.lerp(Vector2(x + r * 0.3, 8), t), Color(h, fim), 2.0)
		"relogio":
			var centro := Vector2(0, -14)
			var anel := _elipse(r * minf(1.0, k * 3.0))
			for i in anel.size():
				anel[i] += centro
			_borda(n, anel, Color(c, fim), 3.0)
			for i in 12:
				var u := Vector2(cos(TAU * i / 12.0), sin(TAU * i / 12.0) * 0.5) * r * minf(1.0, k * 3.0)
				n.draw_line(centro + u * 0.82, centro + u, Color(h, fim), 4.0 if i % 3 == 0 else 2.0)
			for ponteiro: Array in [[-14.0, 0.85, 3.5], [-3.0, 0.55, 5.0]]:
				var a2: float = -PI / 2.0 + k * float(ponteiro[0])
				n.draw_line(centro, centro + Vector2(cos(a2), sin(a2) * 0.5) * r * float(ponteiro[1]), Color(h, fim), ponteiro[2])
			for i in num:
				var p := _ponto(q[i], r) + Vector2(0, -20.0 - 100.0 * k * float(q[i][3]))
				var s := 4.0 + 5.0 * float(q[i][3])
				n.draw_arc(p, s, 0, TAU, 12, Color(c, fim), 2.5)
				for j in 6:
					var v := Vector2.from_angle(TAU * j / 6.0 + n.t * 4.0)
					n.draw_line(p + v * s, p + v * (s + 3.0), Color(c, fim), 2.0)
		"caos":
			for i in 4:
				var cor := Color.from_hsv(fmod(c.h + i * 0.19 + k * 0.5, 1.0), 0.8, 1.0)
				var pts := _elipse(r * (0.35 + 0.22 * i) * minf(1.0, k * 2.5), 22, n.t * (3.0 - i) + i, 0.16)
				for j in pts.size():
					pts[j] += Vector2(0, -12.0 * i)
				_borda(n, pts, Color(cor, fim), 3.0)
			for i in num:
				var cor := Color.from_hsv(fmod(float(q[i][3]) + k, 1.0), 0.75, 1.0)
				var ang: float = q[i][0] + k * 6.0
				var p := Vector2(cos(ang) * r * float(q[i][1]) * (1.2 - k), sin(ang) * r * 0.5 * float(q[i][1]) - 150.0 * k * float(q[i][3]))
				_poli(n, [p + Vector2(0, -9), p + Vector2(5, 0), p + Vector2(0, 9), p + Vector2(-5, 0)], Color(cor, fim))
			n.draw_circle(Vector2(0, -40), 24.0 * sin(PI * k), Color(h, 0.55))
		"bombas":
			for i in mini(num, 8):
				var t := clampf((k - float(q[i][2])) * 2.4, 0.0, 1.0)
				if t <= 0.0 or t >= 1.0:
					continue
				var p := _ponto(q[i], r) + Vector2(0, -14.0 - 26.0 * float(q[i][3]))
				for j in 4:
					var v := Vector2.from_angle(TAU * j / 4.0 + q[i][0]) * 14.0 * t
					n.draw_circle(p + v + Vector2(0, -22.0 * t), 9.0 * (1.0 - t) + 3.0, Color(0.2, 0.18, 0.17, 0.6 * (1.0 - t)))
				var est := []
				for j in 14:
					var rr := (26.0 if j % 2 == 0 else 11.0) * (0.4 + t)
					est.append(p + Vector2.from_angle(TAU * j / 14.0 + q[i][0]) * rr)
				_poli(n, est, Color(c, 1.0 - t))
				n.draw_circle(p, 11.0 * (1.0 - t), Color(h, 1.0 - t))
