## Parte 1 de 2 de net_sync.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends Node

const BossPhases := preload("res://scripts/game/boss_phases.gd")
const Guarda := preload("res://scripts/net/net_guarda.gd")
const Aliados := preload("res://scripts/net/aliados_rede.gd")

var player: Player
var world: Node2D
var remotes: Dictionary = {}
## Os monstros pelo número deles (o mesmo em todos os jogos: vem do mapa).
var _idx := {}
var _idx_ms := -10000


func _monsters() -> Array:
	return get_tree().get_nodes_in_group("monsters")


func monstro(i: int):
	var m = _idx.get(i)
	if is_instance_valid(m) and m.idx == i:
		return m
	var agora := Time.get_ticks_msec()
	if i < 0 or agora - _idx_ms < 500:
		return null
	_idx_ms = agora
	_idx.clear()
	for o in _monsters():
		if o.idx >= 0:
			_idx[o.idx] = o
	return _idx.get(i)


# ------------------------------------------------------------ criaturas postas pela administração do servidor
## Não vêm no mapa: o servidor diz quem são (net_mundo.gd) e aqui elas são só espelhos, como os outros monstros.
var _criaturas := {}


func _criatura_do_servidor(e: Dictionary) -> void:
	var i := int(Guarda.num(e.get("i"), 0, 1.0e7))
	var tipo := Guarda.codigo(e.get("k", ""), 40)
	if i < 100000 or not Monster.TYPES.has(tipo) or _criaturas.size() >= 200 or is_instance_valid(_criaturas.get(i)):
		return
	var m := Monster.new().configure(tipo, Vector2(Guarda.num(e.get("x")), Guarda.num(e.get("y"))), int(Guarda.num(e.get("e"))) == 1, 999, int(Guarda.num(e.get("l"), 1, 9999, 1)))
	m.info = m.info.duplicate(true)
	m.idx = i
	m.gm_unico = true
	m.name = "Servidor_Criatura_%d" % i
	world.add_child(m)
	_criaturas[i] = m
	_idx[i] = m


func _tirar_criatura(i: int) -> void:
	var m = _criaturas.get(i)
	_criaturas.erase(i)
	_idx.erase(i)
	if is_instance_valid(m):
		m.queue_free()


# ------------------------------------------------------------ magias dos outros
const Nuvem := preload("res://scripts/world/nuvem_voadora.gd")
const NecroGolpes := preload("res://scripts/game/necro_golpes.gd")


## Desenha a magia que outro jogador lançou (só o visual: o dano é do anfitrião).
func _show_spell(caster, e: Dictionary) -> void:
	# a magia de outro jogador só faz a SUA tela tremer se você a estiver vendo
	SpellArt.sem_tremor = is_instance_valid(caster) and player != null and not player.view_world_rect().grow(160.0).has_point(caster.global_position)
	_show_spell_inner(caster, e)
	SpellArt.sem_tremor = false


func _show_spell_inner(caster, e: Dictionary) -> void:
	if caster == null or not is_instance_valid(caster) or world == null:
		return
	if str(e.get("id", "")) == "necro:magos":      # crânio, veneno ou estouro: quem age é o mago, não o dono
		load("res://scripts/game/veneno.gd").mostrar(world, caster, e, self)
		return
	var sp := Spells.get_spell(str(e.get("id", "")), str(e.get("c", "")))
	if sp.is_empty():
		return
	sp = Variantes.aplicar(sp, str(e.get("v", "")))
	if sp.has("radius") and e.has("rm"):
		sp.radius = float(sp.radius) * clampf(float(e.rm), 0.3, 3.0)
	var parent: Node = world
	var pos: Vector2 = caster.global_position
	var els: Array = sp.els
	var aim := Vector2(float(e.get("ax", pos.x)), float(e.get("ay", pos.y)))
	if caster.has_method("play_action"):
		caster.play_action("cast", 0.45)
	SpellArt.boost = clampi(int(e.get("up", 0)), 0, 4)
	Player.conjurar_fx(parent, pos, str(e.get("id", "")), int(sp.get("tier", 1)), els)
	match str(sp.type):
		_ when NecroGolpes.COM_GOLPE.has(str(e.get("id", ""))):
			if caster is Node2D:
				NecroGolpes.mostrar(parent, caster, e, sp, get_tree().get_nodes_in_group("monsters"))
		"single" when str(e.get("id", "")) == "natureza:1":
			if caster is Node2D:
				preload("res://scripts/world/natureza_fx.gd").invocar_planta(caster, 0.0, float(sp.range), false)
		"single" when str(e.get("id", "")) == "terra:1":
			var ti2 := int(e.get("ti", -1))
			var mp = monstro(ti2)
			if mp != null:
				preload("res://scripts/world/terra_fx.gd").pedrada(parent, mp, pos)
		"single", "chain":
			var tgt: Node2D = monstro(int(e.get("ti", -1)))
			var temp := false
			if tgt == null:
				tgt = Node2D.new()
				tgt.global_position = aim
				parent.add_child(tgt)
				temp = true
			var big: bool = sp.get("big", false)
			var pel: String = els[els.size() - 1] if big else els[0]
			var alvo := tgt
			if caster.has_method("staff_tip"):
				caster.facing = Iso.dir_from_vector(tgt.global_position - pos)
				pos = caster.staff_tip()
			SpellArt.projectile(parent, pos, tgt, pel, big, els, func():
				if is_instance_valid(alvo):
					for el in els:
						SpellArt.impact(parent, alvo.global_position, el, big)
					ElemZone.atingir(parent, alvo.global_position, 1.2 if big else 0.9, els, 0.0, null)
					if big and els.size() > 1 and str(els[0]) == "vento":
						preload("res://scripts/world/tempestade_fx.gd").corrente_vista(parent, alvo, float(Spells.get_spell("raio:1", "").get("range", 8.0)) * 2.0 / 3.0))
			if temp:
				get_tree().create_timer(4.0).timeout.connect(func(): if is_instance_valid(alvo): alvo.queue_free())
		"cc":
			if str(e.get("id", "")) == "terra:2":
				preload("res://scripts/world/terra_fx.gd").caixao(parent, pos, aim, float(sp.radius))
			elif str(e.get("id", "")) == "fogo:2":
				preload("res://scripts/world/fogo_fx.gd").marca(parent, pos, aim, [])
			else:
				for el in els:
					SpellArt.cc(parent, aim, float(sp.radius), el)
			ElemZone.atingir(parent, aim, float(sp.radius), els, 0.0, null)
		"cone", "line":
			var sd := Vector2(float(e.get("dx", 1.0)), float(e.get("dy", 0.0)))
			if str(sp.type) == "cone":
				SpellArt.cone(parent, pos, sd, float(sp.range) * 64.0, float(sp.ang), els[0])
			else:
				var gd := Vector2(float(e.get("gx", 1.0)), float(e.get("gy", 0.0)))
				SpellArt.line(parent, pos, Iso.to_screen(Iso.to_grid(pos) + gd * float(sp.range)), els[0])
			var dg := Vector2(float(e.get("gx", 1.0)), float(e.get("gy", 0.0)))
			for frac in ([0.55] if str(sp.type) == "cone" else [0.35, 0.8]):
				ElemZone.atingir(parent, Iso.to_screen(Iso.to_grid(pos) + dg * float(sp.range) * frac), 1.4 if str(sp.type) == "cone" else 1.0, els, 0.0, null)
		"area":
			SpellArt.area(parent, aim, float(sp.radius), els[0], func(): pass, els)
			ElemZone.atingir(parent, aim, float(sp.radius) * 0.85, els, 0.0, null)
		"heal":
			if els.has("sangue"):
				if caster is Node2D:
					preload("res://scripts/world/necro_fx.gd").gole(parent, caster)
			elif sp.has("ring"):
				preload("res://scripts/world/luz_fx.gd").circulo(parent, pos, float(sp.ring))
			else:
				preload("res://scripts/world/luz_fx.gd").cura(parent, pos)
		"chainheal":
			preload("res://scripts/world/luz_fx.gd").cura(parent, pos)
		"hot":
			preload("res://scripts/world/luz_fx.gd").cura(parent, pos)
		"buff":
			preload("res://scripts/world/luz_fx.gd").aura(parent, pos)
		"retorno":
			preload("res://scripts/world/luz_fx.gd").lotus(parent, pos)
		"immortal":
			preload("res://scripts/world/luz_fx.gd").ascensao(parent, pos)
		_ when sp.has("ef"):
			if caster is Node2D:
				var ti := int(e.get("ti", -1))
				var visto := {"raio": float(sp.get("radius", 0.0))}
				if ti >= 0:
					for m in get_tree().get_nodes_in_group("monsters"):
						if int(m.idx) == ti:
							visto["alvo"] = m
							if str(sp.get("ef", "")) == "trovao":      # a marca vale para o dano de todos
								load("res://scripts/game/papeis.gd").trovao(m, clampf(float(e.get("g", 1)), 1.0, 5.0), float(sp.dur))
				if str(sp.get("ef", "")) in ["incand", "guerra", "sobrecarga", "seiva"] and str(caster.get("grupo")) != "":
					visto["grupo"] = (get_tree().get_nodes_in_group("remote_players") + [player]).filter(func(q): return q != caster and str(q.grupo) == str(caster.grupo) and Rules.gdist(q.global_position, pos) <= 14.0)
				load("res://scripts/world/papeis_fx.gd").mostra(parent, caster, str(sp.get("ef", "")), float(sp.get("dur", 1.2)), visto)
	SpellArt.boost = 0
