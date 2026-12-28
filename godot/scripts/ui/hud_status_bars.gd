## Retrato + barras de vida e mana.
class_name StatusBars
extends Control
var portrait: Texture2D
var fps := 0
## Invocações vivas: [cor, vida (0-1), cor do detalhe]. Vazio = nada é desenhado.
var invoc: Array = []
## Avatares das invocações: um por invocação viva, com o corpo dela se mexendo.
var _inv_av: Array = []
var _enquadre := {}
const INV_LADO := 44.0
const INV_FILA := 5      # o Necromancer tem até dez: em filas de cinco
## Membros do grupo: [{p, nome, hp, mp}] — avatar com os equipamentos, nome e nível em cima, vida e mana ao lado.
var grupo: Array = []
var _gr_cx: Array = []
var _gr_key: Array = []
const GR_LADO := 44.0

func _gr_topo() -> float:
	return 88.0 + ceilf(float(invoc.size()) / INV_FILA) * (INV_LADO + 10.0) + 14.0

func update_grupo(lista: Array) -> void:
	grupo = lista
	while _gr_cx.size() < grupo.size():
		var cx := Control.new()
		cx.size = Vector2(GR_LADO - 4, GR_LADO - 4)
		cx.clip_contents = true
		cx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cx)
		_gr_cx.append(cx)
		_gr_key.append("")
	for i in _gr_cx.size():
		var cx: Control = _gr_cx[i]
		cx.visible = i < grupo.size()
		if not cx.visible:
			continue
		cx.position = Vector2(4.0, _gr_topo() + 12.0 + i * (GR_LADO + 18.0) + 2.0)
		var p = grupo[i].p
		if not is_instance_valid(p) or p.visual == null or p.visual.body_item == null or p.visual.body_item.sprite_frames == null:
			continue
		var key := str(p.equipment.to_ids()) + str(p.visual.corpo_atual().get_instance_id()) + str(ItemDB.Classe.Arte.versao)
		if key == _gr_key[i]:
			continue
		_gr_key[i] = key
		for ch in cx.get_children():
			ch.queue_free()
		var sf: SpriteFrames = p.visual.corpo_atual().sprite_frames
		if not sf.has_animation("idle_S"):
			continue
		_sprite_em(cx, sf, Color.WHITE)
		var ordem := [EquipSlot.Slot.BACKPACK, EquipSlot.Slot.CAPE, EquipSlot.Slot.LEGS, EquipSlot.Slot.FEET, EquipSlot.Slot.CHEST, EquipSlot.Slot.HANDS,
			EquipSlot.Slot.SHOULDERS, EquipSlot.Slot.ACCESSORIES, EquipSlot.Slot.HEAD, EquipSlot.Slot.MAIN_HAND, EquipSlot.Slot.OFF_HAND]
		for s in ordem:
			var it = p.equipment.get_item(s)
			if it == null or p.visual.no_corpo(s):
				continue
			var c := EquipLayer.camada(it, p.visual.com_escudo())
			if c.is_empty():
				continue
			for par in [["", c[1]], ["_ac", c[2]]]:
				var li := Actor.sprite_body(str(c[0]), par[0])
				if li == null or not li.sprite_frames.has_animation("idle_S"):
					continue
				_sprite_em(cx, li.sprite_frames, par[1])

func _sprite_em(pai: Control, sf: SpriteFrames, col: Color) -> void:
	var sp := AnimatedSprite2D.new()
	sp.sprite_frames = sf
	sp.animation = "idle_S"
	sp.frame = 0
	sp.modulate = col
	var th := EquipLayer.altura(sf)
	var sc := 0.78 / (th / 256.0) * (GR_LADO - 4.0) / 60.0
	sp.scale = Vector2(sc, sc)
	sp.position = Vector2((GR_LADO - 4.0) * 0.5, (GR_LADO - 4.0) * 0.5) + Vector2(0, 56.0 * 0.78 * (GR_LADO - 4.0) / 60.0)
	pai.add_child(sp)

func update_summons() -> void:
	while _inv_av.size() < invoc.size():
		var caixa := Control.new()
		caixa.size = Vector2(INV_LADO - 4, INV_LADO - 4)
		caixa.position = Vector2(4.0 + (_inv_av.size() % INV_FILA) * (INV_LADO + 4.0), 88 + (_inv_av.size() / INV_FILA) * (INV_LADO + 10.0))
		caixa.clip_contents = true
		caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sp := AnimatedSprite2D.new()
		caixa.add_child(sp)
		var conta := UiKit.label("", 18, UiKit.TEXTO, true)
		conta.size = caixa.size
		conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		conta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		conta.add_theme_constant_override("outline_size", 5)
		conta.add_theme_color_override("font_outline_color", Color.BLACK)
		caixa.add_child(conta)
		add_child(caixa)
		_inv_av.append(caixa)
	for i in _inv_av.size():
		var caixa: Control = _inv_av[i]
		var sp: AnimatedSprite2D = caixa.get_child(0)
		var sf: SpriteFrames = invoc[i][3] if i < invoc.size() else null
		var falta: float = invoc[i][4] if i < invoc.size() else 0.0
		sp.modulate = Color(0.42, 0.42, 0.48) if falta > 0.0 else Color.WHITE
		(caixa.get_child(1) as Label).text = str(ceili(falta)) if falta > 0.02 else ""
		caixa.visible = sf != null and sf.has_animation("idle_S")
		if not caixa.visible or sp.sprite_frames == sf:
			continue
		sp.sprite_frames = sf
		sp.animation = "idle_S"  # parado: o avatar não precisa de movimento
		sp.frame = 0
		var q := _quadro(sf)
		sp.scale = Vector2.ONE * q[0]
		sp.position = q[1]

## [escala, posição] para enquadrar do peito para cima, seja qual for o tamanho do boneco.
func _quadro(sf: SpriteFrames) -> Array:
	var chave := sf.get_instance_id()
	if not _enquadre.has(chave):
		var tex := sf.get_frame_texture("idle_S", 0)
		var tam := tex.get_size()
		# onde o boneco está dentro do quadro (o quadro costuma ser um recorte de uma folha)
		var usado := Rect2()
		var recorte := tex as AtlasTexture
		var alta := recorte != null and recorte.atlas != null and recorte.atlas.has_meta("hd")      # folha em alta: o recorte já é justo
		if alta:
			usado = Rect2(recorte.margin.position, recorte.region.size)
		var img: Image = null if alta else (recorte.atlas if recorte != null else tex).get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			if recorte != null:
				img = img.get_region(Rect2i(recorte.region))
			usado = Rect2(img.get_used_rect())
			if recorte != null:
				usado.position += recorte.margin.position
		if usado.size.x < 1.0 or usado.size.y < 1.0:
			usado = Rect2(Vector2.ZERO, tam)
		var lado := INV_LADO - 4.0
		var s := minf(lado / (usado.size.y * 0.62), lado / (usado.size.x * 0.75))
		var topo := Vector2(usado.get_center().x, usado.position.y) - tam * 0.5
		_enquadre[chave] = [s, Vector2(lado * 0.5, 2.0) - topo * s]
	return _enquadre[chave]
## Avatar: o personagem renderizado (corpo + itens vestidos) do peito para cima.
var _av: Control
var _av_body: AnimatedSprite2D
var _av_layers: Array = []
var _av_key := ""

func update_avatar(p: Player) -> void:
	if p == null or p.visual == null or p.visual.body_item == null or p.visual.body_item.sprite_frames == null:
		return
	var key := str(p.equipment.to_ids()) + str(p.visual.corpo_atual().get_instance_id()) + str(ItemDB.Classe.Arte.versao)
	if key != _av_key:
		_av_key = key
		_build_avatar(p)
	for sp in _av_layers:
		(sp as AnimatedSprite2D).frame = _av_body.frame

func _avatar_sprite(sf: SpriteFrames, col: Color) -> AnimatedSprite2D:
	var sp := AnimatedSprite2D.new()
	sp.sprite_frames = sf
	sp.animation = "idle_S"
	sp.modulate = col
	var th := EquipLayer.altura(sf)
	var k := th / 256.0
	var sc := 0.78 / k
	sp.scale = Vector2(sc, sc)
	# enquadra do peito para cima: o ponto (128, 72) do quadro vai para o meio do retrato
	sp.position = Vector2(30, 30) + Vector2(0, 56.0 * 0.78)
	_av.add_child(sp)
	return sp

func _build_avatar(p: Player) -> void:
	if _av == null:
		_av = Control.new()
		_av.position = Vector2(2, 2)
		_av.size = Vector2(60, 60)
		_av.clip_contents = true
		_av.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_av)
	for ch in _av.get_children():
		ch.queue_free()
	_av_layers.clear()
	var sf := p.visual.corpo_atual().sprite_frames
	if not sf.has_animation("idle_S"):
		return
	_av_body = _avatar_sprite(sf, Color.WHITE)
	_av_body.frame = 0
	portrait = null
	var ordem := [EquipSlot.Slot.BACKPACK, EquipSlot.Slot.CAPE, EquipSlot.Slot.LEGS, EquipSlot.Slot.FEET, EquipSlot.Slot.CHEST, EquipSlot.Slot.HANDS,
		EquipSlot.Slot.SHOULDERS, EquipSlot.Slot.ACCESSORIES, EquipSlot.Slot.HEAD, EquipSlot.Slot.MAIN_HAND, EquipSlot.Slot.OFF_HAND]
	for s in ordem:
		var it := p.equipment.get_item(s)
		if it == null or p.visual.no_corpo(s):
			continue
		var c := EquipLayer.camada(it, p.visual.com_escudo())
		if c.is_empty():
			continue
		var lp: String = c[0]
		for par in [["", c[1]], ["_ac", c[2]]]:
			var li := Actor.sprite_body(lp, par[0])
			if li == null or not li.sprite_frames.has_animation("idle_S"):
				continue
			var cc: Color = par[1]
			_av_layers.append(_avatar_sprite(li.sprite_frames, cc))
var hp := 1.0
var mp := 1.0
var title := ""
var sub := ""
var xp := 0.0
var gold := 0
var gold_bau := 0  # a parte do ouro que está no baú de casa

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

var hp_txt := ""
var mp_txt := ""
## escudo: fração que resta (0 = sem escudo), cor e pontos
var sh := 0.0
var sh_col := Color.WHITE
var sh_txt := ""

func _bar(pos: Vector2, w: float, v: float, col: Color, label: String) -> void:
	draw_rect(Rect2(pos, Vector2(w, 16)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(pos + Vector2(2, 2), Vector2((w - 4) * clampf(v, 0, 1), 12)), col)
	draw_rect(Rect2(pos + Vector2(2, 2), Vector2((w - 4) * clampf(v, 0, 1), 4)), col.lightened(0.3))
	draw_rect(Rect2(pos, Vector2(w, 16)), UiKit.FIO, false, 1.5)
	var font := ThemeDB.fallback_font
	draw_string_outline(font, pos + Vector2(6, 13), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
	draw_string(font, pos + Vector2(6, 13), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.95, 0.9))

func _draw() -> void:
	draw_rect(Rect2(0, 0, 64, 64), Color(0, 0, 0, 0.6))
	if _av:
		# fundo do avatar: luz quente de baixo, como a vitrine da ficha
		draw_rect(Rect2(2, 2, 60, 60), UiKit.NOITE)
		ElemArt.circle(self, Vector2(32, 50), 30, Color(UiKit.ARCANO, 0.25))
	if portrait:
		var ts := portrait.get_size()
		var side := minf(ts.x, ts.y * 0.66)
		draw_texture_rect_region(portrait, Rect2(2, 2, 60, 60), Rect2((ts.x - side) * 0.5, 0, side, side))
	draw_rect(Rect2(0, 0, 64, 64), UiKit.FIO, false, 2.0)
	var font := ThemeDB.fallback_font
	# FPS embaixo do avatar (verde bom, amarelo médio, vermelho ruim)
	var fc := Color(0.45, 1, 0.45) if fps >= 50 else (Color(1, 0.85, 0.3) if fps >= 30 else Color(1, 0.4, 0.35))
	var ft := "%d FPS" % fps
	var fw := font.get_string_size(ft, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string_outline(font, Vector2(32 - fw * 0.5, 78), ft, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
	draw_string(font, Vector2(32 - fw * 0.5, 78), ft, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, fc)
	# invocações abaixo do FPS: moldura, o boneco (nos filhos) e a vida
	for i in invoc.size():
		var ic: Color = invoc[i][0]
		var hf: float = invoc[i][1]
		var ix := 2.0 + (i % INV_FILA) * (INV_LADO + 4.0)
		var iy := 86.0 + (i / INV_FILA) * (INV_LADO + 10.0)
		draw_rect(Rect2(ix, iy, INV_LADO, INV_LADO), Color(UiKit.NOITE, 0.9))
		ElemArt.circle(self, Vector2(ix + INV_LADO * 0.5, iy + INV_LADO * 0.8), INV_LADO * 0.45, Color(ic, 0.22))
		draw_rect(Rect2(ix, iy, INV_LADO, INV_LADO), UiKit.FIO, false, 1.5)
		draw_rect(Rect2(ix, iy + 1 + INV_LADO, INV_LADO, 5), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(ix + 1, iy + 2 + INV_LADO, (INV_LADO - 2) * clampf(hf, 0, 1), 3), Color(0.35, 0.85, 0.3) if hf > 0.35 else Color(0.9, 0.25, 0.2))
	# membros do grupo abaixo das invocações: nome e nível em cima da foto, vida e mana ao lado
	for j in grupo.size():
		var y0 := _gr_topo() + j * (GR_LADO + 18.0)
		var nome := "%s · nv %d" % [str(grupo[j].nome), int(grupo[j].nivel)]
		draw_string_outline(font, Vector2(2, y0 + 9), nome, HORIZONTAL_ALIGNMENT_LEFT, 130, 10, 3, Color.BLACK)
		draw_string(font, Vector2(2, y0 + 9), nome, HORIZONTAL_ALIGNMENT_LEFT, 130, 10, Color(0.6, 1, 0.6))
		var fy := y0 + 12.0
		draw_rect(Rect2(2, fy, GR_LADO, GR_LADO), Color(UiKit.NOITE, 0.9))
		draw_rect(Rect2(2, fy, GR_LADO, GR_LADO), UiKit.FIO, false, 1.5)
		draw_rect(Rect2(GR_LADO + 8, fy + 4, 84, 12), Color(0, 0, 0, 0.65))
		draw_rect(Rect2(GR_LADO + 9, fy + 5, 82 * clampf(float(grupo[j].hp), 0, 1), 10), Color(0.72, 0.08, 0.06))
		draw_rect(Rect2(GR_LADO + 8, fy + 4, 84, 12), UiKit.FIO, false, 1.0)
		draw_rect(Rect2(GR_LADO + 8, fy + 20, 84, 12), Color(0, 0, 0, 0.65))
		draw_rect(Rect2(GR_LADO + 9, fy + 21, 82 * clampf(float(grupo[j].mp), 0, 1), 10), Color(0.12, 0.22, 0.8))
		draw_rect(Rect2(GR_LADO + 8, fy + 20, 84, 12), UiKit.FIO, false, 1.0)
	draw_string_outline(font, Vector2(72, 13), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
	draw_string(font, Vector2(72, 13), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.4, 0.95, 0.4))
	_bar(Vector2(72, 19), 190, hp, Color(0.72, 0.08, 0.06), "Vida " + hp_txt)
	if sh > 0.0:
		# barra do escudo por cima da vida, na cor do escudo, descendo com o dano
		var sp := Vector2(72, 19)
		draw_rect(Rect2(sp + Vector2(2, 2), Vector2(186 * clampf(sh, 0, 1), 12)), Color(sh_col, 0.78))
		draw_rect(Rect2(sp + Vector2(2, 2), Vector2(186 * clampf(sh, 0, 1), 3)), Color(sh_col.lightened(0.5), 0.9))
		draw_rect(Rect2(sp, Vector2(190, 16)), sh_col.lightened(0.3), false, 1.5)
		var fnt := ThemeDB.fallback_font
		draw_string_outline(fnt, sp + Vector2(6, 13), "Escudo " + sh_txt + "   Vida " + hp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
		draw_string(fnt, sp + Vector2(6, 13), "Escudo " + sh_txt + "   Vida " + hp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1))
	_bar(Vector2(72, 39), 190, mp, Color(0.12, 0.22, 0.8), "Mana " + mp_txt)
	# experiência (barra fina dourada) e ouro
	draw_rect(Rect2(72, 58, 190, 5), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(73, 59, 188 * clampf(xp, 0, 1), 3), UiKit.ARCANO)
	var gs := "%d ouro" % gold
	draw_string_outline(font, Vector2(268, 63), gs, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
	draw_string(font, Vector2(268, 63), gs, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.MOEDA)
	var larg := 210
	if gold_bau > 0:
		larg = 190
		draw_string_outline(font, Vector2(268, 76), "%d no baú" % gold_bau, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
		draw_string(font, Vector2(268, 76), "%d no baú" % gold_bau, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.TEXTO)
	draw_string_outline(font, Vector2(72, 76), sub, HORIZONTAL_ALIGNMENT_LEFT, larg, 10, 3, Color.BLACK)
	draw_string(font, Vector2(72, 76), sub, HORIZONTAL_ALIGNMENT_LEFT, larg, 10, UiKit.TEXTO)
