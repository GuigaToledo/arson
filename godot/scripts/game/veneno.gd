extends Node
## Veneno do Mago Esqueleto: não passa. Tira 1% da vida por segundo (0,2% dos chefes, para o veneno sozinho não os matar em dois minutos) e,
## quando o envenenado morre, por qualquer motivo, ele estoura e contamina quem está perto. Contra outro jogador dura 8 segundos.
## Quem conta é o jogo do dono do mago: o dano segue o caminho normal de qualquer golpe até quem hospeda o mundo.
## Sem class_name: quem usa faz load.

const Fx := preload("res://scripts/world/mago_fx.gd")
const NecroEstados := preload("res://scripts/game/necro_estados.gd")
const POR_SEGUNDO := 0.01
const CHEFE := 0.002
const RAIO := 2.4
const PVP_S := 8.0
const MAX := 60
const LONGE := 45.0                # quadrados do dono: a criatura ficou para trás e o veneno se perde
static var inst: Node

var doentes := {}                  # criatura -> {sm, falta (s até o próximo), ate (ms, 0 = para sempre), onde}
var dono: Player


## Contamina a lista. sm = o mago que atirou.
static func contaminar(p: Player, sm: Node2D, lista: Array) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree() or lista.is_empty():
		return
	if not is_instance_valid(inst):
		inst = load("res://scripts/game/veneno.gd").new()
		p.get_parent().add_child(inst)
	inst.dono = p
	var novos := []
	for m in lista:
		if not is_instance_valid(m) or m.dead:
			continue
		if inst.doentes.has(m):
			inst.doentes[m].sm = sm
			if inst.doentes[m].ate > 0:
				inst.doentes[m].ate = Time.get_ticks_msec() + int(PVP_S * 1000.0)
			continue
		if inst.doentes.size() >= MAX:
			break
		inst.doentes[m] = {"sm": sm, "falta": 1.0, "ate": Time.get_ticks_msec() + int(PVP_S * 1000.0) if m.is_in_group("alvos_pvp") else 0, "onde": m.global_position}
		Fx.vapor(m, true)
		novos.append(int(m.idx))
	if NetSync.inst != null and not novos.is_empty():
		NetSync.inst.send({"t": "sp", "id": "necro:magos", "ec": 1, "tis": novos})


func _physics_process(delta: float) -> void:
	if not is_instance_valid(dono) or not dono.is_inside_tree():
		queue_free()
		return
	for m in doentes.keys():
		if not is_instance_valid(m):
			doentes.erase(m)
			continue
		var d: Dictionary = doentes[m]
		if m.dead:
			doentes.erase(m)
			Fx.vapor(m, false)
			_estourar(m, d.sm)
			continue
		if (d.ate > 0 and Time.get_ticks_msec() > d.ate) or Rules.gdist(m.global_position, dono.global_position) > LONGE:
			doentes.erase(m)
			Fx.vapor(m, false)
			continue
		d.falta -= delta
		if d.falta <= 0.0:
			d.falta += 1.0
			var por = d.sm if is_instance_valid(d.sm) else dono
			var n: float = float(m.max_hp) * (CHEFE if m.boss else POR_SEGUNDO)
			if m.info.get("dummy", false):      # boneco de treino: a vida dele não diz nada
				n = minf(n, por.power() if por is Summon else 10.0)
			NecroEstados.bruto(m, maxi(1, roundi(n)), por)


## O morto estoura; o veneno salta para os vizinhos e pega neles quando chega.
func _estourar(m: Node2D, sm) -> void:
	var onde := m.global_position
	var perto := get_tree().get_nodes_in_group("monsters").filter(func(o): return o != m and not o.dead and not o.info.get("dummy", false) \
			and not Rules.is_safe(o.global_position) and Rules.gdist(onde, o.global_position) <= RAIO).slice(0, 8)
	Fx.estouro(get_parent(), onde, perto, RAIO, Fx.Aux.altura(m))
	if NetSync.inst != null:
		NetSync.inst.send({"t": "sp", "id": "necro:magos", "ec": 2, "ax": snappedf(onde.x, 0.1), "ay": snappedf(onde.y, 0.1), "tis": perto.map(func(o): return int(o.idx))})
	var forca: float = sm.power() if is_instance_valid(sm) else 0.0
	await get_tree().create_timer(Fx.Estouro.SALTO).timeout
	if not is_inside_tree() or not is_instance_valid(dono):
		return
	perto = perto.filter(func(o): return is_instance_valid(o) and not o.dead)
	for o in perto:
		if forca > 0.0:
			o.take_damage(Rules.roll(forca, float(o.info.def)), sm if is_instance_valid(sm) else dono)
	contaminar(dono, sm if is_instance_valid(sm) else null, perto)


# ------------------------------------------------------------ o que os outros jogadores veem
## ec: 0 um crânio arremessado, 1 criaturas envenenadas, 2 um envenenado que estourou.
static func mostrar(pai: Node, quem: Node2D, e: Dictionary, rede) -> void:
	var tis: Array = e.tis.slice(0, 12) if e.get("tis") is Array else []
	var onde := Vector2(float(e.get("ax", 0.0)), float(e.get("ay", 0.0)))
	match int(e.get("ec", 0)):
		1:
			for i in tis:
				var m = rede.monstro(int(i))
				if m != null and not m.dead:
					_so_ver(m)
		2:
			var lista := tis.map(func(i): return rede.monstro(int(i))).filter(func(m): return m != null and not m.dead)
			Fx.estouro(pai, onde, lista, RAIO)
		_:
			var mago: Node2D = null
			var dele = quem.get("_sm_puppets")
			for sm in dele if dele is Array else []:
				if is_instance_valid(sm) and sm.has_method("nova_cabeca") and (mago == null or sm.global_position.distance_to(onde) < mago.global_position.distance_to(onde)):
					mago = sm
			if mago != null:
				mago.perder_cabeca()
			var alto := clampf(float(e.get("du", 60.0)), 10.0, 200.0)
			Fx.cranio(pai, onde - Vector2(0, alto), alto, rede.monstro(int(e.get("ti", -1))), Vector2(float(e.get("gx", onde.x)), float(e.get("gy", onde.y))), 1.3,
				1.0, func(_o): if is_instance_valid(mago): mago.nova_cabeca())


## Vapores numa criatura envenenada por outro: somem quando ela morre, ou em 60 s se o aviso se perder.
static func _so_ver(m: Node2D) -> void:
	Fx.vapor(m, true)
	var v = m.get_meta("vapor")
	for i in 60:
		await m.get_tree().create_timer(1.0).timeout
		if not is_instance_valid(m):
			return
		if m.dead:
			break
	if is_instance_valid(v) and m.has_meta("vapor") and m.get_meta("vapor") == v and not (is_instance_valid(inst) and inst.doentes.has(m)):
		Fx.vapor(m, false)
