extends RefCounted
## Treinamento na Vila do Cais Velho: uma lista de passos, conforme a classe, do primeiro passo a pé até o barco para a cidade.
## O andamento fica em player.cidade["vila"] = {"p": passo, "n": contagem, "b": medida do começo, "dado": já entregou o material}.
## Quem já jogava não tem essa chave e não é obrigado a nada. Sem class_name: quem usa faz load().

const FERR := ["machado", "picareta", "martelo", "kit_joalheiro", "pilao", "pena_tinta", "tesoura", "laco", "vara"]
const AULAS := ["aula_papel", "aula_escrita", "aula_uniao"]
const RUNA_DA := {"necromancer": "sangue", "arcanista": "fogo", "druida": "natureza"}
const GEMA_DA := {"necromancer": "rubi_sangue", "arcanista": "safira", "druida": "esmeralda"}
const PREMIO_OURO := 600

static var _dado := {}
static var _listas := {}


# ------------------------------------------------------------ lugares
static func dados() -> Dictionary:
	if _dado.is_empty():
		var v = CityData.tudo().get("vila", {})
		_dado = v if v is Dictionary and not v.is_empty() else {"_": 0}
	return _dado


static func existe() -> bool:
	return dados().has("area")


static func ponto(chave: String) -> Vector2:
	return CityData.v(dados().get(chave, [0, 0]))


static func _area(chave: String) -> Rect2:
	var a: Array = dados().get(chave, [0, 0, 0, 0])
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))


## Dentro da paliçada e nas hortas ninguém ataca nem é atacado.
static func seguro(gp: Vector2) -> bool:
	return existe() and (_area("area").has_point(gp) or _area("fazendas").has_point(gp))


static func sem_mato(gp: Vector2) -> bool:
	return existe() and (_area("area").grow(1.0).has_point(gp) or _area("fazendas").has_point(gp))


# ------------------------------------------------------------ andamento
static func ativa(p) -> bool:
	return p != null and p.cidade is Dictionary and p.cidade.get("vila") is Dictionary and existe()


static func _e(p) -> Dictionary:
	return p.cidade["vila"]


static func n_passo(p) -> int:
	return clampi(int(_e(p).get("p", 0)), 0, passos(p).size() - 1)


static func passo(p) -> Dictionary:
	return passos(p)[n_passo(p)]


static func eh(p, id: String) -> bool:
	return ativa(p) and str(passo(p).id) == id


static func tecla(p, id: String) -> String:
	return str(p.Teclas.da(id))


## Os passos desta classe. {x} no texto vira a tecla da ação x; "quem" é o começo do nome de quem procurar; "bicho" e "lugar", o destino da seta.
static func passos(p) -> Array:
	var voc := str(p.vocacao) if RUNA_DA.has(str(p.vocacao)) else "arcanista"
	if _listas.has(voc):
		return _listas[voc]
	var l: Array = [
		{"id": "andar", "t": "Dê uma volta", "f": "Ande com {cima} {esquerda} {baixo} {direita}, ou clique no chão para ir até lá.", "quer": 8},
		{"id": "zoom", "t": "Olhe de longe", "f": "Gire a roda do mouse para aproximar e afastar a câmera.", "quer": 1},
		{"id": "tome", "t": "Fale com o Mestre Tomé", "f": "Ele está na praça, ao lado do poço. Clique nele para conversar.", "quem": "Mestre Tomé", "quer": 1},
		{"id": "arma", "t": "Vista a sua arma", "f": "Aperte {bolsa} para abrir a bolsa e dê dois cliques na arma.", "quer": 1},
		{"id": "mapa", "t": "Abra o mapa", "f": "Aperte {mapa}. O mapa vai se revelando por onde você passa. Aperte de novo para fechar.", "quer": 1},
		{"id": "ficha", "t": "Veja a sua ficha", "f": "Aperte {ficha}: lá estão a vida, a mana, os atributos e os ofícios.", "quer": 1},
		{"id": "menu", "t": "Conheça o menu", "f": "Aperte Esc (ou o botão Menu). Ajustes, teclas, missões e amigos ficam lá.", "quer": 1},
		{"id": "boneco", "t": "Bata no boneco de treino", "f": "Clique no boneco de palha da praça, ou aperte {alvo}. O ataque básico sai sozinho.", "bicho": "boneco", "quer": 3},
		{"id": "magias", "t": "Lance magias", "f": "Com o boneco marcado, use as magias da barra: teclas 1, 2 e 3. Cada uma tem a sua recarga.", "bicho": "boneco", "quer": 3},
		{"id": "pocao", "t": "Beba uma poção", "f": "{vida} é a poção de vida e {mana} a de mana. Beba uma de cada; o Mestre Tomé paga.", "quer": 2, "pocoes": 5},
		{"id": "comer", "t": "Coma alguma coisa", "f": "Clique no pão, no canto da tela. De barriga cheia, a vida e a mana voltam em dobro.", "quer": 1, "da": {"pao": 3}},
		{"id": "esquiva", "t": "Esquive", "f": "Aperte {esquivar} andando para dar um salto. É assim que se escapa dos golpes fortes.", "quer": 1},
		{"id": "ratos", "t": "Limpe o caminho da mina", "f": "Saia pelo portão oeste e derrote 5 ratos. O que cair vai para a bolsa.", "bicho": "rato", "quer": 5},
		{"id": "sabio", "t": "Conheça o Grande Sábio", "f": "Ele luta e cuida de você sozinho. Aperte {pausa} para ligar; apertando de novo, ele para. Vale a qualquer hora.", "quer": 1},
		{"id": "ferr", "t": "Pegue as ferramentas", "f": "O Gonçalo, na ferraria da vila, tem tudo de que você precisa para os ofícios.", "quem": "Gonçalo", "quer": 1},
		{"id": "lenha", "t": "Corte lenha", "f": "Pelo portão norte se chega à mata. Clique num salgueiro e junte 3 toras.", "rocha": "salgueiro", "item": "tora_salgueiro", "quer": 3},
		{"id": "minerio", "t": "Minere cobre", "f": "As pedras alaranjadas ficam a oeste. Junte 6 minérios de cobre.", "rocha": "cobre", "item": "min_cobre", "quer": 6},
		{"id": "peixe", "t": "Pesque um lambari", "f": "Vá até o píer, a leste, e clique num cardume (a água borbulha).", "rocha": "cardume", "item": "peixe_lambari", "quer": 1},
		{"id": "assar", "t": "Asse o peixe", "f": "O Nilo, na peixaria, empresta o forno: fale com ele e toque em Assar.", "quem": "Nilo", "quer": 1, "da": {"peixe_lambari": 1}},
		{"id": "rede", "t": "Pegue uma aranha viva", "f": "No bosque a sudoeste, derrube uma aranha jovem e, antes que ela suma, aperte {rede} para jogar a rede.", "bicho": "aranha_jovem", "quer": 1},
		{"id": "teia", "t": "Visite o criadouro", "f": "Sua aranha já está no criadouro, ao sul da vila, tecendo teia. Clique na placa dele para ver.", "oficina": "criadouro", "quer": 1},
	]
	match voc:
		"necromancer":
			l += [
				{"id": "fundir", "t": "Funda o cobre", "f": "Na ferraria, clique na forja e transforme os minérios em 2 lingotes.", "oficina": "forja", "quer": 2, "da": {"min_cobre": 6}},
				{"id": "armadura", "t": "Forje a sua armadura", "f": "O Gonçalo deu o resto do metal. Clique na bigorna e faça as 6 peças do primeiro conjunto (há o botão Forjar tudo).", "oficina": "bigorna", "quer": 6, "da": {"lingote_cobre": 20, "pano_rasgado": 12}},
				{"id": "capa", "t": "Corte a capa", "f": "Leve o tecido à Isaura, na tecelagem, e faça a capa na mesa de corte.", "oficina": "corte", "quer": 1, "da": {"tecido_1": 2}},
				{"id": "corpo", "t": "Faça o corpo da varinha", "f": "Varinha de Necromancer é de metal: volte à bigorna e forje o corpo dela.", "oficina": "bigorna", "quer": 1, "da": {"lingote_cobre": 3}}]
		"druida":
			l += [
				{"id": "curtir", "t": "Curta o couro", "f": "Pele de bicho vira couro no curtume, na tecelagem da Isaura. Faça 2 couros.", "oficina": "curtume", "quer": 2, "da": {"pelecrua_1": 4}},
				{"id": "armadura", "t": "Corte a sua roupa", "f": "Na mesa de corte, faça as 7 peças de couro do primeiro conjunto.", "oficina": "corte", "quer": 7, "da": {"curtido_1": 15}},
				{"id": "corpo", "t": "Serre o corpo do cajado", "f": "Leve 3 toras de salgueiro à serraria do Zeca e faça o corpo.", "oficina": "marcenaria", "quer": 1, "da": {"tora_salgueiro": 3}}]
		_:
			l += [
				{"id": "tecer", "t": "Teça o pano", "f": "Teia de aranha vira tecido no tear da Isaura. Faça 2 tecidos.", "oficina": "tear", "quer": 2, "da": {"teia_1": 4}},
				{"id": "armadura", "t": "Corte a sua roupa", "f": "Na mesa de corte, faça as 7 peças de tecido do primeiro conjunto.", "oficina": "corte", "quer": 7, "da": {"tecido_1": 15}},
				{"id": "corpo", "t": "Serre o corpo da varinha", "f": "Leve 3 toras de salgueiro à serraria do Zeca e faça o corpo.", "oficina": "marcenaria", "quer": 1, "da": {"tora_salgueiro": 3}}]
	l += [
		{"id": "foco", "t": "Lapide a pedra", "f": "Toda varinha precisa de uma joia. Na bancada da Âmbar, faça o foco com uma gema.", "oficina": "joalheria", "quer": 1, "da": {"lingote_cobre": 1, "gema_" + GEMA_DA[voc]: 1}},
		{"id": "junta", "t": "Junte a pedra ao corpo", "f": "Na mesa de junção da Dora, na escola, una o corpo e o foco: sai a sua varinha.", "oficina": "uniao", "quer": 1},
		{"id": "planta", "t": "Plante papiro", "f": "Papel vem do papiro. Na plantação, ao sul da vila, plante 4 sementes.", "oficina": "plantacao", "quer": 4, "da": {"semente_1": 4}},
		{"id": "papel", "t": "Faça papel", "f": "O papiro leva meia hora para crescer: a Dora trocou por fibra pronta. Na prensa da escola, faça 8 folhas.", "oficina": "livraria", "quer": 8, "da": {"fibra_1": 16}},
		{"id": "livro", "t": "Monte o livro", "f": "Oito folhas e um couro para a capa: monte o seu primeiro livro na mesma bancada.", "oficina": "livraria", "quer": 1, "da": {"curtido_1": 1}},
		{"id": "joias", "t": "Faça um anel e um amuleto", "f": "De volta à Âmbar: 2 lingotes e uma gema fazem um anel; mais 2 e outra gema, um amuleto.", "oficina": "joalheria", "quer": 2, "da": {"lingote_cobre": 4, "gema_" + GEMA_DA[voc]: 2}},
		{"id": "runa", "t": "Grave uma runa", "f": "Runas dão força de um elemento à peça. Volte à bancada onde fez a roupa, escolha uma peça e toque em Gravar.", "oficina": "bigorna" if voc == "necromancer" else "corte", "quer": 1, "da": {"runa_%s_1_0" % RUNA_DA[voc]: 1}},
		{"id": "vestir", "t": "Vista tudo", "f": "Abra a bolsa ({bolsa}) e vista as 9 peças que você fez. O anel e o amuleto servem a partir do nível 10.", "quer": 9},
		{"id": "ataque", "t": "Defenda a vila!", "f": "O sino tocou: bandidos na estrada do norte! Derrote 6 deles com os vigias.", "bicho": "bandido_novato", "lugar": "ataque", "quer": 6},
		{"id": "fim", "t": "Conte ao Mestre Tomé", "f": "A vila está salva. Ele espera você na praça.", "quem": "Mestre Tomé", "quer": 1},
		{"id": "barco", "t": "Embarque para a cidade", "f": "O Raul, no píer, leva você. Na cidade, procure a Lira, no templo, e depois a Elyra, na guilda.", "quem": "Raul", "quer": 1},
	]
	_listas[voc] = l
	return l


static func total(p) -> int:
	return passos(p).size()


## O texto do passo com as teclas do jogador no lugar.
static func frase(p, s: Dictionary) -> String:
	var t := str(s.f)
	for x: Array in p.Teclas.ACOES:
		if t.contains("{%s}" % x[0]):
			t = t.replace("{%s}" % x[0], tecla(p, x[0]))
	return t


static func contagem(p) -> int:
	return mini(int(_e(p).get("n", 0)), int(passo(p).quer))


## Linha do quadro de missões.
static func texto(p) -> String:
	var s := passo(p)
	var conta := " (%d/%d)" % [contagem(p), int(s.quer)] if int(s.quer) > 1 and str(s.id) != "andar" else ""
	return "Treinamento %d/%d · %s%s" % [n_passo(p) + 1, total(p), s.t, conta]


# ------------------------------------------------------------ o que acontece
## Entrega o material do passo (uma vez).
static func comecar(p) -> void:
	var e := _e(p)
	if bool(e.get("dado", false)):
		return
	var s := passo(p)
	e["dado"] = true
	e["n"] = 0
	for id: String in s.get("da", {}):
		p.add_loot(id, int(s.da[id]))
	if s.has("pocoes"):
		p.hp_pot += int(s.pocoes)
		p.mp_pot += int(s.pocoes)
	p.save()


## Algo aconteceu no jogo: conta para o passo certo.
static func evento(p, id: String, n := 1) -> void:
	if not eh(p, id) or n <= 0:
		return
	_e(p)["n"] = int(_e(p).get("n", 0)) + n


## Gastou ou perdeu o material do passo? O Mestre Tomé repõe o que falta, até três vezes por passo.
static func _repor(p) -> void:
	var s := passo(p)
	var e := _e(p)
	if not s.has("da") or int(e.get("re", 0)) >= 3:
		return
	var deu := false
	for id: String in s.da:
		var falta: int = int(s.da[id]) - p.Posses.quantos(p, id)
		if falta > 0:
			p.add_loot(id, falta)
			deu = true
	if deu:
		e["re"] = int(e.get("re", 0)) + 1
		p.save()


## Falou com alguém da vila: o que cada um entrega.
static func conversou(p, nome: String) -> void:
	if not ativa(p):
		return
	if nome.begins_with("Mestre Tomé"):
		evento(p, "tome")
		_repor(p)
		if eh(p, "fim") and contagem(p) == 0:
			evento(p, "fim")
			p.gold += PREMIO_OURO
			p.hp_pot += 10
			p.mp_pot += 10
			CombatText.add(p.global_position + Vector2(0, -130), "+%d ouro e 20 poções" % PREMIO_OURO, Color(1, 0.85, 0.3), true)
			p.save()
	elif nome.begins_with("Gonçalo") and eh(p, "ferr"):
		dar_ferramentas(p)


static func matou(p, tipo: String) -> void:
	if not ativa(p):
		return
	match tipo:
		"rato": evento(p, "ratos")
		"bandido_novato": evento(p, "ataque")


## Entrou material na mochila: o que saiu de uma oficina conta para o passo dela.
static func material(p, id: String, n: int) -> void:
	if not ativa(p):
		return
	match str(passo(p).id):
		"fundir": n = n if id == "lingote_cobre" else 0
		"curtir": n = n if id == "curtido_1" else 0
		"tecer": n = n if id == "tecido_1" else 0
		"papel": n = n if id == "folha_1" else 0
		"corpo": n = n if id in ["varinha_cobre", "varinha_salgueiro"] else 0
		"foco": n = n if id == "foco_cobre" else 0
		"assar": n = n if id.begins_with("assado_") else 0
		_: return
	evento(p, str(passo(p).id), n)


## Leva o personagem (e as invocações) a outro ponto do mapa.
static func viajar(p, isl, g: Vector2) -> void:
	p.target = null
	p.foe = null
	p.velocity = Vector2.ZERO
	p.global_position = Iso.to_screen(g if isl.map.walkable_grid(g) else isl._free_tile(g))
	p.reset_physics_interpolation()
	if p.camera:
		p.camera.reset_smoothing()
	var i := 0
	for sm in p.summons.values():
		if is_instance_valid(sm) and not sm.dead:
			sm.global_position = p.global_position + Vector2(-40 + 80 * (i % 2), 14 + 14 * i)
			i += 1
	p.save()


## As peças do primeiro conjunto que saíram de uma oficina (levam número próprio): peça -> id.
static func _pecas_feitas(p) -> Dictionary:
	var fora := {}
	for lista in [p.bag, p.equipment.to_ids().values()]:
		for raw in lista:
			var s := str(raw)
			if s.begins_with("classe.1.") and s.contains("~"):
				fora[s.get_slice("~", 0).get_slice("#", 0).get_slice(".", 3)] = s
			elif s.begins_with("anel.1#j."):
				fora["anel"] = s
			elif s.begins_with("amu.1#j."):
				fora["amuleto"] = s
	return fora


## Mede, pelo estado do personagem, o passo de agora. Quem não se mede assim é contado por evento().
static func medir(p) -> void:
	var s := passo(p)
	var e := _e(p)
	var n := int(e.get("n", 0))
	match str(s.id):
		"arma":
			n = 1 if p.equipment.get_item(EquipSlot.Slot.MAIN_HAND) != null else 0
		"ferr":
			n = 1 if FERR.all(func(f): return p.ferramentas.has(f)) else 0
		"lenha", "minerio", "peixe":
			n = maxi(n, p.Posses.quantos(p, str(s.item)))
		"armadura", "capa", "junta", "livro", "joias":
			var f := _pecas_feitas(p)
			var quais: Array = {"capa": ["capa"], "junta": ["arma"], "livro": ["secundaria"], "joias": ["anel", "amuleto"]}.get(str(s.id),
				["cabeca", "peito", "ombros", "maos", "pernas", "pes"] + ([] if p.vocacao == "necromancer" else ["capa"]))
			n = maxi(n, quais.filter(func(k): return f.has(k)).size())
		"runa":
			var Runas = load("res://scripts/game/runas.gd")
			n = maxi(n, 1 if _pecas_feitas(p).values().any(func(i): return not Runas.runas_de(str(i)).is_empty()) else 0)
		"vestir":
			n = p.equipment.to_ids().values().filter(func(i): return str(i).begins_with("classe.1.")).size()
	e["n"] = n


## Passa ao próximo quando o de agora está cumprido. Devolve o passo concluído ({} = nenhum).
static func conferir(p) -> Dictionary:
	if not ativa(p):
		return {}
	comecar(p)
	medir(p)
	var s := passo(p)
	if int(_e(p).get("n", 0)) < int(s.quer):
		return {}
	if str(s.id) == "barco":
		return {}
	p.cidade["vila"] = {"p": n_passo(p) + 1}
	var nivel_antes: int = p.level
	p.gain_xp(maxi(8, int((Rules.xp_to_reach(p.level + 1) - Rules.xp_to_reach(p.level)) * 0.18)), 0, "Treinamento", 1, false)
	comecar(p)
	p.save()
	return s if p.level >= nivel_antes else {}


## Ferramentas e aulas: o Gonçalo entrega tudo.
static func dar_ferramentas(p) -> void:
	for f: String in FERR + AULAS + ["tut_ferr"]:
		if not p.ferramentas.has(f):
			p.ferramentas.append(f)
	p.save()


## Acabou (de barco ou pulando): o que a vila ensinou conta para a missão da cidade, e o personagem acorda no templo daqui em diante.
static func terminar(p, pulou := false) -> void:
	dar_ferramentas(p)
	if not p.ferramentas.has("tut_set"):
		p.ferramentas.append("tut_set")
	if pulou:
		for id in ItemDB.Classe.kit(1, p.vocacao):
			var it := ItemDB.get_item(id)
			if it != null and not p.bag.has(id):
				p.give_item(id)
			if it != null:
				p.try_equip(it)
	p.cidade.erase("vila")
	if not Settings.pausa.is_empty():
		p.alternar_automacao()
	p.save()


# ------------------------------------------------------------ para onde a seta aponta
static func alvo(p, arvore: SceneTree) -> Vector2:
	var s := passo(p)
	var eu: Vector2 = p.global_position
	var perto := func(grupo: String, serve: Callable) -> Vector2:
		var melhor := Vector2.INF
		for n in arvore.get_nodes_in_group(grupo):
			if serve.call(n) and (melhor == Vector2.INF or eu.distance_squared_to(n.global_position) < eu.distance_squared_to(melhor)):
				melhor = n.global_position
		return melhor
	if s.has("quem"):
		return perto.call("npcs", func(n): return str(n.display_name).begins_with(str(s.quem)))
	if s.has("bicho"):
		var l := Iso.to_screen(ponto("ataque")) if s.has("lugar") else eu
		var m: Vector2 = perto.call("monsters", func(n): return n.mtype == str(s.bicho) and not n.dead and na_ilha(Iso.to_grid(n.global_position)))
		return l if m == Vector2.INF and s.has("lugar") else m
	if s.has("oficina"):
		return perto.call("oficinas", func(n): return n.tipo == str(s.oficina) and na_ilha(Iso.to_grid(n.global_position)))
	if s.has("rocha"):
		var cardume: bool = str(s.rocha) == "cardume"
		return perto.call("cardumes" if cardume else "rochas", func(n): return na_ilha(Iso.to_grid(n.global_position)) and (cardume or str(n.metal.get("id", "")) == str(s.rocha)))
	return Vector2.INF


static func na_ilha(gp: Vector2) -> bool:
	return existe() and _area("area").grow(36.0).has_point(gp)
