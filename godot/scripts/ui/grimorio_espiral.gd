class_name GrimorioEspiral
extends "res://scripts/ui/spell_tree_p2.gd"
## Aba Magias: o Grimório da classe em espiral (um braço por pilar de Pilares.ordem). Substitui a árvore antiga (SpellTree).
## Desenho e regras: docs/hud-magias-espiral.html. Dados: game/pilares.gd. O Mago é um só e usa qualquer
## pilar: toda magia liberada pode ir para a barra (arrastando ou clicando na runa e depois na casa) e
## treina o próprio elemento. Cada pilar é um braço; da borda para o centro: base, evolução, misturas,
## summon fundido, 3 primordiais e a central; no meio, o Cataclismo.

const OURO := UiKit.TITULO
const ROUT := 412.0
const RIN := 130.0
const GIRO := 4.2  # giro total do braço (rad), como no protótipo
const BARRA_ALTURA := 150.0

var _nos: Array = []  # {id, pid, k, pos, r, cor, ok, ...}
var _geo := Vector2.ZERO
var _lado := 400.0
var _centro := Vector2.ZERO
var _quadro: StyleBox
var _sel := -1
var _hov := -1
var _drag_id := ""
var _drag_de := -1  # casa de onde o arraste saiu (-1 = veio da espiral)
var _drag_on := false
var _pend_casa := -1
var _press := Vector2.ZERO
var _mouse := Vector2.ZERO
var _estrelas: PackedVector2Array
var _arcos := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	custom_minimum_size = Vector2(640, 430)
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90:
		_estrelas.append(Vector2(rng.randf(), rng.randf()))


func _process(d: float) -> void:
	if is_visible_in_tree():
		_t += d
		_canvas.queue_redraw()


# ------------------------------------------------------------ geometria
func _ordem() -> Array:
	return ["natureza", "vento", "fogo", "luz"] if _necro() else Pilares.ordem(player.vocacao)      # no Necromancer só contam os lugares


const Necromante := preload("res://scripts/game/necromante.gd")


func _necro() -> bool:
	return player.vocacao == "necromancer"


func _aberta(n: Dictionary) -> bool:
	if str(n.k) == "i":
		return player.spell_up(Necromante.CHAMADO) >= int(n.grau)
	return str(n.k) != "b" and player.spell_unlocked(str(n.id))


## A magia que vai para a barra: a runa de uma invocação leva o Chamado do Abismo, que traz todas.
func _da_barra(n: Dictionary) -> String:
	return Necromante.CHAMADO if str(n.k) == "i" else str(n.id)


## [nome, cor] do braço i.
func _braco(i: int, pid: String) -> Array:
	if _necro():
		return [Necromante.BRACOS[i].nome, Necromante.BRACOS[i].cor]
	return [str(Pilares.PILARES[pid].nome), Spellbook.ELEMENTS[str(Pilares.PILARES[pid].base)].cor]


func _arm(i: int, s: float) -> Vector2:
	var th := TAU * i / _ordem().size() - PI * 0.5 + GIRO * s
	var r := ROUT - (ROUT - RIN) * s
	return Vector2(cos(th), sin(th)) * r  # em unidades do protótipo (centro em 0,0, raio 500)


## Posições (parâmetro s) espaçadas pelo COMPRIMENTO do braço: as runas nunca se sobrepõem.
func _espacar(n: int) -> Array:
	if _arcos.has(n):
		return _arcos[n]
	var pts := 600
	var cum: Array = [0.0]
	var prev := _arm(0, 0.0)
	for k in range(1, pts + 1):
		var q := _arm(0, float(k) / pts)
		cum.append(float(cum[k - 1]) + prev.distance_to(q))
		prev = q
	var total: float = cum[pts]
	var out: Array = []
	var k2 := 0
	for j in n:
		var alvo := total * float(j) / float(n - 1)
		while k2 < pts and float(cum[k2]) < alvo:
			k2 += 1
		out.append(float(k2) / pts)
	_arcos[n] = out
	return out


func _montar() -> void:
	_nos.clear()
	var u := _lado / 1000.0
	var ordem := _ordem()
	var tam := 1.3 if ordem.size() > 3 else 1.65      # com três braços sobra espaço: runas maiores
	for i in ordem.size():
		var pid: String = ordem[i]
		var p: Dictionary = Pilares.PILARES[pid]
		var base := str(p.base)
		var evo := str(p.evolucao)
		var lista: Array = []
		var ca: Color = Spellbook.ELEMENTS[base].cor
		var n_base: int = (Spellbook.ELEMENTS[base].magias as Array).size()
		for t in range(1, n_base + 1):
			lista.append({"id": "%s:%d" % [base, t], "k": "e", "t": t, "el": base, "cor": ca})
		if evo != "":
			var cb: Color = Spellbook.ELEMENTS[evo].cor
			for t in range(1, 7):
				lista.append({"id": "%s:%d" % [evo, t], "k": "e", "t": t, "el": evo, "cor": cb})
			var mix := ca.lerp(cb, 0.5)
			lista.append({"id": "fus:7@%s" % pid, "k": "m", "t": 7, "el": evo, "cor": mix})
			lista.append({"id": "fus:8@%s" % pid, "k": "m", "t": 8, "el": evo, "cor": mix})
			lista.append({"id": "fus:5@%s" % pid, "k": "f", "t": 5, "el": evo, "cor": mix})
		var prims := Pilares.prims(pid, player.vocacao)
		for k in prims.size():
			lista.append({"id": str(prims[k]), "k": "p", "t": k, "el": base, "cor": ca})
		lista.append({"id": str(p.central), "k": "c", "t": 3, "el": base, "cor": ca})
		lista = lista.filter(func(x): return Pilares.permitida(str(x.id), player.vocacao))
		if _necro():      # braços próprios: as magias dele não seguem os pilares
			lista = Necromante.runas(i)
			for x: Dictionary in lista:
				var el0 := str(x.id).get_slice(":", 0)
				x.t = 1
				x.el = el0 if Spellbook.ELEMENTS.has(el0) else "fogo"
		var ss := _espacar(lista.size())
		for j in lista.size():
			var n: Dictionary = lista[j]
			n.pid = pid
			n.i = i
			n.j = j
			n.s = ss[j]
			n.pos = _centro + _arm(i, float(n.s)) * u
			n.ok = _aberta(n)
			n.r = u * (20.0 if n.k == "p" else (19.0 if n.k == "c" else (16.0 if n.k == "f" else 15.0))) * tam
			_nos.append(n)
	_nos.append({"id": Pilares.CATACLISMO, "pid": "", "k": "k", "t": 9, "el": "luz", "cor": Color(1.0, 0.65, 0.95), "pos": _centro,
		"ok": player.spell_unlocked(Pilares.CATACLISMO), "r": u * 30.0 * (tam - 0.1), "i": -1, "j": 0, "s": 0.0})


func _layout() -> void:
	if size == _geo and not _nos.is_empty():
		for n in _nos:
			n.ok = _aberta(n)
		return
	_geo = size
	_lado = maxf(minf(size.x - 330.0, size.y - BARRA_ALTURA - 8.0), 300.0)
	_centro = Vector2(_lado * 0.5 + 2.0, _lado * 0.5 + 2.0)
	_montar()


# ------------------------------------------------------------ entrada
func _no_em(p: Vector2) -> int:
	var melhor := -1
	var d_melhor := 1e9
	for i in _nos.size():
		var d: float = (_nos[i].pos as Vector2).distance_to(p)
		if d <= float(_nos[i].r) + 4.0 and d < d_melhor:
			melhor = i
			d_melhor = d
	return melhor


func _casa_em(p: Vector2) -> int:
	for j in _slots.size():
		if (_slots[j] as Rect2).has_point(p):
			return j
	return -1


func _gui_input(e: InputEvent) -> void:
	if player == null:
		return
	if e is InputEventMouseMotion:
		_mouse = e.position
		_hov = _no_em(e.position)
		if _drag_id != "" and not _drag_on and e.position.distance_to(_press) > 8.0:
			_drag_on = true
		return
	if not (e is InputEventMouseButton) or e.button_index != MOUSE_BUTTON_LEFT:
		return
	_mouse = e.position
	if e.pressed:
		_press = e.position
		_drag_on = false
		_drag_id = ""
		_drag_de = -1
		for ch in _chips:
			if (ch[0] as Rect2).grow(3).has_point(e.position) and _sel_id != "":
				player.escolher_variante(_sel_id, str(ch[1]))
				return
		var j := _casa_em(e.position)
		if j >= 0:
			# arraste a partir da casa: tira ou troca de lugar. Se havia uma runa escolhida, um simples
			# clique (sem arrastar) coloca a magia escolhida na casa.
			_pend_casa = j if _sel_id != "" else -1
			var bid := str(player.bar[j]) if j < player.bar.size() else ""
			if bid != "":
				_drag_id = bid
				_drag_de = j
			return
		var i := _no_em(e.position)
		_sel = i
		if i >= 0:
			var n: Dictionary = _nos[i]
			_sel_id = _da_barra(n) if bool(n.ok) else ""
			if bool(n.ok):
				_drag_id = _da_barra(n)
		else:
			_sel_id = ""
	else:
		if _drag_on and _drag_id != "":
			var j2 := _casa_em(e.position)
			if j2 >= 0:
				player.set_bar(j2, _drag_id)
				_sel_id = ""
			elif _drag_de >= 0:
				player.bar[_drag_de] = ""  # soltou fora da barra: tira a magia da casa
				player.save()
				_sel_id = ""
		elif _pend_casa >= 0 and _casa_em(e.position) == _pend_casa and _sel_id != "":
			player.set_bar(_pend_casa, _sel_id)  # clique na casa com uma magia escolhida: coloca
			_sel_id = ""
		_pend_casa = -1
		_drag_id = ""
		_drag_on = false
		_drag_de = -1


# ------------------------------------------------------------ foco (teclado e controle)
func foco_pontos() -> Array:
	var l := []
	if player == null:
		return l
	for i in _nos.size():
		var r := float(_nos[i].r) * 0.8
		l.append(["n%d" % i, Rect2((_nos[i].pos as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0)])
	for j in _slots.size():
		if _slots[j] is Rect2 and (_slots[j] as Rect2).has_area():
			l.append(["c%d" % j, _slots[j]])
	if _sel_id != "":
		for ch in _chips:
			l.append(["v" + str(ch[1]), ch[0]])
	return l


## Passou o foco: o painel da direita mostra a magia, como o mouse em cima.
func foco_em(id: String) -> void:
	_hov = int(id.substr(1)) if id.begins_with("n") else -1


## Igual a um clique: escolhe a magia, e na casa da barra coloca a escolhida.
func foco_usar(id: String) -> void:
	for p in foco_pontos():
		if p[0] != id:
			continue
		for apertado in [true, false]:
			var m := InputEventMouseButton.new()
			m.button_index = MOUSE_BUTTON_LEFT
			m.pressed = apertado
			m.position = (p[1] as Rect2).get_center()
			_gui_input(m)
		return


# ------------------------------------------------------------ desenho
func _draw_nivel(_c: Control, _font: Font, _y: float) -> void:
	pass  # o nível agora é de cada elemento (painel da direita)


func _forma(c: Control, n: Dictionary, p: Vector2, r: float, cor: Color, w: float) -> void:
	var tier := int(n.t)
	if str(n.k) == "e" and tier == 3 and str(n.el) != "luz":
		var pts := PackedVector2Array()
		for k in 7:
			var a := deg_to_rad(k * 60.0 - 90.0)
			pts.append(p + Vector2(cos(a), sin(a)) * (r + 2.0))
		c.draw_polyline(pts, cor, w)
	elif (str(n.k) == "e" and tier == 5) or str(n.k) == "f":
		var q := r * 1.25
		c.draw_polyline(PackedVector2Array([p + Vector2(0, -q), p + Vector2(q, 0), p + Vector2(0, q), p + Vector2(-q, 0), p + Vector2(0, -q)]), cor, w)
	elif str(n.k) == "p":
		c.draw_arc(p, r + 3.0, 0.0, TAU, 28, cor, w)
		for k in 14:
			var a2 := TAU * k / 14.0 + _t * 0.15
			c.draw_circle(p + Vector2(cos(a2), sin(a2)) * (r + 7.0), 1.4, cor)
	elif str(n.k) == "c" or str(n.k) == "k":
		c.draw_arc(p, r + 4.0, 0.0, TAU, 32, cor, w)
		if str(n.k) == "k":
			c.draw_arc(p, r + 9.0, 0.0, TAU, 40, OURO, w)
	else:
		c.draw_arc(p, r + 1.0, 0.0, TAU, 24, cor, w)


func _paint() -> void:
	if player == null:
		return
	_layout()
	var c := _canvas
	var font := ThemeDB.fallback_font
	var u := _lado / 1000.0
	# fundo: céu escuro, estrelas, anéis dourados e pentagrama lento
	c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.02, 0.06))
	for s in _estrelas:
		var br := 0.15 + 0.35 * (0.5 + 0.5 * sin(_t * 0.8 + s.x * 40.0))
		c.draw_circle(Vector2(s.x * size.x, s.y * size.y), 0.8 + s.y, Color(1, 1, 1, br))
	for ra in [[496.0, 0.35], [440.0, 0.12], [300.0, 0.09], [190.0, 0.12], [90.0, 0.3]]:
		c.draw_arc(_centro, float(ra[0]) * u, 0.0, TAU, 72, Color(OURO.r, OURO.g, OURO.b, float(ra[1])), 1.0)
	var pt := 5 if _ordem().size() > 3 else 6      # pentagrama do Mago antigo; estrela de seis pontas nas classes
	for k in pt:
		var a := deg_to_rad(k * 360.0 / pt - 90.0 + _t * 1.2)
		var b := deg_to_rad(((k + 2) % pt) * 360.0 / pt - 90.0 + _t * 1.2)
		c.draw_line(_centro + Vector2(cos(a), sin(a)) * 440.0 * u, _centro + Vector2(cos(b), sin(b)) * 440.0 * u, Color(OURO.r, OURO.g, OURO.b, 0.12), 1.0)
	# braços: trilha, parte já liberada acesa e fio até o centro quando o braço está completo
	var completos := 0
	var ordem := _ordem()
	for i in ordem.size():
		var pid: String = ordem[i]
		var col: Color = _braco(i, pid)[1]
		var ns := _nos.filter(func(n): return str(n.pid) == pid)
		var ult := -1
		for n in ns:
			if bool(n.ok):
				ult = int(n.j)
		var pts := PackedVector2Array()
		for k in 61:
			pts.append(_centro + _arm(i, float(k) / 60.0) * u)
		c.draw_polyline(pts, Color(col.r, col.g, col.b, 0.28), 1.2)
		if ult > 0:
			var acesa := PackedVector2Array()
			var s_fim: float = ns[ult].s
			for k in 61:
				acesa.append(_centro + _arm(i, s_fim * float(k) / 60.0) * u)
			c.draw_polyline(acesa, Color(col.r, col.g, col.b, 0.9), 3.5)
		var completo: bool = ult == ns.size() - 1
		if completo:
			completos += 1
		c.draw_line(_centro + _arm(i, 1.0) * u, _centro, Color(col.r, col.g, col.b, 0.8 if completo else 0.15), 2.5 if completo else 1.0)
		var ponta := _centro + _arm(i, 0.0) * u
		_ctext(c, font, ponta + Vector2(34.0 if ponta.x > _centro.x and not _necro() else 0.0, float(ns[0].r) + 18.0) if ponta.y > _centro.y - (5.0 if _necro() else 0.0) else ponta + Vector2(-float(ns[0].r) - (44.0 if _necro() else 24.0), 4.0), str(_braco(i, pid)[0]), 12, col.lightened(0.3))
	c.draw_circle(_centro, 110.0 * u, Color(1.0, 0.65, 0.95, 0.04 + 0.04 * completos))
	# runas
	for i in _nos.size():
		var n: Dictionary = _nos[i]
		var p: Vector2 = n.pos
		var ok := bool(n.ok)
		var cor: Color = n.cor if ok else (n.cor as Color).darkened(0.55)
		var r: float = n.r
		if ok:
			c.draw_circle(p, r + 6.0, Color(n.cor.r, n.cor.g, n.cor.b, 0.10 + 0.08 * sin(_t * 2.5 + float(i))))
		c.draw_circle(p, r, Color(0.04, 0.03, 0.08, 0.92))
		SpellTree.icon_round(c, p, r * 0.86, str(n.id), player.classe, ok, _t)
		_forma(c, n, p, r, cor, 2.4 if ok else 1.2)
		if i == _sel or (_drag_id == _da_barra(n) and str(n.k) != "i" and _drag_de < 0):
			c.draw_arc(p, r + 8.0, 0.0, TAU, 32, UiKit.ARCANO_LUZ, 2.0)
		elif i == _hov:
			c.draw_arc(p, r + 6.0, 0.0, TAU, 32, Color(1, 1, 1, 0.7), 1.5)
	_painel(c, font)
	_draw_bar(c, font)
	if _drag_on and _drag_id != "":
		var gp := _mouse
		icon(c, Rect2(gp - Vector2(17, 17), Vector2(34, 34)), _drag_id, player.classe, true, _t)
		c.draw_rect(Rect2(gp - Vector2(17, 17), Vector2(34, 34)), UiKit.ARCANO_LUZ, false, 2.0)
		if _drag_de >= 0 and _casa_em(gp) < 0:
			# solto fora da barra = a magia sai da casa
			c.draw_rect(Rect2(gp - Vector2(17, 17), Vector2(34, 34)), Color(1, 0.3, 0.25, 0.35))
			c.draw_line(gp - Vector2(10, 10), gp + Vector2(10, 10), Color(1, 0.35, 0.3), 3.0)
			c.draw_line(gp + Vector2(-10, 10), gp + Vector2(10, -10), Color(1, 0.35, 0.3), 3.0)
			c.draw_string(font, gp + Vector2(22, 4), "Soltar aqui tira da barra", HORIZONTAL_ALIGNMENT_LEFT, 200, 12, UiKit.AVISO)


# ------------------------------------------------------------ painel de detalhes
func _descricao(n: Dictionary, sp: Dictionary) -> String:
	var els: Array = sp.get("els", [])
	match str(n.k):
		"e":
			return str(sp.desc) if sp.has("desc") else Spellbook.spell_desc(str(n.el), int(n.t))
		"m":
			if els.size() > 1:
				return "Mistura de %s e %s, %s. Magia suprema do pilar." % [Spellbook.ELEMENTS[els[0]].nome, Spellbook.ELEMENTS[els[1]].nome, "num alvo só" if int(n.t) == 7 else "em área"]
			return ""
		"f":
			if els.size() > 1:
				return "Funde os summons de %s e %s num só, aprimorado. Os dois separados continuam existindo. Liberar este abre o caminho das primordiais." % [Spellbook.ELEMENTS[els[0]].nome, Spellbook.ELEMENTS[els[1]].nome]
			return ""
	if str(n.k) == "n":
		return str(sp.desc)
	return "%s. %s" % [sp.get("kind", ""), sp.get("desc", "")]


func _painel(c: Control, font: Font) -> void:
	_chips.clear()
	var x0 := _lado + 16.0
	var w := size.x - x0 - 6.0
	var box := Rect2(x0, 4.0, w, size.y - BARRA_ALTURA - 12.0)
	if _quadro == null:
		_quadro = UiKit.quadro(0.0)
	c.draw_style_box(_quadro, box.grow(4.0))
	var i := _sel if _sel >= 0 else _hov
	if i < 0 or i >= _nos.size():
		_ctext(c, font, box.get_center() + Vector2(0, -60), "Grimório do %s" % MageClass.display_name(player.vocacao), 16, UiKit.TITULO)
		c.draw_multiline_string(font, box.position + Vector2(12, box.size.y * 0.5 - 30), "Toque numa runa para ver a magia.\nArraste uma magia liberada para uma casa da barra (ou toque nela e depois na casa).\nAs magias abrem e melhoram pelo seu nível; usar qualquer uma sobe o nível mágico.", HORIZONTAL_ALIGNMENT_LEFT, w - 24, 13, 8, Color(0.8, 0.78, 0.9))
		return
	var n: Dictionary = _nos[i]
	var sid := str(n.id)
	var sp := Spells.get_spell(sid, player.classe)
	if str(n.k) == "i" or str(n.k) == "b":
		_painel_necro(c, font, n, x0, w, box.position.y + 22.0)
		return
	var ok := bool(n.ok)
	var cor: Color = n.cor
	var y := box.position.y + 22.0
	c.draw_string(font, Vector2(x0 + 12, y), str(sp.get("nome", sid)), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 17, UiKit.TITULO)
	y += 20.0
	var tipo := str(sp.get("kind", ""))
	if str(n.k) == "e":
		tipo = "Magia %d · %s" % [int(n.t), Spellbook.TIER_KIND[int(n.t)] if str(n.el) != "luz" else Spellbook.ELEMENTS.luz.nome]
	elif str(n.k) == "m":
		tipo = Spellbook.TIER_KIND[int(n.t)]
	elif str(n.k) == "f":
		tipo = "Invocação fundida"
	c.draw_string(font, Vector2(x0 + 12, y), tipo, HORIZONTAL_ALIGNMENT_LEFT, w - 24, 12, cor.lightened(0.3))
	y += 18.0
	c.draw_string(font, Vector2(x0 + 12, y), "Liberada" if ok else "Bloqueada", HORIZONTAL_ALIGNMENT_LEFT, w - 24, 13, Color(0.5, 1, 0.55) if ok else UiKit.AVISO)
	if not ok:
		y += 16.0
		c.draw_multiline_string(font, Vector2(x0 + 12, y), "Requer: " + player.spell_req(sid), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 12, 3, UiKit.AVISO)
		y += 38.0
	else:
		y += 8.0
	y += 8.0
	c.draw_multiline_string(font, Vector2(x0 + 12, y), _descricao(n, sp), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 13, 6, Color(0.85, 0.82, 0.75))
	y += 86.0
	if ok and not sp.is_empty():
		if str(n.k) == "n" and str(sp.type) == "necro":
			y += 34.0
			c.draw_string(font, Vector2(x0 + 12, y), "%d de mana · recarga %d s" % [int(sp.mana), int(sp.cd)], HORIZONTAL_ALIGNMENT_LEFT, w - 24, 12, UiKit.TEXTO)
			y += 18.0
		else:
			c.draw_multiline_string(font, Vector2(x0 + 12, y), _numeros(sid, sp), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 12, 3, UiKit.TEXTO)
			y += 40.0
		c.draw_string(font, Vector2(x0 + 12, y), _grau_txt(sid), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 12, Color(0.7, 0.85, 1))
		y += 16.0
		var comp: Array = _contra(sp) if str(n.k) != "n" else [("Próxima: " + Necromante.proxima(player.level)) if sid == Necromante.CHAMADO and Necromante.proxima(player.level) != "" else "", ""]
		c.draw_string(font, Vector2(x0 + 12, y), str(comp[0]), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 11, Color(0.55, 1.0, 0.6))
		y += 14.0
		c.draw_string(font, Vector2(x0 + 12, y), str(comp[1]), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 11, UiKit.AVISO)
		y += 16.0
		# variantes (a partir da melhoria 3), como na árvore antiga
		var ops: Array = Variantes.opcoes(str(sp.get("type", "")))
		if sid == _sel_id and not ops.is_empty() and player.spell_up(sid) >= Variantes.MELHORIA:
			var atual := player.variante_de(sid)
			var chaves: Array = [""] + ops
			var cw := minf(100.0, (w - 24.0) / chaves.size())
			for k in chaves.size():
				var ch: String = chaves[k]
				var r := Rect2(x0 + 12 + cw * k, y, cw - 4, 22)
				_chips.append([r, ch])
				c.draw_rect(r, UiKit.APERTO if ch == atual else UiKit.NOITE)
				c.draw_rect(r, UiKit.ARCANO_LUZ if ch == atual else UiKit.FIO, false, 1.5 if ch == atual else 1.0)
				_ctext(c, font, r.get_center() + Vector2(0, 5), "Normal" if ch == "" else str(Variantes.LISTA[ch].nome), 11, UiKit.TEXTO)
	# nível mágico (um só, para todas as magias)
	if not player.skills.get("magia", []).is_empty():
		var sk: Array = player.skills.magia
		var f := clampf(float(sk[1]) / float(Rules.skill_need("magia", maxi(1, int(sk[0])))), 0.0, 1.0)
		var by := box.end.y - 30.0
		c.draw_string(font, Vector2(x0 + 12, by), "Nível mágico %d: mais dano e cura" % player.magia(), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 12, cor.lightened(0.3))
		var bar := Rect2(x0 + 12, by + 6, w - 24, 8)
		c.draw_rect(bar, Color(0, 0, 0, 0.8))
		c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * f, bar.size.y)), cor)
		c.draw_rect(bar, UiKit.FIO, false, 1.0)


## Runa que não é uma magia da barra: uma das invocações do Chamado ou uma magia que ainda não existe.
func _painel_necro(c: Control, font: Font, n: Dictionary, x0: float, w: float, y: float) -> void:
	var inv := str(n.k) == "i"
	c.draw_string(font, Vector2(x0 + 12, y), str(n.nome), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 17, UiKit.TITULO)
	c.draw_string(font, Vector2(x0 + 12, y + 20), "Chamado do Abismo · nível %d de 12" % int(n.grau) if inv else "%s · em breve" % str(_braco(int(n.i), "")[0]), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 12, (n.cor as Color).lightened(0.3))
	c.draw_string(font, Vector2(x0 + 12, y + 38), "Aberta" if bool(n.ok) else ("Abre no seu nível %d" if inv else "Prevista para o nível %d") % int(n.nivel), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 13, Color(0.5, 1, 0.55) if bool(n.ok) else UiKit.AVISO)
	c.draw_multiline_string(font, Vector2(x0 + 12, y + 62), str(n.desc) + ("\n\nFaz parte do Chamado do Abismo. Arraste para a barra para levar o Chamado." if inv else ""), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 13, 12, Color(0.85, 0.82, 0.75))


## "Nível 2/5 · sobe no seu nível 154"
func _grau_txt(sid: String) -> String:
	var falta: int = player.Progressao.proximo(sid, player.vocacao, player.classe, player.level)
	return "Nível %d/%d" % [player.spell_up(sid), player.Progressao.maximo(sid)] + (" · melhora no seu nível %d" % falta if falta > 0 else " · completa")
