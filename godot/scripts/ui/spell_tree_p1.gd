## Parte 1 de 3 de spell_tree.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends Control

## Grimório: árvore de magias da classe em três painéis pintados (elemento A | elemento B | Luz),
## no estilo das árvores de talentos clássicas: placa com o nível no topo, ícones quadrados que
## ficam cinza enquanto bloqueados e setas que mostram a ordem em que as magias liberam.
## As fusões (escudo fundido, invocação fundida e as duas supremas) ficam na COSTURA entre os
## painéis dos dois elementos, como medalhões das duas cores, com setas vindo dos dois lados.
## Toque/passe o mouse numa magia para ver a descrição; toque e depois uma casa da barra para colocá-la.

var player: Player
var _nodes: Array = []  # [Rect2, info]
var _hover := -1
## Mostrando as Magias Primordiais do Mago Primordial em vez da árvore.
var _prim := false
var _btn_prim := Rect2()
const NecroIcones := preload("res://scripts/game/necromante.gd")
const CORUJA_ICONE := preload("res://assets/vf/magia/druida_coruja_icone.webp")
const Primordiais := preload("res://scripts/game/primordiais.gd")
## Magia escolhida (toque/clique) para colocar na barra.
var _sel_id := ""
## Botões de variante desenhados no quadro de descrição: [Rect2, chave].
var _chips: Array = []
var _slots: Array = []  # Rect2 das casas da barra (Player.BARRA, da fileira de baixo para a de cima)
var _t := 0.0
var _canvas: Control
var _bgs: Array = []  # ColorRect com o fundo pintado de cada painel

const BOTTOM := 148.0
const CAIXA := 152.0
const HEAD := 38.0
## Coluna (0, 1, 2) de cada magia dentro do painel. No elemento A a coluna 2 encosta na costura
## das fusões (escudo e invocação ficam ali); no B é espelhado.
const COL_A := [1, 0, 2, 1, 2, 1]
const COL_LUZ := [1, 0, 2, 1, 0, 2, 1, 1]
const FUS_ROW := {3: 3, 5: 5, 7: 7, 8: 8}

const BG_SHADER := """
shader_type canvas_item;
uniform vec4 glow : source_color;
uniform vec4 base : source_color;
uniform float seed = 0.0;
uniform float locked = 0.0;
#include \"res://shaders/sorteio.gdshaderinc\"
float h(vec2 p){ return sorteio(p + floor(seed * 13.0)); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p){ float v = 0.0; float a = 0.5; for (int k = 0; k < 5; k++){ v += a * n(p); p = p * 2.03 + 7.1; a *= 0.5; } return v; }
void fragment(){
	vec2 uv = UV;
	float t = TIME * 0.025;
	float s = fbm(uv * vec2(2.2, 4.0) + vec2(seed, -t * 3.0));
	float s2 = fbm(uv * vec2(5.0, 9.0) + vec2(-t, seed * 2.0) + s);
	vec3 c = mix(base.rgb * 0.55, base.rgb, uv.y);
	float rise = smoothstep(0.15, 1.0, uv.y) * (0.45 + 0.75 * s);
	c += glow.rgb * rise * 0.42;
	c += glow.rgb * pow(s2, 3.0) * 0.35;
	c *= 0.9 + 0.12 * sin((uv.x * 3.0 + uv.y * 7.0) + s * 6.0);
	vec2 e = min(uv, 1.0 - uv);
	float vig = smoothstep(0.0, 0.22, min(e.x * 1.4, e.y));
	c *= mix(0.35, 1.0, vig);
	float g = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c, vec3(g) * 0.55, locked);
	COLOR = vec4(c, 1.0);
}
"""

const BASE_COL := {
	"fogo": Color(0.16, 0.05, 0.03), "lava": Color(0.14, 0.04, 0.02), "agua": Color(0.03, 0.07, 0.15),
	"gelo": Color(0.06, 0.1, 0.15), "vento": Color(0.05, 0.11, 0.09), "raio": Color(0.07, 0.05, 0.15),
	"terra": Color(0.12, 0.08, 0.04), "natureza": Color(0.04, 0.1, 0.04), "luz": Color(0.14, 0.11, 0.05),
}


# ------------------------------------------------------------ medidas
var _icon := 34.0
var _rowh := 40.0
var _pw := 200.0
var _seam := 46.0
var _px := [0.0, 0.0, 0.0]
var _ppx := 0.0
var _ppw := 200.0
var _treeh := 300.0


# ------------------------------------------------------------ ícones (também usados fora da árvore)
static var _gray := false


func _layout() -> void:
	var w := size.x
	_treeh = size.y - BOTTOM - 4.0
	_rowh = (_treeh - HEAD - 6.0) / 8.0
	_icon = clampf(_rowh * 0.8, 22.0, 46.0)
	_seam = _icon * 1.45
	var gap := 8.0
	# quarto painel (Primordiais do Mago Primordial) à direita: tudo cabe numa tela só
	_ppw = clampf(w * 0.2, 150.0, 230.0)
	_ppx = w - _ppw
	var w3 := w - _ppw - gap
	_pw = (w3 - _seam - gap) / 3.0
	_px = [0.0, _pw + _seam, 2.0 * _pw + _seam + gap]
	for i in 3:
		var r: ColorRect = _bgs[i]
		r.position = Vector2(_px[i], 0)
		r.size = Vector2(_pw, _treeh)
	var r4: ColorRect = _bgs[3]
	r4.position = Vector2(_ppx, 0)
	r4.size = Vector2(_ppw, _treeh)


func _ry(t: int) -> float:
	return HEAD + 6.0 + _rowh * (t - 0.5)


func _seam_x() -> float:
	return _pw + _seam * 0.5


func _ctext(c: Control, font: Font, p: Vector2, s: String, fs: int, col: Color) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_string(font, Vector2(maxf(2.0, p.x - w * 0.5), p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _req_lv(id: String) -> String:
	return str(player.magic_req(id))


static func _g(col: Color) -> Color:
	if not _gray:
		return col
	var l := col.r * 0.3 + col.g * 0.55 + col.b * 0.15
	return Color(l * 0.62, l * 0.6, l * 0.58, col.a)


static var _mont_icones := {}      # guardada: solta, a imagem sai da memória antes de a tela mostrar


static func _mont_icone(qual: String) -> Texture2D:
	if not _mont_icones.has(qual):
		_mont_icones[qual] = load("res://assets/vf/montaria/montaria_%s_icone.webp" % qual)
	return _mont_icones[qual]


## Ícone de uma magia primordial: fundo da cor dela e um símbolo simples.
static func _prim_icone(n: CanvasItem, r: Rect2, nome: String, classe: String, t: float) -> void:
	if NecroIcones.ICONES.has("prim:" + nome):
		n.draw_rect(r, Color(0.09, 0.05, 0.13))
		NecroIcones.icone(n, r.grow(-r.size.x * 0.06), "prim:" + nome, _gray)
		return
	if nome == "coruja":      # pintura própria: a cabeça dela contra a lua
		n.draw_texture_rect(CORUJA_ICONE, r, false, Color(0.42, 0.42, 0.45) if _gray else Color.WHITE)
		return
	var sp := Spells.get_spell("prim:" + nome, classe)
	var col: Color = sp.get("color", Color.WHITE)
	var p := r.get_center()
	var s := r.size.x
	n.draw_rect(r, _g(col.darkened(0.82)))
	ElemArt.circle(n, p + Vector2(0, s * 0.06), s * 0.48, _g(Color(col.darkened(0.45), 0.55)))
	var a := _g(col.lightened(0.35))
	var w := maxf(1.5, s * 0.07)
	var u := s * 0.3
	match nome:
		"fenda", "transposicao":
			n.draw_arc(p + Vector2(-u * 0.6, 0), u * 0.55, 0, TAU, 16, a, w)
			n.draw_arc(p + Vector2(u * 0.6, 0), u * 0.55, 0, TAU, 16, a, w)
			n.draw_line(p + Vector2(-u * 0.3, 0), p + Vector2(u * 0.3, 0), a, w)
		"escudo":
			n.draw_colored_polygon(PackedVector2Array([p + Vector2(-u, -u), p + Vector2(u, -u), p + Vector2(u, 0), p + Vector2(0, u * 1.3), p + Vector2(-u, 0)]), a)
		"voar":
			n.draw_arc(p + Vector2(-u * 0.6, 0), u, PI * 0.9, PI * 1.9, 12, a, w)
			n.draw_arc(p + Vector2(u * 0.6, 0), u, PI * 1.1, PI * 2.1, 12, a, w)
		"refracao":
			n.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -u), p + Vector2(u * 0.7, 0), p + Vector2(0, u), p + Vector2(-u * 0.7, 0)]), a)
			for k in 3:
				n.draw_line(p, p + Vector2.from_angle(-0.6 + k * 0.6) * u * 1.4, Color(a, 0.7), w * 0.7)
		"morte", "dizimo":
			n.draw_circle(p + Vector2(0, -u * 0.2), u * 0.8, a)
			n.draw_circle(p + Vector2(-u * 0.3, -u * 0.3), u * 0.2, Color.BLACK)
			n.draw_circle(p + Vector2(u * 0.3, -u * 0.3), u * 0.2, Color.BLACK)
		"silencio":
			n.draw_arc(p, u, 0, TAU, 20, a, w)
			n.draw_line(p + Vector2(-u * 0.7, -u * 0.7), p + Vector2(u * 0.7, u * 0.7), a, w)
		"ruina":
			n.draw_arc(p, u, 0, TAU, 20, a, w)
			n.draw_line(p + Vector2(-u * 1.2, 0), p + Vector2(u * 1.2, 0), a, w * 0.7)
			n.draw_line(p + Vector2(0, -u * 1.2), p + Vector2(0, u * 1.2), a, w * 0.7)
		"ruptura", "eco":
			# duas pontas de triângulo (um polígono que se toca no meio não pode ser triangulado)
			n.draw_colored_polygon(PackedVector2Array([p + Vector2(-u, -u), p + Vector2(u, -u), p]), a)
			n.draw_colored_polygon(PackedVector2Array([p, p + Vector2(u, u), p + Vector2(-u, u)]), a)
		"ascensao":
			n.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -u * 1.2), p + Vector2(u, u * 0.4), p + Vector2(0, 0), p + Vector2(-u, u * 0.4)]), a)
		"colapso", "singularidade":
			for k in 3:
				n.draw_arc(p, u * (0.4 + 0.35 * k), 0, TAU, 18, Color(a, 1.0 - 0.25 * k), w)
		"caos":
			for k in 7:
				n.draw_circle(p + Vector2.from_angle(t * 2.0 + k * 0.9) * u * (0.2 + k * 0.12), s * 0.05, a)
		"aceleracao":
			n.draw_colored_polygon(PackedVector2Array([p + Vector2(-u, -u), p + Vector2(0, 0), p + Vector2(-u, u)]), a)
			n.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -u), p + Vector2(u, 0), p + Vector2(0, u)]), a)
		"materia":
			n.draw_colored_polygon(PackedVector2Array([p + Vector2(-u * 0.5, u), p + Vector2(-u * 0.4, -u * 0.6), p + Vector2(0, -u * 1.2), p + Vector2(u * 0.4, -u * 0.6), p + Vector2(u * 0.5, u)]), a)
		"genese":
			for k in 4:
				n.draw_line(p + Vector2(0, u), p + Vector2((k - 1.5) * u * 0.6, -u), a, w)
		_:
			n.draw_circle(p, u, a)


## Gota/chama: ponta para cima, base redonda.
static func _tear(n: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	var c := p + Vector2(0, s * 0.3)
	var pts := PackedVector2Array([p + Vector2(0, -s)])
	for k in 13:
		var a := -PI * 0.15 + (PI * 1.3) * k / 12.0
		pts.append(c + Vector2(cos(a), sin(a)) * s * 0.55)
	ElemArt.poly(n, pts, col)


## Símbolo pequeno de cada elemento.
static func _motif(n: CanvasItem, p: Vector2, s: float, el: String, col: Color, t := 0.0) -> void:
	match el:
		"fogo":
			_tear(n, p, s * 1.15, _g(col))
			_tear(n, p + Vector2(0, s * 0.3), s * 0.6, _g(Color(1, 0.9, 0.45)))
		"lava":
			ElemArt.circle(n, p, s, _g(Color(0.22, 0.08, 0.04)))
			n.draw_line(p + Vector2(-s * 0.6, -s * 0.2), p + Vector2(s * 0.1, s * 0.15), _g(Color(1, 0.55, 0.1)), maxf(1.0, s * 0.18))
			n.draw_line(p + Vector2(s * 0.1, s * 0.15), p + Vector2(s * 0.5, -s * 0.45), _g(Color(1, 0.55, 0.1)), maxf(1.0, s * 0.15))
			n.draw_line(p + Vector2(s * 0.1, s * 0.15), p + Vector2(0, s * 0.7), _g(Color(1, 0.4, 0.05)), maxf(1.0, s * 0.12))
		"agua":
			_tear(n, p, s * 1.1, _g(col))
			ElemArt.circle(n, p + Vector2(-s * 0.25, s * 0.15), s * 0.2, _g(Color(1, 1, 1, 0.6)))
		"gelo":
			ElemArt.poly(n, PackedVector2Array([p + Vector2(0, -s * 1.2), p + Vector2(s * 0.5, 0), p + Vector2(0, s * 1.0), p + Vector2(-s * 0.5, 0)]), _g(col))
			ElemArt.poly(n, PackedVector2Array([p + Vector2(0, -s * 1.2), p + Vector2(s * 0.5, 0), p]), _g(Color(1, 1, 1, 0.5)))
		"vento":
			for k in 3:
				var rr := s * (0.4 + 0.3 * k)
				ElemArt.arc(n, p + Vector2(k * s * 0.15, 0), rr, PI * 0.9 + t, PI * 2.3 + t, 10, _g(Color(col, 1.0 - k * 0.25)), maxf(1.2, s * 0.2))
		"raio":
			var pts := PackedVector2Array([p + Vector2(s * 0.2, -s * 1.2), p + Vector2(-s * 0.45, s * 0.1), p + Vector2(0, s * 0.1), p + Vector2(-s * 0.2, s * 1.2), p + Vector2(s * 0.5, -s * 0.15), p + Vector2(0, -s * 0.15)])
			ElemArt.poly(n, PackedVector2Array([pts[0], pts[1], pts[2], pts[5]]), _g(col.lightened(0.2)))
			ElemArt.poly(n, PackedVector2Array([pts[5], pts[2], pts[3], pts[4]]), _g(col.lightened(0.2)))
		"terra":
			var b := PackedVector2Array()
			for k in 7:
				var a := TAU * k / 7.0 + 0.3
				b.append(p + Vector2(cos(a), sin(a) * 0.85) * s * (0.85 + 0.18 * sin(k * 2.3)))
			ElemArt.poly(n, b, _g(col.darkened(0.15)))
			ElemArt.circle(n, p + Vector2(-s * 0.25, -s * 0.25), s * 0.3, _g(Color(1, 1, 1, 0.18)))
		"natureza":
			var a0 := p + Vector2(-s * 0.9, s * 0.9)
			var a1 := p + Vector2(s * 0.9, -s * 0.9)
			var nv := Vector2(1, 1).normalized()
			var lf := PackedVector2Array()
			for k in 9:
				var f := k / 8.0
				lf.append(a0.lerp(a1, f) + nv * sin(f * PI) * s * 0.55)
			for k in range(1, 8):
				var f2 := 1.0 - k / 8.0
				lf.append(a0.lerp(a1, f2) - nv * sin(f2 * PI) * s * 0.55)
			ElemArt.poly(n, lf, _g(col))
			n.draw_line(a0, p + Vector2(s * 0.7, -s * 0.7), _g(col.darkened(0.45)), maxf(1.0, s * 0.1))
		_:
			ElemArt.star(n, p, s * 1.2, _g(col))


static func _shield(n: CanvasItem, p: Vector2, s: float, ca: Color, cb: Color) -> void:
	var w := s * 0.42
	var pts := PackedVector2Array([p + Vector2(-w, -s * 0.45), p + Vector2(w, -s * 0.45), p + Vector2(w, s * 0.05), p + Vector2(0, s * 0.5), p + Vector2(-w, s * 0.05)])
	var out := PackedVector2Array()
	for q in pts:
		out.append(p + (q - p) * 1.14)
	ElemArt.poly(n, out, _g(Color(0.85, 0.7, 0.45)))
	ElemArt.poly(n, PackedVector2Array([pts[0], p + Vector2(0, -s * 0.45), p + Vector2(0, s * 0.5), pts[4]]), _g(ca.darkened(0.25)))
	ElemArt.poly(n, PackedVector2Array([p + Vector2(0, -s * 0.45), pts[1], pts[2], p + Vector2(0, s * 0.5)]), _g(cb.darkened(0.25)))
	ElemArt.poly(n, PackedVector2Array([pts[0], pts[1], p + Vector2(w, -s * 0.3), p + Vector2(-w, -s * 0.3)]), _g(Color(1, 1, 1, 0.18)))


static func _figure(n: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	var dk := _g(col.darkened(0.35))
	ElemArt.circle(n, p + Vector2(0, -s * 0.32), s * 0.12, dk)
	ElemArt.poly(n, PackedVector2Array([p + Vector2(-s * 0.2, -s * 0.18), p + Vector2(s * 0.2, -s * 0.18), p + Vector2(s * 0.14, s * 0.18), p + Vector2(-s * 0.14, s * 0.18)]), dk)
	ElemArt.poly(n, PackedVector2Array([p + Vector2(-s * 0.2, -s * 0.16), p + Vector2(-s * 0.36, s * 0.05), p + Vector2(-s * 0.3, s * 0.1), p + Vector2(-s * 0.15, -s * 0.05)]), dk)
	ElemArt.poly(n, PackedVector2Array([p + Vector2(s * 0.2, -s * 0.16), p + Vector2(s * 0.36, s * 0.05), p + Vector2(s * 0.3, s * 0.1), p + Vector2(s * 0.15, -s * 0.05)]), dk)
	ElemArt.poly(n, PackedVector2Array([p + Vector2(-s * 0.14, s * 0.16), p + Vector2(-s * 0.02, s * 0.16), p + Vector2(-s * 0.06, s * 0.45), p + Vector2(-s * 0.18, s * 0.45)]), dk)
	ElemArt.poly(n, PackedVector2Array([p + Vector2(s * 0.02, s * 0.16), p + Vector2(s * 0.14, s * 0.16), p + Vector2(s * 0.18, s * 0.45), p + Vector2(s * 0.06, s * 0.45)]), dk)
	ElemArt.circle(n, p + Vector2(0, -s * 0.34), s * 0.05, _g(col.lightened(0.5)))


static func _ground(n: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	for k in 3:
		var rr := s * (1.0 - k * 0.28)
		var pts := PackedVector2Array()
		for j in 17:
			var a := TAU * j / 16.0
			pts.append(p + Vector2(cos(a) * rr, sin(a) * rr * 0.38))
		ElemArt.polyline(n, pts, _g(Color(col, 0.5 + k * 0.2)), 1.5)


## Medalhão redondo das fusões: as duas cores da classe, uma de cada lado.
static func medal(n: CanvasItem, p: Vector2, rad: float, id: String, classe: String, ok: bool, t := 0.0) -> void:
	_gray = not ok
	var els: Array = Spells.get_spell(id, classe).get("els", Spellbook.elements_of(classe))
	var ca: Color = Spellbook.ELEMENTS[els[0]].cor
	var cb: Color = Spellbook.ELEMENTS[els[1]].cor
	var tier := id.split(":")[1].get_slice("@", 0).to_int()
	ElemArt.circle(n, p, rad + 3, Color(0, 0, 0, 0.9))
	ElemArt.circle(n, p, rad, _g(Color(0.42, 0.46, 0.64)))
	ElemArt.circle(n, p, rad - 2.5, _g(ca.darkened(0.75)))
	# metade do elemento B (direita), por cima
	var half := PackedVector2Array([p])
	for k in 13:
		var a := -PI * 0.5 + PI * k / 12.0
		half.append(p + Vector2(cos(a), sin(a)) * (rad - 2.5))
	ElemArt.poly(n, half, _g(cb.darkened(0.72)))
	ElemArt.circle(n, p - Vector2(rad * 0.3, 0), rad * 0.42, _g(Color(ca, 0.28)))
	ElemArt.circle(n, p + Vector2(rad * 0.3, 0), rad * 0.42, _g(Color(cb, 0.28)))
	var s := rad * 2.0
	match tier:
		3:
			_shield(n, p + Vector2(0, s * 0.02), s * 0.62, ca, cb)
		5:
			_figure(n, p + Vector2(0, s * 0.06), s * 0.78, ca.lerp(cb, 0.5))
			_motif(n, p + Vector2(-s * 0.2, -s * 0.05), s * 0.13, els[0], ca, t)
			_motif(n, p + Vector2(s * 0.2, -s * 0.05), s * 0.13, els[1], cb, t)
		7:
			var a0 := p + Vector2(-s * 0.3, s * 0.3)
			var a1 := p + Vector2(s * 0.24, -s * 0.24)
			ElemArt.ribbon(n, PackedVector2Array([a0, a0.lerp(a1, 0.5) + Vector2(0, -s * 0.08), a1]), s * 0.02, s * 0.09, _g(Color(ca, 0.85)))
			ElemArt.ribbon(n, PackedVector2Array([a0, a0.lerp(a1, 0.5) + Vector2(s * 0.08, 0), a1]), s * 0.02, s * 0.07, _g(Color(cb, 0.85)))
			_motif(n, a1, s * 0.17, els[0], ca, t)
			_motif(n, a1 + Vector2(s * 0.06, s * 0.04), s * 0.12, els[1], cb, t)
		8:
			_ground(n, p + Vector2(0, s * 0.24), s * 0.36, ca.lerp(cb, 0.5))
			_motif(n, p + Vector2(-s * 0.16, -s * 0.12), s * 0.15, els[0], ca, t)
			_motif(n, p + Vector2(s * 0.16, -s * 0.02), s * 0.15, els[1], cb, t)
			_motif(n, p + Vector2(0, -s * 0.28), s * 0.1, els[0], ca, t)
	ElemArt.arc(n, p, rad - 1, 0, TAU, 40, _g(UiKit.ARCANO_LUZ), 1.5)
	if not ok:
		ElemArt.circle(n, p, rad, Color(0, 0, 0, 0.35))
	_gray = false


static func _frame(n: CanvasItem, r: Rect2, ok: bool) -> void:
	var gold := Color(0.50, 0.54, 0.76) if ok else UiKit.FIO
	n.draw_rect(r.grow(1.5), Color(0, 0, 0, 0.95), false, 3.0)
	n.draw_rect(r, gold, false, 1.5)
	# chanfro: luz em cima/esquerda, sombra embaixo/direita
	var a := r.position + Vector2(2, 2)
	var b := r.end - Vector2(2, 2)
	n.draw_line(a, Vector2(b.x, a.y), Color(1, 1, 1, 0.22), 1.0)
	n.draw_line(a, Vector2(a.x, b.y), Color(1, 1, 1, 0.15), 1.0)
	n.draw_line(Vector2(a.x, b.y), b, Color(0, 0, 0, 0.5), 1.0)
	n.draw_line(Vector2(b.x, a.y), b, Color(0, 0, 0, 0.5), 1.0)
	if not ok:
		n.draw_rect(r, Color(0, 0, 0, 0.3))


## Símbolo do tipo de magia (1 a 6) com o elemento.
static func _glyph(n: CanvasItem, p: Vector2, s: float, el: String, tier: int, col: Color, t: float) -> void:
	match tier:
		1:  # projétil
			var a := p + Vector2(-s * 0.36, s * 0.34)
			var b := p + Vector2(s * 0.14, -s * 0.14)
			ElemArt.ribbon(n, PackedVector2Array([a, a.lerp(b, 0.5), b]), s * 0.01, s * 0.11, _g(Color(col, 0.75)), false)
			_motif(n, b + Vector2(s * 0.04, -s * 0.04), s * 0.2, el, col, t)
		2:  # controle: runa em volta
			ElemArt.arc(n, p, s * 0.3, 0, TAU, 28, _g(col.lightened(0.2)), maxf(1.2, s * 0.05))
			for k in 6:
				var a2 := TAU * k / 6.0 + t * 0.4
				var q := p + Vector2(cos(a2), sin(a2)) * s * 0.3
				ElemArt.circle(n, q, s * 0.045, _g(col.lightened(0.4)))
			_motif(n, p, s * 0.16, el, col, t)
			ElemArt.arc(n, p, s * 0.41, 0.3, 1.2, 6, _g(Color(col, 0.6)), 1.2)
			ElemArt.arc(n, p, s * 0.41, PI + 0.3, PI + 1.2, 6, _g(Color(col, 0.6)), 1.2)
		3:  # escudo
			_shield(n, p, s * 0.7, col, col.darkened(0.2))
			_motif(n, p + Vector2(0, -s * 0.02), s * 0.13, el, col.lightened(0.3), t)
		4:  # cone ou linha
			if Spells.LINE.has(el):
				var a3 := p + Vector2(-s * 0.4, s * 0.2)
				var b3 := p + Vector2(s * 0.4, -s * 0.2)
				ElemArt.ribbon(n, PackedVector2Array([a3, a3.lerp(b3, 0.5), b3]), s * 0.05, s * 0.12, _g(Color(col, 0.45)))
				ElemArt.ribbon(n, PackedVector2Array([a3, a3.lerp(b3, 0.5), b3]), s * 0.02, s * 0.05, _g(col.lightened(0.4)))
				_motif(n, b3, s * 0.14, el, col, t)
			else:
				var o := p + Vector2(-s * 0.38, s * 0.36)
				for k in 3:
					var rr2 := s * (0.85 - k * 0.22)
					var fan := PackedVector2Array([o])
					for j in 8:
						var a4 := -PI * 0.5 + PI * 0.5 * j / 7.0
						fan.append(o + Vector2(cos(a4), sin(a4)) * rr2)
					ElemArt.poly(n, fan, _g(Color(col.lightened(0.15 * k), 0.3 + 0.15 * k)))
				_motif(n, p + Vector2(s * 0.12, -s * 0.12), s * 0.12, el, col, t)
				_motif(n, p + Vector2(-s * 0.08, -s * 0.22), s * 0.08, el, col, t)
		5:  # invocação
			_figure(n, p + Vector2(0, s * 0.04), s * 0.86, col)
			_motif(n, p + Vector2(0, -s * 0.03), s * 0.09, el, col.lightened(0.3), t)
		6:  # área
			_ground(n, p + Vector2(0, s * 0.26), s * 0.36, col)
			for k in 3:
				var q2 := p + Vector2((k - 1) * s * 0.22, -s * 0.2 + (k % 2) * s * 0.14)
				n.draw_line(q2 + Vector2(-s * 0.08, -s * 0.16), q2, _g(Color(col, 0.5)), maxf(1.0, s * 0.04))
				_motif(n, q2, s * 0.1, el, col, t)


## Símbolos da Luz (cada magia tem o seu).
static func _luz_glyph(n: CanvasItem, p: Vector2, s: float, tier: int, col: Color, t: float) -> void:
	var c := _g(col.lightened(0.2))
	var w := s * 0.1
	match tier:
		1:  # cura: cruz
			n.draw_rect(Rect2(p - Vector2(w, s * 0.3), Vector2(w * 2, s * 0.6)), c)
			n.draw_rect(Rect2(p - Vector2(s * 0.3, w), Vector2(s * 0.6, w * 2)), c)
			ElemArt.star(n, p + Vector2(s * 0.26, -s * 0.26), s * 0.1, _g(Color.WHITE), t)
		2:  # bênção: sol
			for k in 8:
				var a := TAU * k / 8.0 + t * 0.3
				n.draw_line(p + Vector2(cos(a), sin(a)) * s * 0.2, p + Vector2(cos(a), sin(a)) * s * 0.38, c, maxf(1.0, s * 0.05))
			ElemArt.circle(n, p, s * 0.17, c)
			ElemArt.circle(n, p, s * 0.1, _g(Color(1, 1, 0.92)))
		3:  # corrente de luz: elos
			var pts := PackedVector2Array([p + Vector2(-s * 0.3, s * 0.2), p + Vector2(0, -s * 0.22), p + Vector2(s * 0.3, s * 0.2)])
			ElemArt.polyline(n, pts, c, maxf(1.2, s * 0.05))
			for q in pts:
				ElemArt.circle(n, q, s * 0.1, c)
				ElemArt.circle(n, q, s * 0.05, _g(Color(1, 1, 0.92)))
		4:  # círculo sagrado
			_ground(n, p + Vector2(0, s * 0.12), s * 0.4, col)
			n.draw_rect(Rect2(p + Vector2(-w * 0.7, -s * 0.34), Vector2(w * 1.4, s * 0.42)), c)
			n.draw_rect(Rect2(p + Vector2(-s * 0.15, -s * 0.2), Vector2(s * 0.3, w * 1.4)), c)
		5:  # espírito
			_tear(n, p + Vector2(0, s * 0.04), s * 0.28, Color(c, 0.85))
			ElemArt.circle(n, p + Vector2(0, -s * 0.02), s * 0.08, _g(Color(1, 1, 0.95)))
			for k in 3:
				var a2 := t * 1.5 + TAU * k / 3.0
				ElemArt.star(n, p + Vector2(cos(a2), sin(a2) * 0.6) * s * 0.34, s * 0.06, c)
		6:  # aura de bravura: espada
			ElemArt.arc(n, p, s * 0.34, 0, TAU, 24, _g(Color(col, 0.5)), 1.5)
			ElemArt.poly(n, PackedVector2Array([p + Vector2(0, -s * 0.36), p + Vector2(w * 0.8, -s * 0.22), p + Vector2(w * 0.8, s * 0.12), p + Vector2(-w * 0.8, s * 0.12), p + Vector2(-w * 0.8, -s * 0.22)]), c)
			n.draw_rect(Rect2(p + Vector2(-s * 0.16, s * 0.12), Vector2(s * 0.32, w)), _g(Color(0.85, 0.65, 0.35)))
			n.draw_rect(Rect2(p + Vector2(-w * 0.5, s * 0.12 + w), Vector2(w, s * 0.16)), _g(Color(0.5, 0.35, 0.2)))
		7:  # véu: olho velado
			var eye := PackedVector2Array()
			for k in 13:
				var a3 := PI * k / 12.0
				eye.append(p + Vector2(-cos(a3) * s * 0.36, -sin(a3) * s * 0.17))
			for k in range(1, 12):
				var a4 := PI * k / 12.0
				eye.append(p + Vector2(cos(a4) * s * 0.36, sin(a4) * s * 0.17))
			ElemArt.poly(n, eye, _g(Color(col, 0.75)))
			ElemArt.circle(n, p, s * 0.1, _g(col.darkened(0.6)))
			ElemArt.poly(n, PackedVector2Array([p + Vector2(-s * 0.4, -s * 0.3), p + Vector2(s * 0.4, -s * 0.3), p + Vector2(s * 0.4, 0), p + Vector2(-s * 0.4, 0)]), _g(Color(0.1, 0.08, 0.06, 0.55)))
		8:  # ascensão: asas
			for side in [-1.0, 1.0]:
				var wing := PackedVector2Array([p + Vector2(side * s * 0.05, 0)])
				for k in 6:
					var f := k / 5.0
					wing.append(p + Vector2(side * s * (0.1 + 0.32 * f), -s * (0.32 - 0.1 * f) + f * f * s * 0.5))
				wing.append(p + Vector2(side * s * 0.12, s * 0.2))
				ElemArt.poly(n, wing, c)
			ElemArt.arc(n, p + Vector2(0, -s * 0.3), s * 0.12, 0, TAU, 16, _g(Color(1, 0.95, 0.7)), 1.5)
