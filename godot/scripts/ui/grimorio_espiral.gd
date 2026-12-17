class_name GrimorioEspiral
extends Control
## Grimório dos Cinco Pilares (HUD em espiral), MODO LEITURA: só mostra o que o personagem já tem.
## Desenho e regras de liberação: docs/hud-magias-espiral.html. Dados: game/pilares.gd.
## Ainda não muda nenhuma regra do jogo (as regras novas entram nas etapas seguintes do plano).
## Cada pilar é um braço da espiral; da borda para o centro: base (6), evolução (6), misturas (2),
## summon fundido, 3 primordiais, central. No meio, o Cataclismo.

const Prim := preload("res://scripts/game/primordiais.gd")
const OURO := Color(1.0, 0.82, 0.38)

var player: Player
var _nos: Array = []  # {pos, forma, on, nome, tipo, req, cor, braco, pid}
var _hover := -1
var _sel := -1
var _t := 0.0
var _btn: Button


func _ready() -> void:
	custom_minimum_size = Vector2(520, 420)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_btn = Button.new()
	_btn.text = "Seguir este pilar"
	_btn.visible = false
	_btn.focus_mode = Control.FOCUS_NONE
	_btn.pressed.connect(_seguir_pilar)
	add_child(_btn)


func _process(d: float) -> void:
	if not is_visible_in_tree():
		return
	_t += d
	_montar()
	_atualizar_botao()
	queue_redraw()


func _lv(el: String) -> int:
	return player.nivel_el(el) if el != "" else 0


func _montar() -> void:
	_nos.clear()
	if player == null:
		return
	var c := Vector2(size.x * 0.5, (size.y - 64.0) * 0.5 + 6.0)
	var raio := minf(size.x * 0.5, (size.y - 64.0) * 0.5) - 30.0
	var centrais_on := 0
	for k in Pilares.ORDEM.size():
		var pid: String = Pilares.ORDEM[k]
		var p: Dictionary = Pilares.PILARES[pid]
		var lista: Array = []
		var base := str(p.base)
		var evo := str(p.evolucao)
		var lb := _lv(base)
		var le := _lv(evo)
		var cor: Color = Spellbook.ELEMENTS[base].cor
		var fim_arvore := true
		var n_base := 8 if pid == "luz" else 6
		for t in range(1, n_base + 1):
			var on := lb >= Player.tier_req(t)
			lista.append(_no(str(Spellbook.ELEMENTS[base].magias[t - 1]), "hex" if t == 3 else ("losango" if t == 5 else "circ"), on, "%s: nível %d" % [Spellbook.ELEMENTS[base].nome, Player.tier_req(t)], cor))
			fim_arvore = on
		if evo != "":
			var ce: Color = Spellbook.ELEMENTS[evo].cor
			for t in range(1, 7):
				var on := le >= Player.tier_req(t)
				lista.append(_no(str(Spellbook.ELEMENTS[evo].magias[t - 1]), "hex" if t == 3 else ("losango" if t == 5 else "circ"), on, "%s: nível %d" % [Spellbook.ELEMENTS[evo].nome, Player.tier_req(t)], ce))
			var ms := Pilares.misturas(pid)
			for i in ms.size():
				lista.append(_no(str(ms[i]), "circ", le >= int(Pilares.NIVEL_MISTURA[i]), "%s: nível %d (provisório)" % [Spellbook.ELEMENTS[evo].nome, Pilares.NIVEL_MISTURA[i]], cor.lerp(Spellbook.ELEMENTS[evo].cor, 0.5)))
			var fon := le >= Pilares.NIVEL_SUMMON_FUNDIDO
			lista.append(_no(Pilares.summon_fundido(pid), "losango", fon, "%s: nível %d (provisório)" % [Spellbook.ELEMENTS[evo].nome, Pilares.NIVEL_SUMMON_FUNDIDO], cor))
			fim_arvore = fon
		var prim_on := 0
		for i in 3:
			var on := player.mago_real and fim_arvore and lb >= int(p.marcos[i])
			prim_on += 1 if on else 0
			lista.append(_no(_nome_prim(str(p.prim[i])), "pont", on, "Falar com o rei (nível %d) e %s nível %d" % [Pilares.NIVEL_REI, Spellbook.ELEMENTS[base].nome, p.marcos[i]], cor))
		var cen_on := prim_on == 3
		centrais_on += 1 if cen_on else 0
		lista.append(_no(_nome_prim(str(p.central)), "pont", cen_on, "As 3 primordiais de %s" % p.nome, cor))
		var n := lista.size()
		for i in n:
			var tt := float(i) / float(n - 1)
			var r := lerpf(raio, raio * 0.17, tt)
			var ang := -PI * 0.5 + TAU * float(k) / 5.0 + 1.15 * (1.0 - tt)
			lista[i].pos = c + Vector2(cos(ang), sin(ang)) * r
			lista[i].braco = k
			lista[i].pid = pid
			_nos.append(lista[i])
	var cat := _no("Cataclismo Primordial", "anel", centrais_on == 5, "As 5 magias centrais", Color(1.0, 0.65, 0.95))
	cat.pos = c
	cat.braco = -1
	cat.pid = ""
	_nos.append(cat)


func _nome_prim(id: String) -> String:
	if Pilares.NOVAS.has(id):
		return str(Pilares.NOVAS[id][0]) + " (nova)"
	var d: Array = Prim.DADOS.get(id.trim_prefix("prim:"), [])
	return str(d[0]) if not d.is_empty() else id


func _no(nome: String, forma: String, on: bool, req: String, cor: Color) -> Dictionary:
	return {"nome": nome, "forma": forma, "on": on, "req": req, "cor": cor, "pos": Vector2.ZERO, "braco": 0, "pid": ""}


func _pilar_sel() -> String:
	var info: Dictionary = _nos[_sel] if _sel >= 0 and _sel < _nos.size() else {}
	return str(info.get("pid", ""))


func _seguir_pilar() -> void:
	if player == null:
		return
	var pid := _pilar_sel()
	if pid == "" or not Pilares.PILARES.has(pid):
		return
	if player.ativar_pilar(pid):
		player.save()
		player._msg("Pilar seguido: %s" % str(Pilares.PILARES[pid].nome), Color(0.7, 1.0, 0.8))
	_montar()
	_atualizar_botao()
	queue_redraw()


func _atualizar_botao() -> void:
	if _btn == null:
		return
	var pid := _pilar_sel()
	var mostrar := pid != "" and player != null and Pilares.PILARES.has(pid) and not player.pilar_ativo(pid)
	_btn.visible = mostrar
	if not mostrar:
		return
	_btn.text = "Seguir este pilar"
	var bw := 170.0
	var bh := 30.0
	_btn.position = Vector2((size.x - bw) * 0.5, size.y - 56.0)
	_btn.size = Vector2(bw, bh)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		var h := -1
		var best := 18.0
		for i in _nos.size():
			var dd: float = (_nos[i].pos as Vector2).distance_to(e.position)
			if dd < best:
				best = dd
				h = i
		_hover = h
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_sel = h
			_atualizar_botao()


func _draw() -> void:
	var f := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.08, 0.9))
	if _nos.is_empty():
		return
	# fios entre magias seguidas do mesmo braço (acendem quando as duas estão liberadas)
	for i in range(1, _nos.size() - 1):
		var a: Dictionary = _nos[i - 1]
		var b: Dictionary = _nos[i]
		if a.braco != b.braco:
			continue
		var luz := bool(a.on) and bool(b.on)
		var col: Color = b.cor if luz else Color(0.3, 0.34, 0.45)
		draw_line(a.pos, b.pos, Color(col.r, col.g, col.b, 0.8 if luz else 0.35), 2.0 if luz else 1.0)
	for i in _nos.size():
		_desenhar_no(_nos[i], i == _hover or i == _sel)
	var info: Dictionary = _nos[_sel] if _sel >= 0 else (_nos[_hover] if _hover >= 0 else {})
	var fs := UiKit.fs(14)
	if info.is_empty():
		draw_string(f, Vector2(14, size.y - 28), "Toque ou passe o mouse numa runa. Modo leitura: o grimório novo ainda não muda as regras.", HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, fs - 2, Color(0.7, 0.8, 0.95, 0.8))
	else:
		draw_string(f, Vector2(14, size.y - 38), "%s  ·  %s" % [info.nome, "liberada" if info.on else "bloqueada"], HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, fs, OURO)
		var pid := str(info.get("pid", ""))
		var extra := ""
		if pid != "" and player != null and Pilares.PILARES.has(pid):
			extra = "  ·  Pilar ativo" if player.pilar_ativo(pid) else "  ·  Pilar inativo"
		draw_string(f, Vector2(14, size.y - 16), "Requisito: " + str(info.req) + extra, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, fs - 2, Color(0.75, 0.9, 1.0))


func _desenhar_no(n: Dictionary, forte: bool) -> void:
	var p: Vector2 = n.pos
	var cor: Color = n.cor if n.on else Color(0.35, 0.38, 0.5)
	var r := 9.0 if n.forma != "anel" else 17.0
	if forte:
		r += 3.0
	if n.on:
		var pulso := 0.5 + 0.5 * sin(_t * 3.0 + p.x * 0.05)
		draw_circle(p, r + 5.0, Color(cor.r, cor.g, cor.b, 0.10 + 0.12 * pulso))
	var cheio := Color(cor.r, cor.g, cor.b, 0.85 if n.on else 0.25)
	match str(n.forma):
		"hex":
			var pts := PackedVector2Array()
			for k in 6:
				pts.append(p + Vector2(cos(k * TAU / 6.0), sin(k * TAU / 6.0)) * r)
			draw_colored_polygon(pts, cheio)
		"losango":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 2), p + Vector2(r + 2, 0), p + Vector2(0, r + 2), p + Vector2(-r - 2, 0)]), cheio)
		"pont":
			draw_arc(p, r, 0.0, TAU, 20, cor, 2.0)
			for k in 10:
				draw_circle(p + Vector2(cos(k * TAU / 10.0), sin(k * TAU / 10.0)) * (r - 4.0), 1.2, cheio)
		"anel":
			draw_arc(p, r, 0.0, TAU, 40, cor, 3.0)
			draw_arc(p, r - 6.0, 0.0, TAU, 40, cor, 2.0)
			draw_circle(p, 4.0, cheio)
		_:
			draw_circle(p, r, cheio)
	if forte:
		draw_arc(p, r + 3.0, 0.0, TAU, 24, OURO, 1.5)
