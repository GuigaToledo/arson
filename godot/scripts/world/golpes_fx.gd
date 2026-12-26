extends RefCounted
## O desenho dos golpes de área dos chefes e dos monstros: pilares 3D que rompem o chão (rocha, gelo, cristal, obsidiana,
## espinheiro, lâminas), labaredas, jorros, almas, cortes e raios, com a marca no chão. As peças 3D saem de
## ferramentas/sprites3d/golpes_pecas.py e as pinturas de golpe_ar.gdshader e golpe_chao.gdshader. Só desenho: o dano fica em
## quem chama. Sem class_name: use preload.

const PILARES := preload("res://assets/vf/magia/golpes_pilares.webp")
const SOLTAS := preload("res://assets/vf/magia/golpes_soltas.webp")
const PEDRAS := preload("res://assets/vf/magia/primnat_pedras.webp")
const AR := preload("res://shaders/golpe_ar.gdshader")
const CHAO := preload("res://shaders/golpe_chao.gdshader")
const CEL := Vector2(320, 560)          # um pilar na folha (o jogo desenha a metade)
const PE := Vector2(160, 467)           # onde ele nasce
const FILA := {"rocha": 0, "gelo": 1, "cristal": 2, "obsidiana": 3, "espinheiro": 4, "lamina": 5}
const SOLTA := {"engrenagem": 0, "bomba": 1, "caveira": 2, "ponteiro": 3, "flecha": 4, "lanca": 5, "faca": 6, "teia": 7}
const POEIRA := [Color(0.50, 0.39, 0.29), Color(0.86, 0.72, 0.55)]

## Elemento -> [forma, cor principal, destaque]
const ELEMENTO := {
	"terra": ["rocha", Color(1.0, 0.36, 0.06), Color(1.0, 0.80, 0.42)], "gelo": ["gelo", Color(0.34, 0.72, 1.0), Color(0.92, 1.0, 1.0)],
	"natureza": ["espinhos", Color(0.55, 0.10, 0.10), Color(0.95, 0.35, 0.22)], "fogo": ["chamas", Color(1.0, 0.27, 0.04), Color(1.0, 0.82, 0.36)],
	"lava": ["magma", Color(1.0, 0.30, 0.03), Color(1.0, 0.78, 0.25)], "agua": ["agua", Color(0.05, 0.42, 0.95), Color(0.75, 0.96, 1.0)],
	"raio": ["raio", Color(0.44, 0.38, 1.0), Color(0.93, 0.94, 1.0)], "vento": ["vento", Color(0.55, 0.80, 0.76), Color(0.95, 1.0, 0.98)],
	"trevas": ["sombra", Color(0.36, 0.12, 0.55), Color(1.0, 0.22, 0.34)], "luz": ["caos", Color(1.0, 0.78, 0.30), Color(1.0, 0.97, 0.80)],
	"gosma": ["acido", Color(0.27, 0.78, 0.23), Color(0.78, 1.0, 0.42)], "teia": ["teia", Color(0.86, 0.88, 0.93), Color(0.70, 0.76, 1.0)],
}
const POUCOS := ["toque", "teia", "poeira", "urro", "conjura", "carga", "jato", "feixe", "arco"]      # desenhos pequenos, sem chão rachado
const MAXIMO := 14                      # golpes grandes ao mesmo tempo; acima disto o novo não é desenhado
const MAXIMO_POUCOS := 34


## O que os desenhos dividem: a contagem dos vivos, os materiais (um por tipo e cor) e as peças soltas da folha.
class U:
	static var vivos := 0
	static var testando := false        # os testes sem tela montam a cena assim mesmo
	static var _mats := {}

	static func mat(shader: Shader, modo: int, c1: Color, c2: Color) -> ShaderMaterial:
		var chave := "%d_%d_%s_%s" % [shader.get_instance_id(), modo, c1.to_html(false), c2.to_html(false)]
		if not _mats.has(chave):
			if _mats.size() > 160:
				_mats.clear()           # cores sorteadas não ficam para sempre
			var m := ShaderMaterial.new()
			m.shader = shader
			m.set_shader_parameter("modo", float(modo))
			m.set_shader_parameter("c1", Vector3(c1.r, c1.g, c1.b))
			m.set_shader_parameter("c2", Vector3(c2.r, c2.g, c2.b))
			_mats[chave] = m
		return _mats[chave]

	## Uma peça solta (flecha, lança, faca, teia, bomba, caveira...), apontada para a direita quando giro = 0.
	static func solta(n: CanvasItem, qual: String, onde: Vector2, giro: float, esc: float, cor := Color.WHITE) -> void:
		var i := int(SOLTA[qual])
		n.draw_set_transform(onde, giro, Vector2(esc, esc))
		n.draw_texture_rect_region(SOLTAS, Rect2(-96, -96, 192, 192), Rect2((i % 4) * 192.0, (i / 4) * 192.0, 192, 192), cor)
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	static func pedra(n: CanvasItem, onde: Vector2, i: int, giro: float, esc: float, cor := Color.WHITE) -> void:
		n.draw_texture_rect_region(PEDRAS, Rect2(onde - Vector2(64, 64) * esc, Vector2(128, 128) * esc), Rect2((int(giro) % 8) * 128.0, (i % 8) * 128.0, 128, 128), cor)

	## Uma pintura do golpe_ar no lote.
	static func item(tam: Vector2, c: Vector2, giro: float, forca: float, avanco: float, sem: float) -> Array:
		return [Rect2(c - tam * 0.5, tam), giro, Color(clampf(forca, 0.0, 1.0), clampf(avanco, 0.0, 1.0), fposmod(sem * 7.31, 31.0) / 32.0, fposmod(sem * 3.7, 1.0))]


## Retângulos do golpe_ar desenhados num lote só: [Rect2, giro, Color(força, avanço, semente, variação)].
class Lote:
	extends Node2D
	var itens: Array = []

	func _draw() -> void:
		for i in itens:
			var r: Rect2 = i[0]
			draw_set_transform(r.get_center(), i[1], Vector2.ONE)
			draw_rect(Rect2(-r.size * 0.5, r.size), i[2])


## Uma cena inteira: chão, peças 3D em ordem de profundidade e pinturas por cima.
class Cena:
	extends Node2D
	var forma := "rocha"
	var c1 := Color.WHITE
	var c2 := Color.WHITE
	var raio := 90.0
	var dur := 1.7
	var leve := false
	var t := 0.0
	var _chao: Node2D
	var _pecas: Node2D
	var _lotes := {}
	var _s: Array = []          # sorteios: ângulo, distância, atraso, variação
	var mira := Vector2.ZERO      # jato, feixe e arco: até onde vai, a partir daqui
	var qual := ""
	var _sem := 0.0
	var _luz

	func _ready() -> void:
		var n := 7 if leve else clampi(int(5.0 + raio / 22.0), 7, 14)
		var g := randf() * TAU
		for i in n:
			_s.append([g + TAU * i / n + randf_range(-0.3, 0.3), 0.0 if i == 0 else sqrt(randf_range(0.16, 1.0)), randf() * 0.22, randf()])
		_sem = randf_range(1.0, 20.0)
		if forma not in POUCOS or forma == "teia" or (forma == "toque" and raio > 50.0):
			var brilha := forma not in ["espinhos", "laminas", "lua", "vento", "teia"]
			_chao = Node2D.new()
			_chao.material = U.mat(CHAO, int({"agua": 1, "acido": 1, "gosma": 1, "magma": 1, "gelo": 2, "sombra": 3, "almas": 3, "relogio": 5, "teia": 6}.get(forma, 0)),
				c1 if brilha or forma == "teia" else c1 * 0.4, c2 if brilha or forma == "teia" else c2 * 0.3)
			_chao.z_index = -2
			var r := raio * (1.0 if forma in ["relogio", "teia"] else 1.3)
			_chao.draw.connect(func(): _chao.draw_rect(Rect2(-r, -r * 0.5, r * 2.0, r), Color(clampf(t / dur, 0.0, 1.0), _sem / 32.0, 1.0)))
			add_child(_chao)
		_pecas = Node2D.new()
		_pecas.draw.connect(_desenhar)
		add_child(_pecas)
		if not leve and forma not in POUCOS and Settings.level_now >= 1:
			_luz = LightKit.make(c1.lerp(c2, 0.4), 1.4, clampf(raio / 70.0, 0.8, 2.2), false, 0.0)
			_luz.position = Vector2(0, -30)
			add_child(_luz)
		tree_exited.connect(func(): U.vivos -= 1)
		_quadro()

	func _process(delta: float) -> void:
		t += delta
		if t >= dur:
			queue_free()
			return
		_quadro()

	func lote(modo: int, cor1: Color, cor2: Color, z := 0) -> Lote:
		var chave := "%d_%s" % [modo, cor1.to_html()]
		if not _lotes.has(chave):
			var l := Lote.new()
			l.material = U.mat(AR, modo, cor1, cor2)
			l.z_index = z
			add_child(l)
			_lotes[chave] = l
		return _lotes[chave]

	## Põe uma pintura: centro, tamanho, força, avanço, semente. `pe` = o centro dado é a base.
	func poe(modo: int, onde: Vector2, tam: Vector2, forca: float, avanco: float, sem: float, giro := 0.0, pe := false, cor1 := c1, cor2 := c2, z := 0) -> void:
		if forca <= 0.004 or tam.x < 1.0:
			return
		var c := onde - Vector2(0, tam.y * 0.5) if pe else onde
		lote(modo, cor1, cor2, z).itens.append(U.item(tam, c, giro, forca, avanco, sem))

	func ponto(i: int, k := 1.0) -> Vector2:
		var q: Array = _s[i % _s.size()]
		return Vector2(cos(q[0]), sin(q[0]) * 0.5) * raio * 0.86 * float(q[1]) * k

	func _quadro() -> void:
		var k := t / dur
		if _chao != null:
			_chao.queue_redraw()
		for l: Lote in _lotes.values():
			l.itens.clear()
		if _luz:
			_luz.base_energy = 1.4 * clampf(1.0 - k * 1.3, 0.0, 1.0)
			_luz.energy = _luz.base_energy
		_pinta(k)
		for l: Lote in _lotes.values():
			l.queue_redraw()
		_pecas.queue_redraw()

	## Quanto do pilar i está fora da terra: sobe num tranco, segura e volta para baixo.
	func _fora(i: int) -> float:
		var q: Array = _s[i]
		var ini: float = 0.02 + 0.16 * float(q[1]) + 0.10 * float(q[2])
		var x := clampf((t - ini) / 0.16, 0.0, 1.0)
		var sobe := 1.0 - pow(1.0 - x, 3.0) + sin(x * PI) * 0.07
		return sobe * (1.0 - pow(clampf((t - (dur - 0.55) + float(q[2]) * 0.5) / 0.42, 0.0, 1.0), 2.0))

	const COM_PILAR := {"rocha": "rocha", "gelo": "gelo", "cristal": "cristal", "caos": "cristal", "sombra": "obsidiana", "espinhos": "espinheiro", "laminas": "lamina"}

	## Pinturas da cena neste instante.
	func _pinta(k: float) -> void:
		var fim := clampf((1.0 - k) * 3.0, 0.0, 1.0)
		var baque := clampf(t / 0.42, 0.0, 1.0)
		if COM_PILAR.has(forma):
			# a poeira (ou névoa) levanta em cada lugar que se abre
			var p1: Color = POEIRA[0]
			var p2: Color = POEIRA[1]
			if forma in ["gelo", "cristal"]:
				p1 = c1.lerp(Color.WHITE, 0.35)
				p2 = Color.WHITE
			elif forma == "sombra":
				p1 = c1 * 0.55
				p2 = c1
			for i in _s.size():
				var idade := t - (0.02 + 0.16 * float(_s[i][1]) + 0.10 * float(_s[i][2]))
				for j in 2:
					var a := clampf(idade / (0.75 + 0.2 * j), 0.0, 1.0)
					if idade > 0.0 and a < 1.0:
						var d := Vector2(cos(_s[i][0] + j * 2.6), sin(_s[i][0] + j * 2.6) * 0.5) * 30.0 * a
						var tam := (34.0 + 46.0 * a) * (0.8 + 0.4 * float(_s[i][3]))
						poe(0, ponto(i) + d + Vector2(0, -10.0 - 26.0 * a), Vector2(tam, tam), (1.0 - a) * 0.85, a, i * 2.3 + j, 0.0, false, p1, p2)
			poe(7, Vector2.ZERO, Vector2(raio * 2.7, raio * 1.35), (1.0 - baque) * 0.9, baque, 1.7, 0.0, false, p1, p2, -1)
			if forma in ["cristal", "caos", "gelo"]:
				for i in _s.size():
					var a := fmod(t * 1.3 + float(_s[i][3]), 1.0)
					poe(8, ponto(i) + Vector2((float(_s[i][3]) - 0.5) * 26.0, -30.0 - 70.0 * a), Vector2(26, 26) * (0.5 + float(_s[i][3])), sin(a * PI) * 0.8 * fim, 0.0, i, t + i)
			if forma == "sombra":
				for i in _s.size():
					var a := clampf((t - 0.25 * float(_s[i][2])) / (dur * 0.9), 0.0, 1.0)
					poe(4, ponto(i, 1.12) + Vector2(14, 4), Vector2(52, (96.0 + 60.0 * float(_s[i][3])) * sin(a * PI) + 4.0), sin(a * PI), 0.0, i, 0.0, true)
			if forma == "caos":
				for i in 5:
					var g := t * 3.4 + TAU * i / 5.0
					var r := raio * (0.35 + 0.5 * k)
					poe(3, Vector2(cos(g) * r, sin(g) * r * 0.5 - 40.0 - 40.0 * k), Vector2(90, 34), fim * 0.9, 0.0, i, atan2(cos(g) * 0.5, -sin(g)), false, Color.from_hsv(fmod(c1.h + i * 0.2, 1.0), 0.75, 1.0), c2)
			return
		match forma:
			"chamas", "demonio":
				for i in _s.size():
					var q: Array = _s[i]
					var lugar := ponto(i)
					if forma == "demonio" and i < 5:
						lugar = Vector2(cos(TAU * i / 5.0 + 0.30), -sin(TAU * i / 5.0 + 0.30) * 0.5) * raio * 0.80
					var a := clampf((t - 0.10 * float(q[1]) - 0.12 * float(q[2])) / (dur * 0.80), 0.0, 1.0)
					if a > 0.0 and a < 1.0:
						var alt := (92.0 + 78.0 * float(q[3])) * minf(1.0, a * 6.0) * (1.25 if forma == "demonio" else 1.0)
						poe(1, lugar + Vector2(0, 8), Vector2(alt * 0.62, alt * 1.45), minf(1.0, a * 9.0), pow(a, 2.2) * 0.8, i * 1.9, 0.0, true)
						poe(0, lugar + Vector2(sin(i * 3.0) * 14.0, -alt * (0.55 + 0.7 * a)), Vector2(62, 62) * (0.8 + a), a * (1.0 - a) * 1.7, a, i * 3.1, 0.0, false, Color(0.085, 0.060, 0.055), Color(0.30, 0.13, 0.07))
				poe(7, Vector2.ZERO, Vector2(raio * 2.7, raio * 1.35), 1.0 - baque, baque, 3.1, 0.0, false, c1, c2, -1)
				poe(8, Vector2(0, -26), Vector2(raio, raio) * 2.0, 1.0 - clampf(t / 0.28, 0.0, 1.0), 0.0, 2.0)
			"magma":
				for i in _s.size():
					var q: Array = _s[i]
					var a := clampf((t - 0.45 * float(q[2]) - 0.2 * float(q[1])) / 0.85, 0.0, 1.0)
					if a > 0.0 and a < 1.0:
						var tam := 86.0 + 70.0 * float(q[3])
						poe(2, ponto(i) + Vector2(0, tam * 0.10), Vector2(tam, tam * 1.25), 1.0, a, i * 2.7, 0.0, true)
						poe(1, ponto(i) + Vector2(0, 6), Vector2(tam * 0.5, tam * 1.0), 0.8 * (1.0 - a), a * 0.7, i * 1.3, 0.0, true)
						poe(0, ponto(i) + Vector2(0, -tam * (0.6 + 0.6 * a)), Vector2(70, 70) * (0.7 + a), a * (1.0 - a) * 1.6, a, i * 3.0, 0.0, false, Color(0.075, 0.055, 0.050), Color(0.34, 0.12, 0.05))
				poe(8, Vector2(0, -20), Vector2(raio, raio) * 1.8, 1.0 - clampf(t / 0.3, 0.0, 1.0), 0.0, 2.0)
			"agua", "acido", "gosma":
				for i in _s.size():
					var q: Array = _s[i]
					var a := clampf((t - 0.40 * float(q[2]) - 0.22 * float(q[1])) / 0.80, 0.0, 1.0)
					if a > 0.0 and a < 1.0:
						var tam := (112.0 if i == 0 else 66.0 + 56.0 * float(q[3])) * (1.25 if i == 0 and not leve else 1.0)
						poe(2, ponto(i) + Vector2(0, tam * 0.08), Vector2(tam, tam * 1.15), 1.0, a, i * 2.7, 0.0, true)
						poe(0, ponto(i) + Vector2(0, -18.0 - 22.0 * a), Vector2(60, 46) * (0.7 + a), (1.0 - a) * 0.42, a, i * 1.7, 0.0, false, c1.lerp(Color.WHITE, 0.35), Color.WHITE)
				if forma != "agua":
					for i in _s.size() + 4:
						var q: Array = _s[i % _s.size()]
						var a := fmod(t * (0.9 + 0.6 * float(q[3])) + i * 0.27, 1.0)
						var s := (12.0 + 20.0 * float(q[3])) * (0.4 + a * 0.6)
						poe(9, ponto(i, 0.95) + Vector2(sin(i * 5.0) * 10.0, -64.0 * a), Vector2(s, s), fim * minf(1.0, (1.0 - a) * 6.0) * 0.9, 0.0, i)
				poe(7, Vector2.ZERO, Vector2(raio * 2.6, raio * 1.3), 1.0 - baque, baque, 3.1, 0.0, false, c1, c2, -1)
			"almas":
				for i in _s.size():
					var a := clampf((t - 0.30 * float(_s[i][2])) / (dur * 0.86), 0.0, 1.0)
					var g: float = float(_s[i][0]) + a * 5.2
					var r := raio * (0.22 + 0.78 * a)
					var p := Vector2(cos(g) * r, sin(g) * r * 0.45 - 18.0 - 120.0 * a)
					poe(3, p - Vector2(-sin(g), cos(g) * 0.5).normalized() * 26.0, Vector2(118, 46), sin(a * PI), 0.0, i, atan2(cos(g) * 0.5 - 0.35, -sin(g)))
				for i in 6:
					var a := fmod(t * 0.8 + i / 6.0, 1.0)
					poe(4, ponto(i, 0.7), Vector2(44, 110.0 * sin(a * PI) + 8.0), sin(a * PI) * fim * 0.8, 0.0, i, 0.0, true)
			"raio":
				for i in mini(_s.size(), 9):
					var x := t - 0.42 * float(_s[i][2]) * 2.2 - 0.05 * i
					if x > 0.0 and x < 0.30:
						poe(6, ponto(i) + Vector2(0, 12), Vector2(112, 300), 1.0 - x / 0.30, 0.0, i * 1.7, 0.0, true)
						poe(8, ponto(i) + Vector2(0, -6), Vector2(96, 60), 1.0 - x / 0.30, 0.0, i)
				poe(7, Vector2.ZERO, Vector2(raio * 2.6, raio * 1.3), 1.0 - baque, baque, 3.1, 0.0, false, c1, c2, -1)
			"lua", "vento":
				var voltas := 3 if forma == "lua" else 5
				for i in voltas:
					var a := clampf((t - i * (0.20 if forma == "lua" else 0.12)) / 0.62, 0.0, 1.0)
					if a > 0.0 and a < 1.0:
						if forma == "lua":
							poe(5, Vector2((i - 1) * raio * 0.26, -40.0), Vector2(raio, raio) * (1.9 + 0.4 * a), 1.0 - a * a, a, i * 2.0, [-0.7, 0.8, 2.4][i])
						else:
							var l := raio * (1.2 + 0.32 * i)
							poe(5, Vector2(0, -12.0 - 20.0 * i), Vector2(l, l * 0.46), (1.0 - a) * 0.95, a, i * 2.0, 0.06 * (i % 2 * 2 - 1))
				for i in _s.size():
					var a := clampf((t - 0.3 * float(_s[i][2])) / 0.9, 0.0, 1.0)
					if a > 0.0 and a < 1.0:
						var g: float = float(_s[i][0]) + a * 2.6
						poe(0, Vector2(cos(g), sin(g) * 0.5) * raio * (0.4 + 0.6 * a) + Vector2(0, -12.0 - 34.0 * a), Vector2(60, 50) * (0.7 + a), sin(a * PI) * 0.6, a, i, 0.0, false, c1.lerp(POEIRA[0], 0.35) if forma == "vento" else c1 * 0.7, c2)
				if forma == "lua":
					poe(8, Vector2(0, -40), Vector2(raio, raio) * 2.2, sin(minf(1.0, t / 0.5) * PI) * 0.9, 0.0, 4.0)
				poe(7, Vector2.ZERO, Vector2(raio * 2.6, raio * 1.3), 1.0 - baque, baque, 3.1, 0.0, false, c1, c2, -1)
			"meteoro":
				for i in _s.size():
					var ini := 0.55 * float(_s[i][2]) * 2.0
					var x := (t - ini) / 0.30
					var p := ponto(i)
					if x > 0.0 and x < 1.0:
						var o := p + Vector2(96, -270) * (1.0 - x)
						poe(1, o + Vector2(20, -56), Vector2(58, 150), 1.0, 0.0, i, 0.34)
						poe(8, o, Vector2(74, 74), 0.8, 0.0, i)
					elif x >= 1.0:
						_estouro(p, t - ini - 0.30, i, 1.0)
			"bombas":
				for i in _s.size():
					var ini := 0.30 + 0.8 * float(_s[i][2])
					if t > ini:
						_estouro(ponto(i), t - ini, i, 1.15)
			"toque":
				poe(8, Vector2(0, -34), Vector2(raio, raio) * 2.6, 1.0 - clampf(t / 0.26, 0.0, 1.0), 0.0, 2.0)
				poe(7, Vector2.ZERO, Vector2(raio * 2.6, raio * 1.3), (1.0 - baque) * 0.9, baque, 3.1, 0.0, false, c1, c2, -1)
				var pedra := qual in ["terra", "poeira"]
				for i in 5:
					var a := clampf((t - 0.05 * float(_s[i][2])) / 0.62, 0.0, 1.0)
					var g: float = float(_s[i][0])
					poe(0, Vector2(cos(g), sin(g) * 0.5) * raio * (0.2 + 0.7 * a) + Vector2(0, -16.0 - 26.0 * a), Vector2(raio, raio) * (0.75 + 0.7 * a), (1.0 - a) * (0.9 if pedra else 0.55), a, i * 2.3, 0.0, false, POEIRA[0] if pedra else c1, POEIRA[1] if pedra else c2)
				if not pedra:
					poe(2, Vector2(0, 2), Vector2(raio, raio * 1.15) * 1.7, 1.0, clampf(t / 0.5, 0.0, 1.0), 5.0, 0.0, true)
			"teia":
				for i in 4:
					var a := clampf(t / 0.6, 0.0, 1.0)
					poe(0, Vector2(cos(_s[i][0]), sin(_s[i][0]) * 0.5) * raio * 0.8 * a + Vector2(0, -10), Vector2(56, 44) * (0.6 + a), (1.0 - a) * 0.6, a, i * 2.0, 0.0, false, Color(0.62, 0.64, 0.70), Color.WHITE)
			"poeira":
				for i in _s.size():
					var a := clampf((t - 0.25 * float(_s[i][2])) / (dur - 0.06), 0.0, 1.0)
					var tam := (30.0 + 26.0 * float(_s[i][3])) * (0.8 + 0.9 * a) * clampf(raio / 40.0, 0.8, 1.7)
					poe(0, ponto(i, 0.55 + 0.75 * a) + Vector2(0, -8.0 - 22.0 * a), Vector2(tam, tam), sin(minf(1.0, a * 1.5 + 0.15) * PI) * c1.a * 1.5, a, i * 2.3)
			"urro":
				for i in 4:
					var a := clampf((t - 0.12 * i) / 0.55, 0.0, 1.0)
					if a > 0.0:
						poe(7, Vector2(0, -4), Vector2(raio * 3.4, raio * 1.7), (1.0 - a) * 0.95, a, i * 2.0, 0.0, false, c1.lerp(POEIRA[0], 0.45), c2.lerp(Color.WHITE, 0.4), -1)
				for i in _s.size():
					var a := clampf((t - 0.1 * float(_s[i][2])) / 0.75, 0.0, 1.0)
					var g: float = float(_s[i][0])
					poe(0, Vector2(cos(g), sin(g) * 0.5) * raio * (0.35 + 1.15 * a) + Vector2(0, -10.0 - 14.0 * a), Vector2(58, 48) * (0.7 + a), (1.0 - a) * 0.8, a, i, 0.0, false, POEIRA[0], POEIRA[1])
				poe(8, Vector2(0, mira.y), Vector2(raio, raio) * 1.7, sin(minf(1.0, t / 0.4) * PI) * 0.75, 0.0, 3.0)
			"conjura":
				poe(7, Vector2.ZERO, Vector2(raio * 2.4, raio * 1.2), (1.0 - baque) * 0.9, 1.0 - baque, 3.1, 0.0, false, c1, c2, -1)
				for i in 8:
					var a := clampf((t - 0.05 * i) / 0.55, 0.0, 1.0)
					var g := TAU * i / 8.0 + a * 4.6
					var r := raio * (1.0 - a * 0.86)
					poe(3, Vector2(cos(g) * r, sin(g) * r * 0.5 - 78.0 * a * a), Vector2(70, 26), sin(a * PI) * 0.95, 0.0, i, atan2(cos(g) * 0.5 - a * 0.9, -sin(g)), false, c1 if i % 2 else c2.lerp(c1, 0.4), c2)
				poe(8, Vector2(0, -78), Vector2(90, 90), sin(clampf((t - 0.30) / 0.45, 0.0, 1.0) * PI), 0.0, 6.0)
			"carga":
				for i in 7:
					var a := clampf((k * 1.35 - 0.05 * i), 0.0, 1.0)
					var g := i * 2.39 + k * 2.4
					var d := Vector2.from_angle(g) * raio * (1.0 - a)
					poe(3, d, Vector2(34, 14) * (raio / 34.0), sin(a * PI), 0.0, i, (-d).angle(), false, c1 if i % 2 else c1.lerp(c2, 0.5), c2)
				poe(8, Vector2.ZERO, Vector2(raio, raio) * (0.9 + 1.2 * k), sin(k * PI) * 0.95, 0.0, 2.0)
			"jato":
				var comp := mira.length()
				var giro := mira.angle() + PI * 0.5
				var ab := clampf(t / 0.16, 0.0, 1.0)
				for i in 4:
					var larg := raio * (0.75 + 0.35 * (i % 2))
					poe(1, mira * 0.5 * ab + mira.orthogonal().normalized() * (i - 1.5) * raio * 0.20, Vector2(larg, comp * (1.15 + 0.10 * i) * ab), fim, k * 0.55, i * 2.7 + _sem, giro + (i - 1.5) * 0.09)
				for i in 5:
					var a := fmod(k * 1.8 + i * 0.2, 1.0)
					poe(0, mira * (0.35 + 0.75 * a) + Vector2(sin(i * 3.0) * raio * 0.3, -14.0 * a), Vector2(raio, raio) * (0.5 + 0.7 * a), sin(a * PI) * 0.5 * fim, a, i * 1.9, 0.0, false, c1 * 0.35, c1)
				poe(8, Vector2.ZERO, Vector2(raio, raio) * 1.2, fim * 0.9, 0.0, 2.0)
			"feixe":
				poe(10, mira * 0.5, Vector2(mira.length(), raio * 1.5), 1.0, pow(k, 2.0), _sem, mira.angle())
				poe(8, Vector2.ZERO, Vector2(raio, raio) * 2.2, 1.0 - k, 0.0, 2.0)
				poe(8, mira, Vector2(raio, raio) * 3.4, 1.0 - k, 0.0, 7.0)
			"arco":
				if qual == "bomba":
					poe(8, _voo(k) + Vector2(8, -22), Vector2(34, 34) * (0.8 + 0.3 * sin(t * 40.0)), 0.95, 0.0, floorf(t * 20.0))
			"relogio":
				poe(8, Vector2(0, -20), Vector2(raio, raio) * 2.0, 0.55 * fim * (0.7 + 0.3 * sin(t * 12.0)), 0.0, 1.0)
				for i in _s.size():
					var a := fmod(t * 0.7 + float(_s[i][3]), 1.0)
					poe(8, ponto(i) + Vector2(0, -90.0 * a), Vector2(22, 22), sin(a * PI) * fim, 0.0, i)

	func k_() -> float:
		return clampf(t / dur, 0.0, 1.0)

	## Lugar do que voa em arco até a mira.
	func _voo(k: float) -> Vector2:
		return mira * k + Vector2(0, -sin(k * PI) * 130.0)

	func _estouro(p: Vector2, idade: float, i: int, esc: float) -> void:
		var a := clampf(idade / 0.62, 0.0, 1.0)
		if a >= 1.0:
			return
		poe(8, p + Vector2(0, -14), Vector2(120, 120) * esc, 1.0 - clampf(a * 2.6, 0.0, 1.0), 0.0, i)
		poe(1, p + Vector2(0, 8), Vector2(66, 104) * esc * (0.7 + 0.5 * a), 1.0, a * 0.85, i * 1.7, 0.0, true)
		poe(7, p, Vector2(110, 55) * esc, 1.0 - a, a, i, 0.0, false, c1, c2, -1)
		for j in 2:
			poe(0, p + Vector2((j - 0.5) * 34.0 * a, -20.0 - 48.0 * a), Vector2(58, 58) * (0.7 + a), (1.0 - a) * 0.85, a, i * 2.0 + j, 0.0, false, Color(0.10, 0.075, 0.065), Color(0.38, 0.17, 0.09))

	## As peças 3D, de trás para a frente.
	func _desenhar() -> void:
		var n: Node2D = _pecas
		var fim := clampf((dur - t) / 0.3, 0.0, 1.0)
		if COM_PILAR.has(forma):
			var fila: int = FILA[COM_PILAR[forma]]
			var ordem := range(_s.size())
			ordem.sort_custom(func(a, b): return ponto(a).y < ponto(b).y)
			for i: int in ordem:
				var f := _fora(i)
				if f <= 0.02:
					continue
				var q: Array = _s[i]
				var esc: float = (0.62 if leve else clampf(raio / 118.0, 0.62, 1.25)) * (1.10 if i == 0 else 0.92 - 0.42 * float(q[1]) + 0.22 * float(q[3])) * 0.5
				var cor := Color.WHITE
				if forma == "cristal":
					cor = c1.lerp(c2, float(q[3])).lerp(Color.WHITE, 0.18)
				elif forma == "caos":
					cor = Color.from_hsv(fmod(c1.h + float(q[3]) * 0.7, 1.0), 0.45, 1.0)
				elif forma in ["espinhos", "laminas", "rocha"]:
					cor = Color.WHITE.lerp(c1, 0.10)
				_pilar(n, fila, i % 4, ponto(i), esc, f, cor)
			if forma == "rocha":
				_pedras(n, 6 if leve else 13, fim)
			return
		match forma:
			"toque":
				if qual == "terra":
					_pedras(n, 7, fim)
			"arco":
				U.solta(n, qual, _voo(k_()), t * 7.0, 0.30 if qual == "bomba" else 0.26)
			"magma":
				_pedras(n, 9, fim, Color(0.62, 0.40, 0.34))
			"meteoro":
				for i in _s.size():
					var x := (t - 1.1 * float(_s[i][2])) / 0.30
					if x > 0.0 and x < 1.0:
						U.pedra(n, ponto(i) + Vector2(96, -270) * (1.0 - x), i, t * 16.0, 0.34 + 0.16 * float(_s[i][3]), Color(0.85, 0.52, 0.40))
				_pedras(n, 8, fim, Color(0.7, 0.45, 0.38))
			"bombas":
				for i in _s.size():
					var ini := 0.30 + 0.8 * float(_s[i][2])
					if t < ini:
						var x := t / ini
						U.solta(n, "bomba", ponto(i, x) + Vector2(0, -90.0 * absf(sin(x * PI * 1.5)) * (1.0 - x * 0.4) - 12.0), sin(t * 9.0 + i) * 0.7, 0.26 + 0.05 * sin(t * 40.0))
			"almas":
				for i in _s.size():
					var a := clampf((t - 0.30 * float(_s[i][2])) / (dur * 0.86), 0.0, 1.0)
					var g: float = float(_s[i][0]) + a * 5.2
					var r := raio * (0.22 + 0.78 * a)
					U.solta(n, "caveira", Vector2(cos(g) * r, sin(g) * r * 0.45 - 18.0 - 120.0 * a), sin(t * 4.0 + i) * 0.35, 0.20, Color(c2.lerp(Color.WHITE, 0.35), sin(a * PI) * 0.92))
			"relogio":
				var abre := minf(1.0, t * 4.0)
				for p: Array in [[-5.0, 0.46], [-1.1, 0.34]]:
					n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
					var ang: float = t * float(p[0])
					n.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, 0.5), 0.0, Vector2(0, -8)) * Transform2D(ang, Vector2.ZERO))
					_ponteiro(n, raio * float(p[1]) / 96.0 * abre * 1.35, fim)
				n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				for i in _s.size():
					var a := clampf((t - 0.3 * float(_s[i][2])) / (dur * 0.85), 0.0, 1.0)
					U.solta(n, "engrenagem", ponto(i) + Vector2(0, -16.0 - 105.0 * a * (0.4 + float(_s[i][3]))), t * (3.0 if i % 2 else -3.0), 0.15 + 0.17 * float(_s[i][3]), Color(1, 1, 1, sin(a * PI)))

	func _ponteiro(n: Node2D, esc: float, a: float) -> void:
		var i := int(SOLTA.ponteiro)
		n.draw_texture_rect_region(SOLTAS, Rect2(-96.0 * esc, -120.0 * esc, 192.0 * esc, 192.0 * esc), Rect2((i % 4) * 192.0, (i / 4) * 192.0, 192, 192), Color(1, 1, 1, a))

	func _pilar(n: Node2D, fila: int, col: int, onde: Vector2, esc: float, f: float, cor: Color) -> void:
		# a parte ainda enterrada não aparece: corta a folha na linha do chão
		var alto := PE.y + 46.0
		var visivel := alto * minf(1.0, f)
		var origem := Vector2((fila % 2) * 4 + col, fila / 2) * CEL
		var estica := maxf(1.0, f)
		# a beira de baixo é redonda, quebrada e some no chão, como terra aberta (reta, parecia cortada com faca)
		var curva := minf(58.0, visivel * 0.45)
		var some := minf(34.0, visivel * 0.3)
		var tam := PILARES.get_size()
		var lug := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cores := PackedColorArray()
		var tri := PackedInt32Array()
		for k in 13:
			var u := k / 6.0 - 1.0
			var dente := absf(fposmod(sin(k * 12.9898 + col * 4.1 + fila * 2.3) * 43.7, 1.0)) * minf(16.0, visivel * 0.15)
			var fundo := maxf(4.0, visivel - curva * u * u - dente)
			var x := CEL.x * 0.5 * (1.0 + u)
			for y: float in [0.0, maxf(1.0, fundo - some), fundo]:
				lug.append(Vector2(onde.x + (x - PE.x) * esc, onde.y + (46.0 + (y - visivel) * estica) * esc))
				uvs.append((origem + Vector2(x, y)) / tam)
				cores.append(Color(cor, 0.0) if y == fundo else cor)
			if k > 0:
				var b := k * 3
				for l in 2:
					tri.append_array(PackedInt32Array([b + l - 3, b + l, b + l + 1, b + l - 3, b + l + 1, b + l - 2]))
		RenderingServer.canvas_item_add_triangle_array(n.get_canvas_item(), tri, lug, cores, uvs, PackedInt32Array(), PackedFloat32Array(), PILARES.get_rid())

	## Pedaços arremessados que caem e somem.
	func _pedras(n: Node2D, quantas: int, fim: float, cor := Color(0.92, 0.80, 0.68)) -> void:
		for i in quantas:
			var s := fposmod(sin(i * 12.9898 + float(_s[0][0])) * 43.7, 1.0)
			var s2 := fposmod(sin(i * 78.233 + float(_s[0][0])) * 23.1, 1.0)
			var x := (t - 0.05 - 0.22 * s2) / (0.62 + 0.3 * s)
			if x <= 0.0 or x > 1.9:
				continue
			var no_chao := x >= 1.0
			var y := minf(x, 1.0)
			var a := i * 2.399 + s
			var p := Vector2(cos(a), sin(a) * 0.5) * raio * (0.25 + (0.55 + 0.5 * s) * y) + Vector2(0, -(70.0 + 80.0 * s2) * 4.0 * y * (1.0 - y))
			U.pedra(n, p, i, (t * (9.0 + 8.0 * s) if not no_chao else 9.0 * s2 * 5.0), 0.11 + 0.15 * s, Color(cor, fim * (1.0 - clampf((x - 1.4) / 0.5, 0.0, 1.0))))


## O que o monstro atira: a peça 3D (flecha, lança, faca, teia, pedra) ou um cometa do elemento, com o rastro atrás.
class Tiro:
	extends Node2D
	var el := "trevas"
	var dir := Vector2.RIGHT
	var esc := 1.0
	var c1 := Color.WHITE
	var c2 := Color.WHITE
	var _t := 0.0
	var _rastro: Lote
	var _brilho: Lote
	var _sem := 0.0

	func _ready() -> void:
		_sem = randf() * 9.0
		var pedra := el == "terra"
		_rastro = Lote.new()
		_rastro.material = U.mat(AR, 0 if pedra else 3, POEIRA[0] if pedra else c1, POEIRA[1] if pedra else c2)
		_rastro.show_behind_parent = true
		add_child(_rastro)
		if el not in SOLTA and not pedra:
			_brilho = Lote.new()
			_brilho.material = U.mat(AR, 9 if el == "gosma" else 8, c1, c2)
			add_child(_brilho)
		_por()

	func _process(d: float) -> void:
		_t += d
		_por()

	func _por() -> void:
		_rastro.itens.clear()
		if el == "terra":
			for i in 4:
				var a := fmod(_t * 3.0 + i * 0.25, 1.0)
				_rastro.itens.append(U.item(Vector2(34, 34) * esc * (0.6 + a), -dir * 58.0 * a * esc, 0.0, (1.0 - a) * 0.8, a, i + _sem))
		else:
			var fino := el in SOLTA
			var comp := (70.0 if fino else 104.0) * esc * minf(1.0, _t * 9.0 + 0.2)
			_rastro.itens.append(U.item(Vector2(comp, (15.0 if fino else 40.0) * esc), -dir * comp * (0.42 if fino else 0.30), dir.angle(), 0.42 if fino else 1.0, 0.0, _sem))
		_rastro.queue_redraw()
		if _brilho != null:
			_brilho.itens = [U.item(Vector2(24, 21) * esc if el == "gosma" else Vector2(54, 54) * esc, Vector2.ZERO, dir.angle(), 0.95, 0.0, floorf(_t * 14.0) + _sem)]
			_brilho.queue_redraw()
		queue_redraw()

	func _draw() -> void:
		match el:
			"terra":
				U.pedra(self, Vector2.ZERO, int(_sem), _t * 14.0, 0.30 * esc, Color(0.92, 0.80, 0.68))
			"flecha", "lanca":
				U.solta(self, el, -dir * 10.0, dir.angle(), (0.34 if el == "flecha" else 0.42) * esc)
			"faca":
				U.solta(self, el, Vector2.ZERO, _t * 20.0, 0.27 * esc)
			"teia":
				U.solta(self, el, Vector2.ZERO, _t * 5.0, 0.25 * esc)
			"trevas":
				U.solta(self, "caveira", dir * 6.0, dir.angle() if dir.x >= 0.0 else dir.angle() - PI, 0.19 * esc, Color(0.86, 0.72, 1.0))


## Vida puxada de um corpo para outro: fios vivos correndo pelo ar.
class Fluxo:
	extends Node2D
	var de: Node2D
	var ate: Node2D
	var c1 := Color.WHITE
	var c2 := Color.WHITE
	var _t := 0.0
	var _fios: Lote
	var _luzes: Lote
	var _p0 := Vector2.ZERO
	var _p1 := Vector2.ZERO

	func _ready() -> void:
		z_index = 5
		_fios = Lote.new()
		_fios.material = U.mat(AR, 3, c1, c2)
		add_child(_fios)
		_luzes = Lote.new()
		_luzes.material = U.mat(AR, 8, c1, c2)
		add_child(_luzes)
		tree_exited.connect(func(): U.vivos -= 1)
		_process(0.0)

	func _process(d: float) -> void:
		_t += d
		if _t > 0.95:
			queue_free()
			return
		if is_instance_valid(de):
			_p0 = de.global_position + Vector2(0, -42)
		if is_instance_valid(ate):
			_p1 = ate.global_position + Vector2(0, -46)
		var nor := (_p1 - _p0).orthogonal().normalized()
		_fios.itens.clear()
		for i in 9:
			var f := clampf(_t / 0.55 - i * 0.075, 0.0, 1.0)
			if f <= 0.0 or f >= 1.0:
				continue
			var amp := (22.0 + 9.0 * (i % 3)) * (1.0 if i % 2 else -1.0)
			var p := _p0.lerp(_p1, f) + nor * sin(f * PI) * amp
			var q := _p0.lerp(_p1, f + 0.04) + nor * sin((f + 0.04) * PI) * amp
			_fios.itens.append(U.item(Vector2(84, 26), p, (q - p).angle(), sin(f * PI) * 0.6 + 0.4, 0.0, i))
		var a := sin(clampf(_t / 0.9, 0.0, 1.0) * PI)
		_luzes.itens = [U.item(Vector2(70, 70), _p0, 0.0, a * 0.8, 0.0, 1.0), U.item(Vector2(96, 96), _p1, 0.0, a * 0.7, 0.0, 4.0)]
		_fios.queue_redraw()
		_luzes.queue_redraw()


## Marca sozinha no chão por alguns segundos.
class Marca:
	extends Node2D
	var raio := 60.0
	var dur := 4.0
	var _t := 0.0
	var _sem := 0.0

	func _ready() -> void:
		z_index = -2
		_sem = randf_range(1.0, 20.0)

	func _process(d: float) -> void:
		_t += d
		if _t >= dur:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-raio, -raio * 0.5, raio * 2.0, raio), Color(minf(1.0, _t / dur), _sem / 32.0, 1.0))


static func _pode(pai: Node, forma: String) -> bool:
	if pai == null or not pai.is_inside_tree() or (DisplayServer.get_name() == "headless" and not U.testando):
		return false
	return U.vivos < (MAXIMO_POUCOS if forma in POUCOS else MAXIMO)


## Abre a cena de um golpe. raio em pixels na tela.
static func cena(pai: Node, pos: Vector2, raio_px: float, forma: String, c1: Color, c2: Color, leve := false, dur := 0.0, mira := Vector2.ZERO, qual := "", z := 0) -> void:
	if not _pode(pai, forma):
		return
	U.vivos += 1
	var c := Cena.new()
	c.forma = forma
	c.c1 = c1
	c.c2 = c2
	c.raio = clampf(raio_px, 14.0, 330.0)
	c.leve = leve
	c.mira = mira
	c.qual = qual
	c.dur = dur if dur > 0.0 else (1.15 if leve else 1.75)
	c.position = pos
	c.z_index = z
	pai.add_child(c)


static func cores(el: String) -> Array:
	return ELEMENTO.get(el, ["toque", Color(0.55, 0.55, 0.66), Color(0.95, 0.95, 1.0)])


## Golpe de área de um elemento.
static func area(pai: Node, pos: Vector2, raio_px: float, el: String, leve := false) -> void:
	var e: Array = ELEMENTO.get(el, ELEMENTO.terra)
	cena(pai, pos, raio_px, e[0], e[1], e[2], leve, 3.0 if e[0] == "teia" else 0.0)


## Um golpe pequeno acertando alguém.
static func impacto(pai: Node, pos: Vector2, el: String, grande := false) -> void:
	if el == "teia" or (el == "gosma" and grande):
		area(pai, pos, 78.0 if grande else 46.0, el, true)
		return
	var e := cores(el)
	cena(pai, pos, 62.0 if grande else 36.0, "toque", e[1], e[2], true, 0.85, Vector2.ZERO, "poeira" if el in SOLTA else el)


## Vários golpes nascendo um atrás do outro por um caminho.
static func trilha(pai: Node, de: Vector2, v: Vector2, el: String, abre := 0.0) -> void:
	if not _pode(pai, "rocha"):
		return
	var n := clampi(int(v.length() / 78.0), 2, 6)
	for i in n:
		var f := (i + 1.0) / n
		pai.get_tree().create_timer(0.05 + f * 0.38).timeout.connect(func():
			if is_instance_valid(pai):
				area(pai, de + v * f, 44.0 + abre * v.length() * f, el, true))


static func poeira(pai: Node, pos: Vector2, raio_px: float, cor: Color, dur := 1.0) -> void:
	cena(pai, pos, raio_px, "poeira", Color(cor.darkened(0.12), cor.a), cor.lightened(0.35), true, dur)


static func marca(pai: Node, pos: Vector2, el: String, raio_px: float, dur := 4.0) -> void:
	if not _pode(pai, "toque"):
		return
	var e := cores(el)
	var modo := int({"agua": 1, "gosma": 1, "gelo": 2, "trevas": 3}.get(el, 0))
	var brilha := el in ["fogo", "lava", "raio", "agua", "gelo", "gosma", "trevas"]
	var m := Marca.new()
	m.material = U.mat(CHAO, modo, e[1] if brilha else (e[1] as Color) * 0.3, e[2] if brilha else (e[2] as Color) * 0.2)
	m.raio = raio_px * 1.2
	m.dur = dur
	m.position = pos
	pai.add_child(m)


## Projétil preso a `no` (quem o move é o SpellArt.Proj).
static func tiro(no: Node, el: String, dir: Vector2, esc := 1.0) -> Node2D:
	var e := cores(el)
	var t := Tiro.new()
	t.el = el
	t.dir = dir
	t.esc = esc
	t.c1 = e[1]
	t.c2 = e[2]
	no.add_child(t)
	return t


static func dreno(de: Node2D, ate: Node2D, cor: Color) -> void:
	var pai := ate.get_parent()
	if not _pode(pai, "toque"):
		return
	U.vivos += 1
	var f := Fluxo.new()
	f.de = de
	f.ate = ate
	f.c1 = cor
	f.c2 = cor.lightened(0.55)
	pai.add_child(f)
