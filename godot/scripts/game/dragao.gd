extends RefCounted
const SpellArt := preload("res://scripts/world/spell_art.gd")
const LightKit := preload("res://scripts/world/light_kit.gd")
## Jeito de dragão (todo monstro com o corpo "dragao"): dorme encolhido enquanto não há ninguém
## por perto, acorda sacudindo as asas, abre as asas ao soltar magia e, na luta, levanta voo e
## passa em rasante soltando rajadas do elemento dele.
## Sem class_name: o monstro usa com preload. O dano só acontece no jogo que hospeda os
## monstros; o convidado desenha o voo e as rajadas pela animação que chega pela rede.

const ACORDA := 6.0        # quadrados: chegou mais perto que isso, ele acorda
const SONO := 8.0          # segundos sem ninguém por perto até se deitar de novo
const ALTO := 120.0        # altura de voo (px)
const RASANTE := 62.0      # altura durante a rajada
const ALCANCE := 6.5       # quadrados antes e depois do alvo na passada
const ESPERA := 13.0       # intervalo entre voos (chefe: um pouco menos)
const CORES := {"fogo": Color(1.0, 0.42, 0.06), "lava": Color(1.0, 0.3, 0.03), "gelo": Color(0.65, 0.9, 1.0),
	"raio": Color(0.68, 0.6, 1.0), "terra": Color(0.68, 0.5, 0.3), "gosma": Color(0.5, 0.95, 0.25),
	"agua": Color(0.3, 0.6, 1.0), "natureza": Color(0.4, 0.85, 0.3), "trevas": Color(0.6, 0.25, 0.85), "vento": Color(0.85, 0.95, 1.0)}

## "sono" · "acordando" · "chao" (em pé) · "sobe" · "ida" · "rasante" · "volta"
var estado := "sono"
var altura := 0.0
var _t := 0.0
var _quieto := 0.0
var _voo := ESPERA * 0.35
var _dir := Vector2(1, 0)      # rumo da passada, na grade
var _de := Vector2.ZERO
var _ate := Vector2.ZERO
var _saida := Vector2.ZERO     # de onde decolou (pouso garantido)
var _dur := 1.0
var _sopro := 0.0
var _atingidos := {}
var _sombra: Node2D


static func eh_dragao(m) -> bool:
	return m.body_path.ends_with("/dragao/sprites.json")


func iniciar(m) -> void:
	_sombra = Sombra.new()
	_sombra.z_index = -1
	_sombra.visible = false
	m.add_child(_sombra)
	adormecer(m)


func voando() -> bool:
	return estado in ["sobe", "ida", "rasante", "volta"]


func adormecer(m) -> void:
	_pousar_visual(m)
	estado = "sono"
	_quieto = 0.0
	m.foe = null
	m._action_time = 0.0
	m.facing = "SE"
	m.anim = "sleep"
	m.visual.tick(0.2, m.facing, "sleep", 0.0)


## Levou um golpe ou alguém chegou: levanta.
func acordar(m) -> void:
	if estado != "sono":
		return
	estado = "acordando"
	_t = 0.9
	_voo = ESPERA * 0.35
	m.anim = "wake"
	m._roar_fx(CORES.get(_tema(m), Color(1, 0.6, 0.2)))


## Morreu ou renasceu: desfaz o voo.
func cair(m) -> void:
	_pousar_visual(m)
	estado = "chao"
	_quieto = 0.0


## Chamado pelo monstro quando ele não está voando. true = o dragão cuidou deste quadro.
func descanso(m, delta: float) -> bool:
	if altura > 0.0:
		_pousar_visual(m)  # veio do jogo de outro anfitrião no meio do voo
	if estado == "sono":
		var p = m._player()
		if m.foe != null or (p != null and Rules.gdist(m.global_position, p.global_position) < ACORDA):
			acordar(m)
		else:
			m.anim = "sleep"
			m.visual.tick(delta, m.facing, "sleep", 0.0)
		return true
	if estado == "acordando":
		_t -= delta
		m.anim = "wake"
		m.visual.tick(delta, m.facing, "wake", 0.0)
		if _t <= 0.0:
			estado = "chao"
			m.anim = "idle"
		return true
	# em pé: sem ninguém por perto por um tempo, volta para o canto dele e se deita
	var perto = m._player()
	if m.foe == null and (perto == null or Rules.gdist(m.global_position, perto.global_position) > ACORDA + 3.0):
		_quieto += delta
		if _quieto > SONO and Rules.gdist(m.global_position, m.home) <= 3.0:
			adormecer(m)
			return true
		if _quieto > SONO:
			m.move(m.home - m.global_position, false, delta)
			return true
	else:
		_quieto = 0.0
	if m.foe != null:
		_voo -= delta
		if _voo <= 0.0 and m._busy <= 0.0 and m._root_t <= 0.0 and m._stun_t <= 0.0 and m._valid_foe(m.foe):
			decolar(m)
			return true
	return false


func decolar(m) -> void:
	estado = "sobe"
	_t = 0.0
	_dur = 0.8
	_saida = m.global_position
	_voo = ESPERA * (0.8 if m.boss else 1.0)
	m._busy = 0.0
	m._action_time = 0.0
	m.z_index = 30
	if m._col:
		m._col.set_deferred("disabled", true)
	m._roar_fx(CORES.get(_tema(m), Color(1, 0.6, 0.2)))
	CombatText.add(m.global_position + Vector2(0, -110 * float(m.info.scale)), "Voo Rasante", CORES.get(_tema(m), Color(1, 0.8, 0.4)))
	SpellArt.cloud(m.get_parent(), m.global_position, 46.0 * float(m.info.scale), Color(0.55, 0.47, 0.38, 0.45), 8, 1.0)


func _trecho(novo: String, de: Vector2, ate: Vector2, vel: float, minimo := 0.45) -> void:
	estado = novo
	_t = 0.0
	_de = de
	_ate = ate
	_dur = clampf(Rules.gdist(de, ate) / vel, minimo, 2.6)


func voo(m, delta: float) -> void:
	_t += delta
	var k := clampf(_t / _dur, 0.0, 1.0)
	var alvo = m.foe if m.foe != null and m._valid_foe(m.foe) else null
	match estado:
		"sobe":
			altura = ALTO * _suave(k)
			_andar_para(m, delta, "fly", m.facing)
			if k >= 1.0:
				if alvo == null:
					_trecho("volta", m.global_position, _saida, 8.0)
					return
				var g := Iso.to_grid(alvo.global_position)
				_dir = (g - Iso.to_grid(m.global_position)).normalized()
				if _dir.length_squared() < 0.5:
					_dir = Vector2.from_angle(randf() * TAU)
				_trecho("ida", m.global_position, Iso.to_screen(g - _dir * ALCANCE), 9.0)
		"ida":
			m.global_position = _de.lerp(_ate, _suave(k))
			altura = ALTO
			_andar_para(m, delta, "fly", _rumo(_ate - _de, m.facing))
			if k >= 1.0:
				# a passada mira onde o alvo está agora e segue em linha reta (dá para desviar)
				var g := Iso.to_grid(alvo.global_position) if alvo != null else Iso.to_grid(_saida)
				var aqui := Iso.to_grid(m.global_position)
				if (g - aqui).length() > 0.5:
					_dir = (g - aqui).normalized()
				_atingidos = {}
				_sopro = 0.25
				_trecho("rasante", m.global_position, Iso.to_screen(g + _dir * ALCANCE), 6.5, 1.2)
		"rasante":
			m.global_position = _de.lerp(_ate, k)
			altura = lerpf(ALTO, RASANTE, minf(1.0, sin(k * PI) * 1.8))
			_andar_para(m, delta, "dive", _rumo(_ate - _de, m.facing))
			_sopro -= delta
			if _sopro <= 0.0 and k > 0.12 and k < 0.9:
				_sopro = 0.24
				rajada(m, true)
			if k >= 1.0:
				_trecho("volta", m.global_position, _pouso(m, alvo), 8.0, 0.8)
		"volta":
			m.global_position = _de.lerp(_ate, _suave(k))
			altura = ALTO * (1.0 - _suave(clampf((k - 0.45) / 0.55, 0.0, 1.0)))
			_andar_para(m, delta, "fly", _rumo(_ate - _de, m.facing))
			if k >= 1.0:
				_pousar_visual(m)
				estado = "chao"
				m._busy = 0.7
				m.anim = "idle"
				if alvo != null:
					m.facing = Iso.dir_from_vector(alvo.global_position - m.global_position)
				SpellArt.impact(m.get_parent(), m.global_position, "terra", true)
				SpellArt.cloud(m.get_parent(), m.global_position, 52.0 * float(m.info.scale), Color(0.55, 0.47, 0.38, 0.5), 9, 1.1)
				return
	_subir_visual(m)


## Chão livre perto do alvo; se não houver, o lugar de onde decolou.
func _pouso(m, alvo) -> Vector2:
	if alvo == null:
		return _saida
	var base := Iso.to_grid(alvo.global_position)
	var a0 := randf() * TAU
	for r in [3.0, 4.0, 2.2, 5.0]:
		for i in 12:
			var p := Iso.to_screen(base + Vector2.from_angle(a0 + TAU * i / 12.0) * r)
			if (not Actor.walkable.is_valid() or Actor.walkable.call(p)) and not Rules.is_safe(p):
				return p
	return _saida


## Uma rajada: sai da boca e explode no chão logo à frente.
func rajada(m, com_dano: bool) -> void:
	var sc := float(m.info.scale)
	var rumo := Iso.dir_vector(m.facing)
	var boca: Vector2 = m.global_position + Vector2(rumo.x * 62.0, rumo.y * 24.0 - 66.0) * sc + Vector2(0, -altura)
	var frente := Iso.to_screen(_dir) if com_dano else Vector2(rumo.x, rumo.y * 0.5)
	var chao: Vector2 = m.global_position + frente.normalized() * 95.0
	var th := _tema(m)
	_jato(m.get_parent(), boca, chao, CORES.get(th, Color(1, 0.6, 0.2)), sc)
	m._burst(chao, 1.6, th)
	if Spellbook.ELEMENTS.has(th):
		# deixa o chão marcado e põe fogo nas árvores (sem dono: o dano é o da rajada)
		ElemZone.atingir(m.get_parent(), chao, 1.2, [th], 0.0, null)
	if not com_dano:
		return
	var sk := _golpe(m)
	for p in m._foes_near(chao, 1.7):
		if not _atingidos.has(p.get_instance_id()):
			_atingidos[p.get_instance_id()] = true
			m._hit(p, float(sk.get("poder", 1.2)), sk)


func _jato(pai: Node, de: Vector2, ate: Vector2, cor: Color, sc: float) -> void:
	var v := ate - de
	var lado := v.orthogonal().normalized()
	SpellArt.fx(pai, de, 0.5, func(n, k: float):
		var macio := LightKit.radial()
		for i in 26:
			var f := fmod(k * 1.7 + i / 26.0, 1.0)
			if f > k * 2.6:
				continue
			var p := v * f + lado * sin(i * 2.4 + k * 13.0) * 24.0 * f * sc
			var w := (12.0 + 46.0 * f) * sc
			var c := cor.lerp(Color(1, 1, 1), maxf(0.0, 0.55 - f)).darkened(maxf(0.0, f - 0.7))
			c.a = (1.0 - k * k) * (1.0 - f * 0.4)
			n.draw_texture_rect(macio, Rect2(p - Vector2(w, w) * 0.5, Vector2(w, w)), false, c))


## A magia de área (ou o disparo) do dragão dita o elemento e o efeito das rajadas.
func _golpe(m) -> Dictionary:
	for tipo in ["onda", "disparo"]:
		for s in m.info.get("habilidades", []):
			if str(s.tipo) == tipo:
				return s
	return {}


func _tema(m) -> String:
	var s := _golpe(m)
	if not s.is_empty():
		return m._theme(s)
	var el := str(m.info.get("el", ""))
	return el if el != "" else "fogo"


func _rumo(v: Vector2, atual: String) -> String:
	return Iso.dir_from_vector(v) if v.length_squared() > 4.0 else atual


func _suave(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func _andar_para(m, delta: float, a: String, dir: String) -> void:
	m.facing = dir
	m.anim = a
	m.visual.tick(delta, dir, a, 0.0)


func _subir_visual(m) -> void:
	m.visual.position.y = -altura
	_sombra.visible = altura > 3.0
	_sombra.raio = 56.0 * float(m.info.scale) * lerpf(1.0, 0.7, clampf(altura / ALTO, 0.0, 1.0))
	_sombra.queue_redraw()
	var cores: Dictionary = m.visual.body_colors  # o mesmo dicionário que as camadas leem
	if cores.get("sem_sombra", false) != (altura > 3.0):
		cores["sem_sombra"] = altura > 3.0
		if m.visual.layers.has(-1):
			m.visual.layers[-1].queue_redraw()


func _pousar_visual(m) -> void:
	altura = 0.0
	_subir_visual(m)
	m.z_index = 0
	if m._col and not m.dead:
		m._col.set_deferred("disabled", false)


## No jogo do convidado: o anfitrião manda posição e animação; a altura e as rajadas são daqui.
func espelho(m, delta: float) -> void:
	var quer := ALTO if m.anim == "fly" else (RASANTE if m.anim == "dive" else 0.0)
	altura = move_toward(altura, quer, delta * 180.0)
	m.z_index = 30 if altura > 3.0 else 0
	_subir_visual(m)
	estado = "sono" if m.anim == "sleep" else "chao"
	if m.anim == "dive":
		_sopro -= delta
		if _sopro <= 0.0:
			_sopro = 0.24
			rajada(m, false)


## Sombra no chão enquanto voa.
class Sombra:
	extends Node2D
	var raio := 56.0

	func _draw() -> void:
		var t := Prop.shadow_tex()
		draw_texture_rect(t, Rect2(Vector2(-raio * 1.3, -raio * 0.55), Vector2(raio * 2.6, raio * 1.1)), false)
