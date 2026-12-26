## Parte 6 de 7 de player.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/character/player_p5.gd"

const Viagem := preload("res://scripts/world/viagem.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const Runas := preload("res://scripts/game/runas.gd")
const Couro := preload("res://scripts/game/couro.gd")
const Almas := preload("res://scripts/game/almas.gd")


## Queda própria do monstro que acabou de morrer (monstro posto no editor); null = a do tipo.
var saque_fixo = null
var itens_fixo = null


func _roll_drop(src: String) -> void:
	var lk := Monster.lookup(src)
	if lk.is_empty() or lk.t == "boneco":
		return
	var mt: Dictionary = Monster.TYPES[lk.t]
	var el: bool = lk.elite
	var comida: Array = Comida.queda(str(lk.t), str(mt.get("body", "humano")), el) if not mt.get("chefe", false) else []
	if not comida.is_empty() and randf() < float(comida[1]):
		add_loot(str(comida[0]))
	for pair in (saque_fixo if saque_fixo is Array else mt.get("saque", [])):
		if randf() < float(pair[1]) * (1.6 if el else 1.0):
			add_loot(str(pair[0]), 2 if el and randf() < 0.4 else 1)
	# itens extras definidos no editor: [id, chance]
	for par in (itens_fixo if itens_fixo is Array else mt.get("itens_caem", [])):
		if randf() < float(par[1]) and ItemDB.get_item(str(par[0])) != null:
			give_item(ItemVariants.sortear(str(par[0])))
	# no continente o mesmo bicho tem o nível da área
	var nm := maxi(int(mt.get("nivel", 1)), int(Rules.nivel_local.call(global_position)) if Rules.nivel_local.is_valid() else 0)
	var ordem := Series.ordem_para(nm, level)
	Joalheria.queda(self, nm, bool(mt.get("chefe", false)))
	Runas.queda(self, mt, nm, el)
	Couro.queda(self, mt, nm, el)
	# Equipamento só cai dos chefes (docs/producao.md, seção 13); comuns e elites dão materiais
	# (e fragmentos de runa, acima), que se transformam em equipamento nas profissões.
	if not mt.get("chefe", false):
		return
	_cair_serie(ordem, 0.40, true)  # peça do conjunto do nível dele: armadura, pano, cajado ou livro
	_cair_anel(ordem, 0.15)
	_cair_amuleto(ordem, 0.15)
	_cair_conjunto(0.20, true)      # peça de conjunto especial
	if str(mt.get("drop", "")) != "" and randf() < float(mt.get("drop_chance", 0.3)) * 0.5:
		var did := str(mt.drop)
		if bag.has(did):
			gold += 150
			_msg("Já tem %s: +150 ouro" % ItemDB.get_item(did).display_name)
		else:
			give_item(did, true)
			CombatText.add(global_position + Vector2(0, -170), "ITEM DE CHEFE!", Color(1, 0.4, 0.25), true)


## Fica com uma das recompensas oferecidas (uma só vez).
func escolher_premio(id: String) -> bool:
	if not premios.has(id) or ItemDB.get_item(id) == null:
		return false
	premios = []
	give_item(id, true)
	save()
	return true


func gain_xp(n: int, g: int, _src: String, dividido := 1, rolar := true) -> void:
	if rolar:
		_caindo = true
		_roll_drop(_src)  # no grupo o saque é sorteado: só um membro rola as quedas
		_caindo = false
	var ficha_m := Monster.lookup(_src)
	var morto := str(ficha_m.get("t", ""))
	if vocacao == "necromancer" and morto != "":
		Almas.matou(self, morto, maxi(int(Monster.TYPES[morto].get("nivel", 1)), int(Rules.nivel_local.call(global_position)) if Rules.nivel_local.is_valid() else 0), bool(ficha_m.get("elite", false)))
	_contar_chefe_mochila(morto)
	if morto != "":
		sabio_mortos[morto] = true
	if Viagem.chefe_de_passagem(morto) and not chefes_mortos.has(morto):
		chefes_mortos.append(morto)
		CombatText.add(global_position + Vector2(0, -160), "Novo teleporte liberado no portal da cidade!" if mago_real else "Caminho das ilhas vencido! Falta o título de %s" % titulo_primordial(), Color(0.6, 0.9, 1.0), true)
		save()
	Vila.matou(self, morto)
	# conta a morte para a tarefa da sacerdotisa
	if not task.is_empty() and str(task.get("kind", "matar")) == "matar" and int(task.count) < int(task.need) and Monster.lookup(_src).get("t", "") == str(task.type):
		task.count = int(task.count) + 1
		if Quests.completa(task, self):
			CombatText.add(global_position + Vector2(0, -140), "Missão concluída! Volte até Elyra", Color(1, 0.9, 0.5), true)
	n = int(round(n * CidadeViva.xp_monstros()))
	xp += n
	gold += g
	if n > 0:
		Registro.add("xp", "%s: +%d xp%s%s" % [_src, n, ", +%d ouro" % g if g > 0 else "", " (XP dividido entre %d jogadores)" % dividido if dividido > 1 else ""])
		CombatText.add(global_position + Vector2(0, -96), "+%d xp" % n, Color(1, 1, 1))
	elif g > 0:
		Registro.add("xp", "%s: +%d ouro (sem experiência)" % [_src, g])
	if g > 0:
		CombatText.add(global_position + Vector2(0, -110), "+%d ouro" % g, Color(1, 0.85, 0.3))
	var nl := Rules.level_for(xp)
	if nl > level and not Rules.TESTE_NIVEL_100:
		var antes := level
		level = nl
		_anunciar_magias(antes, nl)
		_recalc()
		hp = max_hp
		mp = max_mp
		CombatText.add(global_position + Vector2(0, -126), "NÍVEL %d!" % level, Color(1, 0.82, 0.25), true)
		Registro.add("aviso", "Você chegou ao nível %d!" % level)
		SpellFx.level_up(get_parent(), global_position, Color(1, 0.78, 0.25))
		save()


# ------------------------------------------------------------ TEMPORÁRIO: comando de teste
## TODO remover depois dos testes (junto com a chamada em hud.gd): +50 de nível e +50 de nível mágico.
func explosao_de_ki() -> void:
	var novo := level + 50
	xp = maxi(xp, Rules.xp_to_reach(novo))
	level = Rules.level_for(xp)
	skills.magia = [magia() + 50, 0.0]
	_anunciar_magias(novo - 50, level)
	_recalc()
	hp = max_hp
	mp = max_mp
	CombatText.add(global_position + Vector2(0, -126), "EXPLOSÃO DE KI! Nível %d · Mágico %d" % [level, magia()], Color(1, 0.82, 0.25), true)
	Registro.add("aviso", "Explosão de ki: nível %d, nível mágico %d" % [level, magia()])
	SpellFx.level_up(get_parent(), global_position, Color(1, 0.78, 0.25))
	save()


## TEMPORÁRIO (testes): volta ao nível 1 e ao nível mágico 1.
func acabou_o_ki() -> void:
	xp = 0
	level = 1
	skills.magia = [1, 0.0]
	_recalc()
	hp = max_hp
	mp = max_mp
	CombatText.add(global_position + Vector2(0, -126), "O KI ACABOU! Nível 1 · Mágico 1", Color(0.7, 0.8, 1.0), true)
	Registro.add("aviso", "O ki acabou: nível 1, nível mágico 1")
	save()


## TEMPORÁRIO (testes): 50 de cada material de confecção no baú da casa (todos os "min_", "lingote_", "tecido_"...).
func explosao_de_materia() -> void:
	HouseStore.carregar()
	var tipos := 0
	for id in Loot.DATA:
		if Loot.eh_confeccao(str(id)):
			HouseStore.saque[str(id)] = int(HouseStore.saque.get(str(id), 0)) + 50
			tipos += 1
	HouseStore.salvar()
	CombatText.add(global_position + Vector2(0, -126), "EXPLOSÃO DE MATÉRIA! +50 de %d materiais no baú" % tipos, Color(0.6, 1.0, 0.7), true)
	Registro.add("aviso", "Explosão de matéria: +50 de cada um dos %d materiais de confecção no baú%s" % [tipos, "" if HouseStore.ilimitado() else " (compre uma casa para abrir o baú)"])
	SpellFx.level_up(get_parent(), global_position, Color(0.6, 1.0, 0.7))


## TEMPORÁRIO (testes): enche a fazenda de aranhas e as colmeias no nível máximo, e a plantação de papiro
## (pronto para colher). Respeita o limite de vagas e de canteiros do personagem.
func explosao_de_farm() -> void:
	var Aranhas := preload("res://scripts/game/aranhas.gd")
	var Livros := preload("res://scripts/game/livros.gd")
	var maxima: int = Aranhas.FAIXAS[Aranhas.FAIXAS.size() - 1]
	for lugar: int in Aranhas.lugares(self):
		var fz: Dictionary = Aranhas._fazenda(self, lugar)
		fz.colmeias = []
		for i in Aranhas.vagas_colmeia(self):
			fz.colmeias.append(maxima)
		fz.aranhas = []
		for i in Aranhas.vagas(self):
			fz.aranhas.append([Aranhas.FAIXAS[i % Aranhas.FAIXAS.size()], 0.0])
	for lugar: int in Livros.lugares(self):
		var pt: Dictionary = Livros._plantio(self, lugar)
		pt.canteiros = []
		for i in Livros.canteiros(self):
			var faixa: int = Aranhas.FAIXAS[i % Aranhas.FAIXAS.size()]
			pt.canteiros.append([faixa, Livros.tempo_crescer(faixa)])
	var f: Dictionary = Aranhas._fazenda(self)
	var pl_: Dictionary = Livros._plantio(self)
	CombatText.add(global_position + Vector2(0, -126), "EXPLOSÃO DE FARM! %d aranhas · %d colmeias · %d canteiros prontos" % [f.aranhas.size(), f.colmeias.size(), pl_.canteiros.size()], Color(1.0, 0.85, 0.4), true)
	Registro.add("aviso", "Explosão de farm: %d aranhas, %d colmeias nível máximo, %d canteiros de papiro prontos" % [f.aranhas.size(), f.colmeias.size(), pl_.canteiros.size()])
	SpellFx.level_up(get_parent(), global_position, Color(1.0, 0.85, 0.4))
	save()


## TEMPORÁRIO (testes): liga/desliga o craft instantâneo (sem tempo de trabalho, plantas prontas, teias na hora).
## Digitar o mesmo comando de novo volta tudo ao normal.
func explosao_instantanea() -> void:
	Rules.craft_instantaneo = not Rules.craft_instantaneo
	if Rules.craft_instantaneo:
		preload("res://scripts/game/livros.gd").atualizar(self)
		preload("res://scripts/game/aranhas.gd").produzir(self, 1.0)
		save()
	var txt := "CRAFT INSTANTÂNEO LIGADO" if Rules.craft_instantaneo else "Craft normal de volta"
	CombatText.add(global_position + Vector2(0, -126), txt, Color(1.0, 0.9, 0.4) if Rules.craft_instantaneo else Color(0.8, 0.85, 1.0), true)
	Registro.add("aviso", txt)


## Esquivando, imortal ou na cidade ninguém é empurrado.
func empurrar(v: Vector2, t := 0.3) -> void:
	if dead or travessia != null or _esq_imune > 0.0 or immortal_t > 0.0 or casulo_t > 0.0 or Rules.is_safe(global_position):
		return
	cancelar_retorno("Retorno interrompido pelo golpe")
	super.empurrar(v, t)
	_msg("empurrado", Color(1.0, 0.8, 0.55))


func apply_debuff(tipo: String, dur: float, power: float, src: String) -> void:
	if dead or travessia != null or Rules.is_safe(global_position) or immortal_t > 0.0 or casulo_t > 0.0 or not corvos.is_empty():
		return
	var cur: Array = debuffs.get(tipo, [0.0, 0.0])
	debuffs[tipo] = [maxf(cur[0], dur), maxf(cur[1], power), src]
	var t: Array = DEBUFF_TXT.get(tipo, [tipo, Color.WHITE])
	CombatText.add(global_position + Vector2(0, -104), t[0], t[1])


func _cair(src: String) -> void:
	dead = true
	hp = 0.0
	foe = null
	target = null
	velocity = Vector2.ZERO
	_esq_t = 0.0
	rev_alvo = null
	rev_prog = 0.0
	caido_t = CAIDO_TEMPO
	_caido_por = src
	anim = "death"
	visual.modulate = Color(0.85, 0.7, 0.7)
	CombatText.add(global_position + Vector2(0, -100), "Você caiu! Um aliado pode te reanimar", Color(1, 0.45, 0.35), true)


func _die(src: String) -> void:
	pacto_t = 0.0
	casulo_t = 0.0
	corvos = {}
	nbuf = {}
	cancelar_retorno()
	preload("res://scripts/world/necro_magias_fx.gd").escudo_estado(self, false, 0.0)      # morto não passa mais por _tick_states
	combo_t = 0.0
	if _tem_socorro():
		_cair(src)
	else:
		_morrer(src)


func _tick_debuffs(delta: float) -> void:
	for k in debuffs.keys():
		debuffs[k][0] -= delta
		if debuffs[k][0] <= 0.0:
			debuffs.erase(k)
	if debuffs.has("veneno"):
		_poison_acc += delta
		if _poison_acc >= 1.0:
			_poison_acc = 0.0
			var n := maxi(1, int(debuffs.veneno[1]))
			hp -= n
			anotar_dano(n)
			CombatText.add(global_position + Vector2(0, -88), str(n), Color(0.5, 0.95, 0.3))
			if hp <= 0.0:
				_die(str(debuffs.veneno[2]))
	var tint := Color.WHITE
	if debuffs.has("veneno"):
		tint = Color(0.88, 1.0, 0.84)
	elif debuffs.has("lento"):
		tint = Color(0.9, 0.94, 1.0)
	if dead:
		return
	if tint != Color.WHITE:
		visual.modulate = tint
	elif _tinted:
		visual.modulate = Color.WHITE
	_tinted = tint != Color.WHITE


## Escudo explosivo: fere quem estiver a até 2,5 quadrados.
func _explodir_escudo() -> void:
	var pw := shield_boom * 1.2
	shield_boom = 0.0
	_onda(shield_els.duplicate(), pw, 2.5, shield_prim)


## Escudo zerado: quebra em cacos com a cor do elemento.
func _break_shield() -> void:
	shield_mana = false
	shield_hp = 0.0
	shield_t = 0.0
	CombatText.add(global_position + Vector2(0, -110), "Escudo quebrou!", shield_col.lightened(0.3), true)
	if shield_prim:
		preload("res://scripts/world/guardiao_fx.gd").quebrar(self, visual, shield_els)
	elif not shield_els.has("morte"):      # Escudo de Osso: os crânios que sobraram estouram (necro_magias_fx.gd)
		SpellArt.shield_break(get_parent(), global_position, shield_col, shield_els)
	if shield_boom > 0.0:
		_explodir_escudo()
	shield_prim = false


func take_damage(n: int, src: String, nv_atk: int = -1) -> void:
	if dead or travessia != null or Rules.is_safe(global_position):
		return
	if pvp:
		feriu_t[src] = Time.get_ticks_msec()
	if casulo_t > 0.0:
		CombatText.add(global_position + Vector2(0, -112), "casulo", Color(0.95, 0.3, 0.3))
		if has_meta("casulo") and is_instance_valid(get_meta("casulo")):
			get_meta("casulo").golpe()
		return
	if _esq_imune > 0.0:
		CombatText.add(global_position + Vector2(0, -88), "esquivou!", Color(0.75, 0.9, 1.0))
		return
	if immortal_t > 0.0:
		CombatText.add(global_position + Vector2(0, -88), "imune", Color(1, 0.95, 0.6))
		return
	if src != "Boneco de Treino":
		var nv_mon := nv_atk if nv_atk > 0 else level
		n = Rules.mitigar(float(n), nv_mon, float(gear().get("defesa", 0)), int(skills.defesa[0]), buff_t > 0.0, Ajustes.classe(classe, "defesa"))
		var resiste := Runas.resistencia(self, src)  # runas na armadura e nas joias
		if resiste > 0.0:
			n = maxi(1, int(round(n * (1.0 - resiste))))
	cancelar_retorno("Retorno interrompido pelo golpe")
	if shield_mana and mp >= 1.0:
		n = int(round(Papeis.na_mana(self, float(n))))
		if n <= 0:
			return
	elif shield_hp > 0.0:
		# o escudo segura o golpe inteiro até acabar a proteção dele
		var ab := minf(shield_hp, float(n))
		shield_hp -= ab
		n -= int(round(ab))
		CombatText.add(global_position + Vector2(0, -78), "escudo -%d" % int(ab), shield_col)
		if shield_hp <= 0.5:
			_break_shield()
		if n <= 0:
			return
	n = Papeis.reparte(self, n)
	n = NecroEstados.repartir(self, NecroEstados.protege(self, n))
	hp -= n
	anotar_dano(n)
	SpellArt.blood(get_parent(), global_position, float(n) / max_hp)
	skill_gain("defesa", 1.0)
	CombatText.add(global_position + Vector2(0, -88), str(n), Color(1, 0.15, 0.1))
	visual.modulate = Color(1, 0.5, 0.45)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.25)
	if hp <= 0.0:
		_die(src)


## Liga e desliga o PvP. Depois de lutar é preciso esperar 30 segundos parado de briga.
func alternar_pvp() -> void:
	if pvp and pvp_t > 0.0:
		_msg("Você está em luta: espere %d s para desligar o PvP" % ceili(pvp_t), Color(1, 0.6, 0.4))
		return
	pvp = not pvp
	_msg("PvP ligado: quem também ligou pode atacar você" if pvp else "PvP desligado", Color(1, 0.45, 0.35) if pvp else Color(0.7, 0.95, 0.75))


func lutou_pvp() -> void:
	pvp_t = 30.0


## Golpe de outro jogador: `f` é a fração da minha vida (o jogo dele e o servidor já limitaram), `k` um controle curto.
func golpe_pvp(f: float, k: String, dur: float, de: String) -> void:
	if not pvp or dead or caido_t > 0.0 or Rules.is_safe(global_position) or casulo_t > 0.0 or _esq_imune > 0.0 or immortal_t > 0.0:
		return
	lutou_pvp()
	if k != "":
		apply_debuff(k, dur, 0.5, de)
	if f <= 0.0:
		return
	# a armadura ainda conta: a de quem defende muito segura até um terço
	var n := maxi(1, int(round(f * max_hp * (1.0 - minf(0.33, float(gear().get("defesa", 0)) / (float(gear().get("defesa", 0)) + 40.0 + 6.0 * level))))))
	cancelar_retorno("Retorno interrompido pelo golpe")
	# `f` é fração da vida, então a armadura e a vida do Necromancer entram aqui, valendo metade
	n = maxi(1, int(round(n / ((Papeis.PVP_ARMADURA if armadura != "" else 1.0) * (Papeis.PVP_ARMADURA if vocacao == "necromancer" else 1.0)))))
	if shield_mana and mp >= 1.0:
		n = int(round(Papeis.na_mana(self, float(n), Papeis.PVP_MANA)))
		if n <= 0:
			return
	elif shield_hp > 0.0:      # os escudos valem um terço contra jogadores
		var ab := minf(shield_hp, n * 3.0)
		shield_hp -= ab
		n -= int(ceil(ab / 3.0))
		CombatText.add(global_position + Vector2(0, -78), "escudo -%d" % int(ab), shield_col)
		if shield_hp <= 0.5:
			_break_shield()
		if n <= 0:
			return
	hp -= n
	SpellArt.blood(get_parent(), global_position, float(n) / max_hp)
	CombatText.add(global_position + Vector2(0, -88), str(n), Color(1, 0.15, 0.1))
	visual.modulate = Color(1, 0.5, 0.45)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.25)
	if hp <= 0.0:
		_sem_perda = true
		pvp_t = 0.0
		_die(de)


func _levantar(de: String) -> void:
	caido_t = 0.0
	dead = false
	hp = max_hp * 0.35
	anim = "idle"
	_action_time = 0.0
	_esq_imune = 2.0
	visual.modulate = Color.WHITE
	SpellFx.heal(get_parent(), global_position)
	CombatText.add(global_position + Vector2(0, -100), "Reanimado por %s" % de, Color(0.6, 1.0, 0.6), true)


## Desiste de esperar (ou o tempo acabou): morte normal.
func desistir() -> void:
	if caido_t <= 0.0:
		return
	caido_t = 0.0
	_morrer(_caido_por)


# ------------------------------------------------------------ esquiva
## Passo rápido na direção em que está andando (ou para onde olha), sem levar dano no começo.
func esquivar() -> void:
	if dead or esq_cd > 0.0 or casulo_t > 0.0 or not corvos.is_empty() or debuffs.has("preso") or debuffs.has("atordoado"):
		return
	cancelar_retorno("Retorno cancelado")
	Vila.evento(self, "esquiva")
	var d := _direcao_entrada()
	if d.length() < 0.2:
		d = velocity if velocity.length() > 1.0 else Iso.dir_vector(facing)
	_esq_dir = d.normalized()
	facing = Iso.dir_from_vector(_esq_dir)
	esq_cd = ESQ_RECARGA * (0.5 if conjunto("andarilho") else 1.0)
	if conjunto("andarilho"):
		var magia1 := Spells.get_spell("%s:1" % elem_a(), classe)
		_onda([elem_a()], spell_power(magia1) * 0.9, 2.2)
	_esq_t = ESQ_TEMPO
	_esq_imune = ESQ_IMUNE
	_esq_sombra = 0.0
	preparar_combo("esquiva")
	target = null
	_talk = null
	_action_time = 0.0


## Revoada de Corvos: vai de um ponto ao outro junto com o bando (o corpo está escondido por world/necro_magias2_fx.gd).
func _mover_corvos(delta: float) -> void:
	const Voo := preload("res://scripts/world/necro_magias2_fx.gd").Corvos
	if global_position.distance_to(corvos.get("em", global_position)) > 60.0:
		corvos = {}                    # foi teleportado no meio do voo: não volta para o caminho
		return
	corvos.t += delta
	velocity = Vector2.ZERO
	var q := clampf((corvos.t - Voo.SOME - 0.1) / Voo.VOO, 0.0, 1.0)
	global_position = (corvos.de as Vector2).lerp(corvos.ate, q * q * (3.0 - 2.0 * q))
	corvos["em"] = global_position
	_action_time = maxf(0.0, _action_time - delta)
	if _action_time <= 0.0:
		anim = "idle"
	visual.tick(delta, facing, anim, 0.0)
	if corvos.t >= Voo.CHEGA:
		corvos = {}


func _mover_esquiva(delta: float) -> void:
	_esq_t -= delta
	velocity = Iso.ground_velocity(_esq_dir, ESQ_VEL)
	if walkable.is_valid() and not walkable.call(global_position + velocity * delta * 2.0):
		if walkable.call(global_position + Vector2(velocity.x, 0) * delta * 2.0):
			velocity.y = 0.0
		elif walkable.call(global_position + Vector2(0, velocity.y) * delta * 2.0):
			velocity.x = 0.0
		else:
			velocity = Vector2.ZERO
	move_and_slide()
	anim = "run"
	visual.tick(delta, facing, anim, velocity.length())
	# rastro: vultos que somem
	_esq_sombra -= delta
	if _esq_sombra <= 0.0:
		_esq_sombra = 0.06
		SpellArt.dash_ghost(get_parent(), self)


func target_nearest() -> void:
	var list := []
	for m in get_tree().get_nodes_in_group("monsters"):
		if not m.dead and on_screen(m):
			var d := Rules.gdist(global_position, m.global_position)
			if d < 10.0:
				list.append([d, m])
	if list.is_empty():
		foe = null
		return
	list.sort_custom(func(a, b): return a[0] < b[0])
	foe = list[1][1] if list[0][1] == foe and list.size() > 1 else list[0][1]
	alvo_mao = foe
	_pers_pausa = 0.0


func escolher_variante(id: String, v: String) -> void:
	if v == "":
		variantes.erase(id)
	else:
		variantes[id] = v
	save()


# ------------------------------------------------------------ retorno
## Começa (ou cancela, se já estiver canalizando) a volta para o templo ou para casa.
func retornar(so_templo := false) -> void:
	if dead or travessia != null:
		return
	if ret_t > 0.0:
		cancelar_retorno("Retorno cancelado")
		return
	_ret_templo = so_templo
	if Rules.gdist(global_position, ponto_de_volta(so_templo)) < 4.0:
		_msg("Você já está no ponto de retorno")
		return
	ret_t = RET_TEMPO
	target = null
	_talk = null
	velocity = Vector2.ZERO
	_ret_portal = Travessia.abrir(get_parent(), Travessia.ao_lado(self), cor_classe())
	facing = Iso.dir_from_vector(_ret_portal.position - global_position)
	_msg("Voltando %s... fique parado" % ("para casa" if not so_templo and casa != "" and HouseStore.tem(casa) else "ao templo"), Color(0.75, 0.9, 1.0))


func npc_at(p: Vector2) -> Node2D:
	# baú de casa: só dá para tocar estando dentro dela
	for h in get_tree().get_nodes_in_group("casas"):
		var hq: Vector2 = h.global_position
		if h.jogador_dentro() and absf(p.x - hq.x) < 34.0 and p.y < hq.y + 18.0 and p.y > hq.y - 56.0:
			return h
	for n in get_tree().get_nodes_in_group("npcs"):
		var q: Vector2 = n.global_position
		if absf(p.x - q.x) < 22.0 and p.y < q.y + 12.0 and p.y > q.y - 90.0:
			return n
	return null


func _open_npc(n: Node2D) -> void:
	_talk = null
	target = null
	facing = Iso.dir_from_vector(n.global_position - global_position)
	if n is HouseChest:
		n.abrir(self)
		return
	if NpcDialog.inst:
		NpcDialog.inst.open(n, self)


func monster_at(p: Vector2) -> Node2D:
	var best: Node2D = null
	var bd := 1e9
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.dead:
			continue
		var s := float(m.info.scale)
		var mp2: Vector2 = m.global_position
		if absf(p.x - mp2.x) < 22.0 * s and p.y < mp2.y + 12.0 and p.y > mp2.y - 88.0 * s:
			var d := p.distance_to(mp2 + Vector2(0, -40 * s))
			if d < bd:
				bd = d
				best = m
	return best


func spell_lvl(id: String) -> int:
	return spell_up(id)


func bar_spell(i: int) -> Dictionary:
	if i < 0 or i >= bar.size():
		return {}
	return magia_variada(str(bar[i]))


## Casa da barra de uma tecla, ou -1. As teclas de cada casa são do jogador (game/teclas.gd).
static func casa_da_tecla(kc: int, alt := false, ctrl := false, shift := false) -> int:
	if kc == KEY_F2 and GameMaster.ativo():      # com o modo GM ligado, F2 abre o painel dele
		return -1
	return Teclas.casa(Teclas.codigo(kc, alt, ctrl, shift))


func set_bar(i: int, id: String) -> void:
	if i < 0 or i >= BARRA:
		return
	while bar.size() < BARRA:
		bar.append("")
	# a mesma magia não fica em duas casas: troca de lugar
	var j := bar.find(id)
	if j >= 0 and j != i:
		bar[j] = bar[i]
	bar[i] = id
	save()


func cast_slot(i: int, world_pos = null) -> void:
	if i >= 0 and i < bar.size():
		cast_spell(str(bar[i]), world_pos)


## Primeira casa da barra (botão grande do celular, botão direito).
func cast_at(world_pos = null) -> void:
	cast_slot(0, world_pos)


## Recebe a magia de Luz de um amigo.
func receive_ally(e: Dictionary) -> void:
	var de := str(e.get("de", "amigo"))
	if str(e.get("k", "")) == "rev":
		if caido_t > 0.0:
			_levantar(de)
		return
	if str(e.get("k", "")) == "renasc":
		var n := clampf(float(e.get("n", 0)), 0, 1.0e9)
		if caido_t > 0.0:
			_levantar(de)
			hp = max_hp * 0.5
			preload("res://scripts/world/primordial_luz_fx.gd").renascido(get_parent(), self)
		if dead:
			return
		debuffs.clear()
		immortal_t = maxf(immortal_t, 3.0)
		_heal(n, Color(1.0, 0.969, 0.8), false)
		SpellFx.heal(get_parent(), global_position)
		return
	if dead:
		return
	match str(e.get("k", "")):
		"bem", "limpa", "dor":
			Papeis.recebe(self, e)
		"heal":
			_heal(clampf(float(e.get("n", 0)), 0, 1.0e9), Color(0.4, 1, 0.5), false)
			preload("res://scripts/world/luz_fx.gd").cura(get_parent(), global_position, self)
		"hot":
			hot_t = maxf(hot_t, clampf(float(e.get("d", 0)), 0, 60))
			_msg("Bênção de %s" % de, Color(1, 0.95, 0.6))
		"buff":
			buff_t = maxf(buff_t, clampf(float(e.get("d", 0)), 0, 300))
			_msg("Aura de Bravura de %s" % de, Color(1, 0.95, 0.6))


func summon_died(sm: Summon) -> void:
	for k in summons.keys():
		if summons[k] == sm:
			summons.erase(k)
			summons_volta[k] = Time.get_ticks_msec() + int(VOLTA_INVOCACAO * 1000.0)
			if sm.has_meta("magia"):         # Arcanista e Druida: a espera aparece na própria casa da barra
				cds[sm.get_meta("magia")] = VOLTA_INVOCACAO
