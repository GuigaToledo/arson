extends ScrollContainer
## Ficha completa do personagem: todos os valores e porcentagens, de onde vêm, e o quanto
## mudaram na última troca de equipamento ou subida de nível.
## Sem class_name: quem usa faz preload.

const Series := preload("res://scripts/equipment/item_series.gd")
const NOMES := {"vida": "vida", "mana": "mana", "defesa": "defesa", "magia": "% magias", "ataque": "ataque", "velocidade": "% velocidade", "espacos": "espaços"}

var player: Player
var _lista: VBoxContainer
var _marca := ""
var _t := 0.0
## Valores antes da última mudança e os atuais (valem para todas as fichas abertas).
static var _antes := {}
static var _agora := {}
static var _dono := 0


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 2)
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_lista)


## Dano que sai de um golpe: sorteado entre 75% e 100% do poder (a defesa do alvo ainda desconta).
static func _faixa(p: float) -> String:
	return "%d a %d" % [maxi(1, int(round(p * 0.75))), maxi(1, int(round(p)))]


## Quanto o jogador perde com um golpe de força "n" (a mesma conta de take_damage, monstro do nível dele).
static func sofre(p: Player, n: int) -> int:
	return Rules.mitigar(float(n), p.level, float(p.gear().get("defesa", 0)), int(p.skills.defesa[0]), p.buff_t > 0.0, Ajustes.classe(p.classe, "defesa"))


static func _atributos(st: Dictionary) -> String:
	var partes := PackedStringArray()
	for k in st:
		var nome: String = NOMES.get(k, "% " + Rules.skill_name(str(k)))
		partes.append("+%d %s" % [int(st[k]), nome])
	return ", ".join(partes) if not partes.is_empty() else "sem atributos"


## [{s: seção, n: nome, v: texto, x: número comparável (ou null), d: explicação}]
static func dados(p: Player) -> Array:
	var L := []
	var por := func(secao: String, nome: String, valor: String, numero = null, explica := ""):
		L.append({"s": secao, "n": nome, "v": valor, "x": numero, "d": explica})
	var g := p.gear()
	var c := p.classe
	var cd := MageClass.info(c)
	# ---- personagem
	var xl := Rules.level_for(p.xp)
	var a := Rules.xp_to_reach(xl)
	var b := Rules.xp_to_reach(xl + 1)
	por.call("Personagem", "Classe", MageClass.display_name(p.vocacao))
	por.call("Personagem", "Nível", str(p.level), p.level)
	por.call("Personagem", "Experiência", "%d / %d (%.1f%%)" % [p.xp - a, b - a, 100.0 * float(p.xp - a) / maxf(1.0, float(b - a))], null, "faltam %d para o nível %d" % [b - p.xp, xl + 1])
	por.call("Personagem", "Ouro", p.Posses.texto_ouro(p))
	por.call("Personagem", "Mochila", "%d / %d espaços" % [p.usados(), p.espacos()], p.espacos())
	# ---- profissões
	var xp_min := int(p.prof.get("mineracao", 0))
	var Prof_ = load("res://scripts/game/profissoes.gd")
	por.call("Profissões", "Mineração", "nível %d" % Prof_.nivel(xp_min), Prof_.nivel(xp_min),
		"%.1f%% para o próximo%s" % [100.0 * Prof_.progresso(xp_min), "" if p.ferramentas.has("picareta") else " · compre uma picareta com o Borin"])
	var xp_fer := int(p.prof.get("ferraria", 0))
	por.call("Profissões", "Ferraria", "nível %d" % Prof_.nivel(xp_fer), Prof_.nivel(xp_fer),
		"%.1f%% para o próximo%s" % [100.0 * Prof_.progresso(xp_fer), "" if p.ferramentas.has("martelo") else " · compre um martelo com o Borin"])
	var xp_joia := int(p.prof.get("joalheria", 0))
	por.call("Profissões", "Joalheria", "nível %d" % Prof_.nivel(xp_joia), Prof_.nivel(xp_joia),
		"%.1f%% para o próximo%s" % [100.0 * Prof_.progresso(xp_joia), "" if p.ferramentas.has("kit_joalheiro") else " · compre o kit com o Borin"])
	for par in [["corte", "Corte de madeira"], ["marcenaria", "Marcenaria"], ["criacao", "Criação"], ["alfaiataria", "Alfaiataria"], ["cultivo", "Cultivo"], ["encadernacao", "Encadernação"], ["curtume", "Curtume"], ["pesca", "Pesca"], ["culinaria", "Culinária"]]:
		var xp_m := int(p.prof.get(par[0], 0))
		por.call("Profissões", par[1], "nível %d" % Prof_.nivel(xp_m), Prof_.nivel(xp_m), "%.1f%% para o próximo" % (100.0 * Prof_.progresso(xp_m)))
	# ---- vida e mana
	var eq_vida := float(g.get("vida", 0))
	var eq_mana := float(g.get("mana", 0))
	var vb: float = Ajustes.classe(c, "vida_base")
	var vn: float = Ajustes.classe(c, "vida_nivel") * (p.level - 1)
	por.call("Vida e mana", "Vida máxima", str(int(p.max_hp)), p.max_hp, "base %d + nível %d + equipamento %d%s%s" % [vb, vn, eq_vida, "; x2 do Necromancer" if p.vocacao == "necromancer" else "", "; x2 da armadura" if p.armadura != "" else ""])
	por.call("Vida e mana", "Vida recuperada", "%.1f por segundo" % Ajustes.classe(c, "vida_seg"), null, "3 vezes mais dentro da cidade")
	var mb: float = Ajustes.classe(c, "mana_base")
	var mn: float = Ajustes.classe(c, "mana_nivel") * (p.level - 1)
	por.call("Vida e mana", "Mana máxima", str(int(p.max_mp)), p.max_mp, "base %d + nível %d + equipamento %d; tudo x2" % [mb, mn, eq_mana])
	por.call("Vida e mana", "Mana recuperada", "%.1f por segundo" % Ajustes.classe(c, "mana_seg"))
	por.call("Vida e mana", "Armadura mágica", "vestida (vida x2)" if p.armadura != "" else "guardada", null, "dobra a vida máxima enquanto estiver vestida")
	por.call("Vida e mana", "Escudo de mana", "ligado" if p.shield_mana else "desligado", null, "segura todo o dano, 1 de mana por ponto, até a mana acabar")
	# ---- dano
	var ml := p.magia()
	var nec := Rules.skill_need("magia", ml)
	var mult: float = Ajustes.classe(c, "dano")
	var bravura := 1.25 if p.buff_t > 0.0 else 1.0
	por.call("Dano", "Nível mágico", str(ml), ml, "%.1f%% para o próximo; cada nível aumenta o dano" % (100.0 * float(p.skills.magia[1]) / maxf(1.0, float(nec))))
	por.call("Dano", "Bônus de magia", "+%d%%" % int(g.get("magia", 0)), float(g.get("magia", 0)), "equipamento e conjuntos; vale para todas as magias e curas")
	for e in Spellbook.elements_of(c) + ["luz"]:
		por.call("Dano", "Bônus de %s" % Spellbook.ELEMENTS[e].nome, "+%d%%" % int(g.get(e, 0)), float(g.get(e, 0)), "soma ao bônus de magia nas magias deste elemento")
	por.call("Dano", "Multiplicador da classe", "x%.2f" % mult, mult)
	por.call("Dano", "Aura de Bravura", "ativa (+25%)" if bravura > 1.0 else "inativa", null, "quando ativa: +25% de dano e 20% menos dano recebido")
	var mla := float(p.elem_level(p.elem_a()))
	var basico := (9.0 + 1.3 * mla + float(g.get("ataque", 0))) * mult * (1.0 + 0.02 * mla) * bravura
	por.call("Dano", "Golpe básico do cajado", _faixa(basico), basico, "usa o ataque do equipamento (+%d)" % int(g.get("ataque", 0)))
	# ---- magias da barra
	for casa in p.bar:
		var id := str(casa)
		var s := p.magia_variada(id)
		if s.is_empty() or not p.spell_unlocked(id):
			continue
		var tipo := str(s.type)
		var custo := "%d de mana, recarga %.1f s" % [int(s.mana), float(s.cd)]
		if Spells.is_attack(s):
			var f: float = p.spell_power(s) * Variantes.dano(p.variante_de(id))
			por.call("Magias da barra", str(s.nome), _faixa(f) + " de dano", f, custo + "; melhoria %d/5" % (p.spell_up(id) - 1))
		elif tipo == "heal" or tipo == "chainheal":
			var h: float = p.spell_power(s)
			por.call("Magias da barra", str(s.nome), "cura %d" % int(h), h, custo)
		elif tipo == "shield":
			por.call("Magias da barra", str(s.nome), "escudo", null, custo)
		else:
			por.call("Magias da barra", str(s.nome), "efeito", null, custo)
	# ---- defesa
	var dn := int(p.skills.defesa[0])
	var dnec := Rules.skill_need("defesa", dn)
	var def_eq := float(g.get("defesa", 0))
	por.call("Defesa", "Nível de Defesa", str(dn), dn, "%.1f%% para o próximo; sobe apanhando" % (100.0 * float(p.skills.defesa[1]) / maxf(1.0, float(dnec))))
	por.call("Defesa", "Defesa do equipamento", str(int(def_eq)), def_eq, "soma com o nível de Defesa; monstro mais forte enfrenta isso melhor")
	por.call("Defesa", "Multiplicador da classe", "x%.2f" % Ajustes.classe(c, "defesa"), Ajustes.classe(c, "defesa"))
	var golpe := int(round(Rules.zona_atk(float(p.level))))
	var perde := sofre(p, golpe)
	var red := 100.0 * (1.0 - float(perde) / maxf(1.0, float(golpe)))
	por.call("Defesa", "Redução contra o seu nível", "%.0f%%" % red, red, "uma parte do golpe sempre passa")
	por.call("Defesa", "Golpe de um monstro do seu nível", "%d vira %d" % [golpe, perde], -perde, "aguenta uns %d golpes desses (a barra cheia)" % ceili(p.max_hp / float(perde)))
	# ---- movimento
	var vel := float(g.get("velocidade", 0))
	por.call("Movimento", "Velocidade do equipamento", "+%d%%" % int(vel), vel)
	por.call("Movimento", "Andando / correndo", "%d / %d" % [int(p.walk_speed), int(p.run_speed)], p.run_speed)
	# ---- invocações
	for sm in p.summons.values():
		if is_instance_valid(sm) and not sm.dead:
			por.call("Invocação", str(sm.display_name), "vida %d / %d" % [int(sm.hp), int(sm.max_hp)], sm.max_hp, "força %d por golpe" % int(sm.power()))
	# ---- equipamento
	for slot in EquipSlot.all():
		var it := p.equipment.get_item(slot)
		if it != null:
			por.call("Equipamento vestido", EquipSlot.slot_name(slot), it.display_name, null, "nível %d: %s" % [it.level_req, _atributos(it.stats)])
		else:
			por.call("Equipamento vestido", EquipSlot.slot_name(slot), "vazio")
	for x in ItemDB.Classe.completos(p.equipment):
		por.call("Bônus de conjunto", "%s (%d peças)" % [ItemDB.Classe.ficha(x[0], x[1]).nome, x[2]], "+%d vida, +%d%% magias" % [ItemDB.Classe.bonus_vida(x[0], x[3]), ItemDB.Classe.bonus_magia(x[0], x[3])])
	for x in Series.completos(p.equipment):
		por.call("Bônus de conjunto", "%s (%d peças)" % [Series.MATERIAIS[x[0] - 1][0], x[2]], "+%d vida, +%d%% magias" % [Series.bonus_vida(x[0]), Series.bonus_magia(x[0])])
	for k in ItemSets.contar(p.equipment):
		var n := int(ItemSets.contar(p.equipment)[k])
		if n >= 2:
			por.call("Bônus de conjunto", "%s (%d peças)" % [ItemSets.dados(k).nome, n], _atributos(ItemSets.dados(k).dois), null, str(ItemSets.dados(k).quatro) if n >= ItemSets.COMPLETO else "")
	por.call("Total do equipamento", "Soma de tudo", "", null, _atributos(g))
	return L


## Guarda os valores de agora; se algum mudou, os anteriores viram a base da comparação.
static func registrar(p: Player) -> void:
	if p == null:
		return
	var novo := {}
	for r in dados(p):
		if r.x != null:
			novo["%s/%s" % [r.s, r.n]] = float(r.x)
	if _dono != p.get_instance_id():
		_dono = p.get_instance_id()
		_antes = novo.duplicate()
		_agora = novo
		return
	var mudou := false
	for k in novo:
		if _agora.has(k) and absf(float(_agora[k]) - float(novo[k])) > 0.05:
			mudou = true
	if mudou:
		_antes = _agora
	_agora = novo


## Quanto mudou uma linha desde a última mudança (0 = igual).
static func variacao(secao: String, nome: String) -> float:
	var k := "%s/%s" % [secao, nome]
	return float(_agora[k]) - float(_antes[k]) if _agora.has(k) and _antes.has(k) else 0.0


func _texto(t: String, tam: int, cor: Color, quebra := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", UiKit.fs(tam))
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	if quebra:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func atualizar() -> void:
	if player == null:
		return
	registrar(player)
	var lista := dados(player)
	var marca := str(lista) + str(_antes.hash())
	if marca == _marca:
		return
	_marca = marca
	for ch in _lista.get_children():
		_lista.remove_child(ch)
		ch.queue_free()
	_lista.add_child(_texto("Verde e vermelho mostram o que mudou na última troca de equipamento ou subida de nível.", 11, UiKit.DIM, true))
	var secao := ""
	for r in lista:
		if r.s != secao:
			secao = r.s
			var t := _texto(secao.to_upper(), 13, UiKit.AVISO)
			t.custom_minimum_size = Vector2(0, 24)
			t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			_lista.add_child(t)
			_lista.add_child(HSeparator.new())
		var linha := HBoxContainer.new()
		linha.mouse_filter = Control.MOUSE_FILTER_PASS
		linha.add_theme_constant_override("separation", 8)
		var nome := _texto(str(r.n), 13, UiKit.TEXTO, true)
		linha.add_child(nome)
		if r.x != null:
			var d := variacao(r.s, r.n)
			if absf(d) > 0.05:
				var txt := ("%+d" % int(round(d))) if absf(d) >= 1.0 else ("%+.2f" % d)
				linha.add_child(_texto("(%s)" % txt, 12, Color(0.45, 1.0, 0.5) if d > 0.0 else Color(1.0, 0.45, 0.4)))
		if r.v != "":
			linha.add_child(_texto(str(r.v), 13, Color(0.97, 0.95, 0.9)))
		var margem := MarginContainer.new()
		margem.add_theme_constant_override("margin_right", 14)
		margem.mouse_filter = Control.MOUSE_FILTER_PASS
		margem.add_child(linha)
		_lista.add_child(margem)
		if r.d != "":
			_lista.add_child(_texto(str(r.d), 11, UiKit.DIM, true))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		atualizar()
