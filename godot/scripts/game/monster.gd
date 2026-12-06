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
	var now_dead := int(row[6]) == 1
	if now_dead and not dead:
		dead = true
		foe = null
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


func _dot(dps: float, dur: float, by: Node2D) -> void:
	_dot_dps = maxf(_dot_dps if _dot_t > 0.0 else 0.0, dps)
	_dot_t = dur
	_dot_by = by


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
		return
	var same := str(info.get("el", "")) == el
	var tag := ""
	match el:
		"fogo":
			if not same: _dot(power * 0.12, 3.0, by); tag = "Queimando"
		"lava":
			if not same: _dot(power * 0.12, 3.0, by); tag = "Queimando"
			if hard and not same: _stun_t = maxf(_stun_t, 1.2); tag = "Atordoado"
		"agua":
			if not same: tag = "Sem cura"
		"gelo":
			if not same: _slow_t = maxf(_slow_t, 5.0); tag = "Lento"
			if hard and not same: _stun_t = maxf(_stun_t, 1.5); tag = "Congelado"
		"vento":
			if info.get("dummy", false):
				return  # o boneco de treino nunca sai do lugar
			var away := global_position - (by.global_position if by != null and is_instance_valid(by) else global_position + Vector2(0, -1))
			_knock_v = away.normalized() * 260.0 * empurrao
			_knock_t = 0.3
			tag = "Afastado"
		"raio":
			if not same: _dot(power * 0.1, 3.0, by); tag = "Eletrizado"
			if hard and not same: _stun_t = maxf(_stun_t, 1.0); tag = "Paralisado"
		"terra":
			if hard: _stun_t = maxf(_stun_t, 1.5); tag = "Atordoado"
		"natureza":
			if not same: _dot(power * 0.08, 3.0, by)
			if hard: _root_t = maxf(_root_t, 3.0); tag = "Preso"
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
