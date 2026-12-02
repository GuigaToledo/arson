class_name Summon
extends Actor
## Invocação (magia 5 de cada elemento, ou a fundida): um tanque que luta como monge shaolin do norte
## (mãos, pés e cabeçada) com dano físico imbuído no elemento. Segue o dono, sobe de nível com ele,
## fica vivo até morrer e pode ser curado. Agressivo (ataca sozinho) ou passivo (só revida).

const LOOK := {
	"fogo": {"nome": "Elemental de Fogo", "skin": Color(0.9, 0.35, 0.08), "under": Color(1, 0.6, 0.15), "hair": Color(1, 0.85, 0.3), "float": false, "scale": 1.05, "sprite": "res://assets/summons/fogo/sprites.json"},
	"lava": {"nome": "Golem de Lava", "skin": Color(0.18, 0.08, 0.06), "under": Color(0.95, 0.3, 0.05), "hair": Color(0.25, 0.1, 0.06), "float": false, "scale": 1.25, "sprite": "res://assets/summons/lava/sprites.json"},
	"agua": {"nome": "Elemental de Água", "skin": Color(0.2, 0.45, 0.85), "under": Color(0.35, 0.7, 1), "hair": Color(0.6, 0.9, 1), "float": false, "scale": 1.1, "sprite": "res://assets/summons/agua/sprites.json"},
	"gelo": {"nome": "Golem de Gelo", "skin": Color(0.6, 0.8, 0.95), "under": Color(0.85, 0.95, 1), "hair": Color(0.5, 0.75, 0.95), "float": false, "scale": 1.25, "sprite": "res://assets/summons/gelo/sprites.json"},
	"vento": {"nome": "Elemental de Vento", "skin": Color(0.65, 0.9, 0.82), "under": Color(0.85, 1, 0.95), "hair": Color(0.9, 1, 1), "float": true, "scale": 1.05, "sprite": "res://assets/summons/vento/sprites.json"},
	"raio": {"nome": "Elemental de Raio", "skin": Color(0.45, 0.4, 0.95), "under": Color(0.8, 0.8, 1), "hair": Color(1, 1, 0.7), "float": false, "scale": 1.05, "fast": true, "sprite": "res://assets/summons/raio/sprites.json"},
	"terra": {"nome": "Golem de Terra", "skin": Color(0.4, 0.3, 0.2), "under": Color(0.3, 0.24, 0.16), "hair": Color(0.5, 0.42, 0.3), "float": false, "scale": 1.25, "sprite": "res://assets/summons/terra/sprites.json"},
	"natureza": {"nome": "Guardião de Raízes", "skin": Color(0.32, 0.22, 0.12), "under": Color(0.3, 0.55, 0.2), "hair": Color(0.4, 0.75, 0.25), "float": false, "scale": 1.15, "sprite": "res://assets/summons/natureza/sprites.json"},
}

var owner_p: Node2D
## Ascensão Primordial: forma aprimorada (golpes físicos 2x) e ritmo de ataque (Aceleração Ancestral).
var asc := false
var ritmo_x := 1.0
var els: Array = []
var fused := false
var hp := 100.0
var max_hp := 100.0
var dead := false
var foe: Node2D = null
const Golpes := preload("res://scripts/game/golpes_summon.gd")
## Estilo marcial ("" = luta no ciclo simples antigo).
var estilo := ""
var golpes_path := ""
## Golpe em andamento: {nome, g, t, feitos, alvo}.
var golpe := {}
var _fila: Array = []
var _pausa := 0.0
var _contra := 0.0
## Arena de teste: desenha a área de cada golpe.
static var mostrar_area := false
## quantos summons usam cada folha de golpes (para soltar a memória)
static var _usos := {}
## As magias da invocação afastam o monstro só 30% do que as do dono afastam.
const EMPURRAO := 0.3
## Distância máxima (em quadrados) do dono até o alvo da invocação.
const LEASH := 15.0
var _scan_t := 0.0
var _vaga := Vector2.ZERO
var _vaga_t := 0.0
var _dono_pos := Vector2.ZERO
var _dono_dir := Vector2(1, 0)
var _dono_anda := 0.0
var last_attacker: Node2D = null
var color := Color.WHITE
var _atk_cd := 0.0
var _combo := 0
var _buff_cd := 6.0
var _t := 0.0
var _hurt := 0.0
var _aura: ClassAura
## Espelho de invocação de outro jogador (só visual, sem IA).
var puppet := false
var puppet_target := Vector2.ZERO


static func make(owner: Node2D, elements: Array, is_fused: bool, fused_name := "") -> Summon:
	var s := Summon.new()
	s.owner_p = owner
	s.els = elements
	s.fused = is_fused
	var lk: Dictionary = LOOK[elements[0]]
	s.display_name = fused_name if is_fused else str(lk.nome)
	s.color = Spellbook.ELEMENTS[elements[0]].cor
	if is_fused:
		s.color = s.color.lerp(Spellbook.ELEMENTS[elements[1]].cor, 0.5)
	# corpo feito do próprio elemento (SummonPainter): golem de blocos, chamas, raios, raízes...
	s.body_colors = {"summon": elements[0], "summon2": elements[1] if is_fused and elements.size() > 1 else "", "eyes": s.color.lightened(0.5), "core_col": s.color}
	# corpo renderizado do modelo 3D (ferramentas/tripo/sprites_tripo.py); a fundida tem o dela
	var corpo := str(lk.get("sprite", ""))
	if is_fused:
		for c in Spellbook.CLASS_ELEMENTS:
			if Spellbook.CLASS_ELEMENTS[c].has(elements[0]):
				var fundido := "res://assets/summons/fus_%s/sprites.json" % c
				if FileAccess.file_exists(fundido):
					corpo = fundido
	if corpo != "":
		s.body_path = corpo
		s.body_colors = {}
	# rápida: acompanha o dono correndo e alcança os monstros
	s.walk_speed = 195.0 if lk.get("fast", false) else 165.0
	s.run_speed = s.walk_speed * 2.0
	return s


func _ready() -> void:
	super()
	if OS.has_feature("web"):
		visual.draw_hz = 15.0
	if not puppet:
		add_to_group("summons")
	collision_layer = 0
	collision_mask = 0
	var lk: Dictionary = LOOK[els[0]]
	visual.scale = Vector2.ONE * float(lk.scale) * (1.2 if fused else 1.0)
	_aura = ClassAura.new()
	add_child(_aura)
	var cl := "fogo"
	for c in Spellbook.CLASS_ELEMENTS:
		if Spellbook.CLASS_ELEMENTS[c].has(els[0]):
			cl = c
	_aura.setup(cl)
	if body_path != "":
		var luz := LightKit.make(color, 0.8, 0.7, false, 0.25)
		luz.position = Vector2(0, -40)
		add_child(luz)
	_carregar_golpes()
	if not puppet:
		_recalc()
		hp = max_hp
	SpellFx.level_up(get_parent(), global_position, color)


## Quem tem golpes marciais carrega as folhas dele agora (só enquanto a invocação existir).
func _carregar_golpes() -> void:
	if body_path == "":
		return
	var est := str(Golpes.dados().quem.get(body_path.get_base_dir().get_file(), ""))
	var p := body_path.get_base_dir() + "/golpes/sprites.json"
	if est == "" or not FileAccess.file_exists(p):
		return
	var corpo := Actor.sprite_body(p)
	if corpo == null:
		return
	estilo = est
	golpes_path = p
	_usos[p] = int(_usos.get(p, 0)) + 1
	visual.corpo_extra = corpo
	for nome in Golpes.dados().golpes:
		if corpo.animations.has(nome):
			var g: Dictionary = Golpes.golpe(nome)
			visual.ritmo_extra[nome] = float(g.quadros) / float(g.dur)


func _exit_tree() -> void:
	if golpes_path != "":
		_usos[golpes_path] = int(_usos.get(golpes_path, 1)) - 1
		if int(_usos[golpes_path]) <= 0:
			_usos.erase(golpes_path)
			Actor.soltar_corpo(golpes_path)
		golpes_path = ""


## Escolhe a próxima sequência pela distância do alvo.
func _nova_sequencia(dist: float) -> void:
	var e: Dictionary = Golpes.dados().estilos[estilo]
	var opcoes: Array = e.longe if dist > 1.5 else e.perto
	if _contra > 0.0:
		opcoes = [e.contra]
		_contra = 0.0
	_fila = (opcoes[randi() % opcoes.size()] as Array).duplicate()


## Começa um golpe contra o alvo (a arena de teste chama direto).
func dar_golpe(nome: String, alvo: Node2D) -> void:
	var g := Golpes.golpe(nome)
	if g.is_empty():
		return
	golpe = {"nome": nome, "g": g, "t": 0.0, "feitos": 0, "alvo": alvo}
	if alvo != null and is_instance_valid(alvo):
		facing = Iso.dir_from_vector(alvo.global_position - global_position)
		golpe["frente"] = (alvo.global_position - global_position).normalized()
	else:
		golpe["frente"] = Iso.dir_vector(facing)
	anim = "idle"
	visual.tick(0.0, facing, anim, 0.0)  # recomeça a animação mesmo repetindo o golpe
	play_action(nome, float(g.dur))
	if nome in ["giro", "voadora", "borboleta", "joelhada", "chute_duplo", "machado", "redemoinho", "marretada", "pisao", "ombrada", "chicote", "palmas"]:
		CombatText.add(global_position + Vector2(0, -105), str(g.nome), color.lightened(0.3))
	queue_redraw()


## Anda o golpe: avanço, contato nos quadros certos e fim.
func _tick_golpe(delta: float) -> void:
	var g: Dictionary = golpe.g
	golpe.t = float(golpe.t) + delta
	var alvo = golpe.alvo
	var impactos: Array = g.impacto
	var primeiro: float = Golpes.instante(g, float(impactos[0])) if not impactos.is_empty() else 0.0
	# avança até chegar à distância do golpe
	if g.has("avanco") and golpe.t < primeiro and _ok(alvo):
		var falta := Rules.gdist(global_position, alvo.global_position) - 0.9
		if falta > 0.05:
			var passo := minf(falta, float(g.avanco) / maxf(0.1, primeiro) * delta)
			var d: Vector2 = (alvo.global_position - global_position)
			var np: Vector2 = Iso.to_screen(Iso.to_grid(global_position) + (Iso.to_grid(alvo.global_position) - Iso.to_grid(global_position)).normalized() * passo)
			if not walkable.is_valid() or walkable.call(np):
				global_position = np
				golpe["frente"] = d.normalized()
	_rastro(delta, g)
	while int(golpe.feitos) < impactos.size() and golpe.t >= Golpes.instante(g, float(impactos[golpe.feitos])):
		golpe.feitos = int(golpe.feitos) + 1
		_contato(g)
		if dead:
			return
	if golpe.t >= float(g.dur):
		golpe = {}
		queue_redraw()


## Chamas, gelo, faíscas... acompanham o punho ou o pé durante o golpe (altura: chutes baixos, socos altos).
var _rastro_t := 0.0
const CHUTES := ["chute", "voadora", "rasteira", "borboleta", "giro", "circular", "pisao", "redemoinho"]


func _rastro(delta: float, g: Dictionary) -> void:
	if puppet or not visible or CharacterVisual.lod:
		return
	_rastro_t -= delta
	if _rastro_t > 0.0:
		return
	_rastro_t = 0.03
	var pe := false
	for c in CHUTES:
		if str(golpe.nome).contains(c):
			pe = true
	var alt := -14.0 if pe else -46.0
	var frente: Vector2 = golpe.frente
	var p := global_position + frente * 36.0 + Vector2(0, alt)
	var el: String = str(els[0]) if not els.is_empty() else ""
	var c1 := color.lightened(0.55)
	var par := get_parent()
	var p2 := p - frente * 20.0  # segundo ponto: o rastro fica comprido, como um risco atrás do punho ou do pé
	match el:
		"fogo", "lava":
			for q in [p, p2]:
				SpellFx.burst(par, q, 7, 40.0, 0.45, 0.1, Color(1.0, 0.95, 0.4), Color(1.0, 0.3, 0.02), 55.0)
		"gelo", "agua":
			for q in [p, p2]:
				SpellFx.burst(par, q, 6, 34.0, 0.42, 0.09, Color(0.9, 1.0, 1.0), Color(0.3, 0.7, 1.0))
		"raio", "vento":
			for q in [p, p2]:
				SpellFx.burst(par, q, 6, 90.0, 0.18, 0.07, Color(1, 1, 0.7), Color(0.6, 0.85, 1.0))
		"terra", "natureza":
			for q in [p, p2]:
				SpellFx.burst(par, q, 6, 44.0, 0.5, 0.09, color.lightened(0.15), Color(0.55, 0.9, 0.3), -25.0)
		_:
			SpellFx.burst(par, p, 5, 30.0, 0.4, 0.08, c1, color)


## Marca de impacto de cada elemento: explosão grande, anel no chão e fagulhas.
func _impacto_elemental(el: String, pos: Vector2) -> void:
	var par := get_parent()
	match el:
		"fogo", "lava":
			SpellFx.burst(par, pos + Vector2(0, -30), 26, 190.0, 0.6, 0.11, Color(1.0, 0.95, 0.4), Color(1.0, 0.2, 0.0), 90.0)
			SpellFx.ring(par, pos, 1.6, Color(1.0, 0.45, 0.1), 0.45)
		"gelo", "agua":
			SpellFx.burst(par, pos + Vector2(0, -30), 28, 210.0, 0.55, 0.09, Color(0.95, 1.0, 1.0), Color(0.3, 0.7, 1.0))
			SpellFx.ring(par, pos, 1.6, Color(0.6, 0.9, 1.0), 0.45)
		"raio", "vento":
			SpellFx.burst(par, pos + Vector2(0, -34), 30, 280.0, 0.3, 0.07, Color(1, 1, 0.75), Color(0.6, 0.8, 1.0))
			SpellFx.ring(par, pos, 1.9, Color(0.85, 0.95, 1.0), 0.3)
		"terra", "natureza":
			SpellFx.burst(par, pos + Vector2(0, -8), 24, 150.0, 0.7, 0.11, Color(0.6, 0.45, 0.25), Color(0.45, 0.85, 0.25), -70.0)
			SpellFx.ring(par, pos, 1.6, Color(0.55, 0.8, 0.3), 0.5)


## O instante do contato: fere quem está na área, com o efeito do elemento.
func _contato(g: Dictionary) -> void:
	if puppet:
		return
	var pw := power()
	var acertou: Node2D = null
	for m in _monsters():
		if Rules.is_safe(m.global_position):
			continue
		var raio := maxf(0.0, float(m.info.get("scale", 1.0)) - 1.0) * 0.35
		if not Golpes.atinge(g, global_position, golpe.frente, m.global_position, raio):
			continue
		acertou = m
		m.take_damage(Rules.roll(pw * float(g.dano), float(m.info.def)), self, false, els)
		var emp := EMPURRAO * float(g.empurrao)
		for e in els:
			m.apply_effect(e, pw, owner_p, false, false, emp)
		if float(g.empurrao) > 0.0 and not els.has("vento"):
			m.apply_effect("vento", pw, self, false, false, emp)
		if g.has("atordoa") and randf() < float(g.atordoa):
			m.apply_effect("terra", pw, owner_p, true)
		SpellFx.burst(get_parent(), m.global_position + Vector2(0, -36), 10, 80.0, 0.3, 0.05, color.lightened(0.5), color)
		if not els.is_empty() and not CharacterVisual.lod:
			_impacto_elemental(str(els[0]), m.global_position)
	if float(g.arco) >= 360.0:
		SpellFx.ring(get_parent(), global_position, float(g.alcance) * 0.9, color, 0.35)
	if acertou != null and _buff_cd <= 0.0 and is_instance_valid(owner_p) and owner_p.get("shield_hp") != null:
		_buff_cd = 15.0
		# proteção pequena: nunca passa de 30% da vida do dono (antes crescia sem limite)
		owner_p.shield_hp = maxf(float(owner_p.shield_hp), minf(pw * 2.0, float(owner_p.max_hp) * 0.3))
		owner_p.shield_max = maxf(float(owner_p.shield_max), float(owner_p.shield_hp))
		owner_p.shield_t = maxf(float(owner_p.shield_t), 8.0)
		owner_p.shield_col = color
		CombatText.add(owner_p.global_position + Vector2(0, -110), "Proteção de %s" % display_name, color)


func _draw() -> void:
	if not mostrar_area or golpe.is_empty() or float(golpe.g.alcance) <= 0.0:
		return
	var g: Dictionary = golpe.g
	var f: Vector2 = Iso.to_grid(global_position + (golpe.frente as Vector2) * 64.0) - Iso.to_grid(global_position)
	var meio := f.angle()
	var abre := deg_to_rad(minf(360.0, float(g.arco))) * 0.5
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in 25:
		var a := meio - abre + abre * 2.0 * i / 24.0
		pts.append(Iso.to_screen(Iso.to_grid(global_position) + Vector2.from_angle(a) * float(g.alcance)) - global_position)
	var perto := Golpes.instante(g, float(g.impacto[mini(int(golpe.feitos), g.impacto.size() - 1)]))
	var cor := Color(1.0, 0.3, 0.2, 0.35) if absf(float(golpe.t) - perto) < 0.08 else Color(0.4, 0.8, 1.0, 0.18)
	draw_colored_polygon(pts, cor)


## Vida e força acompanham o nível do dono e do elemento (fundida = mais forte).
func _recalc() -> void:
	var lv := int(owner_p.level) if is_instance_valid(owner_p) else 1
	var el_lv := 1.0
	if is_instance_valid(owner_p) and owner_p.has_method("elem_level"):
		el_lv = 0.0
		for e in els:
			el_lv += owner_p.elem_level(e)
		el_lv /= els.size()
	var f := 1.8 if fused else 1.0
	var old := max_hp
	max_hp = (140.0 + 28.0 * lv) * (1.0 + 0.05 * el_lv) * f
	if old > 0.0 and old != max_hp:
		hp = hp * max_hp / old


func power() -> float:
	var el_lv := 1.0
	if is_instance_valid(owner_p) and owner_p.has_method("elem_level"):
		el_lv = owner_p.elem_level(els[0])
	# força pelo nível de magia do elemento (a vida acompanha o nível do dono)
	if fused and is_instance_valid(owner_p) and owner_p.has_method("elem_level"):
		el_lv = float(owner_p.elem_level(els[0]) + owner_p.elem_level(els[els.size() - 1]))
	return (9.0 + 2.4 * el_lv) * (1.0 + 0.02 * el_lv) * (1.6 if fused else 1.0) * (2.0 if asc else 1.0)


func heal(v: float) -> void:
	if dead:
		return
	hp = minf(max_hp, hp + v)
	var n := int(v)
	CombatText.add(global_position + Vector2(0, -90), "+%d" % n, Color(0.4, 1, 0.5))
	if n > 0 and is_instance_valid(owner_p) and owner_p.is_in_group("player"):
		Medidor.cura(n)


## A experiência das mortes vai para o dono.
func gain_xp(n: int, g: int, src: String) -> void:
	if is_instance_valid(owner_p) and owner_p.has_method("gain_xp"):
		owner_p.gain_xp(n, g, src)


func take_damage(n: int, src) -> void:
	if dead:
		return
	# acrobacia: esquiva de alguns golpes físicos e à distância
	if randf() < 0.2:
		CombatText.add(global_position + Vector2(0, -90), "esquivou!", color.lightened(0.4))
		if estilo != "":
			if golpe.is_empty() and not puppet:
				_fila.clear()
				dar_golpe("esquiva", foe)
				_contra = 1.2  # o próximo ataque é o contra-ataque
			return
		var tw := create_tween()
		tw.tween_property(visual, "position:y", -26.0, 0.15)
		tw.tween_property(visual, "position:y", 0.0, 0.2)
		return
	n = maxi(1, int(round(n * (1.0 if str(src) == "Boneco de Treino" else 0.85))))
	hp -= n
	_hurt = 0.25
	SpellArt.blood(get_parent(), global_position, float(n) / max_hp, str(els[0]))
	CombatText.add(global_position + Vector2(0, -80), str(n), Color(1, 0.5, 0.3))
	if src is Node2D and is_instance_valid(src):
		last_attacker = src
	if hp <= 0.0:
		_die()


func _die() -> void:
	dead = true
	hp = 0.0
	CombatText.add(global_position + Vector2(0, -100), "%s caiu" % display_name, color)
	SpellFx.burst(get_parent(), global_position + Vector2(0, -40), 40, 120.0, 0.8, 0.1, color.lightened(0.4), color)
	# cai no chão antes de desaparecer (quando o corpo tem essa animação)
	if visual.body_item != null and visual.body_item.animations.has("death"):
		var queda := create_tween()
		queda.tween_method(func(_v: float): visual.tick(get_process_delta_time(), facing, "death", 0.0), 0.0, 1.0, 1.0)
	if is_instance_valid(owner_p) and owner_p.has_method("summon_died"):
		owner_p.summon_died(self)
	var tw := create_tween()
	if visual.body_item != null and visual.body_item.animations.has("death"):
		tw.tween_interval(1.1)
	tw.tween_property(visual, "modulate", Color(1, 1, 1, 0), 0.8)
	tw.tween_callback(queue_free)


func _monsters() -> Array:
	# só monstros de verdade: o boneco de treino fica para o jogador
	return get_tree().get_nodes_in_group("monsters").filter(func(m): return not m.dead and not m.info.get("dummy", false))


func _ok(m) -> bool:
	return m != null and is_instance_valid(m) and not m.dead and not Rules.is_safe(m.global_position) and not (m is Monster and m.info.get("dummy", false))


func _physics_process(delta: float) -> void:
	delta *= ritmo_x
	if puppet:
		_t += delta
		if puppet_target != Vector2.ZERO:
			var to := puppet_target - global_position
			global_position = puppet_target if to.length() > 300.0 else global_position + to * minf(1.0, delta * 10.0)
		if LOOK[els[0]].float:
			visual.position.y = -10.0 + sin(_t * 2.5) * 4.0
		var spd := walk_speed * 2.0 if anim == "run" else (walk_speed if anim == "walk" else 0.0)
		visual.tick(delta, facing, anim, spd)
		return
	if dead or not is_instance_valid(owner_p):
		return
	if not golpe.is_empty():
		# no meio de um golpe: termina o movimento antes de pensar em outra coisa
		_t += delta
		_buff_cd -= delta
		_tick_empurrao(delta)
		_tick_golpe(delta)
		if mostrar_area:
			queue_redraw()
		move(Vector2.ZERO, false, delta)
		return
	_pausa -= delta
	_contra -= delta
	_tick_empurrao(delta)
	_t += delta
	_atk_cd -= delta
	_buff_cd -= delta
	if fmod(_t, 1.0) < delta:
		_recalc()
	if _hurt > 0.0:
		_hurt -= delta
		visual.modulate = Color(1, 0.5, 0.45).lerp(Color.WHITE, 1.0 - _hurt / 0.25)
	if LOOK[els[0]].float:
		visual.position.y = -10.0 + sin(_t * 2.5) * 4.0
	var od := Rules.gdist(global_position, owner_p.global_position)
	if od > 20.0 or bool(owner_p.get("dead")):
		global_position = owner_p.global_position + Vector2(-40, 20)
		foe = null
	# alvo: sempre o mesmo que o dono mirar (troca na hora); sem alvo do dono, o inimigo mais perto
	# que estiver na tela (agressiva) ou quem a atacou (passiva)
	var of = owner_p.get("foe")
	if _ok(of) and of != foe and Rules.gdist(owner_p.global_position, of.global_position) < LEASH:
		# com vários bichos por perto, só pega o alvo do dono se nenhum irmão já estiver nele
		if not _irmao_mira(of) or _outros_alvos(of) == 0:
			foe = of
	if not _ok(foe):
		foe = null
		if Settings.auto.get("summon_agressivo", true):
			_scan_t -= delta
			if _scan_t <= 0.0:
				_scan_t = 0.25
				var bd := 1e9
				var vr := CharacterVisual.view_rect
				for m in _monsters():
					if Rules.is_safe(m.global_position):
						continue
					var na_tela := vr.size.x > 0.0 and vr.has_point(m.global_position)
					var d := Rules.gdist(owner_p.global_position, m.global_position)
					var pont := d + (100.0 if _irmao_mira(m) else 0.0)
					if (na_tela or d < 9.0) and pont < bd:
						bd = pont
						foe = m
		if foe == null and _ok(last_attacker):
			foe = last_attacker
	if foe != null and Rules.gdist(owner_p.global_position, foe.global_position) > LEASH:
		foe = null
	var d := Vector2.ZERO
	var running := false
	if foe != null:
		var dist := Rules.gdist(global_position, foe.global_position)
		var salta := estilo != "" and _fila.is_empty() and _pausa <= 0.0 and dist > 1.8 and dist < 3.4 and Rules.has_sight(global_position, foe.global_position)
		if dist > 1.3 and not salta:
			d = foe.global_position - global_position
			running = true
		elif estilo != "":
			facing = Iso.dir_from_vector(foe.global_position - global_position)
			if _pausa <= 0.0:
				if _fila.is_empty():
					_nova_sequencia(dist)
				dar_golpe(str(_fila.pop_front()), foe)
				if _fila.is_empty():
					_pausa = float(golpe.g.dur) + 0.3
		else:
			facing = Iso.dir_from_vector(foe.global_position - global_position)
			if _atk_cd <= 0.0:
				_strike()
	else:
		var alvo := _posto_escolta(delta)
		var to := alvo - global_position
		if to.length() > 14.0:
			d = to
			running = to.length() > 160.0 or _dono_anda > 0.0
	# luta puxando o inimigo para perto do alcance das magias do dono (sem colar nele)
	if foe != null and d == Vector2.ZERO and (_pausa > 0.0 or _atk_cd > 0.0):
		d = _isca()
	d += _separacao()
	move(d, running, delta)


## Entre um golpe e outro o summon vai recuando devagar, para a luta chegar ao alcance das magias do
## dono: nunca mais longe que o alcance e nunca tão perto dele que a área dos monstros o atinja.
const SEGURO := 4.0  # tiles: abaixo disto o dono pode levar dano em área da luta


func _isca() -> Vector2:
	if not owner_p.has_method("alcance_de_ataque"):
		return Vector2.ZERO
	var ideal := clampf(float(owner_p.alcance_de_ataque()) - 1.0, SEGURO + 0.5, 11.0)
	var pd := Rules.gdist(global_position, owner_p.global_position)
	if pd < SEGURO:
		return global_position - owner_p.global_position
	if pd > ideal:
		return owner_p.global_position - global_position
	return Vector2.ZERO


## Posição no lado do dono: andando, um de cada lado; parado, rondando ao redor dele.
func _posto_escolta(delta: float) -> Vector2:
	var op: Vector2 = owner_p.global_position
	var mv := op - _dono_pos
	_dono_pos = op
	if mv.length() > 0.2:
		_dono_dir = _dono_dir.lerp(mv.normalized(), 0.2).normalized()
		_dono_anda = 0.4
	else:
		_dono_anda = maxf(0.0, _dono_anda - delta)
	var lista: Array = owner_p.summons.values() if owner_p.get("summons") != null else [self]
	var n := maxi(1, lista.size())
	var i := maxi(0, lista.find(self))
	if _dono_anda > 0.0:
		var perp := Vector2(-_dono_dir.y, _dono_dir.x)
		var lado := -1.0 if i % 2 == 0 else 1.0
		var fila := float(i / 2)
		return op + perp * lado * 85.0 - _dono_dir * (20.0 + fila * 55.0)
	# parado: vaga ao acaso por perto, cada um para um canto diferente
	_vaga_t -= delta
	if _vaga_t <= 0.0 or (_vaga - global_position).length() < 20.0:
		_vaga_t = randf_range(1.5, 4.5)
		var a := randf() * TAU
		var r := randf_range(60.0, 320.0)
		_vaga = op + Vector2(cos(a) * r, sin(a) * r * 0.6)
	return _vaga



## Empurra para longe de outras invocações do mesmo dono (colisão suave).
func _separacao() -> Vector2:
	var push := Vector2.ZERO
	if owner_p.get("summons") == null:
		return push
	for o in owner_p.summons.values():
		if o == self or not is_instance_valid(o) or o.dead:
			continue
		var df: Vector2 = global_position - o.global_position
		var dl := df.length()
		if dl < 70.0:
			push += (df.normalized() if dl > 0.5 else Vector2(1, 0)) * (70.0 - dl) * 6.0
	return push


## Golpes em sequência, como um monge: soco, chute, cabeçada (empurra), chute giratório (área),
## agarrar e morder (prende). Sempre com o efeito do elemento; de tempos em tempos fortalece o dono.
func _strike() -> void:
	_atk_cd = 0.7 if LOOK[els[0]].get("fast", false) else 0.9
	_combo += 1
	var pw := power()
	var tgt := foe
	var kind: String = ["Soco", "Chute", "Cabeçada", "Chute giratório", "Agarrar e morder"][_combo % 5]
	# animação do golpe (mão, pé, cabeça) e o dano no instante do impacto
	play_action({"Soco": "punch", "Chute": "kick", "Cabeçada": "headbutt", "Chute giratório": "spin", "Agarrar e morder": "grab"}[kind], 0.5)
	await get_tree().create_timer(0.2).timeout
	if dead or not is_instance_valid(tgt) or tgt.dead:
		return
	match kind:
		"Chute giratório":
			SpellFx.ring(get_parent(), global_position, 1.6, color, 0.4)
			for m in _monsters():
				if Rules.gdist(global_position, m.global_position) <= 1.8:
					m.take_damage(Rules.roll(pw * 1.1, float(m.info.def)), self, false, els)
					for e in els:
						m.apply_effect(e, pw, owner_p, false, false, EMPURRAO)
		"Cabeçada":
			tgt.take_damage(Rules.roll(pw * 1.2, float(tgt.info.def)), self, false, els)
			tgt.apply_effect("vento", pw, self, false, false, EMPURRAO)  # empurrão
		"Agarrar e morder":
			tgt.take_damage(Rules.roll(pw * 1.3, float(tgt.info.def)), self, false, els)
			tgt.apply_effect("terra", pw, owner_p, true)  # preso nas garras: atordoado
		_:
			tgt.take_damage(Rules.roll(pw, float(tgt.info.def)), self, false, els)
			for e in els:
				tgt.apply_effect(e, pw, owner_p, false, false, EMPURRAO)
	if _combo % 5 >= 2:
		CombatText.add(global_position + Vector2(0, -105), kind, color.lightened(0.3))
	SpellFx.burst(get_parent(), tgt.global_position + Vector2(0, -36), 14, 80.0, 0.35, 0.06, color.lightened(0.5), color)
	# buff no dono: escudo pequeno do elemento
	if _buff_cd <= 0.0 and is_instance_valid(owner_p) and owner_p.get("shield_hp") != null:
		_buff_cd = 15.0
		# proteção pequena: nunca passa de 30% da vida do dono (antes crescia sem limite)
		owner_p.shield_hp = maxf(float(owner_p.shield_hp), minf(pw * 2.0, float(owner_p.max_hp) * 0.3))
		owner_p.shield_max = maxf(float(owner_p.shield_max), float(owner_p.shield_hp))
		owner_p.shield_t = maxf(float(owner_p.shield_t), 8.0)
		owner_p.shield_col = color
		CombatText.add(owner_p.global_position + Vector2(0, -110), "Proteção de %s" % display_name, color)


## Algum irmão (outra invocação do mesmo dono) já está mirando neste monstro?
func _irmao_mira(m: Node2D) -> bool:
	if owner_p.get("summons") == null:
		return false
	for o in owner_p.summons.values():
		if o != self and is_instance_valid(o) and o.foe == m:
			return true
	return false


## Quantos monstros na tela/perto (fora o dado) ainda sem irmão mirando.
func _outros_alvos(excl: Node2D) -> int:
	var n := 0
	var vr := CharacterVisual.view_rect
	for m in _monsters():
		if m == excl or _irmao_mira(m) or Rules.is_safe(m.global_position):
			continue
		if (vr.size.x > 0.0 and vr.has_point(m.global_position)) or Rules.gdist(owner_p.global_position, m.global_position) < 9.0:
			n += 1
	return n
