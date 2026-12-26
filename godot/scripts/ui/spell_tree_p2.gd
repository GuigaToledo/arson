## Parte 2 de 3 de spell_tree.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/ui/spell_tree_p1.gd"


## Ícone quadrado de uma magia ("fogo:1", "luz:3", "fus:7"...). Bloqueada = cinza.
static func icon(n: CanvasItem, r: Rect2, id: String, classe: String, ok: bool, t := 0.0) -> void:
	var parts := id.split(":")
	if parts.size() != 2:
		return
	var el := parts[0]
	var tier := int(parts[1])
	if Player.Papeis.icone(n, r, id, classe, not ok):
		_gray = not ok
		_frame(n, r, ok)
		_gray = false
		return
	if el == "fus":
		medal(n, r.get_center(), r.size.x * 0.5, id, classe, ok, t)
		return
	if el == "necro":
		n.draw_rect(r, Color(0.09, 0.05, 0.13))
		preload("res://scripts/game/necromante.gd").icone(n, r.grow(-r.size.x * 0.06), id, not ok)
		_gray = not ok
		_frame(n, r, ok)
		_gray = false
		return
	if el == "mont":
		n.draw_texture_rect(_mont_icone(parts[1]), r, false, Color.WHITE if ok else Color(0.42, 0.42, 0.45))
		_gray = not ok
		_frame(n, r, ok)
		_gray = false
		return
	if el == "prim":
		_gray = not ok
		_prim_icone(n, r, parts[1], classe, t)
		_frame(n, r, ok)
		_gray = false
		return
	_gray = not ok
	var col: Color = Spellbook.ELEMENTS[el].cor if Spellbook.ELEMENTS.has(el) else Color.WHITE
	var p := r.get_center()
	var s := r.size.x
	n.draw_rect(r, _g(col.darkened(0.82)))
	ElemArt.circle(n, p + Vector2(0, s * 0.08), s * 0.48, _g(Color(col.darkened(0.45), 0.55)))
	ElemArt.circle(n, p + Vector2(0, s * 0.05), s * 0.3, _g(Color(col.darkened(0.2), 0.35)))
	if el == "luz":
		_luz_glyph(n, p, s, tier, col, t)
	else:
		_glyph(n, p, s, el, tier, col, t)
	_frame(n, r, ok)
	_gray = false


func _node(c: Control, font: Font, p: Vector2, id: String, round: bool, info: Dictionary) -> void:
	var ok := player.spell_unlocked(id)
	info["ok"] = ok
	var i := _nodes.size()
	var s := _icon * (1.04 if round else 1.0)
	var r := Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s))
	_nodes.append([r, info])
	var hov := i == _hover or id == _sel_id
	if ok:
		var pulse := 0.5 + 0.5 * sin(_t * 2.2 + p.y * 0.05)
		var gc: Color = Spells.get_spell(id, player.classe).get("color", Color.WHITE)
		ElemArt.circle(c, p, s * (0.85 + 0.06 * pulse), Color(gc, 0.13 + 0.05 * pulse))
	if round:
		medal(c, p, s * 0.5, id, player.classe, ok, _t)
	else:
		icon(c, r, id, player.classe, ok, _t)
	if hov:
		c.draw_rect(r.grow(3), UiKit.ARCANO_LUZ, false, 2.0)
	# selo: nível de melhoria (liberada) ou nível que falta (bloqueada)
	var badge := ""
	var bcol := Color(0.35, 0.95, 0.4)
	if ok:
		badge = str(player.spell_up(id))
	else:
		badge = _req_lv(id)
		bcol = UiKit.DIM
	if badge != "":
		var fs := 11
		var bw := font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 6
		var br := Rect2(r.end - Vector2(bw - 3, 11), Vector2(bw, 13))
		c.draw_rect(br, Color(0, 0, 0, 0.92))
		c.draw_rect(br, Color(bcol, 0.8), false, 1.0)
		c.draw_string(font, br.position + Vector2(3, 10.5), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, bcol)
	if player.bar.has(id):
		ElemArt.circle(c, r.position + Vector2(2, 2), 4.5, Color(0, 0, 0, 0.9))
		ElemArt.circle(c, r.position + Vector2(2, 2), 3.2, UiKit.TITULO)


## Quarto painel, à direita: as 9 Magias Primordiais do Mago Primordial (3 de todos, 3 de Luz e 3 da
## classe, na ordem em que abrem: nível mágico 61 e depois a cada 5).
func _paint_primordiais(c: Control, font: Font) -> void:
	var ids: Array = Primordiais.ids(player.classe)
	var m: ShaderMaterial = (_bgs[3] as ColorRect).material
	m.set_shader_parameter("glow", Color(0.75, 0.55, 1.0))
	m.set_shader_parameter("base", Color(0.08, 0.06, 0.12))
	m.set_shader_parameter("locked", 0.0 if player.mago_real else 0.7)
	var pr := Rect2(_ppx, 0, _ppw, _treeh)
	c.draw_rect(pr, Color(0, 0, 0, 0.9), false, 3.0)
	c.draw_rect(pr.grow(-2), Color(UiKit.FIO, 0.9), false, 1.0)
	var tr := Rect2(_ppx + 4, 4, _ppw - 8, HEAD - 6)
	c.draw_rect(tr, Color(UiKit.NOITE, 0.94))
	c.draw_rect(tr, UiKit.FIO, false, 1.5)
	_ctext(c, font, tr.get_center() + Vector2(0, 5), "Mago Primordial", 13, Color(0.85, 0.7, 1.0))
	for i in 10:
		var id: String = ids[i]
		var sp := Spells.get_spell(id, player.classe)
		var col := i % 3 if i < 9 else 1  # a décima fica sozinha, embaixo no meio
		var row := i / 3 if i < 9 else 3
		var p := Vector2(_ppx + _ppw * (0.22 + 0.28 * col), HEAD + 6 + (_treeh - HEAD - 12) * (0.10 + 0.27 * row))
		var info := {"id": id, "fus": 1, "nome": sp.nome, "kind": "Primordial", "desc": "%s. %s" % [sp.kind, sp.desc], "req": player.spell_req(id)}
		_node(c, font, p, id, false, info)
	if not player.mago_real:
		var rr := Rect2(_ppx + 6, _treeh - 56, _ppw - 12, 48)
		c.draw_rect(rr, Color(0.05, 0.03, 0.08, 0.92))
		c.draw_rect(rr, Color(0.8, 0.6, 1.0), false, 1.5)
		c.draw_string(font, rr.position + Vector2(6, 18), "Peça ao rei a promoção a", HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 10, 12, UiKit.TEXTO)
		c.draw_string(font, rr.position + Vector2(6, 35), "Primordial (nível 250).", HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 10, 12, UiKit.TEXTO)


func _cx(panel: int, col: int) -> float:
	return _px[panel] + _pw * (0.2 + 0.3 * col)


func _spos(side: int, t: int) -> Vector2:
	var col: int = COL_A[t - 1]
	if side == 1:
		col = 2 - col
	return Vector2(_cx(side, col), _ry(t))


func _lpos(t: int) -> Vector2:
	return Vector2(_cx(2, COL_LUZ[t - 1]), _ry(t))


func _plaque(c: Control, font: Font, i: int, name: String, lv: int, sk: Array, k: String) -> void:
	var r := Rect2(_px[i] + 4, 4, _pw - 8, HEAD - 6)
	var col: Color = Spellbook.ELEMENTS[k].cor
	c.draw_rect(r, Color(UiKit.NOITE, 0.94))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.45)), Color(UiKit.FIO_LUZ, 0.05))
	c.draw_rect(r, UiKit.FIO, false, 1.5)
	# cantos ornamentados
	for q in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		ElemArt.star(c, q, 5.0, UiKit.ARCANO_LUZ, PI / 4.0)
	_ctext(c, font, r.get_center() + Vector2(0, 5), name, 15, col.lightened(0.35))


func _arrow(c: Control, pts: PackedVector2Array, col: Color, on: bool) -> void:
	var n := pts.size()
	if n < 2:
		return
	var end := pts[n - 1]
	var d := (end - pts[n - 2]).normalized()
	var hs := clampf(_icon * 0.2, 5.0, 8.0)
	var body := pts.duplicate()
	body[n - 1] = end - d * hs * 0.8
	var fill := col.lightened(0.15) if on else UiKit.FIO
	if on:
		ElemArt.polyline(c, body, Color(col, 0.22), 9.0)
	ElemArt.polyline(c, body, Color(0, 0, 0, 0.85), 6.0)
	ElemArt.polyline(c, body, fill, 3.0)
	# juntas arredondadas nos cotovelos
	for i in range(1, n - 1):
		ElemArt.circle(c, pts[i], 3.0, Color(0, 0, 0, 0.85))
		ElemArt.circle(c, pts[i], 1.6, fill)
	var q := Vector2(-d.y, d.x)
	ElemArt.poly(c, PackedVector2Array([end + d * 1.5, end - d * (hs + 2) + q * (hs + 1), end - d * (hs + 2) - q * (hs + 1)]), Color(0, 0, 0, 0.85))
	ElemArt.poly(c, PackedVector2Array([end, end - d * hs + q * hs * 0.75, end - d * hs - q * hs * 0.75]), fill)


## Seta entre dois ícones: desce do de cima e entra pelo lado (em L) ou reta se estiverem na mesma coluna.
func _link(c: Control, a: Vector2, b: Vector2, col: Color, on: bool) -> void:
	var h := _icon * 0.5
	if absf(a.x - b.x) < 2.0:
		_arrow(c, PackedVector2Array([a + Vector2(0, h), b - Vector2(0, h)]), col, on)
	else:
		var dx := signf(b.x - a.x)
		_arrow(c, PackedVector2Array([a + Vector2(0, h), Vector2(a.x, b.y), Vector2(b.x - dx * h, b.y)]), col, on)


## Nível mágico: um quadrado com o número e uma barrinha de progresso, no canto de baixo à direita.
func _draw_nivel(c: Control, font: Font, y: float) -> void:
	var sq := Rect2(size.x - 80.0, y - 34.0, 52.0, 64.0)
	c.draw_rect(sq, Color(UiKit.POCO, 0.92))
	c.draw_rect(sq, UiKit.FIO, false, 1.5)
	_ctext(c, font, Vector2(sq.get_center().x, sq.position.y + 14), "Nível mágico", 8, UiKit.TEXTO)
	_ctext(c, font, Vector2(sq.get_center().x, sq.position.y + 44), str(player.magia()), 24, Color(1, 1, 1))
	var sk: Array = player.skills.magia
	var f := clampf(float(sk[1]) / float(Rules.skill_need("magia", int(sk[0]))), 0.0, 1.0)
	var bar := Rect2(sq.end.x + 6.0, sq.position.y, 9.0, sq.size.y)
	c.draw_rect(bar, Color(0, 0, 0, 0.85))
	c.draw_rect(Rect2(bar.position.x, bar.end.y - bar.size.y * f, bar.size.x, bar.size.y * f), UiKit.ARCANO)
	c.draw_rect(bar, UiKit.FIO, false, 1.0)


## Barra de magias (4 fileiras de 14 casas) embaixo do Grimório, só com os ícones.
## De baixo para cima: números, Alt + números, Ctrl + números e F1 a F10.
func _draw_bar(c: Control, font: Font) -> void:
	_slots.clear()
	var y := size.y - 34.0
	_draw_nivel(c, font, y)
	var lab := "Escolha a casa:" if _sel_id != "" else _nome_fila(0)
	c.draw_string(font, Vector2(2, y + 19), lab, HORIZONTAL_ALIGNMENT_LEFT, 100, 11, UiKit.TITULO if _sel_id != "" else UiKit.DIM)
	var x0 := 104.0
	var w := minf(46.0, (size.x - x0 - 100.0) / 14.0)
	for fila in range(1, SpellBar.FILEIRAS):
		c.draw_string(font, Vector2(2, y - 33.0 * fila + 19.0), _nome_fila(fila), HORIZONTAL_ALIGNMENT_LEFT, 100, 11, UiKit.DIM)
	_slots.resize(Player.BARRA)
	for i in Player.BARRA:
		var onde := SpellBar.lugar(i)
		var r := Rect2(x0 + onde.y * w + 1, y - 33.0 * onde.x, w - 3, 30)
		_slots[i] = r
		var sp := player.bar_spell(i)
		c.draw_rect(r, Color(UiKit.POCO, 0.92))
		var bc := UiKit.ARCANO_LUZ if _sel_id != "" else UiKit.FIO
		c.draw_rect(r, bc, false, 2.0 if _sel_id != "" else 1.0)
		if not sp.is_empty():
			var bid := str(player.bar[i])
			icon(c, Rect2(r.position + Vector2(3, 3), Vector2(24, 24)), bid, player.classe, player.spell_unlocked(bid), _t)
		c.draw_string(font, r.position + Vector2(2, 9), SpellBar.tecla(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UiKit.TITULO)


func _nome_fila(f: int) -> String:
	var j: int = Player.Teclas.jogo_da_fileira(f)
	return "%s:" % Player.Teclas.FILEIRAS[j] if j >= 0 and j < 5 else ""


## Linha com os números da magia para este personagem agora.
func _numeros(sid: String, sp: Dictionary) -> String:
	if sp.is_empty():
		return ""
	var v: Dictionary = player.magia_variada(sid)
	var partes := PackedStringArray()
	var tipo := str(v.get("type", ""))
	var poder: float = player.spell_power(v)
	if tipo == "shield":
		partes.append("Segura até %d de dano com a mana de agora" % int(player.mp))
	elif tipo == "armadura":
		partes.append("Vida x2")
	elif tipo == "heal":
		partes.append("Cura %d a %d" % [int(poder * 0.75), int(poder)])
	elif float(v.get("base", 0.0)) > 0.0:
		partes.append("Dano %d a %d" % [int(poder * 0.75), int(poder)])
	partes.append("Mana %d" % int(v.get("mana", 0)))
	var gr: String = Player.Recargas.grupo(sid, v)
	partes.append("Recarga %s s" % str(snappedf(float(v.get("cd", 0.0)), 0.1)))
	partes.append("Grupo %s (%d s)" % [Player.Recargas.NOME[gr], int(Player.Recargas.TEMPO[gr])])
	if v.has("range"):
		partes.append("Alcance %s" % str(v.range))
	if v.has("radius"):
		partes.append("Área %s" % str(v.radius))
	if v.has("dur"):
		partes.append("Dura %s s" % str(v.dur))
	return "   ·   ".join(partes)


## Contra quais monstros o elemento da magia é forte e contra quais é fraco.
func _contra(sp: Dictionary) -> Array:
	var els: Array = (sp.get("els", []) as Array).filter(func(e): return e != "luz")
	if els.is_empty():
		return ["", ""]
	var forte: Array = []
	var fraco: Array = []
	for k in Monster.TYPES:
		var info: Dictionary = Monster.TYPES[k]
		if info.get("dummy", false):
			continue
		var m := Rules.elem_mult(info, els)
		if m > 1.05:
			forte.append(info)
		elif m < 0.95:
			fraco.append(info)
	var nomes := func(lista: Array) -> String:
		if lista.is_empty():
			return "nenhum"
		lista.sort_custom(func(a, b): return int(a.get("nivel", 1)) < int(b.get("nivel", 1)))
		var out := PackedStringArray()
		for i in lista.slice(0, 2):
			out.append(str(i.name))
		return ", ".join(out) + (" +%d" % (lista.size() - 2) if lista.size() > 2 else "")
	return ["Forte (+40%): " + nomes.call(forte), "Fraco (−45%): " + nomes.call(fraco)]


## A descrição aparece numa caixa ao lado da magia quando o mouse está em cima (ou ela está escolhida).
func _draw_tip(c: Control, font: Font) -> void:
	_chips.clear()
	if _hover < 0 and _sel_id != "":
		for k in _nodes.size():
			if str(_nodes[k][1].id) == _sel_id:
				_hover = k
	if _hover < 0 or _hover >= _nodes.size():
		return
	var alvo: Rect2 = _nodes[_hover][0]
	var bw := minf(400.0, size.x - 12.0)
	var lado := alvo.end.x + 10.0
	if lado + bw > size.x - 4.0:
		lado = alvo.position.x - bw - 10.0
	var box := Rect2(maxf(4.0, lado), clampf(alvo.position.y - 20.0, 4.0, _treeh - CAIXA - 4.0), bw, CAIXA)
	c.draw_rect(box, Color(UiKit.POCO, 0.96))
	c.draw_rect(box, Color(UiKit.FIO, 0.95), false, 1.5)
	var n: Dictionary = _nodes[_hover][1]
	var title := ""
	var desc := ""
	if n.has("fus"):
		title = "%s — %s" % [n.nome, n.kind]
		desc = n.desc
	else:
		var el: Dictionary = Spellbook.ELEMENTS[n.el]
		title = "%s — %s %d" % [Spells.get_spell(str(n.id), player.classe).get("nome", ""), el.nome, n.t]
		if n.el != "luz":
			title += " · " + Spellbook.TIER_KIND[n.t]
		desc = str(Spells.get_spell(str(n.id), player.classe).get("desc", Spellbook.spell_desc(n.el, n.t)))
		desc += "   ·   Melhoria %d/5" % player.spell_up(str(n.id))
	var col := Color(0.5, 1, 0.55) if n.ok else UiKit.AVISO
	var sid := str(n.id)
	var sp := Spells.get_spell(sid, player.classe)
	var ops: Array = Variantes.opcoes(str(sp.get("type", "")))
	var up := player.spell_up(sid)
	var com_botoes: bool = n.ok and sid == _sel_id and not ops.is_empty() and up >= Variantes.MELHORIA
	c.draw_string(font, box.position + Vector2(10, 21), title, HORIZONTAL_ALIGNMENT_LEFT, bw * (0.46 if com_botoes else 0.6), 15, UiKit.TITULO)
	if com_botoes:
		var atual := player.variante_de(sid)
		var chaves: Array = [""] + ops
		var w := minf(112.0, bw * 0.52 / chaves.size())
		for i in chaves.size():
			var k: String = chaves[i]
			var r := Rect2(box.position.x + bw - 6 - w * (chaves.size() - i) + 2, box.position.y + 4, w - 4, 23)
			_chips.append([r, k])
			c.draw_rect(r, UiKit.APERTO if k == atual else UiKit.NOITE)
			c.draw_rect(r, UiKit.ARCANO_LUZ if k == atual else UiKit.FIO, false, 2.0 if k == atual else 1.0)
			_ctext(c, font, r.get_center() + Vector2(0, 5), "Normal" if k == "" else str(Variantes.LISTA[k].nome), 12, UiKit.TEXTO)
	else:
		var estado := "Requer: " + str(n.req)
		if n.ok:
			estado = "Liberada"
			if not ops.is_empty():
				estado = "Toque para escolher a variante" if up >= Variantes.MELHORIA else "Liberada · variantes no nível %d da magia" % Variantes.MELHORIA
		c.draw_string(font, box.position + Vector2(bw * 0.62, 21), estado, HORIZONTAL_ALIGNMENT_LEFT, bw * 0.38 - 8, 13, col)
	c.draw_multiline_string(font, box.position + Vector2(10, 43), desc, HORIZONTAL_ALIGNMENT_LEFT, bw - 20, 13, 3, UiKit.TEXTO)
	var cb := Combos.descricao(str(sp.get("type", "")))
	var corcb := UiKit.TITULO
	var vk := player.variante_de(sid)
	if vk != "":
		cb = "Variante %s: %s" % [Variantes.LISTA[vk].nome, Variantes.LISTA[vk].texto]
		corcb = Color(0.6, 0.95, 1.0)
	c.draw_string(font, box.position + Vector2(10, 106), _numeros(sid, sp), HORIZONTAL_ALIGNMENT_LEFT, bw - 20, 13, UiKit.TEXTO)
	var comp := _contra(sp)
	c.draw_string(font, box.position + Vector2(10, 126), comp[0], HORIZONTAL_ALIGNMENT_LEFT, bw * 0.5 - 12, 12, Color(0.55, 1.0, 0.6))
	c.draw_string(font, box.position + Vector2(10 + bw * 0.5, 126), comp[1], HORIZONTAL_ALIGNMENT_LEFT, bw * 0.5 - 18, 12, UiKit.AVISO)
	if cb != "":
		c.draw_string(font, box.position + Vector2(10, 145), cb, HORIZONTAL_ALIGNMENT_LEFT, bw - 20, 12, corcb)


# ------------------------------------------------------------ desenho
func _paint() -> void:
	if player == null:
		return
	_layout()
	_nodes.clear()
	var c := _canvas
	var font := ThemeDB.fallback_font
	var els := player.elementos_ativos()
	var ea: String = els[0] if els.size() > 0 else player.elem_a()
	var eb: String = els[1] if els.size() > 1 else "luz"
	var la := player.elem_level(ea)
	var lb := player.elem_level(eb)
	var pe := [ea, eb, "luz"]
	for i in 3:
		var m: ShaderMaterial = (_bgs[i] as ColorRect).material
		var ce: Color = Spellbook.ELEMENTS[pe[i]].cor
		m.set_shader_parameter("glow", ce)
		m.set_shader_parameter("base", BASE_COL.get(pe[i], UiKit.NOITE))
		m.set_shader_parameter("locked", 0.85 if i == 1 and lb <= 0 else 0.0)
	var U := func(id: String) -> bool: return player.spell_unlocked(id)

	# molduras dos painéis e placas do topo
	for i in 3:
		var pr := Rect2(_px[i], 0, _pw, _treeh)
		c.draw_rect(pr, Color(0, 0, 0, 0.9), false, 3.0)
		c.draw_rect(pr.grow(-2), Color(UiKit.FIO, 0.9), false, 1.0)
	# cada elemento com o próprio nível e a própria barra
	var _sk := func(el: String) -> Array: return player.niveis_el.get(el, [player.elem_level(el), 0.0])
	_plaque(c, font, 0, Spellbook.ELEMENTS[ea].nome, la, _sk.call(ea), ea)
	_plaque(c, font, 1, Spellbook.ELEMENTS[eb].nome + ("" if lb > 0 else " (base 31)"), lb, _sk.call(eb), eb)
	_plaque(c, font, 2, "Luz", player.elem_level("luz"), _sk.call("luz"), "luz")

	# setas dentro de cada elemento (acendem quando a magia de destino libera)
	for side in 2:
		var el: String = pe[side]
		var col: Color = Spellbook.ELEMENTS[el].cor
		for t in range(1, 6):
			_link(c, _spos(side, t), _spos(side, t + 1), col, U.call("%s:%d" % [el, t + 1]))
	var cl: Color = Spellbook.ELEMENTS.luz.cor
	for t in range(1, 8):
		_link(c, _lpos(t), _lpos(t + 1), cl, U.call("luz:%d" % (t + 1)))
	# setas até as fusões, dos dois lados da costura
	var sx := _seam_x()
	var r2 := _icon * 0.55
	for side in 2:
		var el2: String = pe[side]
		var col2: Color = Spellbook.ELEMENTS[el2].cor
		var dirx := 1.0 if side == 0 else -1.0
		for ft in [3, 5]:
			var a := _spos(side, ft)
			_arrow(c, PackedVector2Array([a + Vector2(dirx * _icon * 0.5, 0), Vector2(sx - dirx * r2, a.y)]), col2, U.call("fus:%d" % ft))
		var a6 := _spos(side, 6)
		var y7 := _ry(7)
		_arrow(c, PackedVector2Array([a6 + Vector2(0, _icon * 0.5), Vector2(a6.x, y7), Vector2(sx - dirx * r2, y7)]), col2, U.call("fus:7"))
	var cf := (Spellbook.ELEMENTS[ea].cor as Color).lerp(Spellbook.ELEMENTS[eb].cor, 0.5)
	_arrow(c, PackedVector2Array([Vector2(sx, _ry(7) + r2), Vector2(sx, _ry(8) - r2)]), cf, U.call("fus:8"))

	# ícones das magias
	for side in 2:
		var el3: String = pe[side]
		for t in range(1, 7):
			var id := "%s:%d" % [el3, t]
			_node(c, font, _spos(side, t), id, false, {"id": id, "el": el3, "t": t, "req": player.spell_req(id)})
	for t in range(1, 9):
		var idl := "luz:%d" % t
		_node(c, font, _lpos(t), idl, false, {"id": idl, "el": "luz", "t": t, "req": player.spell_req(idl)})
	var fus: Array = Spellbook.FUSOES[player.classe]
	var fdesc := {
		3: [fus[0], "Escudo fundido", "Os dois escudos se fundem num só, mais forte."],
		5: [Spellbook.SUMMON_FUSION[player.classe], "Invocação fundida", "Funde as duas invocações num só guardião aprimorado (mais vida e força, os dois efeitos). Usar uma invocação separada desfaz a fundida."],
		7: [fus[1], Spellbook.TIER_KIND[7], "Magia suprema: os dois elementos num ataque de alvo único, dano altíssimo."],
		8: [fus[2], Spellbook.TIER_KIND[8], "Magia suprema em área com os dois elementos, dano altíssimo."],
	}
	for ft in FUS_ROW:
		var fid := "fus:%d" % ft
		_node(c, font, Vector2(sx, _ry(FUS_ROW[ft])), fid, true,
			{"id": fid, "fus": ft, "nome": fdesc[ft][0], "kind": fdesc[ft][1], "desc": fdesc[ft][2], "req": player.spell_req(fid)})

	# segundo elemento ainda adormecido: selo por cima do painel
	if lb <= 0:
		var pr2 := Rect2(_px[1] + 6, _treeh * 0.4, _pw - 12, 62)
		c.draw_rect(pr2, Color(0.03, 0.02, 0.02, 0.88))
		c.draw_rect(pr2, Color(Spellbook.ELEMENTS[ea].cor, 0.8), false, 1.5)
		_ctext(c, font, Vector2(pr2.get_center().x, pr2.position.y + 22), "Adormecido", 16, UiKit.TITULO)
		_ctext(c, font, Vector2(pr2.get_center().x, pr2.position.y + 42), "Desperta no nível mágico 31", 12, UiKit.TEXTO)
		var f := clampf(float(la) / 31.0, 0.0, 1.0)
		var br := Rect2(pr2.position.x + 12, pr2.position.y + 50, pr2.size.x - 24, 4)
		c.draw_rect(br, Color(0, 0, 0, 0.8))
		c.draw_rect(Rect2(br.position, Vector2(br.size.x * f, 4)), Spellbook.ELEMENTS[ea].cor)

	_paint_primordiais(c, font)
	_draw_bar(c, font)
	_draw_tip(c, font)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sh := Shader.new()
	sh.code = BG_SHADER
	for i in 4:
		var r := ColorRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("seed", float(i) * 3.7 + 1.0)
		r.material = m
		add_child(r)
		_bgs.append(r)
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_paint)
	add_child(_canvas)


func _process(d: float) -> void:
	if is_visible_in_tree():
		_t += d
		_canvas.queue_redraw()
