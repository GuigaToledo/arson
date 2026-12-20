extends Node2D
## Asas da Ascensão: saem das costas e giram com o personagem (uma de cada elemento do mago).
## Há duas camadas: a que fica atrás do corpo e a que fica na frente; cada asa é desenhada na
## camada certa conforme a direção para onde o personagem está virado. Usado com preload.

var pl: Node
## Esta camada desenha as asas que ficam na frente do corpo?
var frente := false
var _t := 0.0

const ALTURA := 56.0  # onde as asas nascem (altura das omoplatas)

# Ascensão: asas pintadas, renderizadas presas ao osso das costas (ferramentas/sprites3d/asas_luz.py)
const PASTA := "res://assets/vf/magia/luz/"
const DIRS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
static var _meta: Dictionary = {}
var _aberta := 0.0


func _desenha_ascensao() -> void:
	if _meta.is_empty():
		_meta = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "asas.json"))
	var corpo = pl.get("visual")
	if corpo == null:
		return
	var di: int = maxi(0, DIRS.find(str(corpo.dir)))
	# de frente as asas ficam atrás do corpo (e da roupa); de lado e de costas, por cima
	if frente == (str(corpo.dir) in ["S", "SE", "SW"]):
		return
	var anim: String = corpo.anim
	var k: int = corpo._frame
	if _aberta < 0.4 or pl.immortal_t < 0.4:
		anim = "abrir"
		k = clampi(int(minf(_aberta, pl.immortal_t) / 0.1), 0, 3)
	elif not _meta.anims.has(anim):
		anim = "idle"
	var m: Dictionary = _meta.anims[anim]
	var q := Vector2(m.quadro[0], m.quadro[1])
	var esc: float = _meta.escala
	draw_texture_rect_region(preload("res://scripts/world/luz_tex.gd").tex("asas_" + anim), Rect2(-Vector2(m.pe[0], m.pe[1]) * esc, q * esc),
		Rect2(Vector2((k % int(m.n)) * q.x, di * q.y), q))


func _ready() -> void:
	z_index = 3 if frente else -1


func _process(d: float) -> void:
	_t += d
	_aberta = _aberta + d if pl != null and pl.immortal_t > 0.0 else 0.0
	visible = pl != null and (pl.immortal_t > 0.0 or pl.voando) and not pl.dead and not pl.get("sem_asas")
	if visible:
		var corpo: Node2D = pl.get("visual")
		position.y = corpo.position.y if corpo != null else 0.0   # voando, sobem com o corpo
		queue_redraw()


func _draw() -> void:
	if pl == null:
		return
	if pl.immortal_t > 0.0:
		_desenha_ascensao()
		return
	var tela := Iso.dir_vector(pl.facing)
	if tela.length() < 0.01:
		tela = Vector2.DOWN
	# direção no chão (a tela é achatada pela metade na vertical)
	var d := Vector2(tela.x, tela.y * 2.0).normalized()
	var lado := Vector2(-d.y, d.x)
	var bate := sin(_t * 3.2)
	var cols: Array = [Spellbook.ELEMENTS[pl.elem_a()].cor, Spellbook.ELEMENTS[pl.elem_b()].cor]
	# aparece abrindo e some fechando
	var abre := clampf(minf(_t * 3.0, pl.immortal_t * 1.5), 0.15, 1.0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		# a ponta da asa vai para o lado e um pouco para trás; profundidade > 0 = mais perto da câmera
		var ponta_chao := lado * s * 0.9 - d * (0.45 - 0.12 * bate)
		var prof := ponta_chao.y - d.y * 0.15
		var na_frente := prof > 0.12 if absf(d.y) < 0.75 else d.y < 0.0
		if na_frente != frente:
			continue
		_asa(s, d, lado, cols[i], bate, abre)


## Ponto da asa: u = quanto para fora do corpo (px), v = altura acima das costas (px).
func _p(u: float, v: float, s: float, d: Vector2, lado: Vector2, tras: float) -> Vector2:
	var chao := lado * s * u * 0.92 - d * (6.0 + u * tras)
	return Vector2(chao.x, chao.y * 0.5 - ALTURA - v)


func _asa(s: float, d: Vector2, lado: Vector2, cor: Color, bate: float, abre: float) -> void:
	var tras := 0.42 - 0.14 * bate
	var larg := 1.0 * abre
	var sobe := bate * 9.0
	# ossos: ombro -> cotovelo -> pulso -> ponta
	var osso := [Vector2(2, 0), Vector2(22 * larg, 24 + sobe * 0.5), Vector2(44 * larg, 30 + sobe), Vector2(72 * larg, 14 + sobe * 1.7)]
	var claro := cor.lightened(0.7)
	var escuro := cor.darkened(0.25)
	# halo de luz atrás das penas
	var halo := PackedVector2Array()
	for q in osso:
		halo.append(_p(q.x * 1.06, q.y + 5.0, s, d, lado, tras))
	halo.append(_p(60 * larg, -22 + sobe, s, d, lado, tras))
	halo.append(_p(24 * larg, -30, s, d, lado, tras))
	SpellArt.poly(self, halo, Color(cor, 0.16))
	# penas longas (rêmiges), da ponta para dentro
	for k in range(13, -1, -1):
		var f := k / 13.0
		var raiz := _ao_longo(osso, f)
		var comp := lerpf(24.0, 50.0, sin(f * PI * 0.62)) * (0.55 + 0.45 * abre)
		var ang := lerpf(1.62, 0.35, f)  # para baixo perto do corpo, abrindo para fora na ponta
		var fim := raiz + Vector2(cos(ang) * comp, -sin(ang) * comp + sin(_t * 3.2 - f * 2.0) * 3.0)
		_pena(raiz, fim, 5.2, escuro.lerp(cor, f), claro, s, d, lado, tras)
	# penas médias e pequenas por cima (cobertura)
	for k in range(10, -1, -1):
		var f := k / 11.0
		var raiz := _ao_longo(osso, f) + Vector2(0, 1.0)
		var ang := lerpf(1.5, 0.55, f)
		var comp := lerpf(14.0, 24.0, sin(f * PI))
		_pena(raiz, raiz + Vector2(cos(ang) * comp, -sin(ang) * comp), 4.4, cor.lightened(0.25), claro, s, d, lado, tras)
	# borda de ataque brilhante
	var borda := PackedVector2Array()
	for k in 14:
		var q := _ao_longo(osso, k / 13.0)
		borda.append(_p(q.x, q.y + 2.0, s, d, lado, tras))
	ElemArt.polyline(self, borda, Color(cor, 0.55), 5.0)
	ElemArt.polyline(self, borda, Color(1, 1, 0.95, 0.95), 1.8)
	# fagulhas do elemento caindo das penas
	for k in 5:
		var f := fmod(_t * 0.55 + k * 0.21 + (0.1 if s > 0 else 0.0), 1.0)
		var q := _ao_longo(osso, 0.3 + 0.14 * k)
		var pp := _p(q.x + 14.0, q.y - 26.0 - f * 34.0, s, d, lado, tras)
		ElemArt.circle(self, pp, 1.8 * (1.0 - f) + 0.4, Color(claro, 0.9 * (1.0 - f)))


func _ao_longo(pts: Array, f: float) -> Vector2:
	var n := pts.size() - 1
	var x := clampf(f, 0.0, 0.999) * n
	var i := int(x)
	return (pts[i] as Vector2).lerp(pts[i + 1], x - i)


## Uma pena: lâmina afilada com haste clara.
func _pena(raiz: Vector2, fim: Vector2, largura: float, cor: Color, claro: Color, s: float, d: Vector2, lado: Vector2, tras: float) -> void:
	var dir := (fim - raiz).normalized()
	var nor := Vector2(-dir.y, dir.x) * largura * 0.5
	var meio := raiz.lerp(fim, 0.55)
	var pts := [raiz, meio + nor, raiz.lerp(fim, 0.86) + nor * 0.62, fim, raiz.lerp(fim, 0.86) - nor * 0.62, meio - nor]
	var proj := PackedVector2Array()
	for q: Vector2 in pts:
		proj.append(_p(q.x, q.y, s, d, lado, tras))
	SpellArt.poly(self, proj, Color(cor, 0.9))
	var haste := PackedVector2Array([_p(raiz.x, raiz.y, s, d, lado, tras), _p(meio.x, meio.y, s, d, lado, tras), _p(fim.x, fim.y, s, d, lado, tras)])
	ElemArt.polyline(self, haste, Color(claro, 0.85), 1.0)
