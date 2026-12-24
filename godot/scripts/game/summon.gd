## Parte 2 de 2 de summon.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name Summon
extends "res://scripts/game/summon_p1.gd"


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


## Elementos que o golpe aplica no alvo (o morto-vivo não aplica nenhum).
func efeitos() -> Array:
	return els


## Golpes em sequência, como um monge: soco, chute, cabeçada (empurra), chute giratório (área),
## agarrar e morder (prende). Sempre com o efeito do elemento; de tempos em tempos fortalece o dono.
func _strike() -> void:
	_atk_cd = 0.7 if LOOK[els[0]].get("fast", false) else 0.9
	_combo += 1
	var pw := power()
	var tgt := foe
	var kind: String = ["Soco", "Chute", "Cabeçada", "Chute giratório", "Agarrar e morder"][_combo % 5]
	var afasta := _afasta_ok(tgt)
	if kind == "Cabeçada" and not afasta:
		kind = "Soco"  # no limite do alcance do dono não empurra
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
					for e in efeitos():
						if e != "vento" or afasta:
							m.apply_effect(e, pw, owner_p, false, false, EMPURRAO)
		"Cabeçada":
			tgt.take_damage(Rules.roll(pw * 1.2, float(tgt.info.def)), self, false, els)
			tgt.apply_effect("vento", pw, self, false, false, EMPURRAO)  # empurrão
		"Agarrar e morder":
			tgt.take_damage(Rules.roll(pw * 1.3, float(tgt.info.def)), self, false, els)
			tgt.apply_effect("terra", pw, owner_p, true)  # preso nas garras: atordoado
		_:
			tgt.take_damage(Rules.roll(pw, float(tgt.info.def)), self, false, els)
			for e in efeitos():
				if e != "vento" or afasta:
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
