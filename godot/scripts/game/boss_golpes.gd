extends RefCounted
## O jeito de cada chefe: um golpe só dele, sempre avisado no chão (dá para desviar), mais a
## apresentação ao entrar na luta e a queda. Quem calcula é o jogo que hospeda os monstros; o
## convidado vê os mesmos avisos pela rede.
## Sem class_name: quem usa faz preload.

const ElemArt := preload("res://scripts/world/elem_art.gd")
const BossPhases := preload("res://scripts/game/boss_phases.gd")
const SpellArt := preload("res://scripts/world/spell_art.gd")
const MagiaFx := preload("res://scripts/world/magia_fx.gd")
const PRIMEIRO := 4.0
const ESPERA := [11.0, 9.0, 7.5]  # por fase
const ALCANCE := 9.0

## chefe -> golpe. tipo: facas, salto, bombas, aneis, ceifa, investida, teia, uivo, rochas
const GOLPES := {
	"capitao_korvo": {"nome": "Bote das Sombras", "tipo": "sombra", "el": "vento", "cor": Color(0.55, 0.5, 0.65)},
	"slime_rei": {"nome": "Salto Esmagador", "tipo": "salto", "el": "natureza", "cor": Color(0.45, 0.95, 0.35),
		"efeito": {"tipo": "lento", "dur": 3.0}},
	"rei_goblin": {"nome": "Chuva de Bombas", "tipo": "bombas", "el": "fogo", "cor": Color(1.0, 0.55, 0.12), "quantos": 5},
	"golem_ancestral": {"nome": "Onda Sísmica", "tipo": "aneis", "el": "terra", "cor": Color(0.82, 0.62, 0.35),
		"efeito": {"tipo": "atordoado", "dur": 1.0}},
	"lich_mortecinza": {"nome": "Círculo da Morte", "tipo": "ceifa", "el": "raio", "cor": Color(0.62, 0.3, 0.9)},
	"chefe_orc": {"nome": "Investida", "tipo": "investida", "el": "terra", "cor": Color(0.95, 0.4, 0.15), "vezes": 1},
	"lorde_orc": {"nome": "Fúria do Lorde", "tipo": "investida", "el": "fogo", "cor": Color(1.0, 0.2, 0.08), "vezes": 3},
	"rainha_aracnidea": {"nome": "Casulos de Teia", "tipo": "bombas", "el": "natureza", "cor": Color(0.9, 0.92, 0.85), "quantos": 6,
		"efeito": {"tipo": "preso", "dur": 2.0}},
	"matriarca_uivante": {"nome": "Uivo da Alcateia", "tipo": "uivo", "el": "vento", "cor": Color(0.75, 0.88, 1.0),
		"efeito": {"tipo": "lento", "dur": 4.0}},
	"polifemo": {"nome": "Olhar do Ciclope", "tipo": "raio_olho", "el": "fogo", "cor": Color(1.0, 0.3, 0.1)},
}


static func tick(m, delta: float) -> void:
	if not BossPhases.eh_chefe(m) or m.dead:
		return
	var alvo = m.foe
	if alvo == null or not is_instance_valid(alvo) or bool(alvo.get("dead")):
		return
	if not m.golpe_estado.get("apresentado", false):
		m.golpe_estado = {"apresentado": true, "cd": PRIMEIRO}
		apresentar(m)
	m.golpe_estado.cd -= delta
	var g: Dictionary = golpe_de(m.mtype)
	if g.is_empty() or m.golpe_estado.cd > 0.0 or m._busy > 0.0 or m._stun_t > 0.0:
		return
	if Rules.gdist(m.global_position, alvo.global_position) > ALCANCE or Rules.is_safe(alvo.global_position):
		return
	m.golpe_estado.cd = float(ESPERA[clampi(m.fase - 1, 0, 2)])
	if alvo.has_method("sabio_fala"):
		alvo.sabio_fala("Aviso", "%s prepara %s! Saia da área marcada no chão." % [str(m.display_name), str(g.get("nome", "um golpe"))], "chefe", 4.0)
	usar(m, g, alvo)


## O golpe de um chefe: o próprio ou o emprestado (campo "golpe" em monstros.json).
static func golpe_de(t: String) -> Dictionary:
	return GOLPES.get(t, GOLPES.get(str(Monster.TYPES.get(t, {}).get("golpe", "")), {}))


## Entrada na luta: o nome em destaque, urro, poeira e tremor.
static func apresentar(m) -> void:
	var sc := float(m.info.get("scale", 1.0))
	var cor: Color = (GOLPES.get(m.mtype, {}) as Dictionary).get("cor", BossPhases.cor_de(str(m.info.get("el", ""))))
	CombatText.add(m.global_position + Vector2(0, -130.0 * sc), "☠ %s ☠" % str(m.display_name).to_upper(), cor.lightened(0.25), true)
	m._roar_fx(cor)
	MagiaFx.circulo(m.get_parent(), m.global_position, 70.0 * sc, [str(m.info.get("el", "terra")) if str(m.info.get("el", "")) != "" else "terra"], 1.3)
	SpellArt.shake(m.get_parent(), 5.0, 0.5)


## Queda de um chefe: clarão, colunas em volta e o chão marcado.
static func queda(m) -> void:
	var pai: Node = m.get_parent()
	if pai == null or not pai.is_inside_tree():
		return
	var sc := float(m.info.get("scale", 1.0))
	var el := str(m.info.get("el", ""))
	if el == "":
		el = str((GOLPES.get(m.mtype, {}) as Dictionary).get("el", "luz"))
	var pos: Vector2 = m.global_position
	MagiaFx.area(pai, pos, 80.0 * sc, [el, "luz"], 2)
	CombatText.add(pos + Vector2(0, -140.0 * sc), "%s foi derrotado!" % str(m.display_name), Color(1, 0.88, 0.45), true)


static func usar(m, g: Dictionary, alvo) -> void:
	var cor: Color = g.cor
	var el := str(g.el)
	var sc := float(m.info.get("scale", 1.0))
	var de: Vector2 = m.global_position
	var para: Vector2 = alvo.global_position
	var ga := Iso.to_grid(para)
	var forte: float = 1.0 + 0.12 * (m.fase - 1)
	var sk := {"tipo": "golpe", "poder": 1.35 * forte}
	if g.has("efeito"):
		sk["efeito"] = g.efeito
	m.facing = Iso.dir_from_vector(para - de)
	CombatText.add(de + Vector2(0, -112.0 * sc), str(g.nome), cor.lightened(0.2), true)
	# B5: cena curta do golpe de chefe (aviso no chão continua antes do dano)
	if PostFx.inst != null:
		PostFx.inst.cena(el, 4, str(g.nome))
	match str(g.tipo):
		"salto":
			# pula no lugar onde o alvo está: o círculo mostra onde vai cair
			var cai := _chao(para, de)
			_avisar(m, [cai], el, cor, 2.1, 1.1, sk)
			m._busy = 1.35
			m.play_action("attack", 0.6)
			var tw: Tween = m.create_tween()
			tw.tween_interval(0.35)
			tw.tween_property(m, "global_position", cai, 0.75).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_method(func(k: float): m.visual.position.y = -sin(k * PI) * 150.0, 0.0, 1.0, 0.75)
			tw.tween_callback(func():
				m.visual.position.y = 0.0
				SpellArt.shake(m.get_parent(), 8.0, 0.4)
				MagiaFx.marca(m.get_parent(), m.global_position, el, 110.0, 5.0))
		"bombas":
			var pts := [para]
			for i in int(g.get("quantos", 5)) - 1 + (m.fase - 1):
				pts.append(Iso.to_screen(ga + Vector2.from_angle(randf() * TAU) * randf_range(1.6, 3.6)))
			m._busy = 0.5
			m.play_action("attack", 0.5)
			_avisar(m, pts, el, cor, 1.25, 1.35, sk)
			for p: Vector2 in pts:
				_lancar(m.get_parent(), de + Vector2(0, -50.0 * sc), p, cor, 1.35, str(m.mtype) == "rainha_aracnidea")
		"aneis":
			# três ondas saindo do chefe: fique entre uma e outra, ou longe
			m._busy = 1.9
			m.play_action("attack", 0.5)
			var centro := Iso.to_grid(de)
			for onda in 3:
				var raio := 1.6 + onda * 1.75
				var q := 6 + onda * 4
				var pts := []
				for i in q:
					pts.append(Iso.to_screen(centro + Vector2.from_angle(TAU * i / q + onda * 0.35) * raio))
				_depois(m, onda * 0.6, func(): _avisar(m, pts, el, cor, 0.95, 0.95, sk))
		"ceifa":
			# anel de morte em volta do alvo: o meio é seguro, até o chefe estourar o meio também
			m._busy = 0.8
			m.play_action("cast", 0.8)
			var pts := []
			for i in 10:
				pts.append(Iso.to_screen(ga + Vector2.from_angle(TAU * i / 10.0) * 2.2))
			_avisar(m, pts, el, cor, 1.05, 1.2, sk)
			_depois(m, 1.3, func(): _avisar(m, [para], el, cor, 1.5, 1.1, sk))
			# e some, reaparecendo longe do alvo
			var fuga := _chao(Iso.to_screen(ga + (Iso.to_grid(de) - ga).normalized() * 5.0), de)
			MagiaFx.clarao(m.get_parent(), de, "trevas", 1.6)
			m.global_position = fuga
			MagiaFx.clarao(m.get_parent(), fuga, "trevas", 1.6)
		"sombra":
			# some na fumaça e surge atrás do alvo
			var atras := _chao(para + (para - de).normalized() * 70.0, de)
			SpellArt.cloud(m.get_parent(), de, 46.0, Color(0.15, 0.12, 0.18, 0.75), 10, 1.0)
			m.global_position = atras
			m.facing = Iso.dir_from_vector(para - atras)
			SpellArt.cloud(m.get_parent(), atras, 46.0, Color(0.15, 0.12, 0.18, 0.75), 10, 1.0)
			m._busy = 0.9
			m.play_action("attack", 0.5)
			var pts := [para]
			for i in 3 + m.fase:
				pts.append(Iso.to_screen(ga + Vector2.from_angle(TAU * i / (3.0 + m.fase)) * 1.7))
			_avisar(m, pts, el, cor, 0.95, 0.85, sk)
		"investida":
			_investir(m, g, int(g.get("vezes", 1)), sk)
		"uivo":
			m._busy = 1.1
			m.play_action("cast", 0.8)
			m._roar_fx(cor)
			_avisar(m, [de], el, cor, 3.4 + 0.4 * m.fase, 1.2, sk)
			for h in m.reservas:
				if is_instance_valid(h) and h.reserva_ativa:
					h._buff_t = 8.0
			m._buff_t = 6.0
		"raio_olho":
			# o olho carrega e queima uma linha inteira, passando pelo alvo
			m._busy = 1.5
			m.play_action("cast", 1.0)
			var dir := (ga - Iso.to_grid(de)).normalized()
			var pts := []
			for i in range(1, 9):
				pts.append(Iso.to_screen(Iso.to_grid(de) + dir * i * 1.15))
			MagiaFx.carga(m.get_parent(), de + Vector2(0, -60.0 * sc), [el], 3.0)
			_avisar(m, pts, el, cor, 0.9, 1.3, sk)
			_depois(m, 1.3, func():
				var pai: Node = m.get_parent()
				var olho := de + Vector2(0, -96.0 * sc)
				var fim: Vector2 = pts[pts.size() - 1]
				SpellArt.fx(pai, Vector2.ZERO, 0.45, func(n, k: float):
					n.draw_line(olho, fim, Color(1.0, 0.3, 0.05, 0.75 * (1.0 - k)), 16.0 * (1.0 - k))
					n.draw_line(olho, fim, Color(1.0, 0.95, 0.7, 1.0 - k), 5.0 * (1.0 - k))))


## Corre em linha reta até um pouco depois do alvo, ferindo quem estiver no caminho; repete.
static func _investir(m, g: Dictionary, vezes: int, sk: Dictionary) -> void:
	var alvo = m.foe
	if vezes <= 0 or m.dead or alvo == null or not is_instance_valid(alvo):
		return
	var de: Vector2 = m.global_position
	var gd := Iso.to_grid(de)
	var dir := (Iso.to_grid(alvo.global_position) - gd).normalized()
	var longe := minf(8.0, Rules.gdist(de, alvo.global_position) + 2.0)
	var pts := []
	var passo := 1.1
	while passo <= longe:
		pts.append(Iso.to_screen(gd + dir * passo))
		passo += 1.1
	if pts.is_empty():
		return
	var fim := de
	for p: Vector2 in pts:
		if Actor.walkable.is_valid() and not Actor.walkable.call(p):
			break
		fim = p
	m.facing = Iso.dir_from_vector(fim - de)
	m._busy = 1.45
	m.play_action("attack", 0.4)
	_avisar(m, pts, str(g.el), g.cor, 0.85, 0.85, sk)
	var tw: Tween = m.create_tween()
	tw.tween_interval(0.85)
	tw.tween_property(m, "global_position", fim, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		SpellArt.cloud(m.get_parent(), m.global_position, 50.0, Color(0.55, 0.47, 0.38, 0.5), 9, 0.9)
		SpellArt.shake(m.get_parent(), 5.0, 0.25))
	if vezes > 1:
		_depois(m, 1.5, func(): _investir(m, g, vezes - 1, sk))


static func _depois(m, t: float, f: Callable) -> void:
	if t <= 0.0:
		f.call()
		return
	m.get_tree().create_timer(t).timeout.connect(func():
		if is_instance_valid(m) and not m.dead:
			f.call())


static func _chao(quer: Vector2, senao: Vector2) -> Vector2:
	return quer if not Actor.walkable.is_valid() or Actor.walkable.call(quer) else senao


## Círculos de aviso no chão (aqui com dano; no convidado, só o desenho).
static func _avisar(m, pontos: Array, el: String, cor: Color, raio: float, dur: float, sk: Dictionary) -> void:
	var pai: Node = m.get_parent()
	if pai == null:
		return
	for p: Vector2 in pontos:
		BossPhases.por(pai, p, el, m, false, raio, dur, cor, sk)
	BossPhases.avisar_rede(pontos, el, raio, dur, cor, str(m.mtype))


## O que voa em arco até o aviso (bomba acesa ou casulo de teia).
static func _lancar(pai: Node, de: Vector2, ate: Vector2, cor: Color, dur: float, teia: bool) -> void:
	SpellArt.fx(pai, Vector2.ZERO, dur, func(n, k: float):
		var p := de.lerp(ate, k) + Vector2(0, -sin(k * PI) * 130.0)
		if teia:
			ElemArt.circle(n, p, 6.0, Color(0.92, 0.94, 0.88))
			n.draw_line(p, p + (de - ate).normalized() * 26.0, Color(0.9, 0.92, 0.86, 0.6), 1.5)
		else:
			ElemArt.circle(n, p, 7.0, Color(0.1, 0.08, 0.08))
			MagiaFx.brilho(n, p + Vector2(4, -7), 9.0 + 3.0 * sin(n.t * 40.0), Color(cor, 0.95)), false, 6)
