class_name ItemSlot
extends Button
## Espaço de item desenhado por código: moldura, ícone do item ou do material, quantidade.
## Equipamento: forma pelo espaço (elmo, capa, cajado...), cores do próprio item.
## Saque: forma do material (gota, osso, pele, dente...).

const IconeSet := preload("res://scripts/ui/icone_set.gd")
const AuraSet := preload("res://scripts/character/aura_serie.gd")

var item: EquipmentItem = null
var loot_id := ""
var so_icone := false   # só a figura, sem a moldura (o que salta da rocha)
var count := 0
var slot := -1
var selected := false
var hint := ""
## Poção na bolsa: "hp" ou "mp" (com a quantidade em count).
var pot := ""
## Espaço da mochila: a ordem dela (-1 = este espaço não é o da mochila).
var mochila := -1
const Mochilas := preload("res://scripts/game/mochilas.gd")


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	flat = true
	custom_minimum_size = Vector2(52, 52)


func set_item(it: EquipmentItem, s: int) -> void:
	pot = ""
	item = it
	slot = s
	loot_id = ""
	# passar o mouse mostra o nome e o nível do equipamento
	tooltip_text = "" if it == null else "%s\nNível %d" % [it.display_name, it.level_req]
	queue_redraw()


func set_mochila(ordem: int) -> void:
	mochila = ordem
	queue_redraw()


func _desenhar_mochila() -> void:
	var c := size * 0.5
	var u := size.x / 52.0
	var a := Mochilas.cor(mochila).lightened(0.12)
	var b := Mochilas.detalhe(mochila)
	draw_style_box(UiKit.inner(UiKit.POCO, b, 6, 0), Rect2(Vector2.ZERO, size))
	draw_arc(c + Vector2(0, -11) * u, 7 * u, PI, TAU, 12, b, 2.5 * u, true)
	_poly([c + Vector2(-13, -8) * u, c + Vector2(-9, -13) * u, c + Vector2(9, -13) * u, c + Vector2(13, -8) * u, c + Vector2(15, 15) * u, c + Vector2(-15, 15) * u], a)
	_poly([c + Vector2(-13, -8) * u, c + Vector2(-9, -13) * u, c + Vector2(9, -13) * u, c + Vector2(13, -8) * u, c + Vector2(0, -1) * u], a.darkened(0.25))
	draw_rect(Rect2(c + Vector2(-8, 4) * u, Vector2(16, 8) * u), a.darkened(0.35))
	draw_rect(Rect2(c + Vector2(-2, -3) * u, Vector2(4, 5) * u), b)
	if mochila > 0:
		var f := get_theme_default_font()
		var t := str(mochila * 10)
		draw_string_outline(f, Vector2(3, size.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color.BLACK)
		draw_string(f, Vector2(3, size.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, b.lightened(0.2))


func set_potion(kind: String, n: int) -> void:
	pot = kind
	count = n
	item = null
	loot_id = ""
	queue_redraw()


func set_loot(id: String, n: int) -> void:
	pot = ""
	loot_id = id
	count = n
	item = null
	queue_redraw()


func _rarity() -> Color:
	if item:
		if item.has_meta("cor_serie") and ItemRewards.raridade(String(item.id)) == 0:
			return item.get_meta("cor_serie")
		var raro := ItemRewards.raridade(String(item.id))
		if raro > 0:
			return ItemRewards.RARIDADES[raro][2]
		if ItemSets.de(String(item.id)) != "":
			return Color(0.35, 0.95, 0.45)
		if String(item.id).begins_with("chefe_"):
			return Color(1, 0.35, 0.2)
		if item.level_req >= 20:
			return Color(0.75, 0.45, 1)
		if item.level_req >= 8:
			return Color(0.35, 0.65, 1)
		return UiKit.FIO
	if loot_id != "":
		return Color(1, 0.55, 0.2) if Loot.preco(loot_id) >= 100 else UiKit.FIO
	return UiKit.FIO


func _draw() -> void:
	if mochila >= 0:
		_desenhar_mochila()
		return
	var r := Rect2(Vector2.ZERO, size)
	var rc := _rarity()
	var sb := UiKit.inner(UiKit.POCO, rc if not selected else UiKit.FIO_LUZ, 6, 0)
	sb.set_border_width_all(2 if selected or item or loot_id != "" else 1)
	sb.shadow_color = Color(0, 0, 0, 0)
	if so_icone:
		_loot_icon(size * 0.5, size.x / 52.0, Loot.cor(loot_id), Loot.forma(loot_id))
		return
	draw_style_box(sb, r)
	# brilho interno da raridade
	if item or loot_id != "":
		ElemArt.circle(self, size * 0.5, size.x * 0.34, Color(rc, 0.12))
	var c := size * 0.5
	var u := size.x / 52.0
	if item:
		var tex := icon_tex(String(item.get_meta("icone", item.id)))
		if tex:
			var tom := Color.WHITE
			if item.has_meta("tinta"):
				# conjunto por nível: o ícone da forma, pintado com a cor do material
				var t: Color = item.get_meta("tinta")
				var m := maxf(0.05, maxf(t.r, maxf(t.g, t.b)))
				tom = Color.WHITE.lerp(Color(t.r / m, t.g / m, t.b / m), 0.8)
			var conj := IconeSet.de(item, tex)
			if conj.is_empty():
				draw_texture_rect(tex, r.grow(-2), false, tom)
			else:
				draw_texture_rect(conj.tex, r.grow(-2), false, tom if item.has_meta("modelo") else Color.WHITE)
				AuraSet.motivo(self, conj.forma, Vector2(size.x - 9.0 * u, 9.0 * u), 4.2 * u, conj.cor, conj.cor, -0.6)
			if item.has_meta("tinta") or String(item.id).begins_with("classe."):
				var f := get_theme_default_font()
				var txt := str(item.level_req)
				draw_string_outline(f, Vector2(3, size.y - 4), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color.BLACK)
				draw_string(f, Vector2(3, size.y - 4), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, item.get_meta("cor_serie"))
		else:
			_equip_icon(c, u, item.placeholder_color.lightened(0.15), item.placeholder_accent)
	elif loot_id != "" or pot != "":
		if pot != "":
			_loot_icon(c, u, Color(0.85, 0.12, 0.1) if pot == "hp" else Color(0.2, 0.35, 0.95), "frasco")
		else:
			_loot_icon(c, u, Loot.cor(loot_id), Loot.forma(loot_id))
		if count > 1:
			var f := get_theme_default_font()
			var t := str(count)
			var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			draw_string_outline(f, Vector2(size.x - tw - 4, size.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color.BLACK)
			draw_string(f, Vector2(size.x - tw - 4, size.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.TEXTO)
	elif slot >= 0:
		# silhueta apagada do espaço vazio
		_equip_icon(c, u, Color(UiKit.FIO, 0.35), Color(UiKit.FIO, 0.55))
	if hint != "" and item == null:
		var f2 := get_theme_default_font()
		var hw := f2.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		draw_string(f2, Vector2((size.x - hw) * 0.5, size.y - 3), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(UiKit.DIM, 0.8))


## Ícone do item renderizado em 3D (ferramentas/sprites3d/icones.py), se existir.
static var _icons := {}


static func icon_tex(id: String) -> Texture2D:
	if id.begins_with("classe."):
		return ItemDB.Classe.icone(id)
	if id.begins_with("anel.") or id.begins_with("amu."):      # joia por nível: o desenho 3D da joia do conjunto daquela faixa
		var nv: int = ItemDB.Classe.nivel_para(int(id.get_slice("#", 0).get_slice("~", 0).get_slice(".", 1)) * 10, ItemDB.vocacao)
		return ItemDB.Classe.icone(ItemDB.Classe.id_de(maxi(1, nv), ItemDB.vocacao, "anel" if id.begins_with("anel.") else "amuleto"))
	if not _icons.has(id):
		var p := "res://assets/itens/%s.png" % str(id).get_slice("~", 0).get_slice("#", 0)
		_icons[id] = load(p) if ResourceLoader.exists(p) else null
	return _icons[id]


func _poly(pts: Array, col: Color) -> void:
	var p := PackedVector2Array(pts)
	draw_colored_polygon(p, col)
	p.append(p[0])
	draw_polyline(p, col.darkened(0.55), 1.5, true)


func _equip_icon(c: Vector2, u: float, a: Color, b: Color) -> void:
	match slot:
		EquipSlot.Slot.HEAD:
			_poly([c + Vector2(-14, 8) * u, c + Vector2(0, -16) * u, c + Vector2(14, 8) * u], a)
			draw_rect(Rect2(c + Vector2(-17, 7) * u, Vector2(34, 5) * u), b)
		EquipSlot.Slot.CHEST:
			_poly([c + Vector2(-9, -14) * u, c + Vector2(9, -14) * u, c + Vector2(16, 15) * u, c + Vector2(-16, 15) * u], a)
			draw_line(c + Vector2(0, -12) * u, c + Vector2(0, 14) * u, b, 2.0 * u)
		EquipSlot.Slot.SHOULDERS:
			for sx in [-1, 1]:
				_poly([c + Vector2(sx * 3, -6) * u, c + Vector2(sx * 16, -3) * u, c + Vector2(sx * 17, 8) * u, c + Vector2(sx * 4, 6) * u], a)
			ElemArt.circle(self, c + Vector2(-10, 1) * u, 2.5 * u, b)
			ElemArt.circle(self, c + Vector2(10, 1) * u, 2.5 * u, b)
		EquipSlot.Slot.HANDS:
			draw_arc(c, 10 * u, 0, TAU, 24, a, 4.0 * u, true)
			ElemArt.circle(self, c + Vector2(0, -10) * u, 4.5 * u, b)
		EquipSlot.Slot.LEGS:
			_poly([c + Vector2(-12, -14) * u, c + Vector2(12, -14) * u, c + Vector2(11, 15) * u, c + Vector2(3, 15) * u, c + Vector2(0, -2) * u, c + Vector2(-3, 15) * u, c + Vector2(-11, 15) * u], a)
			draw_rect(Rect2(c + Vector2(-12, -14) * u, Vector2(24, 4) * u), b)
		EquipSlot.Slot.FEET:
			_poly([c + Vector2(-12, -14) * u, c + Vector2(-2, -14) * u, c + Vector2(-2, 6) * u, c + Vector2(14, 8) * u, c + Vector2(14, 14) * u, c + Vector2(-12, 14) * u], a)
			draw_rect(Rect2(c + Vector2(-13, 10) * u, Vector2(28, 4) * u), b)
		EquipSlot.Slot.CAPE:
			_poly([c + Vector2(-8, -15) * u, c + Vector2(8, -15) * u, c + Vector2(17, 15) * u, c + Vector2(0, 11) * u, c + Vector2(-17, 15) * u], a)
			ElemArt.circle(self, c + Vector2(0, -13) * u, 3.0 * u, b)
		EquipSlot.Slot.BACKPACK:
			_poly([c + Vector2(-11, -9) * u, c + Vector2(-7, -14) * u, c + Vector2(7, -14) * u, c + Vector2(11, -9) * u, c + Vector2(13, 14) * u, c + Vector2(-13, 14) * u], a)
			draw_rect(Rect2(c + Vector2(-9, 1) * u, Vector2(18, 10) * u), b, false, 2.0 * u)
		EquipSlot.Slot.MAIN_HAND:
			draw_line(c + Vector2(-12, 16) * u, c + Vector2(9, -9) * u, a.darkened(0.2), 4.0 * u, true)
			ElemArt.circle(self, c + Vector2(11, -11) * u, 6.0 * u, b)
			ElemArt.circle(self, c + Vector2(11, -11) * u, 9.0 * u, Color(b, 0.25))
		EquipSlot.Slot.OFF_HAND:
			_poly([c + Vector2(-13, -15) * u, c + Vector2(13, -15) * u, c + Vector2(13, 15) * u, c + Vector2(-13, 15) * u], a)
			draw_rect(Rect2(c + Vector2(-9, -11) * u, Vector2(18, 22) * u), b, false, 2.0 * u)
		EquipSlot.Slot.RING_1, EquipSlot.Slot.RING_2:
			draw_arc(c + Vector2(0, 3) * u, 11 * u, 0, TAU, 24, a, 4.0 * u, true)
			ElemArt.circle(self, c + Vector2(0, -9) * u, 5.0 * u, b)
			ElemArt.circle(self, c + Vector2(-1.5, -10.5) * u, 1.5 * u, Color(1, 1, 1, 0.6))
		EquipSlot.Slot.ACCESSORIES:
			draw_arc(c + Vector2(0, -6) * u, 11 * u, PI * 0.1, PI * 0.9, 16, a, 2.0 * u, true)
			draw_arc(c + Vector2(0, -6) * u, 11 * u, PI * 1.1, PI * 1.9, 16, a, 2.0 * u, true)
			ElemArt.circle(self, c + Vector2(0, 8) * u, 7.0 * u, b)
			ElemArt.circle(self, c + Vector2(-2, 6) * u, 2.0 * u, Color(1, 1, 1, 0.6))


## Ícone 3D do material (assets/itens/mat): a camada neutra leva a cor dele e a de cima tem as cores próprias.
const POR_PREFIXO := {"frag_sangue": "frag_sangue", "frag_osso": "frag_osso", "frag_sombra": "frag_sombra", "gema_rubi_sangue": "gema_rubi_sangue", "gema_perola_osso": "gema_perola_osso",
	"gema_onix_sombra": "gema_onix_sombra", "almas_": "almas", "min_": "minerio", "lingote_": "lingote", "teia_": "teia", "tecido_": "tecido", "papiro_": "papiro", "folha_": "folha", "fibra_": "fibra",
	"peixe_lambari": "peixe_lambari", "peixe_truta": "peixe_truta", "peixe_carpa": "peixe_carpa", "peixe_enguia": "peixe_enguia", "peixe_bagre": "peixe_bagre",
	"peixe_espectro": "peixe_espectro", "peixe_gelo": "peixe_gelo", "peixe_leviata": "peixe_leviata", "assado_": "assado", "adubo_forte": "adubo_forte", "adubo": "adubo", "cura_planta": "cura_planta",
	"foco_": "foco", "gema_": "gema", "colmeia_": "colmeia", "semente_": "semente", "frag_": "frag", "runa_": "runa"}
static var _mats := {}


static func mat_tex(nome: String) -> Array:
	if not _mats.has(nome):
		var par := []
		for fim in ["", "_f"]:
			var p := "res://assets/itens/mat/%s%s.png" % [nome, fim]
			par.append(load(p) if ResourceLoader.exists(p) else null)
		_mats[nome] = par
	return _mats[nome]


static func forma_de(id: String, forma: String) -> String:
	if id.begins_with("*"):  # ferramenta ou desenho avulso: o próprio nome
		return id.substr(1)
	for p: String in POR_PREFIXO:
		if id.begins_with(p):
			return POR_PREFIXO[p]
	return forma


func _loot_icon(c: Vector2, u: float, a: Color, f: String) -> void:
	var par := mat_tex(("pocao_" + pot) if pot != "" else forma_de(loot_id, f))
	if par[0] != null or par[1] != null:
		var r := Rect2(Vector2.ZERO, size).grow(-4.0 * u)
		if par[0] != null:
			var m := maxf(0.05, maxf(a.r, maxf(a.g, a.b)))
			draw_texture_rect(par[0], r, false, Color(a.r / m, a.g / m, a.b / m).lerp(Color.WHITE, 0.12) * Color(1, 1, 1).lerp(Color(m, m, m), 0.55))
		if par[1] != null:
			draw_texture_rect(par[1], r, false)
		return
	var dk := a.darkened(0.45)
	match f:
		"gota":
			_poly([c + Vector2(0, -16) * u, c + Vector2(10, 2) * u, c + Vector2(7, 11) * u, c + Vector2(0, 14) * u, c + Vector2(-7, 11) * u, c + Vector2(-10, 2) * u], a)
			ElemArt.circle(self, c + Vector2(-3, 2) * u, 3.0 * u, Color(1, 1, 1, 0.5))
		"tora":
			# tora de madeira: tronco deitado com casca e a ponta cortada com os anéis
			var casca := Color(0.42, 0.27, 0.14).lerp(a, 0.2)
			var miolo := Color(0.86, 0.68, 0.42).lerp(a, 0.12)
			_poly([c + Vector2(-13, -6) * u, c + Vector2(8, -6) * u, c + Vector2(8, 10) * u, c + Vector2(-13, 10) * u], casca)
			for k in 3:
				draw_line(c + Vector2(-12, -2 + k * 5) * u, c + Vector2(7, -2 + k * 5) * u, casca.darkened(0.35), 1.2 * u)
			ElemArt.circle(self, c + Vector2(8, 2) * u, 8.5 * u, casca.darkened(0.25))
			ElemArt.circle(self, c + Vector2(8, 2) * u, 7.0 * u, miolo)
			draw_arc(c + Vector2(8, 2) * u, 4.6 * u, 0.0, TAU, 20, miolo.darkened(0.35), 1.1 * u, true)
			draw_arc(c + Vector2(8, 2) * u, 2.2 * u, 0.0, TAU, 14, miolo.darkened(0.35), 1.1 * u, true)
		"varinha":
			# corpo de varinha: cabo comprido e fino, com veios e a ponta arredondada
			var corpo := Color(0.5, 0.33, 0.17).lerp(a, 0.35)
			draw_line(c + Vector2(-12, 13) * u, c + Vector2(11, -12) * u, corpo.darkened(0.5), 6.0 * u, true)
			draw_line(c + Vector2(-12, 13) * u, c + Vector2(11, -12) * u, corpo, 4.0 * u, true)
			draw_line(c + Vector2(-11, 11) * u, c + Vector2(9, -10) * u, corpo.lightened(0.3), 1.2 * u, true)
			ElemArt.circle(self, c + Vector2(12, -13) * u, 3.4 * u, corpo.darkened(0.2))
			draw_line(c + Vector2(-9, 6) * u, c + Vector2(-5, 10) * u, corpo.darkened(0.6), 2.4 * u)
		"osso":
			draw_line(c + Vector2(-10, 10) * u, c + Vector2(10, -10) * u, a, 5.0 * u, true)
			for e in [Vector2(-10, 10), Vector2(10, -10)]:
				ElemArt.circle(self, c + (e + Vector2(-3, -3)) * u, 4.0 * u, a)
				ElemArt.circle(self, c + (e + Vector2(3, 3)) * u, 4.0 * u, a)
		"cranio":
			ElemArt.circle(self, c + Vector2(0, -3) * u, 12.0 * u, a)
			draw_rect(Rect2(c + Vector2(-7, 5) * u, Vector2(14, 9) * u), a)
			ElemArt.circle(self, c + Vector2(-5, -3) * u, 3.5 * u, Color.BLACK)
			ElemArt.circle(self, c + Vector2(5, -3) * u, 3.5 * u, Color.BLACK)
		"carne":
			ElemArt.circle(self, c + Vector2(-2, 0) * u, 11.0 * u, a)
			ElemArt.circle(self, c + Vector2(-2, 0) * u, 6.0 * u, a.lightened(0.2))
			draw_line(c + Vector2(6, 6) * u, c + Vector2(15, 14) * u, Color(0.9, 0.88, 0.8), 4.0 * u)
		"pao":
			ElemArt.circle(self, c + Vector2(0, 3) * u, 13.0 * u, a.darkened(0.4))
			ElemArt.circle(self, c + Vector2(0, 1) * u, 12.0 * u, a)
			ElemArt.circle(self, c + Vector2(-4, -3) * u, 4.0 * u, a.lightened(0.3))
			for k in 3:
				draw_line(c + Vector2(-6 + k * 6, -6) * u, c + Vector2(-9 + k * 6, 4) * u, a.darkened(0.35), 1.6 * u)
		"biscoito":
			ElemArt.circle(self, c, 12.0 * u, a.darkened(0.3))
			ElemArt.circle(self, c, 10.5 * u, a)
			for p in [Vector2(-4, -4), Vector2(4, -2), Vector2(-1, 5), Vector2(5, 6)]:
				ElemArt.circle(self, c + p * u, 1.8 * u, a.darkened(0.55))
		"queijo":
			_poly([c + Vector2(-14, 8) * u, c + Vector2(14, 8) * u, c + Vector2(14, 14) * u, c + Vector2(-14, 14) * u], a.darkened(0.3))
			_poly([c + Vector2(-14, 8) * u, c + Vector2(14, -10) * u, c + Vector2(14, 8) * u], a)
			ElemArt.circle(self, c + Vector2(6, 2) * u, 2.4 * u, a.darkened(0.45))
			ElemArt.circle(self, c + Vector2(-2, 5) * u, 1.8 * u, a.darkened(0.45))
		"torta":
			ElemArt.circle(self, c + Vector2(0, 3) * u, 14.0 * u, a.darkened(0.45))
			ElemArt.circle(self, c, 13.0 * u, a)
			ElemArt.circle(self, c, 9.0 * u, a.lightened(0.18))
			draw_line(c + Vector2(-8, -3) * u, c + Vector2(8, 3) * u, a.darkened(0.4), 1.6 * u)
			draw_line(c + Vector2(-8, 3) * u, c + Vector2(8, -3) * u, a.darkened(0.4), 1.6 * u)
		"ensopado":
			draw_arc(c + Vector2(0, -2) * u, 13.0 * u, 0.0, PI, 16, a.darkened(0.55), 7.0 * u, true)
			_poly([c + Vector2(-14, -2) * u, c + Vector2(14, -2) * u, c + Vector2(9, 12) * u, c + Vector2(-9, 12) * u], a.darkened(0.55))
			ElemArt.circle(self, c + Vector2(0, -2) * u, 8.0 * u, a.lightened(0.15))
			draw_line(c + Vector2(-4, -12) * u, c + Vector2(-2, -18) * u, Color(1, 1, 1, 0.45), 1.5 * u)
			draw_line(c + Vector2(4, -12) * u, c + Vector2(6, -18) * u, Color(1, 1, 1, 0.45), 1.5 * u)
		"pano":
			_poly([c + Vector2(-14, -10) * u, c + Vector2(12, -14) * u, c + Vector2(14, 8) * u, c + Vector2(4, 14) * u, c + Vector2(-12, 12) * u], a)
			draw_line(c + Vector2(-8, -4) * u, c + Vector2(8, 2) * u, dk, 1.5 * u)
		"frasco":
			_poly([c + Vector2(-4, -15) * u, c + Vector2(4, -15) * u, c + Vector2(4, -6) * u, c + Vector2(12, 6) * u, c + Vector2(8, 14) * u, c + Vector2(-8, 14) * u, c + Vector2(-12, 6) * u, c + Vector2(-4, -6) * u], Color(0.85, 0.9, 0.95, 0.35))
			_poly([c + Vector2(-10, 4) * u, c + Vector2(10, 4) * u, c + Vector2(8, 12) * u, c + Vector2(-8, 12) * u], a)
		"orelha":
			_poly([c + Vector2(-10, 12) * u, c + Vector2(-6, -4) * u, c + Vector2(14, -14) * u, c + Vector2(4, 6) * u], a)
		"pena":
			_poly([c + Vector2(-12, 14) * u, c + Vector2(4, -6) * u, c + Vector2(13, -15) * u, c + Vector2(8, 0) * u], a)
			draw_line(c + Vector2(-12, 14) * u, c + Vector2(12, -14) * u, dk, 1.5 * u)
		"asa":
			_poly([c + Vector2(-15, -6) * u, c + Vector2(0, -12) * u, c + Vector2(15, -6) * u, c + Vector2(10, 4) * u, c + Vector2(5, 0) * u, c + Vector2(0, 8) * u, c + Vector2(-5, 0) * u, c + Vector2(-10, 4) * u], a)
		"dente":
			_poly([c + Vector2(-6, -14) * u, c + Vector2(6, -14) * u, c + Vector2(2, 15) * u], a)
		"garra":
			for k in 3:
				draw_arc(c + Vector2(-8 + k * 8, 4) * u, 9 * u, PI * 1.1, PI * 1.7, 10, a, 3.5 * u, true)
		"pele":
			_poly([c + Vector2(-14, -10) * u, c + Vector2(-6, -14) * u, c + Vector2(6, -14) * u, c + Vector2(14, -10) * u, c + Vector2(10, 4) * u, c + Vector2(14, 14) * u, c + Vector2(-14, 14) * u, c + Vector2(-10, 4) * u], a)
			ElemArt.circle(self, c + Vector2(-4, 0) * u, 2.0 * u, dk)
			ElemArt.circle(self, c + Vector2(5, 5) * u, 2.0 * u, dk)
		"seda":
			for k in 3:
				draw_arc(c, (5 + k * 5) * u, 0, TAU, 20, a, 1.5 * u, true)
			draw_line(c + Vector2(-15, 0) * u, c + Vector2(15, 0) * u, a, 1.2 * u)
			draw_line(c + Vector2(0, -15) * u, c + Vector2(0, 15) * u, a, 1.2 * u)
		"olho":
			ElemArt.circle(self, c, 12.0 * u, Color(0.95, 0.92, 0.85))
			ElemArt.circle(self, c, 7.0 * u, a)
			ElemArt.circle(self, c, 3.0 * u, Color.BLACK)
		"cristal":
			_poly([c + Vector2(0, -16) * u, c + Vector2(9, -4) * u, c + Vector2(6, 14) * u, c + Vector2(-6, 14) * u, c + Vector2(-9, -4) * u], a)
			ElemArt.circle(self, c, 14.0 * u, Color(a, 0.18))
		"ovo":
			ElemArt.circle(self, c + Vector2(0, 2) * u, 12.0 * u, a)
			ElemArt.circle(self, c + Vector2(-4, -3) * u, 3.0 * u, Color(1, 1, 1, 0.5))
		"coroa":
			_poly([c + Vector2(-14, 10) * u, c + Vector2(-14, -8) * u, c + Vector2(-7, 0) * u, c + Vector2(0, -12) * u, c + Vector2(7, 0) * u, c + Vector2(14, -8) * u, c + Vector2(14, 10) * u], a)
			ElemArt.circle(self, c + Vector2(0, 4) * u, 2.5 * u, Color(1, 0.2, 0.2))
		"saco":
			ElemArt.circle(self, c + Vector2(0, 4) * u, 12.0 * u, a)
			_poly([c + Vector2(-5, -8) * u, c + Vector2(5, -8) * u, c + Vector2(8, -14) * u, c + Vector2(-8, -14) * u], a)
			draw_string(get_theme_default_font(), c + Vector2(-4, 9) * u, "$", HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * u), dk)
		_:
			_poly([c + Vector2(-12, 4) * u, c + Vector2(-6, -10) * u, c + Vector2(8, -12) * u, c + Vector2(13, 2) * u, c + Vector2(6, 12) * u, c + Vector2(-8, 11) * u], a)
