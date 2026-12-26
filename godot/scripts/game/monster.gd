## Parte 4 de 4 de monster.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name Monster
extends "res://scripts/game/monster_p3.gd"


func apply_remote(row: Array) -> void:
	var q := int(row[7]) if row.size() > 7 else -1
	if q >= 0 and q == _rquadro:
		return  # a mesma mensagem repetida: o anfitrião não andou
	_rquadro = q
	_rseen = Time.get_ticks_msec()
	_rpos = Vector2(float(row[1]), float(row[2]))
	var f := str(row[3])
	if Iso.DIRS.has(f):
		facing = f
	anim = str(row[4])
	hp = max_hp * float(row[5]) / 100.0
	if boss:
		mira_rede = str(row[8]) if row.size() > 8 else ""
	var now_dead := int(row[6]) == 1
	if now_dead and not dead:
		dead = true
		foe = null
		if not reserva:
			# as magias que esperam uma morte por perto também valem para quem joga no mundo de outro
			get_tree().call_group("prim_morte", "monstro_morreu", self)
			NecroEstados.morreu(self)
		if reserva:
			reserva_ativa = false
			visible = false
			_death_t = 0.0
			if _col:
				_col.set_deferred("disabled", true)
		else:
			_die_visual()
	elif not now_dead and dead:
		dead = false
		global_position = _rpos
		if reserva:
			reserva_ativa = true
		_revive_visual()
	if boss:
		BossPhases.espelhar(self)


## O monstro está lutando com este jogador ou com as invocações dele? No mundo de um amigo quem sabe é o anfitrião (mira_rede).
func mira_em(p) -> bool:
	if p == null or not is_instance_valid(p):
		return false
	return mira_rede != "" and NetSync.inst != null and mira_rede == NetSync.inst.uid if fantoche() else jogador_alvo() == p


func _dot(dps: float, dur: float, by: Node2D) -> void:
	# quem queimou mais forte leva o dano no contador; um efeito fraco por cima só renova o tempo
	if _dot_t <= 0.0 or dps >= _dot_dps or not is_instance_valid(_dot_by):
		_dot_aliado = by is Summon
		_dot_by = by.owner_p if by is Summon else by
	_dot_dps = maxf(_dot_dps if _dot_t > 0.0 else 0.0, dps)
	_dot_t = dur


## Controle de grupo: cada tipo (atordoar, congelar, paralisar, prender, afastar) tem a sua própria recarga
## em cada monstro (padrão 10 s a contar do início), para os monstros não ficarem travados e os jogadores
## poderem se revezar em controles diferentes.
func cc_stun(dur: float, tipo := "atordoar") -> bool:
	if not _cc_pode(tipo):
		return false
	_stun_t = maxf(_stun_t, dur)
	return true


func cc_root(dur: float, tipo := "prender") -> bool:
	if not _cc_pode(tipo):
		return false
	_root_t = maxf(_root_t, dur)
	return true


func _cc_pode(tipo: String) -> bool:
	if info.get("dummy", false):
		return true
	if float(_cc_cd.get(tipo, 0.0)) > 0.0:
		return false
	_cc_cd[tipo] = maxf(Ajustes.geral("cc_recarga"), 0.0)
	return true


## Controle que uma magia põe no monstro sem passar pelos efeitos de elemento. No mundo de outro jogador (ou no do servidor)
## quem manda no monstro é o anfitrião: aqui o estado só aparece, e o pedido vai para lá. Devolve se pegou.
## dur em segundos; v e onde dependem do controle. O número é o máximo aceito pela rede.
const CONTROLES := {"atordoar": 4.0, "congelar": 5.0, "prender": 6.0, "segurar": 1.0, "puxar": 1.0, "calar": 1.0, "frear": 1.0, "caos": 1.6,
	"fraco": 13.0, "gelado": 6.0, "assustar": 3.0, "mover": 1.0, "largar": 1.0}
const CONTINUOS := ["segurar", "puxar", "calar", "frear"]      # renovados a cada quadro enquanto a magia dura


func impor(ef: String, dur: float, v := 0.0, onde := Vector2.ZERO, da_rede := false) -> bool:
	if dead:
		return false
	if fantoche() and not da_rede:
		NetSync.inst.controle(self, ef, dur, v, onde)
	match ef:
		"atordoar": return cc_stun(dur)
		"congelar": return cc_stun(dur, "congelar")
		"prender": return cc_root(dur)
		"segurar": _root_t = maxf(_root_t, dur)      # sem recarga: é o princípio da magia
		"puxar":
			_root_t = maxf(_root_t, dur)
			_puxa_t = dur
			_puxa_v = v
			_puxa_para = onde
		"calar":
			silencio_t = maxf(silencio_t, dur)
			_busy = 0.0
			_buff_t = 0.0
		"frear":
			lento_x = v
			lento_t = maxf(lento_t, dur)
		"caos":
			caos_modo = int(v)
			caos_t = dur
			if caos_modo == 0:
				silencio_t = maxf(silencio_t, dur)
				_busy = 0.0
		"fraco": fraco_t = maxf(fraco_t, dur)
		"gelado": _slow_t = maxf(_slow_t, dur)
		"assustar":
			medo_de = onde
			medo_t = dur
		"mover":
			global_position = onde
			_rpos = onde
			reset_physics_interpolation()
		"largar":
			_root_t = 0.0
			preso_por_maos = false
	return true


## Cegueira ("cego": perde o alvo e vaga), Prisão de Costelas ("costelas": preso no lugar), medo (foge de quem gritou) e "erguido" (preso no alto pela ponta do espinho), do Necromancer. Chefe não foge: só fica
## mais fraco aos golpes. No convidado, quem manda no monstro é o anfitrião.
func efeito_necro(ef: String, dur: float, by: Node2D, from_net := false) -> void:
	if dead:
		return
	if fantoche() and not from_net:
		NetSync.inst.send({"t": "fx", "i": idx, "el": ef, "p": dur})
		return
	if ef == "provocar":
		if is_instance_valid(by) and not info.get("dummy", false):
			provocado_por = by
			provocado_ate = Time.get_ticks_msec() + int(minf(dur, 12.0) * 1000.0)
	elif ef == "erguido":
		if not boss:
			cc_stun(dur, "erguido")
	elif ef == "costelas":
		preso_por_maos = cc_root(dur) or preso_por_maos      # as costelas já aparecem: não desenha as raízes
	elif boss or info.get("dummy", false):
		fraco_t = maxf(fraco_t, dur)
	elif ef == "cego":
		cego_t = maxf(cego_t, dur)
		foe = null
	elif is_instance_valid(by) and _cc_pode("medo"):
		medo_de = by.global_position
		medo_t = dur


## Dano por segundo de cada elemento, em fração da força de quem lançou.
const QUEIMA := {"fogo": 0.12, "lava": 0.12, "raio": 0.1, "natureza": 0.08}


## Efeito do elemento (docs/magias.md). hard = controle de grupo (atordoar, congelar, raízes).
## Criaturas do mesmo elemento: só atordoar, raízes (sem dano) e afastar funcionam.
## empurrao = quanto do afastamento do vento vale (as invocações empurram bem menos).
func apply_effect(el: String, power: float, by: Node2D, hard: bool, from_net := false, empurrao := 1.0) -> void:
	if dead or not Spellbook.ELEMENTS.has(el) or el == "luz":
		return
	if el == "agua":
		molhado_t = 5.0
	_st_col = Spellbook.ELEMENTS[el].cor
	_st_t = 3.0
	_st_el = el
	if fantoche() and not from_net:
		NetSync.inst.send({"t": "fx", "i": idx, "el": el, "p": power, "h": hard, "k": empurrao})
		# quem tira a vida aos poucos é o anfitrião; aqui só se conta, para o DPS de quem causou
		if QUEIMA.has(el) and str(info.get("el", "")) != el and Medidor.meu(by):
			_dot(power * QUEIMA[el], 3.0, by)
		return
	var same := str(info.get("el", "")) == el
	var tag := ""
	match el:
		"fogo":
			if not same: _dot(power * QUEIMA[el], 3.0, by); tag = "Queimando"
		"lava":
			if not same: _dot(power * QUEIMA[el], 3.0, by); tag = "Queimando"
			if hard and not same and cc_stun(1.2): tag = "Atordoado"
		"agua":
			if not same: tag = "Sem cura"
		"gelo":
			if not same: _slow_t = maxf(_slow_t, 5.0); tag = "Lento"
			if hard and not same and cc_stun(1.5, "congelar"): tag = "Congelado"
		"vento":
			if info.get("dummy", false):
				return  # o boneco de treino nunca sai do lugar
			if not _cc_pode("afastar"):
				return  # afastar também respeita a recarga de controle
			var away := global_position - (by.global_position if by != null and is_instance_valid(by) else global_position + Vector2(0, -1))
			_knock_v = away.normalized() * 260.0 * empurrao
			_knock_t = 0.3
			tag = "Afastado"
		"raio":
			if not same: _dot(power * QUEIMA[el], 3.0, by); tag = "Eletrizado"
			if hard and not same and cc_stun(1.0, "paralisar"): tag = "Paralisado"
		"terra":
			if hard and cc_stun(1.5): tag = "Atordoado"
		"natureza":
			if not same: _dot(power * QUEIMA[el], 3.0, by)
			if hard and cc_root(3.0): tag = "Preso"
	if tag != "" and (hard or el == "vento"):
		CombatText.add(global_position + Vector2(0, -100 * float(info.scale)), tag, _st_col)


## Estouro do círculo de aviso: fere quem ainda está dentro. O anfitrião calcula;
## no amigo o dano chega pelo mesmo caminho dos outros golpes.
func _atingir_aviso(at: Vector2, r: float, golpe: Dictionary = {}) -> void:
	if dead:
		return
	var sk := golpe if not golpe.is_empty() else {"tipo": "aviso"}
	for p in _foes_near(at, r):
		_hit(p, float(sk.get("poder", 1.2)), sk)
