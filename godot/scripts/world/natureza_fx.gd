extends RefCounted
## Magias de Natureza no visual aprovado (prompts/previa-natureza-isometrico.html).
## Os efeitos só desenham; a exceção é a planta do Espinho (planta_espinho.gd), que também causa dano.
## Usa o quadro do fogo_fx.gd. Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const Planta := preload("res://scripts/world/planta_espinho.gd")
const CHAO := preload("res://shaders/natureza_chao.gdshader")
const PRENDE := preload("res://shaders/natureza_prende.gdshader")
const TREPADEIRAS := preload("res://shaders/natureza_trepadeiras.gdshader")
const BOCAS := preload("res://shaders/natureza_bocas.gdshader")
const GOLPE := preload("res://shaders/natureza_golpe.gdshader")
const FLORES := preload("res://assets/vf/magia/natureza_flores.png")
const LUZ := Color(0.95, 0.45, 0.2)


static func quadro(pai: Node, pos: Vector2, sombreador: Shader, area: Rect2, dur: float, params := {}, z := 0) -> Node2D:
	params["flores"] = FLORES
	return Fx._quadro(pai, pos, sombreador, area, dur, params, z)


## Espinho: a planta nasce à frente de quem lançou. A anterior seca e morre.
static func invocar_planta(dono: Node2D, poder: float, alcance: float, com_dano: bool) -> void:
	var antiga = dono.get_meta("planta_espinho") if dono.has_meta("planta_espinho") else null
	if antiga != null and is_instance_valid(antiga):
		antiga.murchar()
	var pai := dono.get_parent()
	if pai == null:
		return
	var frente: Vector2 = Iso.dir_vector(dono.facing)
	var planta := Planta.new()
	planta.dono = dono
	planta.poder = poder
	planta.alcance = alcance
	planta.com_dano = com_dano
	planta.position = dono.position + Vector2(frente.x, frente.y * 0.55).normalized() * 72.0
	pai.add_child(planta)
	dono.set_meta("planta_espinho", planta)


static func golpe(pai: Node, pos: Vector2, dir: Vector2) -> void:
	quadro(pai, pos, GOLPE, Fx._quad(190.0, 190.0), 1.35, {"dir": Vector2(dir.x, -dir.y), "semente": randf() * 40.0}, 5)


static func _perto(pai: Node, centro: Vector2, raio_px: float, quantos: int) -> Array:
	var lista := []
	for m in pai.get_tree().get_nodes_in_group("monsters"):
		if not m.dead and ((m.global_position - centro) * Vector2(1, 2)).length() < raio_px:
			lista.append(m)
	return lista.slice(0, quantos)


## Raízes com espinhos que se enrolam num alvo (metade atrás, metade na frente), seguindo-o.
static func _prender(pai: Node, pos: Vector2, alvo: Node2D, dur: float, semente: float) -> void:
	var e := 1.0
	if alvo != null:
		e = clampf(float(alvo.info.get("scale", 1.0)), 0.7, 2.0)
		alvo.set_meta("raizes_ate", Time.get_ticks_msec() + int(dur * 1000.0))
	for frente in [false, true]:
		var q := quadro(pai, pos + Vector2(0, 1.0 if frente else -1.0), PRENDE, Rect2(-100.0 * e, -175.0 * e, 200.0 * e, 215.0 * e), dur,
			{"escala": e, "semente": semente, "dur": dur, "frente": frente})
		if alvo != null:
			q.mover = func(_t: float):
				if is_instance_valid(alvo):
					q.global_position = alvo.global_position + Vector2(0, 1.0 if frente else -1.0)


static func _chao(pai: Node, pos: Vector2, rx: float, dur: float, cova: bool) -> void:
	quadro(pai, pos, CHAO, Fx._quad(rx * 1.7, rx * 1.0), dur, {"raio": rx / Fx.U, "dur": dur, "cova": cova}, -3)


## Raízes (controle): o chão rompe e as raízes agarram quem está na área.
static func raizes(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := maxf(1.0, raio_tiles) * Fx.TILE_RX
	var dur := 3.4
	_chao(pai, centro, rx, dur + 0.4, true)
	var alvos := _perto(pai, centro, rx * 1.15, 4)
	if alvos.is_empty():
		_prender(pai, centro, null, dur, 11.0)
	for i in alvos.size():
		_prender(pai, alvos[i].global_position, alvos[i], dur, 11.0 + i * 12.0)


## Espinhos Demoníacos (área): raízes rompem o chão todo e envolvem cada um que for atingido.
static func demoniacos(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	var dur := 4.2
	_chao(pai, centro, rx, dur + 0.4, false)
	_chao(pai, centro + Vector2(-rx * 0.45, rx * 0.12), rx * 0.6, dur, false)
	_chao(pai, centro + Vector2(rx * 0.45, -rx * 0.1), rx * 0.6, dur, false)
	var alvos := _perto(pai, centro, rx * 1.1, 6)
	for i in alvos.size():
		_prender(pai, alvos[i].global_position, alvos[i], dur, 23.0 + i * 14.0)
	for i in maxi(0, 3 - alvos.size()):
		var an := i * 2.399 + 0.6
		_prender(pai, centro + Vector2(cos(an), sin(an) * 0.5) * rx * 0.55, null, dur, 37.0 + i * 9.0)
	SpellFx.flash(pai, centro + Vector2(0, -30), LUZ, 1.4, 1.4, 0.45)


## Trepadeiras (cone): cipós e flores correm até o fim do cone e duas bocas se erguem mordendo.
static func trepadeiras(pai: Node, pos: Vector2, dir: Vector2, comprimento_px: float) -> void:
	var v := Vector2(dir.x, dir.y * 0.55) * comprimento_px
	var ini := pos + v.normalized() * 34.0
	var fim := v - v.normalized() * 34.0
	var area := Rect2(Vector2(minf(0.0, fim.x), minf(0.0, fim.y)), fim.abs()).grow(120.0)
	quadro(pai, ini, TREPADEIRAS, area, 3.2, {"ate": Vector2(fim.x, -fim.y) / Fx.U, "dur": 3.2}, -2)
	var mira := pos + v
	var alvos := _perto(pai, pos + v * 0.7, v.length() * 0.6, 3)
	if not alvos.is_empty():
		mira = alvos[0].global_position
	pai.get_tree().create_timer(0.7).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		quadro(pai, mira + Vector2(0, 1), BOCAS, Rect2(-150, -170, 300, 200), 2.6, {"dur": 2.6}))
