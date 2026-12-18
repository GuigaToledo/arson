## Parte 2 de 2 de placeholder_painter.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name PlaceholderPainter
extends "res://scripts/character/placeholder_painter_p1.gd"
const SpellArt := preload("res://scripts/world/spell_art.gd")


static func draw_item(ci: CanvasItem, p: Dictionary, it: EquipmentItem) -> void:
	var col := it.placeholder_color
	var acc := it.placeholder_accent
	match String(it.placeholder_style):
		"hood":
			ElemArt.circle(ci, p.head + Vector2(0, -0.8), 7.2, col)
			SpellArt.poly(ci, PackedVector2Array([p.head + lat(p, -5) + Vector2(0, -4), p.head + lat(p, 5) + Vector2(0, -4), p.head - fwd(p, 7) + Vector2(0, -9)]), col.darkened(0.15))
			SpellArt.poly(ci, PackedVector2Array([p.shL + Vector2(0, -2), p.shR + Vector2(0, -2), p.head + Vector2(0, 5)]), col)
			if p.toward:
				ElemArt.circle(ci, p.head + fwd(p, 2.4) + Vector2(0, 1.0), 4.3, Color(0.03, 0.02, 0.02))
				eyes(ci, p, acc, true)
		"helm":
			ElemArt.circle(ci, p.head + Vector2(0, -0.5), 6.6, col)
			ci.draw_line(p.head + Vector2(0, -7), p.head + Vector2(0, 5) + fwd(p, 3), col.lightened(0.25), 1.2)
			if p.toward:
				ci.draw_line(p.head + fwd(p, 4) + lat(p, -3.5), p.head + fwd(p, 4) + lat(p, 3.5), Color(0.02, 0.02, 0.02), 2.0)
				eyes(ci, p, acc, true)
		"robe":
			var kL: Vector2 = Vector2(0, -6 + p.bob) + lat(p, -p.w * 1.15)
			var kR: Vector2 = Vector2(0, -6 + p.bob) + lat(p, p.w * 1.15)
			SpellArt.spoly(ci, vol(p, p.shC + Vector2(0, -1), p.w, 6.0, p.kneeC + Vector2(0, 4), p.w * 1.15, 7.5), col)
			ci.draw_line(p.hipL + Vector2(0, -2), p.hipR + Vector2(0, -2), acc, 2.0)
			ci.draw_line((p.shL + p.shR) * 0.5, (kL + kR) * 0.5, acc.darkened(0.3), 1.0)
			limb(ci, p.shL, p.elbowL, p.handL.lerp(p.elbowL, 0.15), 5.6, 5.0, col)
			limb(ci, p.shR, p.elbowR, p.handR.lerp(p.elbowR, 0.15), 5.6, 5.0, col)
		"vest":
			SpellArt.spoly(ci, vol(p, p.shC + Vector2(0, -1), p.w, 6.0, p.hipC + Vector2(0, 4), p.w * 0.6, 5.0), col)
			ci.draw_line(p.hipL + Vector2(0, 1), p.hipR + Vector2(0, 1), acc, 2.0)
		"apron":
			SpellArt.spoly(ci, vol(p, p.shC, p.w, 6.0, p.hipC + Vector2(0, 2), p.w * 0.6, 5.0), acc)
			if p.toward:
				var a: Vector2 = (p.hipL + p.hipR) * 0.5 + fwd(p, 2)
				SpellArt.poly(ci, PackedVector2Array([a + lat(p, -6) + Vector2(0, -12), a + lat(p, 6) + Vector2(0, -12), a + lat(p, 7) + Vector2(0, 20), a + lat(p, -7) + Vector2(0, 20)]), col)
		"pauldron":
			for s in [p.shL, p.shR]:
				ellipse(ci, s + Vector2(0, -1), 5.0, 3.6, col)
				ElemArt.arc(ci, s + Vector2(0, -1), 4.6, PI, TAU, 8, acc, 1.0)
		"gloves":
			ElemArt.circle(ci, p.handL, 2.8, col)
			ElemArt.circle(ci, p.handR, 2.8, col)
		"pants":
			limb(ci, p.hipL, p.kneeL, p.footL + Vector2(0, -3), 6.6, 5.6, col)
			limb(ci, p.hipR, p.kneeR, p.footR + Vector2(0, -3), 6.6, 5.6, col)
		"boots":
			ellipse(ci, p.footL + Vector2(0, -1.5), 3.6, 2.4, col)
			ellipse(ci, p.footR + Vector2(0, -1.5), 3.6, 2.4, col)
			ci.draw_line(p.footL + Vector2(0, -2), p.footL.lerp(p.kneeL, 0.4), col, 5.6, SpellArt.AA)
			ci.draw_line(p.footR + Vector2(0, -2), p.footR.lerp(p.kneeR, 0.4), col, 5.6, SpellArt.AA)
		"cape":
			var bot: Vector2 = Vector2(0, -3) + p.cape
			draw_cloth(ci, p, p.shC + Vector2(0, 1) - fwd(p, 3), bot - fwd(p, 6), p.w, p.w * 1.35, col)
			ci.draw_line(p.shL + Vector2(0, 1), p.shR + Vector2(0, 1), acc, 2.0)
		"staff":
			var top := staff_top(p)
			var base: Vector2 = p.handR + Vector2(0, 26) + fwd(p, 2)
			ci.draw_line(base, top, col, 3.0)
			ci.draw_line(base, top, col.lightened(0.2), 1.0)
			ElemArt.circle(ci, top, 7.0, Color(acc, 0.18))
			ElemArt.circle(ci, top, 4.2, acc)
			ElemArt.circle(ci, top, 2.0, Color(1, 0.95, 0.75))
		"mimic":
			draw_mimic(ci, p, it)
		"book":
			draw_book(ci, p, it)
		"wizardhat":
			# aba larga e ponta caída para trás
			ellipse(ci, p.head + Vector2(0, -4), 11.0, 4.0, col.darkened(0.2))
			var tip: Vector2 = p.head + Vector2(0, -26) - fwd(p, 6) + lat(p, 3)
			SpellArt.poly(ci, PackedVector2Array([p.head + lat(p, -6.5) + Vector2(0, -5), p.head + lat(p, 6.5) + Vector2(0, -5), tip]), col)
			ci.draw_line(p.head + lat(p, -6) + Vector2(0, -6), p.head + lat(p, 6) + Vector2(0, -6), acc, 2.0, SpellArt.AA)
			ElemArt.circle(ci, tip, 1.5, acc)
			if p.toward:
				ElemArt.circle(ci, p.head + fwd(p, 2.4) + Vector2(0, 1.0), 4.3, Color(0.03, 0.02, 0.02, 0.5))
				eyes(ci, p, Color(1, 0.75, 0.3), false)
		"turban":
			for i in 3:
				ellipse(ci, p.head + Vector2(0, -3 - i * 2.2), 7.0 - i * 0.8, 3.0, col.lightened(0.08 * (i % 2)))
			if p.toward:
				ElemArt.circle(ci, p.head + fwd(p, 5) + Vector2(0, -5), 1.8, acc)
		"circlet":
			ellipse(ci, p.head + Vector2(0, -3), 6.2, 2.4, Color(0, 0, 0, 0))
			ElemArt.arc(ci, p.head + Vector2(0, -3), 6.0, PI * 0.05, PI * 0.95, 12, col, 1.6, SpellArt.AA)
			if p.toward:
				ElemArt.circle(ci, p.head + fwd(p, 5) + Vector2(0, -4), 1.7, acc)
		"kilt":
			SpellArt.spoly(ci, vol(p, p.shC + Vector2(0, -3), p.w * 0.6, 5.0, p.kneeC + Vector2(0, -2), p.w * 1.05, 7.0), col)
			for i in 5:
				var tk := (i + 0.5) / 5.0
				ci.draw_line((p.hipL as Vector2).lerp(p.hipR, tk), ((p.kneeL as Vector2) + lat(p, -3)).lerp((p.kneeR as Vector2) + lat(p, 3), tk), col.darkened(0.3), 1.0, SpellArt.AA)
		"sandals":
			for q in [p.footL, p.footR]:
				ellipse(ci, q + Vector2(0, -1), 3.6, 1.8, col)
				ci.draw_line(q + Vector2(-2, -2), q + Vector2(2, -4), acc, 1.0, SpellArt.AA)
		"wand":
			var hb: Vector2 = p.handR
			var wt: Vector2 = hb + Vector2(0, -14) + fwd(p, 5)
			ci.draw_line(hb + Vector2(0, 3), wt, col, 2.4, SpellArt.AA)
			ci.draw_line(hb + Vector2(0, 3), wt, col.lightened(0.25), 0.8, SpellArt.AA)
			ElemArt.circle(ci, wt, 3.6, Color(acc, 0.25))
			SpellArt.poly(ci, PackedVector2Array([wt + Vector2(0, -4), wt + Vector2(2.2, 0), wt + Vector2(0, 2.5), wt + Vector2(-2.2, 0)]), acc)
		"rod":
			var top2 := staff_top(p)
			var base2: Vector2 = p.handR + Vector2(0, 24) + fwd(p, 2)
			ci.draw_line(base2, top2, col, 3.2, SpellArt.AA)
			ci.draw_line(base2, top2, col.lightened(0.3), 1.0, SpellArt.AA)
			for s2 in [-1.0, 1.0]:
				ci.draw_line(top2 + Vector2(0, 6), top2 + lat(p, s2 * 5) + Vector2(0, -2), col, 1.6, SpellArt.AA)
			ElemArt.circle(ci, top2, 7.5, Color(acc, 0.22))
			SpellArt.poly(ci, PackedVector2Array([top2 + Vector2(0, -6), top2 + Vector2(3.5, 0), top2 + Vector2(0, 5), top2 + Vector2(-3.5, 0)]), acc)
			ElemArt.circle(ci, top2 + Vector2(-1, -1.5), 1.2, Color(1, 1, 1, 0.9))
		"ring":
			ElemArt.circle(ci, p.handR, 3.2, Color(acc, 0.35))
			ElemArt.arc(ci, p.handR, 2.0, 0, TAU, 10, col, 1.2, SpellArt.AA)
			ElemArt.circle(ci, p.handR + Vector2(0, -1.5), 1.0, acc)
		"wolfcape":
			draw_wolfcape_back(ci, p, it)
		"wolfskirt":
			draw_wolfskirt(ci, p, it)
		"amulet":
			if not p.away:
				var c := amulet_pos(p)
				ci.draw_line(p.shL + Vector2(0, 2), c, Color(0.5, 0.45, 0.35), 0.8)
				ci.draw_line(p.shR + Vector2(0, 2), c, Color(0.5, 0.45, 0.35), 0.8)
				ElemArt.circle(ci, c, 3.0, Color(acc, 0.3))
				ElemArt.circle(ci, c, 1.8, acc)


static func draw_wolfcape_front(ci: CanvasItem, p: Dictionary, it: EquipmentItem) -> void:
	var col := it.placeholder_color
	var acc := it.placeholder_accent
	var h: Vector2 = p.head
	var w: float = p.w
	# manto de pelo nos ombros
	SpellArt.spoly(ci, vol(p, p.shC + Vector2(0, -3), w + 3.5, 7.0, p.shC + Vector2(0, 9), w + 1.0, 6.5), col)
	if p.toward:
		fur_edge(ci, p.shL + Vector2(0, 8), (p.shL + p.shR) * 0.5 + Vector2(0, 6), 7.0, col.lightened(0.05), 5, 2.0)
		fur_edge(ci, (p.shL + p.shR) * 0.5 + Vector2(0, 6), p.shR + Vector2(0, 8), 7.0, col.lightened(0.05), 5, 4.0)
		for s in [p.shL, p.shR]:
			ElemArt.circle(ci, s + Vector2(0, 2), 2.4, Color(0.55, 0.45, 0.32))
	# capuz com cabeça de lobo
	ElemArt.circle(ci, h + Vector2(0, -1), 7.6, col)
	var snout_base: Vector2 = h + Vector2(0, -5) + fwd(p, 3)
	SpellArt.poly(ci, PackedVector2Array([snout_base + lat(p, -3.5), snout_base + lat(p, 3.5), snout_base + fwd(p, 9) + Vector2(0, 1.5)]), col.darkened(0.2))
	for s in [-1.0, 1.0]:
		var e: Vector2 = h + lat(p, s * 4.2) + Vector2(0, -6) - fwd(p, 1)
		SpellArt.poly(ci, PackedVector2Array([e + lat(p, -2.0), e + lat(p, 2.0), e + Vector2(0, -7)]), col.darkened(0.1))
		ci.draw_line(e, e + Vector2(0, -6), Color(0.6, 0.08, 0.04), 1.0)
		if p.toward:
			var we: Vector2 = h + lat(p, s * 2.6) + Vector2(0, -6) + fwd(p, 4)
			ElemArt.circle(ci, we, 1.0, acc)
	if p.toward:
		ElemArt.circle(ci, h + fwd(p, 2.6) + Vector2(0, 1.4), 4.0, Color(0.02, 0.015, 0.015))
		eyes(ci, p, Color(1, 0.62, 0.15), true)


## Ponto onde o item emite luz (cajado, amuleto, olhos do escudo).
static func glow_point(it: EquipmentItem, p: Dictionary) -> Vector2:
	match String(it.placeholder_style):
		"staff", "rod":
			return staff_top(p)
		"wand":
			return p.handR + Vector2(0, -14) + fwd(p, 5)
		"book":
			return shield_center(p) + Vector2(0, -6)
		"amulet":
			return amulet_pos(p)
		"mimic":
			return shield_center(p)
	return Vector2(0, -40)