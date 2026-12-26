## Parte 3 de 4 de monster.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/game/monster_p2.gd"

const _Aranhas := preload("res://scripts/game/aranhas.gd")
## Tempo que a aranha derrotada fica nocauteada, disponível para o Laço de Captura.
const NOCAUTE := 10.0


# ------------------------------------------------------------ habilidades dos monstros
func _skill(dist: float) -> bool:
	if silencio_t > 0.0:
		return false  # silenciado: não conjura
	var list: Array = info.get("habilidades", [])
	for i in list.size():
		if _scd.get(i, 0.0) > 0.0:
			continue
		var s: Dictionary = list[i]
		var ok := false
		match str(s.tipo):
			"salto":
				ok = dist >= 1.6 and dist <= float(s.get("alcance", 4.0))
			"onda":
				ok = dist <= float(s.get("raio", 2.0))
			"disparo":
				ok = dist <= float(s.get("alcance", 6.0)) and dist >= 1.0
			"dreno":
				ok = dist <= float(s.get("alcance", 4.0))
			"cura":
				ok = _hurt_ally() != null
			"uivo":
				ok = _buff_t <= 0.0
		# magia à distância precisa ver o alvo (não atravessa parede)
		if ok and str(s.tipo) in ["salto", "disparo", "dreno"] and is_instance_valid(foe) and not Rules.has_sight(global_position, foe.global_position):
			ok = false
		if not ok:
			continue
		_scd[i] = float(s.get("cd", 6.0))
		_do_skill(s)
		return true
	return false


## Estado vindo do anfitrião: [idx, x, y, direção, animação, vida %, morto].
## Este monstro está sendo conduzido pelo anfitrião? Sem notícia nova há 3 s (anfitrião parado
## ou monstro fora do que ele envia), ele age normalmente aqui, para o jogo nunca congelar.
func fantoche() -> bool:
	return NetSync.is_puppet() and Time.get_ticks_msec() - _rseen < 3000


## Cor do elemento enquanto o efeito dura, e o desenho do estado (gelo, raízes, chamas, faíscas).
func _tint(delta: float) -> void:
	if _sfx == null and (_st_t > 0.0 or _root_t > 0.0 or _stun_t > 0.0 or _dot_t > 0.0):
		_sfx = EstadoFx.new()
		_sfx.m = self
		add_child(_sfx)
	if _sfx != null and not _sfx.is_processing() and (_st_t > 0.0 or _root_t > 0.0 or _stun_t > 0.0 or _dot_t > 0.0):
		_sfx.set_process(true)
	if _st_t <= 0.0:
		return
	_st_t -= delta
	if hurt_t <= 0.0:
		var tk := 0.0
		if _st_t > 0.0:
			tk = 0.10  # o desenho do estado cobre o corpo; aqui só um tom de leve
		var tc := Color(0.55, 0.3, 0.22) if _st_el == "fogo" or _st_el == "lava" else _st_col
		visual.modulate = Color.WHITE.lerp(tc, tk)


## Puxão de uma magia (Singularidade): até quando, para onde e a quantos pixels por segundo.
var _puxa_t := 0.0
var _puxa_v := 0.0
var _puxa_para := Vector2.ZERO


func _tick_puxao(delta: float) -> void:
	_puxa_t -= delta
	var to := _puxa_para - global_position
	if to.length() > 8.0:
		var np := global_position + to.normalized() * _puxa_v * delta
		if not Actor.walkable.is_valid() or Actor.walkable.call(np):
			global_position = np


func _puppet(delta: float) -> void:
	if dead or _rpos == Vector2.ZERO:
		return
	# os estados que o jogador pôs aqui (raízes, gelo, silêncio…) também acabam no espelho
	_stun_t -= delta
	_slow_t -= delta
	_root_t -= delta
	if _root_t <= 0.0:
		preso_por_maos = false
	silencio_t -= delta
	lento_t -= delta
	caos_t -= delta
	fraco_t -= delta
	medo_t -= delta
	cego_t -= delta
	molhado_t -= delta
	for k in _cc_cd.keys():
		_cc_cd[k] = float(_cc_cd[k]) - delta
	if _dot_t > 0.0:
		_dot_t -= delta
		_dot_acc += delta
		if _dot_acc >= 0.5:
			_dot_acc = 0.0
			if Medidor.meu(_dot_by):
				Medidor.dano(maxi(1, int(round(_dot_dps * 0.5 * Rules.nivel_dano_causado(level, level_of(_dot_by))))), _dot_aliado)
	var to := _rpos - global_position
	if to.length() > 300.0:
		global_position = _rpos
	else:
		global_position += to * minf(1.0, delta * 10.0)
	if hurt_t > 0.0:
		hurt_t -= delta
		visual.modulate = Color(1, 0.45, 0.4).lerp(Color.WHITE, 1.0 - hurt_t / 0.25)
	_tint(delta)
	if drag != null:
		drag.espelho(self, delta)
	var spd := walk_speed * 1.5 if anim == "run" else (walk_speed if anim == "walk" else 0.0)
	visual.tick(delta, facing, anim, spd)


## De dentro de uma zona segura só dá para atingir os bonecos de treino (ninguém caça sem poder ser atingido).
func _protegido(by: Node2D) -> bool:
	return by != null and is_instance_valid(by) and not info.get("dummy", false) and Rules.is_safe(by.global_position)


func _dano_txt(n: int, tag: int) -> String:
	return "%d!" % n if tag > 0 else ("%d (resiste)" % n if tag < 0 else str(n))


func _dano_cor(tag: int) -> Color:
	return Color(1, 0.85, 0.2) if tag > 0 else (Color(0.62, 0.72, 0.85) if tag < 0 else Color(1, 0.35, 0.25))


## Morte orgânica dos grandes monstros de fogo: tremor da queda, o corpo esfria e escurece como
## brasa apagando, solta fagulhas e fumaça por toda a carcaça e, por fim, desmancha em cinzas
## afundando devagar no chão.
func _die_organic(tw: Tween) -> void:
	var sc := float(info.scale)
	var base := visual.position
	# fagulhas e fumaça saindo do corpo durante toda a queda
	var fx := DeathEmbers.new()
	fx.scale = Vector2.ONE * sc
	fx.z_index = 3
	add_child(fx)
	# tremor da queda (0,8 s) e depois o corpo esfria
	tw.tween_method(func(t: float):
		var k := 1.0 - t
		visual.position = base + Vector2(sin(t * 70.0), cos(t * 53.0)) * 3.5 * k * sc, 0.0, 1.0, 0.8)
	tw.tween_property(visual, "modulate", Color(0.62, 0.34, 0.26), 1.6)
	tw.tween_property(visual, "modulate", Color(0.34, 0.27, 0.25), 2.2)
	tw.tween_interval(2.6)
	tw.set_parallel(true)
	tw.tween_property(visual, "position", base + Vector2(0, 7.0 * sc), 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(visual, "scale", Vector2(1.0, 0.94) * sc, 3.0)
	tw.set_parallel(false)
	tw.tween_property(visual, "modulate", Color(0.14, 0.12, 0.12, 0.0), 2.4)
	tw.tween_callback(func():
		visible = false
		visual.position = base
		visual.scale = Vector2.ONE * sc
		fx.queue_free())


func _die_visual(nocaute := true) -> void:
	morreu_ms = Time.get_ticks_msec()
	nocaute_t = NOCAUTE if (nocaute and not boss and not reserva and _Aranhas.TIPOS.has(mtype) and body_path.ends_with(".json")) else 0.0
	if boss and not reserva:
		Golpes.queda(self)
	golpe_estado = {}
	visual.position.y = 0.0
	if drag != null:
		drag.cair(self)
	if _col:
		_col.set_deferred("disabled", true)
	if _death_tw != null and is_instance_valid(_death_tw) and _death_tw.is_valid():
		_death_tw.kill()
	var tw := create_tween()
	_death_tw = tw
	if body_path.ends_with(".json"):
		_death_t = 0.78
		if boss and str(info.get("el", "")) == "fogo":
			_die_organic(tw)
			return
		tw.tween_interval(NOCAUTE if nocaute_t > 0.0 else CORPO_S)
	tw.tween_property(visual, "modulate", Color(0.2, 0.2, 0.2, 0.0), 0.8)
	tw.tween_callback(func(): visible = false)


## Levada pelo Laço de Captura: some sem saque nem experiência de combate e renasce depois.
func capturado(da_rede := false) -> void:
	if dead and nocaute_t <= 0.0:
		return
	dead = true
	foe = null
	_respawn = randf_range(120.0, 180.0)
	nocaute_t = 0.0
	rede_t = 0.0
	_die_visual(false)
	if fantoche() and not da_rede:
		NetSync.inst.send({"t": "cap", "i": idx})


## A rede caiu em cima dela: fica presa por 15 segundos, acordada ou nocauteada. O aviso pela rede quem manda é a captura.
func enredar() -> void:
	if dead and nocaute_t <= 0.0:
		return
	rede_t = 15.0
	if not dead:
		_stun_t = maxf(_stun_t, 15.0)
		return
	nocaute_t = 15.0
	_respawn = maxf(_respawn, 20.0)
	if _death_tw != null and is_instance_valid(_death_tw) and _death_tw.is_valid():
		_death_tw.kill()
	_death_tw = create_tween()
	_death_tw.tween_interval(15.0)
	_death_tw.tween_property(visual, "modulate", Color(0.2, 0.2, 0.2, 0.0), 0.8)
	_death_tw.tween_callback(func(): visible = false)


## A aranha se soltou da rede: o controle acaba.
func escapou(da_rede := false) -> void:
	_stun_t = 0.0
	_root_t = 0.0
	rede_t = 0.0
	if fantoche() and not da_rede:
		NetSync.inst.send({"t": "solta", "i": idx})


func _die(by: Node2D) -> void:
	dead = true
	foe = null
	get_tree().call_group("prim_morte", "monstro_morreu", self)
	NecroEstados.morreu(self)
	if boss:
		BossPhases.reiniciar(self)
	_respawn = float(info.get("respawn", 30.0)) * randf_range(0.85, 1.25) if boss else randf_range(25.0, 40.0) * (2.0 if elite else 1.0)
	if respawn_fixo > 0.0:
		_respawn = respawn_fixo
	_respawn *= Ajustes.geral("respawn") * 2.0  # pedido: o dobro do tempo para renascer
	if gm_unico:
		get_tree().create_timer(4.0).timeout.connect(queue_free)
	_die_visual()
	if by != null and is_instance_valid(by) and by.has_method("gain_xp"):
		# quem matou (a invocação conta como o dono)
		var killer: Node2D = by
		if by.get("owner_p") != null and is_instance_valid(by.owner_p):
			killer = by.owner_p
		# só quem está no mesmo grupo (party) divide; sem grupo cada um fica com o que mata
		var grupo: Array = Grupo.dividem(killer, global_position, get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players"))
		var g: Array = info.gold
		var ouro := randi_range(int(g[0]), int(g[1]))
		# xp e ouro divididos por igual entre todos; o bônus de monstro mais forte é pelo nível de cada
		# um. As quedas vão para um de cada vez, em rodízio
		var parte_ouro := int(round(float(ouro) / float(grupo.size())))
		var sorteado: Node2D = Grupo.da_vez(grupo)
		for p in grupo:
			var parte := maxi(1, int(round(float(info.xp) * Rules.nivel_xp(level, level_of(p)) / float(grupo.size()))))
			if p == sorteado:  # a queda própria do monstro (editor) vale só para quem sorteou
				p.set("saque_fixo", saque_fixo)
				p.set("itens_fixo", itens_fixo)
			p.set("morto_idx", idx)        # o jogo do amigo acha por aqui as quedas deste monstro
			p.gain_xp(parte, parte_ouro, display_name, grupo.size(), p == sorteado)
			p.set("saque_fixo", null)
			p.set("itens_fixo", null)


func take_damage(n: int, by: Node2D, from_net := false, els: Array = []) -> void:
	if _protegido(by):
		return
	if dead:
		return
	if not from_net and by != null and is_instance_valid(by):
		n = NecroEstados.golpe(self, n, by, _dot_batendo)
		var mestre = by.get("owner_p") if not by is Player else (by if _dot_batendo and _dot_aliado else null)
		if mestre is Player and mestre.vocacao == "necromancer":
			n = maxi(1, int(round(n * mestre.Recargas.forca("aliados", mestre.level))))
	if has_meta("ruina"):
		n = Prim.ruina_golpe(self, n)
	if fraco_t > 0.0:
		n = int(n * 1.25)
	# fraqueza / resistência a elementos mágicos
	var em := Rules.elem_mult(info, els)
	if molhado_t > 0.0 and els.has("raio"):
		em *= RAIO_MOLHADO
	var tag := 0
	if em > 1.05:
		tag = 1
	elif em < 0.95:
		tag = -1
	if tag != 0:
		n = maxi(1, int(round(n * em)))
	# monstro muito acima do nível de quem bate recebe menos (a curva não premia caçar o que não se vence)
	if not from_net and by != null and is_instance_valid(by) and not info.get("dummy", false):
		var nv: float = Rules.nivel_dano_causado(level, level_of(by))
		if nv != 1.0:
			n = maxi(1, int(round(float(n) * nv)))
	# o número que aparece; o anfitrião não mede de novo o golpe que o convidado já contou
	if not from_net and n > 0 and Medidor.meu(by):
		Medidor.dano(n, by is Summon or (_dot_batendo and _dot_aliado))
	if not from_net and n > 0 and by is Player and int(by.sombrio.sangue) > 0:
		by.roubar_vida(n)
	# espelho: mostra o número na hora e manda o dano para quem hospeda
	if fantoche() and not from_net:
		hurt_t = 0.25
		CombatText.add(global_position + Vector2(0, -80 * float(info.scale)), _dano_txt(n, tag), _dano_cor(tag), false, "monstro")
		SpellArt.blood(get_parent(), global_position, float(n) * vida_mult / max_hp, str(info.get("sangue", "sangue")), 44.0 * float(info.scale))
		if not by is Npc:      # os guardas de quem hospeda já batem neste monstro
			NetSync.inst.send({"t": "dmg", "i": idx, "n": n})
		return
	hp -= n
	hurt_t = 0.25
	if drag != null:
		drag.acordar(self)
	CombatText.add(global_position + Vector2(0, -80 * float(info.scale)), _dano_txt(n, tag), _dano_cor(tag), false, "monstro")
	SpellArt.blood(get_parent(), global_position, float(n) * vida_mult / max_hp, str(info.get("sangue", "sangue")), 44.0 * float(info.scale))
	if foe == null and _valid_alvo(by):
		foe = by
		if (boss or drag != null) and by.is_in_group("summons"):      # a invocação bateu primeiro, mas o jogador está ali
			var j := _jogador_perto()
			if j != null and Rules.gdist(global_position, j.global_position) <= LARGA:
				foe = j
	if info.get("dummy", false):
		if not has_meta("gm_dps"):      # o do medidor do mestre desce, para dar a conta (tem 1 trilhão de vida)
			hp = max_hp  # imortal
		return
	if hp <= 0.0:
		_die(by)
		return
	if boss:
		BossPhases.atualizar(self)


## Conta os efeitos. Devolve true se o monstro não pode agir neste quadro (atordoado/afastado).
func _tick_status(delta: float) -> bool:
	molhado_t -= delta
	if _dot_t > 0.0:
		_dot_t -= delta
		_dot_acc += delta
		if _dot_acc >= 0.5:
			_dot_acc = 0.0
			_dot_batendo = true
			take_damage(maxi(1, int(round(_dot_dps * 0.5))), _dot_by if is_instance_valid(_dot_by) else null)
			_dot_batendo = false
			if dead:
				return true
	for k in _cc_cd.keys():
		_cc_cd[k] = float(_cc_cd[k]) - delta
	_slow_t -= delta
	_root_t -= delta
	if _root_t <= 0.0:
		preso_por_maos = false
	silencio_t -= delta
	lento_t -= delta
	caos_t -= delta
	fraco_t -= delta
	walk_speed = float(info.speed) * (0.5 if _slow_t > 0.0 else 1.0) * (lento_x if lento_t > 0.0 else 1.0)
	run_speed = _chase_speed(walk_speed)
	if _puxa_t > 0.0:
		_tick_puxao(delta)
	if _knock_t > 0.0:
		_knock_t -= delta
		var np := global_position + _knock_v * delta
		if not Actor.walkable.is_valid() or Actor.walkable.call(np):
			global_position = np
		return true
	if _stun_t > 0.0:
		_stun_t -= delta
		move(Vector2.ZERO, false, delta)
		return true
	return false


func _clear_status() -> void:
	_dot_t = 0.0
	_stun_t = 0.0
	_cc_cd.clear()
	_slow_t = 0.0
	_root_t = 0.0
	_knock_t = 0.0
	_st_t = 0.0
	molhado_t = 0.0
	medo_t = 0.0
	cego_t = 0.0
	preso_por_maos = false
	fraco_t = 0.0
	_puxa_t = 0.0
	silencio_t = 0.0
	lento_t = 0.0
	caos_t = 0.0


func _revive_visual() -> void:
	if has_meta("levantado"):  # corpo levantado pelo Necromancer: volta a ser um monstro comum
		remove_meta("levantado")
	if _death_tw != null and is_instance_valid(_death_tw) and _death_tw.is_valid():
		_death_tw.kill()
	_death_tw = null
	visible = true
	visual.modulate = Color.WHITE
	if _col:
		_col.set_deferred("disabled", false)
	if drag != null:
		drag.adormecer(self)


func _revive() -> void:
	nocaute_t = 0.0
	_clear_status()
	dead = false
	hp = max_hp
	global_position = home
	_revive_visual()
	if boss:
		BossPhases.reiniciar(self)


## Regra do dono do jogo (2026-12-25): quem ataca de longe se afasta de quem vem bater de perto. Corre um pouco, toma
## fôlego (é a chance de quem persegue) e volta a correr; atira sempre que pode. Não foge para longe de casa.
const ENCOSTOU := 2.7            # tiles: daqui para dentro alguém está tentando bater de perto
const FUGA := 2.2                # segundos correndo antes do fôlego
const FOLEGO := 1.1
const ARRANCO := 0.7             # no começo da corrida ele é mais rápido que quem persegue; depois, mais lento
var recuando := false
var _fuga_t := 0.0
var _folego_t := 0.0
var _fuga_v := 0.0              # velocidade da corrida: acompanha a de quem persegue
var _ameacas: Array = []


func _recuo(delta: float) -> Vector2:
	if float(info.range) <= 2.0 or drag != null or info.get("dummy", false):
		return Vector2.ZERO
	if _folego_t > 0.0:
		_folego_t -= delta
		recuando = false
		return Vector2.ZERO
	var ate := minf(float(info.range) * 0.75, 4.5) if recuando else ENCOSTOU
	var soma := Vector2.ZERO
	var rapido := 0.0
	for a in _ameacas:
		if is_instance_valid(a) and _valid_alvo(a):
			var dg := Rules.gdist(global_position, a.global_position)
			if dg < ate:
				soma += (global_position - a.global_position).normalized() / maxf(0.4, dg)
				rapido = maxf(rapido, float(a.run_speed) if a is Actor else 0.0)
	if soma == Vector2.ZERO:
		recuando = false
		_fuga_t = maxf(0.0, _fuga_t - delta)
		return Vector2.ZERO
	recuando = true
	_fuga_t += delta
	_fuga_v = minf(rapido * (0.6 if boss else (1.2 if _fuga_t < ARRANCO else 0.8)), 420.0)
	if _fuga_t > FUGA:
		_fuga_t = 0.0
		_folego_t = FOLEGO
		return Vector2.ZERO
	var casa := home - global_position
	var quer := soma.normalized() + casa.normalized() * clampf((Rules.gdist(global_position, home) - 5.0) / 5.0, 0.0, 1.3)
	quer = quer.normalized() if quer.length() > 0.15 else soma.orthogonal().normalized()
	for g: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
		var v := quer.rotated(g)
		if not walkable.is_valid() or walkable.call(global_position + v * 46.0):
			return v
	return Vector2.ZERO


func _physics_inner(delta: float) -> void:
	if medo_t > 0.0 and not dead and not fantoche():
		medo_t -= delta
		foe = null
		move(global_position - medo_de, true, delta)
		return
	rede_t = maxf(0.0, rede_t - delta)
	if dead and nocaute_t > 0.0:
		nocaute_t = maxf(0.0, nocaute_t - delta)
	if dead and _death_t > 0.0 and not reserva:
		# corpo em sprite: toca a queda até o último quadro (depois fica parado nele)
		_death_t -= delta
		visual.tick(delta, facing, "death", 0.0)
	if fantoche():
		_puppet(delta)
		return
	if dead:
		# ajudante não renasce sozinho: só quando o chefe chama de novo
		if reserva:
			return
		_respawn -= delta
		if _respawn <= 0.0:
			_revive()
		return
	if boss:
		BossPhases.tick(self, delta)
		Golpes.tick(self, delta)
	_scan -= delta
	# dormindo longe de todos: só confere de vez em quando se alguém chegou perto
	if _far and not info.get("dummy", false) and foe == null and hurt_t <= 0.0 and _dot_t <= 0.0 and _st_t <= 0.0 and not (drag != null and drag.voando()):
		if drag != null and drag.estado == "chao":
			drag.adormecer(self)
		if _scan > 0.0:
			return
		_scan = 0.6 + randf() * 0.3
		var p0 := _player()
		_far = p0 == null or Rules.gdist(global_position, p0.global_position) > 24.0
		if _far:
			return
	_atk_cd -= delta
	if hurt_t > 0.0:
		hurt_t -= delta
		visual.modulate = Color(1, 0.45, 0.4).lerp(Color.WHITE, 1.0 - hurt_t / 0.25)
	_tint(delta)
	if info.get("dummy", false):
		global_position = home  # nada empurra o boneco
	var preso := _tick_status(delta)
	if drag != null and drag.voando() and not dead:
		drag.voo(self, delta)  # no ar nada segura: a passada segue até o pouso
		return
	if preso:
		return
	for k in _scd:
		_scd[k] -= delta
	_buff_t -= delta
	if info.has("regen") and hp < max_hp:
		hp = minf(max_hp, hp + max_hp * float(info.regen) * delta / vida_mult)
	if _busy > 0.0:
		_busy -= delta
		visual.tick(delta, facing, anim, 0.0)
		return
	if cego_t > 0.0:
		cego_t -= delta
		foe = null
		_cego_muda -= delta
		if _cego_muda <= 0.0:
			_cego_muda = randf_range(0.6, 1.4)
			_cego_vai = Vector2.ZERO if randf() < 0.3 else Vector2.from_angle(randf() * TAU)
		move(_cego_vai if _root_t <= 0.0 else Vector2.ZERO, false, delta)
		return
	var provocado := Time.get_ticks_msec() < provocado_ate and is_instance_valid(provocado_por) and _valid_alvo(provocado_por)
	if provocado:
		foe = provocado_por
	if foe != null:
		var solta := maxf(12.0, float(info.aggro) * 1.3 + 3.0)
		if is_instance_valid(foe) and foe.is_in_group("summons"):
			solta = maxf(solta, SEGUE_ISCA)
		if not _valid_alvo(foe) or Rules.gdist(global_position, foe.global_position) > solta:
			foe = null
	if _scan <= 0.0:
		_scan = 0.4
		var p := _player()
		_far = p == null or Rules.gdist(global_position, p.global_position) > 24.0
		if foe == null:
			var ver := float(info.aggro) * 1.3  # pedido: mira no jogador 30% mais longe
			if drag != null and drag.estado == "sono":
				ver = minf(ver, Dragao.ACORDA)  # dormindo, só nota quem chega perto
			if not info.get("dummy", false):
				foe = _quem_vejo(ver)
			elif _valid_alvo(p) and Rules.gdist(global_position, p.global_position) < ver:
				foe = p
		elif provocado:
			pass
		elif boss or drag != null:
			_mira_chefe(p)
		elif p != null and p != foe and not info.get("dummy", false):
			# sempre vira para quem estiver mais perto (jogador, amigo ou invocação)
			if Rules.gdist(global_position, p.global_position) + 0.25 < Rules.gdist(global_position, foe.global_position):
				foe = p
	if foe != null and float(info.range) > 2.0 and _scan > 0.39:
		_ameacas = _foes_near(global_position, 4.6)
	if drag != null and drag.descanso(self, delta):
		return
	if foe == null and _far and not info.get("dummy", false):
		return  # longe de todos: dorme (mapa grande, muitos monstros)
	var d := Vector2.ZERO
	var running := false
	if foe != null:
		var dist := Rules.gdist(global_position, foe.global_position)
		var reach := float(info.range) + 0.45
		if info.get("dummy", false):
			reach = 8.0
			if dist > 9.0:
				foe = null
				return
		if not info.get("dummy", false) and _root_t <= 0.0 and _skill(dist):
			pass
		elif _root_t > 0.0 and dist > reach:
			pass  # preso nas raízes: não anda, só ataca se alcançar
		elif dist <= reach and (float(info.range) <= 2.0 or Rules.has_sight(global_position, foe.global_position)):
			facing = Iso.dir_from_vector(foe.global_position - global_position)
			if _atk_cd <= 0.0:
				_atk_cd = (minf(float(info.aspd), 1.2) if _ilha else float(info.aspd)) * (BossPhases.mult_golpe(fase) if boss else 1.0)
				_attack()
			if float(info.range) > 2.0 and _action_time <= 0.0:
				d = _recuo(delta)
				running = d != Vector2.ZERO
				if d == Vector2.ZERO and dist < 1.8 and _folego_t <= 0.0:
					d = global_position - foe.global_position
		else:
			d = foe.global_position - global_position
			running = true
	else:
		_wander_t -= delta
		if Rules.gdist(global_position, home) > 8.0:
			d = home - global_position
		else:
			if _wander_t <= 0.0:
				_wander_t = randf_range(2.0, 5.0)
				_wander = Vector2.ZERO if randf() < 0.4 else home + Iso.to_screen(Vector2(randf_range(-3, 3), randf_range(-3, 3)))
			if _wander != Vector2.ZERO:
				var to := _wander - global_position
				if to.length() < 6.0:
					_wander = Vector2.ZERO
				else:
					d = to
	if _root_t > 0.0:
		d = Vector2.ZERO
	var ws := walk_speed
	var extra := BossPhases.mult_andar(fase) if boss and fase >= 2 else 1.0
	if _buff_t > 0.0:
		extra *= 1.3
	if extra != 1.0:
		walk_speed *= extra
		run_speed = _chase_speed(walk_speed)
	if recuando and running:
		run_speed = maxf(run_speed, _fuga_v)
	if caos_t > 0.0:
		if caos_modo == 1:
			d = Vector2.from_angle(randf() * TAU) * (d.length() + 1.0)  # distorção: anda sem rumo
		elif caos_modo == 2:
			d = -d  # direção invertida
	move(d, running, delta)
	walk_speed = ws
	run_speed = _chase_speed(ws)
	if foe != null and d == Vector2.ZERO:
		facing = Iso.dir_from_vector(foe.global_position - global_position)


## `move_and_slide` anda sempre um passo de física. Quando o monstro pensa de 2 em 2 ou de 3 em 3,
## `delta` traz o tempo somado: a velocidade é multiplicada só durante o movimento, senão ele
## andaria na metade ou num terço do ritmo.
func _deslizar(delta: float) -> void:
	var k := maxf(1.0, delta / get_physics_process_delta_time())
	velocity *= k
	super._deslizar(delta)
	velocity /= k


func _physics_process(delta: float) -> void:
	var t0 := Prof.t()
	# fora da tela só vale pensar de 3 em 3 quadros (com o tempo somado): lutas grandes e os que
	# passeiam sem alvo pesam menos (a vila tem dezenas deles em volta da tela)
	var tela: Rect2 = CharacterVisual.view_rect
	if tela.size.x > 0.0 and not dead and not boss and not tela.grow(240.0).has_point(global_position):
		_ciclo += 1
		_pulado += delta
		if _ciclo % 3 != 0:
			Prof.add("monstros", t0)
			return
		delta = _pulado
		_pulado = 0.0
	_physics_inner(delta)
	Prof.add("monstros", t0)
