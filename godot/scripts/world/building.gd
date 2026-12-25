class_name Building
extends Node
## Prédio entrável: piso e paredes dos fundos (embaixo de tudo), parede da frente + telhado em
## tiras ordenadas pela profundidade (somem quando o jogador entra), paredes com colisão, porta
## que abre e móveis sem colisão. Arte gerada por ferramentas/desenhar_interiores.py.

const OBJ := "res://assets/objetos/"
const TW_T := 0.27          # espessura da parede em tiles (0,42 m)
const DOOR_W := 1.7         # largura do vão da porta em tiles
const PX_M := 46.0          # pixels por metro na vertical
const TIRA := 64.0          # largura (px) de cada tira da frente
const M_TILE := 1.556       # metros por tile
## Por tipo: [altura da parede (m), janelas das paredes da frente/fundos, janelas dos lados], em
## tiles a partir da quina. Iguais às da arte (ferramentas/desenhar_interiores.py).
const FACHADAS := {
	"casa_a": [3.1, [1.2, 5.0], [1.5, 3.8]], "casa_b": [3.1, [1.4, 5.8], [1.6, 4.4]],
	"casinha_a": [2.9, [1.0], [1.5]], "casinha_b": [2.9, [1.0, 6.0], [1.5]],
	"capela": [3.6, [1.4, 6.6], [1.6]], "loja": [3.2, [1.2, 3.0], [1.8, 4.8]],
	"ferraria": [3.4, [1.4], [2.0, 4.6]], "guilda": [3.9, [1.5, 3.3, 8.2, 10.2], [2.2, 5.0]],
	"templo": [4.2, [1.6, 3.6, 7.4, 9.4], [1.8, 4.6]], "salao": [5.2, [2.0, 4.4, 11.6, 14.0], [2.6, 5.6, 8.4]],
}
## Aparência própria do prédio (ferramentas/predios3d): só muda o lado de fora. O que cada uma tem de altura, janelas e
## coisas que barram a passagem está em data/peles_predio.json.
const PELES := "res://assets/predios/"
const MEIA_JANELA := 0.55   # folga (tiles) para cada lado do meio da janela

var id := ""
var tipo := ""
var rect := Rect2()
var og := Vector2.ZERO
var door_u := 3.0
var isl: Node2D
var door: Node2D
var sem_porta := false   # ruínas da vila: só o vão, sem folha
## Girado: o prédio é espelhado (x e y trocados), com a porta virada para o outro lado
## (direita na tela, em vez da esquerda). "rect" já vem com a largura e a altura trocadas.
var giro := false
## Porta nos fundos (parede de trás no desenho). Com o giro, dá as quatro direções.
var atras := false
var _tiras: Array = []
var pele := ""
var _fade := 1.0
var _open := 0.0
var _lights: Array = []
## Arrumação própria deste prédio (predios.json, feita no editor de mapas); null = a da loja ou do tipo.
var moveis_proprios = null
var enfeites_proprios = null
## Nome dado à casa no editor de mapas: aparece na placa da porta.
var nome_placa := ""
## Onde ficam as bancadas de trabalho desta casa: {qual: [x, y]}, em tiles do desenho original.
var bancadas_proprias := {}
## Onde fica quem atende, as luzes e os bichos deste prédio (ferramentas/interiores_oficio.py).
var npc_proprio = null
var luzes_proprias = null
var bichos: Array = []
var ronda: Array = []          # caminho de quem trabalha andando lá dentro (tratador, moleiro)
var repouso = null             # onde o dono fica à noite, livre de móveis e com a porta em linha reta
const PISO := ["mov_tapete_g", "mov_tapete_p", "mov_pele_urso", "mov_palha_chao"]      # ficam no chão, por baixo de todos

static var _layout := {}
static var _tipos := {}
static var _anchors := {}
static var _peles := {}


## Posição da porta (tiles a partir da quina esquerda da fachada); fonte: data/tipos_predio.json.
static func porta_de(tipo_: String, largura: float) -> float:
	if _tipos.is_empty():
		var p = JSON.parse_string(FileAccess.get_file_as_string("res://data/tipos_predio.json"))
		_tipos = p.get("tipos", {}) if p is Dictionary else {"_": {}}
	var t = _tipos.get(tipo_)
	return float(t["porta"]) if t is Dictionary and t.has("porta") else largura * 0.5


static func layout(tipo_: String) -> Dictionary:
	if _layout.is_empty():
		var p = JSON.parse_string(FileAccess.get_file_as_string("res://data/interiores.json"))
		_layout = p if p is Dictionary else {"_": {}}
	return _layout.get(tipo_, {})


static func anchor(nm: String) -> Array:
	if _anchors.is_empty():
		var p = JSON.parse_string(FileAccess.get_file_as_string(OBJ + "ancoras.json"))
		_anchors = p if p is Dictionary else {"_": 0}
	var a = _anchors.get(nm)
	return a if a is Array else [0.0, 0.0]


static func peles() -> Dictionary:
	if _peles.is_empty():
		var p = JSON.parse_string(FileAccess.get_file_as_string("res://data/peles_predio.json"))
		_peles = p if p is Dictionary else {"_": {}}
	return _peles


## O que esta aparência tem ({} = a comum do tipo). Com a porta nos fundos não há desenho próprio.
func da_pele() -> Dictionary:
	return {} if pele == "" or atras else peles().get(pele, {})


func usar_arrumacao(d: Dictionary) -> void:
	pele = str(d.get("pele", ""))
	moveis_proprios = d.get("moveis")
	enfeites_proprios = d.get("enfeites")
	bancadas_proprias = d.get("bancadas", {})
	npc_proprio = d.get("npc")
	luzes_proprias = d.get("luzes")
	bichos = d.get("bichos", [])
	ronda = d.get("ronda", [])
	repouso = d.get("repouso")
	nome_placa = str(d.get("nome", ""))
	atras = bool(d.get("atras", false))


## Móveis deste prédio: [nome, x, y, largura, fundo, colide].
func moveis() -> Array:
	var lista: Array = moveis_proprios if moveis_proprios is Array else loja_de(id).get("moveis", layout(tipo).get("moveis", []))
	return livrar_porta(lista, porta_de(tipo, medida().x), medida()) if atras else lista


## Com a porta nos fundos, o móvel que taparia a porta vai para a parede da
## frente (onde a porta deixou de estar).
static func livrar_porta(lista: Array, du: float, tam: Vector2) -> Array:
	var vao := Rect2(du - DOOR_W * 0.5 - 0.1, 0.0, DOOR_W + 0.2, 1.2)
	return lista.map(func(m: Array) -> Array:
		if not vao.intersects(Rect2(float(m[1]), float(m[2]), float(m[3]), float(m[4]))):
			return m
		var n := m.duplicate()
		n[2] = tam.y - float(m[2]) - float(m[4])
		return n)


func enfeites() -> Array:
	return enfeites_proprios if enfeites_proprios is Array else loja_de(id).get("enfeites", [])


## Tamanho do prédio como foi desenhado (sem o giro).
func medida() -> Vector2:
	return Vector2(rect.size.y, rect.size.x) if giro else rect.size


## Deslocamento dentro do prédio (em tiles, do desenho original) no mundo.
func local(p: Vector2) -> Vector2:
	return Vector2(p.y, p.x) if giro else p


## Ponto diante da porta, a "fora" tiles para o lado de fora (negativo = para dentro).
func porta(fora := 0.0) -> Vector2:
	return og + local(Vector2(door_u, -fora if atras else medida().y + fora))


## Ponto (em tiles) onde o morador do prédio fica.
func npc_spot() -> Vector2:
	var m := medida()
	var n: Array = npc_proprio if npc_proprio is Array else layout(tipo).get("npc", [m.x * 0.5, m.y * 0.5])
	var q := Vector2(float(n[0]), float(n[1]))
	if atras and npc_proprio is Array:
		q.y = m.y - q.y
	for mv in moveis():      # quem atende fica atrás do balcão, nunca dentro dele
		var r := Rect2(float(mv[1]), float(mv[2]), float(mv[3]), float(mv[4])).grow(0.3)
		if str(mv[0]).begins_with("mov_balcao") and r.has_point(q):
			if r.size.x >= r.size.y:
				q.y = r.position.y - 0.15
			else:
				q.x = r.position.x - 0.15
	return og + local(q)


## Dá para passar voando pela parede neste ponto? "lado": 0 frente, 1 fundos, 2 e 3 laterais;
## "u": posição ao longo da parede, em tiles do desenho original.
func passagem(lado: int, u: float) -> bool:
	if lado == (1 if atras else 0) and absf(u - door_u) <= DOOR_W * 0.5:
		return true
	var f: Array = FACHADAS.get(tipo, [3.1, [], []])
	var dp := da_pele()
	if not dp.is_empty():
		f = [dp.altura, dp.janelas_f, dp.janelas_l]
	for j: float in f[1 if lado < 2 else 2]:
		if absf(u - (j + 0.45 / M_TILE)) <= MEIA_JANELA:
			return true
	return false


## Altura (px na tela) do telhado em cima do ponto (em tiles do mundo).
func altura_telhado(g: Vector2) -> float:
	var h := medida().y
	var meio := 1.0 - clampf(absf(local(g - og).y - h * 0.5) / (h * 0.5 + 0.35), 0.0, 1.0)
	var parede := float(FACHADAS.get(tipo, [3.1])[0])
	var dp := da_pele()
	if not dp.is_empty():
		return lerpf(float(dp.altura), minf(float(dp.telhado), float(dp.altura) + 4.6), meio) * PX_M
	return (parede + minf(h * M_TILE * 0.3, 4.6) * meio) * PX_M


func build(island: Node2D, fundos: Node2D, ents: Node2D) -> void:
	add_to_group("predios")
	isl = island
	og = rect.position
	door_u = porta_de(tipo, medida().x)
	name = "Predio_" + id
	_build_fundo(fundos)
	_build_frente(ents)
	_build_walls()
	if not sem_porta:
		_build_door(ents)
	_build_salientes()
	_build_decor(ents, fundos)
	_build_bichos(ents)
	if "--grade-predios" in OS.get_cmdline_user_args():
		_build_grade()


## Depuração: contorno do chão (branco), topo das paredes a 3 m (amarelo) e vão da porta (verde).
func _build_grade() -> void:
	var w := medida().x
	var h := medida().y
	for z in [0.0, 3.0]:
		var l := Line2D.new()
		l.width = 2.0
		l.default_color = Color.WHITE if z == 0.0 else Color.YELLOW
		l.z_index = 100
		for q in [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h), Vector2(0, 0)]:
			l.add_point(_grid(q) + Vector2(0, -z * PX_M))
		isl.add_child(l)
	var g := Line2D.new()
	g.width = 4.0
	g.default_color = Color.GREEN
	g.z_index = 101
	g.add_point(_grid(Vector2(door_u - DOOR_W * 0.5, h)))
	g.add_point(_grid(Vector2(door_u + DOOR_W * 0.5, h)))
	isl.add_child(g)


func _grid(p: Vector2) -> Vector2:
	return Iso.to_screen(og + local(p))


func _build_fundo(fundos: Node2D) -> void:
	var nm := tipo + ("_costas_fundo" if atras else "_fundo")
	var tex: Texture2D = load(OBJ + nm + ".png")
	if tex == null:
		return
	var a := anchor(nm)
	var s := float(a[2]) if a.size() > 2 else 0.5
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.scale = Vector2(-s if giro else s, s)
	sp.offset = -Vector2(float(a[0]), float(a[1]))
	sp.position = Iso.to_screen(og)
	sp.name = "Fundo_" + id
	fundos.add_child(sp)


var _acesas: Array[Tira] = []      # o que brilha à noite na fachada
var _de_dentro: Array = []         # luzes do interior
var _relogio := 0.0


class Tira extends Node2D:
	var tex: Texture2D
	var src := Rect2()
	var dst := Rect2()

	func _draw() -> void:
		draw_texture_rect_region(tex, dst, src)


func _build_frente(ents: Node2D) -> void:
	var nm := tipo + ("_costas_frente" if atras else "_frente")
	var dp := da_pele()
	var tex: Texture2D = load(OBJ + nm + ".png") if dp.is_empty() else load(PELES + pele + ".webp")
	if tex == null:
		return
	var acesa: Texture2D = null if dp.is_empty() else load(PELES + pele + "_luz.webp")
	var a: Array = anchor(nm) if dp.is_empty() else dp.ancora
	var s := float(a[2]) if a.size() > 2 else 0.5
	var o := Iso.to_screen(og)
	var top_left := o - Vector2(float(a[0]), float(a[1])) * s
	var size := tex.get_size() * s
	var w := medida().x
	var h := medida().y
	var n := int(ceil(size.x / TIRA))
	for i in n:
		var x0 := top_left.x + i * TIRA
		var wd := minf(TIRA, top_left.x + size.x - x0)
		var sxc := x0 + wd * 0.5 - o.x
		var sum_rel := sxc / 64.0 + 2.0 * h if sxc <= (w - h) * 64.0 else 2.0 * w - sxc / 64.0
		var t := Tira.new()
		t.tex = tex
		var cx := x0 + wd * 0.5
		if giro:
			cx = 2.0 * o.x - cx
			t.scale.x = -1.0
		t.position = Vector2(cx, o.y + sum_rel * 32.0)
		t.dst = Rect2(-wd * 0.5 - 0.4, top_left.y - t.position.y, wd + 0.8, size.y)
		t.src = Rect2((x0 - top_left.x - 0.4) / s, 0, (wd + 0.8) / s, tex.get_height())
		t.name = "Frente_%s_%d" % [id, i]
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ents.add_child(t)
		_tiras.append(t)
		if acesa != null:       # janelas e lampiões, que a noite não escurece
			var j := Tira.new()
			j.tex = acesa
			j.dst = t.dst
			j.src = Rect2(t.src.position * 0.5, t.src.size * 0.5)
			j.material = DayNight.aceso()
			j.texture_filter = t.texture_filter
			j.visible = false
			t.add_child(j)
			_acesas.append(j)


func _poly(body: StaticBody2D, x0: float, y0: float, x1: float, y1: float) -> void:
	var cp := CollisionPolygon2D.new()
	cp.polygon = PackedVector2Array([_grid(Vector2(x0, y0)), _grid(Vector2(x1, y0)), _grid(Vector2(x1, y1)), _grid(Vector2(x0, y1))])
	body.add_child(cp)


func _build_walls() -> void:
	var w := medida().x
	var h := medida().y
	var body := StaticBody2D.new()
	body.name = "Paredes_" + id
	_poly(body, 0, 0, TW_T, h)
	_poly(body, w - TW_T, 0, w, h)
	var d0 := door_u - DOOR_W * 0.5
	var d1 := door_u + DOOR_W * 0.5
	var inteira := h - TW_T if atras else 0.0  # a parede sem porta
	var com_vao := 0.0 if atras else h - TW_T
	_poly(body, 0, inteira, w, inteira + TW_T)
	_poly(body, 0, com_vao, d0, com_vao + TW_T)
	_poly(body, d1, com_vao, w, com_vao + TW_T)
	isl.add_child(body)


## Alpendres, fornos e pilhas de lenha encostados do lado de fora: [x, y, largura, fundo] em tiles do desenho.
func _build_salientes() -> void:
	var l: Array = da_pele().get("solidos", [])
	if l.is_empty():
		return
	var corpo := StaticBody2D.new()
	corpo.name = "Fora_" + id
	for r: Array in l:
		_poly(corpo, float(r[0]), float(r[1]), float(r[0]) + float(r[2]), float(r[1]) + float(r[3]))
	isl.add_child(corpo)


## Folha única da porta, com topo arredondado. Gira para dentro quando o jogador chega perto e
## fica translúcida ao abrir, para não esconder quem está atrás dela.
class Porta extends Node2D:
	var og := Vector2.ZERO
	var u := 3.0
	var hy := 0.0
	var open := 0.0
	var giro := false
	var arte: Texture2D  # madeira e ferragens (assets/predios/porta_*.webp)
	var dentro := -1.0  # para que lado (em y) a folha abre

	func _p(gx: float, gy: float, z: float) -> Vector2:
		return Iso.to_screen(og + (Vector2(gy, gx) if giro else Vector2(gx, gy))) - position + Vector2(0, -z)

	## contorno da folha: base reta e topo em semicírculo (n passos)
	func _contorno(hx: float, hy_: float, tx: float, ty: float, hgt: float) -> PackedVector2Array:
		var r := Building.DOOR_W / 0.643 * 0.5 * Building.PX_M  # raio do arco em px (igual ao da parede)
		var pts := PackedVector2Array([_p(hx, hy_, 0), _p(tx, ty, 0), _p(tx, ty, hgt - r)])
		var n := 8
		for i in range(1, n):
			var t := float(i) / n
			var ang := t * PI
			var f := 0.5 - 0.5 * cos(ang)          # 0..1 ao longo da folha
			var gx := lerpf(tx, hx, f)
			var gy := lerpf(ty, hy_, f)
			pts.append(_p(gx, gy, hgt - r + r * sin(ang)))
		pts.append(_p(hx, hy_, hgt - r))
		return pts

	func _draw() -> void:
		var hx := u - Building.DOOR_W * 0.5
		var a := open * 1.65
		var lw := Building.DOOR_W
		var tx := hx + lw * cos(a)
		var ty := hy + dentro * lw * sin(a)
		var hgt := 2.7 * Building.PX_M
		var al := 1.0 - 0.8 * open
		var sh := 0.78 + 0.22 * cos(a * 0.9)
		var poly := _contorno(hx, hy, tx, ty, hgt)
		if arte != null:
			var r := Building.DOOR_W / 0.643 * 0.5 * Building.PX_M
			var uv := PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, r / hgt)])
			for i in range(1, 8):
				var ang := float(i) / 8.0 * PI
				uv.append(Vector2(0.5 + 0.5 * cos(ang), (r - r * sin(ang)) / hgt))
			uv.append(Vector2(0, r / hgt))
			draw_colored_polygon(poly, Color(sh, sh, sh, al), uv, arte)
			return
		draw_colored_polygon(poly, Color(0.34 * sh, 0.21 * sh, 0.1 * sh, al))
		for k in [0.25, 0.5, 0.75]:
			var gx := lerpf(hx, tx, k)
			var gy := lerpf(hy, ty, k)
			draw_line(_p(gx, gy, 2.0), _p(gx, gy, hgt * 0.8), Color(0.16, 0.09, 0.04, 0.8 * al), 1.4)
		for z in [0.28, 0.62]:
			draw_line(_p(hx, hy, hgt * z), _p(tx, ty, hgt * z), Color(0.1, 0.1, 0.11, al), 3.0)
		draw_circle(_p(hx, hy, hgt * 0.45) * 0.2 + _p(tx, ty, hgt * 0.45) * 0.8, 2.2, Color(0.75, 0.62, 0.3, al))
		var cont := poly.duplicate()
		cont.append(poly[0])
		draw_polyline(cont, Color(0.12, 0.07, 0.03, al), 2.0)


func _build_door(ents: Node2D) -> void:
	door = Porta.new()
	var d := door as Porta
	d.og = og
	d.u = door_u
	d.giro = giro
	var dp := da_pele()
	if not dp.is_empty():
		d.arte = load(PELES + str(dp.get("porta", "porta_carvalho")) + ".webp")
	d.hy = TW_T * 0.5 if atras else medida().y - TW_T * 0.5
	d.dentro = 1.0 if atras else -1.0  # a folha abre para dentro da casa
	d.position = Iso.to_screen(og + local(Vector2(door_u, d.hy + 0.02)))
	d.name = "Porta_" + id
	ents.add_child(d)


const Enfeite := preload("res://scripts/world/decor_loja.gd")
static var _lojas := {}


## O que as lojas mudam neste prédio (data/lojas_interior.json).
static func loja_de(id_: String) -> Dictionary:
	if _lojas.is_empty():
		var p = JSON.parse_string(FileAccess.get_file_as_string("res://data/lojas_interior.json"))
		_lojas = p if p is Dictionary else {"_": ""}
	var l = _lojas.get(id_)
	return l if l is Dictionary else {}


## Enfeites das lojas e a placa ao lado da porta.
func _build_loja(ents: Node2D, loja: Dictionary) -> void:
	for e: Array in enfeites():
		var onde := Vector2(float(e[1]), float(e[2]))
		var apoio := Vector2(float(e[4]), float(e[5])) if e.size() > 5 else onde
		var base := Node2D.new()
		base.name = "Enfeite_" + str(e[0])
		base.position = Iso.to_screen(og + local(apoio))
		var d: Node2D = Enfeite.new()
		d.tipo = str(e[0])
		d.position = Iso.to_screen(og + local(onde)) - base.position
		if e.size() > 6 and int(e[6]) == 1:  # girado no editor de mapas
			d.scale.x = -1.0
		if e.size() > 3:
			if e[3] is String:
				d.cor = Color.html(e[3])
			else:
				d.alto = float(e[3])
		base.add_child(d)
		base.add_to_group("enfeites")
		ents.add_child(base)
	var placa := str(loja.get("placa", ""))  # o símbolo da loja
	if bool(da_pele().get("placa", false)):
		placa = ""   # a placa entalhada já faz parte do desenho
	if (placa != "" or nome_placa != "") and not sem_porta and da_pele().is_empty():
		var base := Node2D.new()
		base.name = "Placa_" + id
		base.position = Iso.to_screen(porta(0.35))
		var p: Node2D = Enfeite.new()
		p.tipo = "placa"
		p.texto = placa
		p.nome = nome_placa
		p.eixo = Iso.to_screen(og + local(Vector2(1, 0))) - Iso.to_screen(og + local(Vector2.ZERO))
		p.position = Vector2(0, -140)
		base.add_child(p)
		ents.add_child(base)


## Montarias de verdade nas baias do estábulo: respiram, mexem a cabeça e olham para o corredor. [tipo, x, y, direção]
func _build_bichos(ents: Node2D) -> void:
	for d: Array in bichos:
		var a: Node2D = load("res://scripts/world/bicho_baia.gd").new()
		a.tipo = str(d[0])
		a.lado = int(d[3])
		a.position = Iso.to_screen(og + local(Vector2(float(d[1]), float(d[2]))))
		ents.add_child(a)


func _build_decor(ents: Node2D, fundos: Node2D) -> void:
	var lay := layout(tipo)
	var loja := loja_de(id)
	_build_loja(ents, loja)
	for m in moveis():
		var nm: String = m[0]
		var tex: Texture2D = load(OBJ + nm + ".png")
		if tex == null:
			continue
		var a := anchor(nm)
		var corner := Vector2(float(m[1]), float(m[2]))
		var ocupa := Vector2(float(m[3]), float(m[4]))  # já trocado se o móvel foi girado
		var virado: bool = m.size() > 6 and int(m[6]) == 1
		var arte := Vector2(ocupa.y, ocupa.x) if virado else ocupa  # como foi desenhado
		var center := corner + ocupa * 0.5
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		sp.scale = Vector2(-0.5 if giro != virado else 0.5, 0.5)
		sp.position = Iso.to_screen(og + local(center))
		# o recuo é medido no desenho original; a escala negativa espelha junto
		sp.offset = (Iso.to_screen(og - arte * 0.5) - Iso.to_screen(og)) / 0.5 - Vector2(float(a[0]), float(a[1]))
		sp.name = "Deco_" + nm
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		(fundos if PISO.has(nm) else ents).add_child(sp)
		if m.size() > 5 and int(m[5]) == 1:
			var cb := StaticBody2D.new()
			cb.name = "ColMovel_" + nm
			var ins := 0.04
			var x0 := float(m[1]) + ins
			var y0 := float(m[2]) + ins
			var x1 := float(m[1]) + float(m[3]) - ins
			var y1 := float(m[2]) + float(m[4]) - ins
			_poly(cb, x0, y0, x1, y1)
			isl.add_child(cb)
	var cores := {"fogo": [Color(1.0, 0.55, 0.22), 1.1, 1.8], "sala": [Color(1.0, 0.8, 0.5), 0.75, 2.2], "vela": [Color(1.0, 0.75, 0.4), 0.8, 1.9]}
	for l in (luzes_proprias if luzes_proprias is Array else lay.get("luzes", [])):
		var c: Array = cores.get(str(l[2]), cores["sala"])
		var li := LightKit.make(c[0], c[1], c[2], false, 0.12)
		li.range_item_cull_mask = 3
		li.position = Iso.to_screen(og + local(Vector2(float(l[0]), float(l[1])))) + Vector2(0, -60)
		isl.add_child(li)
		if not da_pele().is_empty():  # a luz de dentro só aparece com o telhado aberto
			li.visible = false
			_de_dentro.append(li)


var _aberta := false
var _de_tras: Array = []


## Com o telhado aberto, árvore, feno ou cerca atrás das paredes do fundo aparecia por cima delas: some enquanto o
## jogador está dentro. Gente e bichos continuam.
func _esconder_de_tras(sim: bool) -> void:
	if not sim:
		for n in _de_tras:
			if is_instance_valid(n):
				n.remove_meta("atras_da_casa")
				n.visible = true
		_de_tras.clear()
		return
	var ents = isl.get("entities")
	if ents == null:
		return
	var perto := Rect2(og, rect.size).grow_individual(3.2, 3.2, 0.0, 0.0)
	for n in ents.get_children():
		if not (n is Node2D) or n is Actor or n is Light2D or not (n.visible or n.is_in_group("cenario")):
			continue
		var g := Iso.to_grid(n.global_position)
		if perto.has_point(g) and (g.x < og.x or g.y < og.y) and not (g.x < og.x and g.y > og.y + rect.size.y - 0.3):
			n.visible = false
			n.set_meta("atras_da_casa", true)
			_de_tras.append(n)


func _process(delta: float) -> void:
	var pl = isl.get("player")
	if pl == null or not is_instance_valid(pl):
		return
	var gp: Vector2 = Iso.to_grid(pl.global_position)
	var no_alto: bool = pl.no_alto   # voando por cima dos telhados: não entra em casa nenhuma
	var inside := not no_alto and gp.x > og.x + 0.1 and gp.x < og.x + rect.size.x - 0.1 and gp.y > og.y + 0.1 and gp.y < og.y + rect.size.y - 0.05
	if inside:      # na porta quem está montado desce (world/montaria.gd)
		pl.set_meta("dentro_de_casa", self)
		pl.MontariaDe.descer(pl)
	elif pl.has_meta("dentro_de_casa") and pl.get_meta("dentro_de_casa") == self:
		pl.remove_meta("dentro_de_casa")
	_relogio -= delta
	if _relogio <= 0.0 and not _acesas.is_empty():
		_relogio = 0.7
		var e := DayNight.escuro()
		for j: Tira in _acesas:
			j.visible = e > 0.01
			j.modulate.a = e
	var alvo := 0.0 if inside else (0.38 if not no_alto and _atras(pl.global_position) else 1.0)
	var f := move_toward(_fade, alvo, delta * 3.5)
	if f != _fade:
		_fade = f
		for li in _de_dentro:
			li.visible = f < 0.75 and inside
		for t: Tira in _tiras:
			t.modulate.a = _fade
			t.visible = _fade > 0.01
	var dc := porta()
	if inside != _aberta:
		_aberta = inside
		_esconder_de_tras(inside)
	var near := not no_alto and gp.distance_to(dc) < 2.2
	var o := move_toward(_open, 1.0 if near and door != null else 0.0, delta * 2.6)
	if o != _open and door != null:
		_open = o
		(door as Porta).open = _open
		door.queue_redraw()


## O jogador está atrás da fachada/telhado (seria escondido por ela): a casa fica translúcida,
## como as árvores. Só olha as tiras quando ele está perto do prédio.
func _atras(pp: Vector2) -> bool:
	var gp := Iso.to_grid(pp)
	var r := Rect2(og, rect.size).grow(5.0 if pele == "" else 9.0)
	if not r.has_point(gp):
		return false
	var corpo := pp + Vector2(0, -35)
	for t: Tira in _tiras:
		if pp.y >= t.position.y:
			continue
		var lx := corpo.x - t.position.x
		if t.scale.x < 0.0:
			lx = -lx
		if t.dst.grow(4.0).has_point(Vector2(lx, corpo.y - t.position.y)):
			return true
	return false
