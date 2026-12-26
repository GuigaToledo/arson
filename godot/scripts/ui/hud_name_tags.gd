## Nomes sobre as cabeças (verde para jogadores; branco para NPCs; monstros com barra de
## vida), anel no alvo selecionado e números de dano/experiência.
class_name NameTags
extends Control
var foe: Node2D = null
var player: Node2D = null
## Atores perto da tela, refeita 4x/s: percorrer os mais de mil atores do mundo a cada quadro
## custava uns 2 ms só no laço.
var _perto: Array = []
var _perto_t := 0
## Textos já preparados (texto + tamanho -> TextLine). O cache da própria fonte é pequeno: numa
## luta cheia ele preparava todos os nomes de novo a cada quadro (4 vezes mais caro).
var _linhas := {}


func _linha(font: Font, txt: String, fs: int) -> TextLine:
	var k := txt + "|" + str(fs)
	var l: TextLine = _linhas.get(k)
	if l == null:
		if _linhas.size() > 600:
			_linhas.clear()
		l = TextLine.new()
		l.add_string(txt, font, fs)
		_linhas[k] = l
	return l


func _atores_perto() -> Array:
	var agora := Time.get_ticks_msec()
	if agora - _perto_t >= 250 or _perto.is_empty():
		_perto_t = agora
		_perto.clear()
		var vr: Rect2 = CharacterVisual.view_rect.grow(400.0)
		for a in get_tree().get_nodes_in_group("actors"):
			if CharacterVisual.view_rect.size.x <= 0.0 or vr.has_point(a.global_position):
				_perto.append(a)
	return _perto

## Balão de fala acima do nome (some aos poucos no último segundo).
func _balao(font: Font, base: Vector2, texto: String, resta: int) -> void:
	if not get_viewport_rect().grow(300.0).has_point(base):      # longe da tela: não se vê, e a pontinha dava erro no desenho
		return
	var a := clampf(resta / 1000.0, 0.0, 1.0)
	var larg := 220.0
	var med := font.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, larg, 13)
	var w := minf(larg, med.x) + 16.0
	var r := Rect2(base + Vector2(-w * 0.5, -med.y - 12.0), Vector2(w, med.y + 10.0))
	draw_rect(r, Color(UiKit.NOITE, 0.86 * a))
	draw_rect(r, Color(UiKit.FIO, 0.9 * a), false, 1.0)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-5, -2), base + Vector2(5, -2), base + Vector2(0, 5)]), Color(UiKit.FIO, 0.9 * a))
	draw_multiline_string(font, r.position + Vector2(8, 18), texto, HORIZONTAL_ALIGNMENT_CENTER, w - 16.0, 13, -1, Color(UiKit.TEXTO, a))

func _draw() -> void:
	var t0 := Prof.t()
	_draw_tags()
	Prof.add("nomes", t0)

func _draw_tags() -> void:
	var font := ThemeDB.fallback_font
	var ct := get_viewport().get_canvas_transform()
	var zoom := ct.get_scale().x
	# anel no chão do alvo
	if foe != null and is_instance_valid(foe) and not foe.dead:
		var c: Vector2 = ct * foe.global_position
		var r := 20.0 * float(foe.info.scale) * zoom
		draw_set_transform(c, 0.0, Vector2(1, 0.5))
		ElemArt.arc(self, Vector2.ZERO, r, 0, TAU, 40, Color(1, 0.2, 0.12, 0.95), 2.5)
		ElemArt.arc(self, Vector2.ZERO, r + 3, 0, TAU, 40, Color(1, 0.4, 0.2, 0.35), 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# o vídeo junta numa chamada só o que é desenhado em sequência com a mesma textura: por isso
	# primeiro todas as barras, depois todos os contornos e só então todos os textos (alternando
	# nome por nome eram umas 80 chamadas por quadro)
	var textos: Array = []   # [posição do canto de cima, TextLine, cor, grossura do contorno]
	var bordas: Array = []   # [retângulo, cor]
	var baloes: Array = []
	for a in _atores_perto():
		if not is_instance_valid(a):
			continue
		var actor := a as Actor
		if actor == null or actor.display_name == "" or not actor.visible:
			continue
		if CharacterVisual.view_rect.size.x > 0.0 and not CharacterVisual.view_rect.grow(120.0).has_point(actor.global_position):
			continue  # longe da tela: nada de nome (barato, antes das contas de transformação)
		var mon := actor as Monster
		if mon != null and mon.dead:
			continue
		var h := 92.0 * (float(mon.info.scale) if mon else 1.0)
		if mon and mon.visual.body_item != null and mon.visual.body_item.has_meta("topo"):
			h = maxf(34.0, float(mon.visual.body_item.get_meta("topo")) + 6.0) * float(mon.info.scale)
			h -= mon.visual.position.y  # voando, o nome sobe junto
		elif actor is Summon and actor.visual.body_item != null and actor.visual.body_item.has_meta("topo"):
			# invocação grande (chefe dominado, Rei do Abismo): nome acima da cabeça
			h = maxf(h, minf(230.0, float(actor.visual.body_item.get_meta("topo")) * actor.visual.scale.y + 6.0))
		elif actor.visual != null and actor.visual.sentado >= 0.0:
			h += -actor.visual.position.y - 24.0      # sentado na nuvem: mais alto que o chão, mais baixo que em pé
		var pos := actor.get_global_transform_with_canvas() * Vector2(0, -h)
		# fora da tela: nem calcula o nome
		if pos.x < -80.0 or pos.y < -40.0 or pos.x > size.x + 80.0 or pos.y > size.y + 140.0:
			continue
		var col := UiKit.TEXTO if actor is Npc else Color(0.35, 0.95, 0.35)
		var fs := 8  # nomes 35% menores (eram 13)
		var txt := actor.display_name
		if actor.is_in_group("alvos_pvp"):
			continue      # o nome é o do próprio jogador
		if actor.is_in_group("remote_players"):
			if actor.adversario():
				col = Color(1.0, 0.28, 0.22)
			elif player != null and player.grupo != "" and actor.grupo == player.grupo:
				col = Color(0.45, 0.78, 1.0)
		# outro jogador: passando o mouse em cima aparece o nível dele
		if actor.is_in_group("remote_players"):
			var mp := get_viewport().get_mouse_position()
			var esc := maxf(0.5, zoom)
			if absf(mp.x - pos.x) <= 26.0 * esc and mp.y >= pos.y - 10.0 and mp.y <= pos.y + 96.0 * esc:
				txt += "  ·  Nv %d" % int(actor.get("level"))
				col = col.lightened(0.4)
		var edge := col
		if mon:
			# cor pela curva de nível: cinza, verde, amarelo, laranja, vermelho (boneco fica verde)
			var dg := 2 if mon.info.get("dummy", false) else Rules.danger(mon.level, int(player.level) if player else 1)
			col = Rules.danger_color(dg)
			if not mon.info.get("dummy", false):
				txt = "%s%s  Nv %d" % [actor.display_name, (" macho" if mon.macho() else " fêmea") if mon.tem_sexo() else "", mon.level]
			edge = Color(1, 0.35, 0.25) if mon.boss else (Color(1, 0.82, 0.3) if mon.elite else col)
			if mon.boss:
				fs = 10
		var ln := _linha(font, txt, fs)
		var at := pos + Vector2(-ln.get_line_width() * 0.5, -ln.get_line_ascent())
		textos.append([at, ln, col, 3])
		if mon == null and actor.fala != "" and Time.get_ticks_msec() < actor.fala_ate:
			baloes.append([pos + Vector2(0, -20), actor.fala, actor.fala_ate - Time.get_ticks_msec()])
		if mon:
			var f := clampf(mon.hp / mon.max_hp, 0, 1)
			var bc := Color(0.25, 0.85, 0.25) if f > 0.6 else (Color(0.9, 0.75, 0.2) if f > 0.3 else Color(0.9, 0.2, 0.15))
			var bw := 80.0 if mon.boss else (52.0 if mon.elite else 40.0)
			draw_rect(Rect2(pos + Vector2(-bw * 0.5, 4), Vector2(bw, 5)), Color(0, 0, 0, 0.8))
			draw_rect(Rect2(pos + Vector2(-bw * 0.5 + 1, 5), Vector2((bw - 2) * f, 3)), bc)
			if mon.boss or mon.elite:
				bordas.append([Rect2(pos + Vector2(-bw * 0.5, 4), Vector2(bw, 5)), edge])
	# números de dano, cura e experiência
	for it in CombatText.items:
		if it.t < 0.0:
			continue  # esperando a vez na cascata
		var life: float = it.vida
		var k: float = it.t / life
		var p: Vector2 = ct * it.p + Vector2(0, -k * 36.0)
		var sz := 9 if it.big else 7
		var ln := _linha(font, it.text, sz)
		var c2: Color = it.c
		# total ainda somando fica inteiro; só some depois que fecha
		c2.a = clampf((life - float(it.t)) / 0.4, 0.0, 1.0) if it.has("soma") else 1.0 - k * k
		textos.append([p + Vector2(-ln.get_line_width() * 0.5, -ln.get_line_ascent()), ln, c2, 2])
	for b in bordas:
		draw_rect(b[0], b[1], false, 1.0)
	var rid := get_canvas_item()
	for t in textos:
		(t[1] as TextLine).draw_outline(rid, t[0], t[3], Color(0, 0, 0, 0.9 * t[2].a))
	for t in textos:
		(t[1] as TextLine).draw(rid, t[0], t[2])
	for b in baloes:
		_balao(font, b[0], b[1], b[2])
