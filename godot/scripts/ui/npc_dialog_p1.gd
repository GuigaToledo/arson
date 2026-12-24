## Parte 1 de 2 de npc_dialog.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends CanvasLayer

## Conversa com os NPCs da vila: lojas (scripts/game/lojas.gd), Lira (cura) e Elyra (missões).

const Lojas := preload("res://scripts/game/lojas.gd")
const Registro := preload("res://scripts/game/registro.gd")
const Aneis := preload("res://scripts/equipment/aneis.gd")
const Comida := preload("res://scripts/game/comida.gd")
const Amuletos := preload("res://scripts/equipment/amuletos.gd")
const GOLD := Color(0.92, 0.82, 0.6)
const DIM := Color(0.72, 0.66, 0.58)

## Preço fixo de alguns itens das lojas: [id, preço]. O resto sai de item_price().
const SHOP := [["varinha_aprendiz", 30], ["livro_feiticos", 40], ["chapeu_aprendiz", 40], ["sandalias", 20], ["manto_estudioso", 60], ["saia_linho", 30], ["colar_protecao", 150], ["turbante_mistico", 300], ["botas_ligeiras", 350], ["amuleto_mana", 400]]


static var inst: NpcDialog
var player: Player
var npc: Npc
var _box: PanelContainer
var _col: VBoxContainer


var _tab := "pocoes"
var _scroll: ScrollContainer


## Falas da Elyra, recepcionista da Guilda dos Aventureiros (na cidade murada).
const FALAS_ELFA := [
	"Vim das florestas do leste. A cidade é barulhenta, mas o balcão da guilda tem a melhor vista da praça.",
	"Essa adaga na perna? Presente da minha mãe. Nunca saio sem ela, nem pra tomar sorvete.",
	"Dizem que tem um dragão vermelho lá no norte, depois da caverna. Eu é que não vou lá sozinha.",
	"Os guardas dos portões falam muito, mas lutam bem. Já vi um derrubar um lobo com um soco.",
	"Elfos vivem muito tempo. Mesmo assim, eu acho que a vida é curta demais pra recusar um gelado.",
]
const SOBRE_GUILDA := "A Guilda dos Aventureiros reúne quem caça fora das muralhas: aqui você se registra, pega pedidos do quadro e recebe pelo que trouxe. Peça uma missão a mim e volte quando terminar."
const SERVICO_ELFA := "As missões da guilda vêm em pares: primeiro eu peço uma caçada, depois uma coleta dos itens que esses monstros soltam. Quanto mais forte você fica, mais perigosas elas ficam."
var _fala_elfa := -1


var _fala_morador := {}


## Há conversa aberta? (o HUD não usa os toques enquanto isso)
static var talking := false


## Esperando o "sim" para vender os equipamentos junto com o saque.
var _confirmando := false
## Item da venda avulsa esperando o segundo toque.
var _confirmar_item := ""
static func preco_pocao() -> int:
	return int(Ajustes.geral("preco_pocao"))


func _enter_tree() -> void:
	inst = self
	layer = 3


func _exit_tree() -> void:
	if inst == self:
		inst = null


func _style(bg: Color, border: Color) -> StyleBoxFlat:
	return UiKit.inner(bg, border, 8, 10)


func _w() -> float:
	return UiKit.center_rect(get_viewport().get_visible_rect().size, Vector2(600, 440)).size.x


func _lbl(t: String, size := 16, col := GOLD) -> Label:
	var l := UiKit.label(t, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(minf(480.0, _w() - 40.0), 0)
	return l


func _btn(t: String, cb: Callable) -> Button:
	var b := UiKit.button(t, cb, 14)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _conversar_elfa() -> void:
	_fala_elfa = (_fala_elfa + 1) % FALAS_ELFA.size()
	call("_render", FALAS_ELFA[_fala_elfa])


## Loja de quem está conversando ("" = não vende nada).
func _loja() -> String:
	if npc == null:
		return ""
	return str(npc.get_meta("loja", "mercador" if npc.role == "mercador" else ""))


func close() -> void:
	talking = false
	if _box:
		_box.queue_free()
		_box = null
	npc = null


func _row(btns: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for b in btns:
		h.add_child(b)
	return h


## O regente: promoção a Primordial (nível 250), que dobra a regeneração, abre as magias primordiais e as ilhas.
func _rei_page(nm: String) -> void:
	var titulo := player.titulo_primordial()
	if player.mago_real:
		_col.add_child(_lbl("%s %s, as magias primordiais respondem a você. Use-as com sabedoria." % [titulo, nm], 15))
	elif player.level >= Pilares.NIVEL_REI:
		_col.add_child(_lbl("%s, você venceu o continente e a Corte reconhece o seu poder. Aceita o título de %s?" % [nm, titulo], 15))
		_col.add_child(_btn("Aceitar o título de %s" % titulo, func():
			player.mago_real = true
			player.novas_na_barra(true)
			player.save()
			SpellFx.level_up(player.get_parent(), player.global_position, Color(0.8, 0.6, 1.0))
			Registro.add("aviso", "Você é agora %s: regeneração em dobro, magias primordiais e passagem para as Ilhas do Fim." % titulo)
			call("_render", "Levante-se, %s. A regeneração de vida e de mana dobra, a primeira magia primordial desperta e o portal da cidade passa a levar você às Ilhas do Fim." % titulo)))
	else:
		_col.add_child(_lbl("Volte quando for nível %d, %s: então a Corte pode lhe dar o título de %s, que abre o caminho das ilhas. (Você está no nível %d.)" % [Pilares.NIVEL_REI, nm, titulo, player.level], 15))
	if not npc.falas.is_empty():
		_col.add_child(_row([_btn("Conversar", Callable(self, "_conversar_morador"))]))


const Mineracao := preload("res://scripts/game/mineracao.gd")
const Ferraria := preload("res://scripts/game/ferraria.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const Aranhas := preload("res://scripts/game/aranhas.gd")
const Livros := preload("res://scripts/game/livros.gd")
const LIMITE_LOJA := 25  # conjunto 25 = nível 250


func _comprar_machado() -> void:
	if player.gold < 100:
		call("_render", "O machado custa 100 de ouro, e você tem %d." % player.gold)
		return
	player.gold -= 100
	player.ferramentas.append("machado")
	player.save()
	call("_render", "Bom machado. Há Salgueiros na Vila dos Slimes e na Floresta dos Goblins.")


func _comprar_ferramenta(id: String, preco: int, nome: String, aviso: String) -> void:
	if player.gold < preco:
		call("_render", "%s custa %d de ouro, e você tem %d." % [nome, preco, player.gold])
		return
	player.gold -= preco
	player.ferramentas.append(id)
	player.save()
	call("_render", aviso)


func _comprar_semente(faixa: int, quantas: int) -> void:
	var preco := (2 + faixa / 4) * quantas
	if player.gold < preco:
		call("_render", "Isso custa %d de ouro, e você tem %d." % [preco, player.gold])
		return
	if not player.add_loot("semente_%d" % faixa, quantas):
		call("_render", "Sua mochila está cheia.")
		return
	player.gold -= preco
	player.save()
	call("_render", "Boas sementes. Plante na plantação, ao sul da cidade.")


## Corvin vende sementes dos papiros que o jogador já sabe cultivar.
func _sementes() -> void:
	_col.add_child(_lbl("Sementes de papiro (a plantação fica ao sul da cidade)", 14, Color(1, 0.85, 0.35)))
	for faixa: int in Aranhas.FAIXAS:
		if Livros.cultivo(player) < faixa:
			continue
		var preco := 2 + faixa / 4
		_col.add_child(_row([_lbl("%s · %d de ouro" % [Livros.nome(faixa), preco], 13, DIM), _btn("×1", func(): _comprar_semente(faixa, 1)), _btn("×5", func(): _comprar_semente(faixa, 5))]))


func _comprar_tesoura() -> void:
	if player.gold < Aranhas.PRECO_TESOURA:
		call("_render", "A tesoura custa %d de ouro, e você tem %d." % [Aranhas.PRECO_TESOURA, player.gold])
		return
	player.gold -= Aranhas.PRECO_TESOURA
	player.ferramentas.append(Aranhas.TESOURA)
	player.save()
	call("_render", "Tesoura boa. O tear e a mesa de corte ficam na casa de Joana e Mara.")


## Corvin ensina o Laço de Captura.
func _licao_do_laco() -> void:
	if player.ferramentas.has(Aranhas.LACO):
		_col.add_child(_lbl("Laço de Captura: você já sabe. Atordoe, congele ou prenda a aranha e aperte C.", 13, DIM))
	elif player.level < Aranhas.NIVEL_LACO:
		_col.add_child(_lbl("Ensino o Laço de Captura a partir do nível %d." % Aranhas.NIVEL_LACO, 13, DIM))
	else:
		_col.add_child(_row([_btn("Aprender o Laço de Captura (de graça)", _aprender_laco)]))


func _aprender_laco() -> void:
	player.ferramentas.append(Aranhas.LACO)
	player.save()
	call("_render", "Atordoe a aranha, lance o laço e leve-a ao criadouro, a oeste da cidade. Para ela tecer, capture também uma colmeia.")


func _comprar_kit() -> void:
	if player.gold < Joalheria.PRECO_KIT:
		call("_render", "O kit custa %d de ouro, e você tem %d." % [Joalheria.PRECO_KIT, player.gold])
		return
	player.gold -= Joalheria.PRECO_KIT
	player.ferramentas.append(Joalheria.FERRAMENTA)
	player.save()
	call("_render", "Alicate e cinzel. A bancada de joalheiro fica ali no canto.")


func _comprar_bancada() -> void:
	if player.gold < Joalheria.PRECO_BANCADA:
		call("_render", "A bancada custa %d de ouro, e você tem %d." % [Joalheria.PRECO_BANCADA, player.gold])
		return
	player.gold -= Joalheria.PRECO_BANCADA
	HouseStore.bancada = true
	HouseStore.salvar()
	player.save()
	call("_render", "Mandei levar a bancada para a sua casa.")


func _comprar_martelo() -> void:
	if player.gold < Ferraria.PRECO:
		call("_render", "O martelo custa %d de ouro, e você tem %d." % [Ferraria.PRECO, player.gold])
		return
	player.gold -= Ferraria.PRECO
	player.ferramentas.append(Ferraria.FERRAMENTA)
	player.save()
	call("_render", "Um bom martelo. A forja funde o minério e a bigorna faz a armadura.")


## Tobias, o Lenhador: machado, madeira e a serraria.
func _lenhador() -> void:
	if player.ferramentas.has("machado"):
		_col.add_child(_lbl("Machado: você já tem. Corte as árvores raras do mapa e traga as toras.", 13, DIM))
	else:
		_col.add_child(_row([_btn("Machado (100 de ouro)", _comprar_machado)]))
	_col.add_child(_lbl("Madeira à venda (as que você já sabe cortar)", 14, Color(1, 0.85, 0.35)))
	var Rc = load("res://scripts/world/rocha.gd")
	for id: String in Rc.madeiras():
		var m: Dictionary = Rc.madeiras()[id]
		if player.nivel_de("corte") < int(m.nivel):
			continue
		_material_a_venda("tora_" + id)


## Uma linha "comprar material" (a loja vende por MARGEM vezes o que paga).
func _material_a_venda(id: String) -> void:
	if not Loot.DATA.has(id):
		return
	var preco: int = Loot.preco(id) * Lojas.MARGEM
	_col.add_child(_row([_lbl("%s · %d de ouro" % [Loot.nome(id), preco], 13, DIM), _btn("×1", func(): _comprar_material(id, 1)), _btn("×10", func(): _comprar_material(id, 10))]))


func _comprar_material(id: String, q: int) -> void:
	var preco: int = Loot.preco(id) * Lojas.MARGEM * q
	if player.gold < preco:
		call("_render", "Isso custa %d de ouro, e você tem %d." % [preco, player.gold])
		return
	if not player.add_loot(id, q):
		call("_render", "Sua mochila está cheia.")
		return
	player.gold -= preco
	player.save()
	call("_render", "Negócio fechado: %d %s por %d de ouro." % [q, Loot.nome(id), preco])


## Zaira, a Aguadeira: aula de papel e livros, sementes e folhas de papel.
func _papelaria() -> void:
	_aula("aula_papel", "Aprender a fazer papel e livros (de graça)", "Muito bem. O pilão e a prensa ficam aqui na minha casa; a plantação, ao sul da cidade.")
	_sementes()
	_col.add_child(_lbl("Papel à venda (os que você já sabe cultivar)", 14, Color(1, 0.85, 0.35)))
	for faixa: int in Aranhas.FAIXAS:
		if Livros.cultivo(player) >= faixa:
			_material_a_venda("folha_%d" % faixa)


## Aula grátis de um ofício: guarda a marca em player.ferramentas.
func _aula(flag: String, rotulo: String, resposta: String) -> void:
	if player.ferramentas.has(flag):
		_col.add_child(_lbl("Aula: você já fez.", 13, DIM))
		return
	if not load("res://scripts/game/tutorial.gd").aula_liberada(player):
		_col.add_child(_lbl("As aulas vêm depois das ferramentas: veja a missão no canto da tela.", 13, DIM))
		return
	_col.add_child(_row([_btn(rotulo, func():
		player.ferramentas.append(flag)
		player.save()
		call("_render", resposta))]))


## Aveline, a Druida: aula de junção e encantamento.
func _druida() -> void:
	_aula("aula_uniao", "Aprender a juntar e encantar varinhas (de graça)", "Traga o corpo da varinha (serraria do Tobias ou bigorna do Borin) e a pedra. A junção e o encantamento se fazem na minha casa.")


## Ferramentas de ofício do Borin (ficam com o personagem, não ocupam espaço).
func _ferramentas() -> void:
	var Tut = load("res://scripts/game/tutorial.gd")
	if Tut.passo(player) == 1:
		_col.add_child(_lbl("Missão: o templo pediu que eu lhe entregue o necessário para os ofícios.", 13, Color(1, 0.9, 0.4)))
		_col.add_child(_row([_btn("Receber todas as ferramentas (missão)", func():
			Tut.dar_ferramentas(player)
			call("_render", "Picareta, martelo, kit de joalheiro, machado, pilão, pena e tinta, tesoura e o laço. Agora as aulas: Zaira (papel e livros), Corvin (escrita) e Aveline (junção). Depois faça o conjunto nível 1 a 10."))]))
	if player.ferramentas.has(Mineracao.FERRAMENTA):
		_col.add_child(_lbl("Picareta: você já tem. Toque numa rocha de minério para minerar.", 13, DIM))
	else:
		_col.add_child(_row([_btn("Picareta (%d de ouro)" % Mineracao.PRECO, _comprar_picareta)]))
	if player.ferramentas.has(Ferraria.FERRAMENTA):
		_col.add_child(_lbl("Martelo: você já tem. Use a forja e a bigorna aqui dentro.", 13, DIM))
	else:
		_col.add_child(_row([_btn("Martelo (%d de ouro)" % Ferraria.PRECO, _comprar_martelo)]))
	if player.ferramentas.has(Joalheria.FERRAMENTA):
		_col.add_child(_lbl("Kit de joalheiro: você já tem.", 13, DIM))
	else:
		_col.add_child(_row([_btn("Kit de joalheiro (%d de ouro)" % Joalheria.PRECO_KIT, _comprar_kit)]))
	if player.ferramentas.has(Livros.PILAO):
		_col.add_child(_lbl("Pilão: você já tem. Moer e prensar papiro na biblioteca.", 13, DIM))
	else:
		_col.add_child(_row([_btn("Pilão (%d de ouro)" % Livros.PRECO_PILAO, func(): _comprar_ferramenta(Livros.PILAO, Livros.PRECO_PILAO, "O pilão", "Bom pilão. Ele serve para moer e prensar o papiro."))]))
	if player.ferramentas.has(Livros.PENA):
		_col.add_child(_lbl("Pena e tinta: você já tem.", 13, DIM))
	else:
		_col.add_child(_row([_btn("Pena e tinta (%d de ouro)" % Livros.PRECO_PENA, func(): _comprar_ferramenta(Livros.PENA, Livros.PRECO_PENA, "A pena e a tinta", "Boa pena. Escreva as páginas nos seus livros, na biblioteca."))]))
	if player.ferramentas.has(Aranhas.TESOURA):
		_col.add_child(_lbl("Tesoura de corte: você já tem.", 13, DIM))
	else:
		_col.add_child(_row([_btn("Tesoura de corte (%d de ouro)" % Aranhas.PRECO_TESOURA, _comprar_tesoura)]))
	HouseStore.carregar()
	if not HouseStore.bancada and not HouseStore.donas.is_empty():
		_col.add_child(_row([_btn("Bancada de joalheiro para a sua casa (%d de ouro)" % Joalheria.PRECO_BANCADA, _comprar_bancada)]))


func _comprar_picareta() -> void:
	if player.gold < Mineracao.PRECO:
		call("_render", "A picareta custa %d de ouro, e você tem %d." % [Mineracao.PRECO, player.gold])
		return
	player.gold -= Mineracao.PRECO
	player.ferramentas.append(Mineracao.FERRAMENTA)
	player.save()
	call("_render", "Boa picareta. Há cobre nas rochas da Vila dos Slimes e da Floresta dos Goblins.")


func _comprar_comida(id: String, preco: int) -> bool:
	if player.gold < preco:
		call("_render", "Isso custa %d de ouro, e você só tem %d." % [preco, player.gold])
		return false
	if not player.add_loot(id):
		call("_render", "Sua mochila está cheia. Venda alguma coisa antes.")
		return false
	player.gold -= preco
	player.save()
	call("_render", "Aqui está: %s. Para comer, toque no item na mochila." % Loot.nome(id))
	return true


func _comer_aqui(id: String, preco: int) -> void:
	if _comprar_comida(id, preco):
		player.comer(id)
		call("_render", "Que delícia! Barriga cheia por %d min: vida e mana em dobro." % int(ceil(player.saciedade / 60.0)))


## Padaria: comida que enche a barriga (ver game/comida.gd).
func _padaria() -> void:
	var Co = player.Comida
	_col.add_child(_lbl("Você está %s%s." % ["alimentado, restam %d min" % int(ceil(player.saciedade / 60.0)) if player.alimentado() else "com fome", "" if player.alimentado() else " (sem o bônus de vida e mana)"], 13, DIM))
	for par in Co.PADARIA:
		var id := str(par[0])
		var preco := int(par[1])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := ItemSlot.new()
		ic.custom_minimum_size = Vector2(40, 40)
		ic.set_loot(id, int(player.loot.get(id, 0)))
		ic.disabled = true
		h.add_child(ic)
		var l := UiKit.label("%s\n%d min de barriga cheia  ·  %d ouro" % [Loot.nome(id), Co.segundos(id) / 60, preco], 13)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b1 := UiKit.button("Comer", func(): _comer_aqui(id, preco), 13)
		b1.custom_minimum_size = Vector2(84, 36)
		h.add_child(b1)
		var b2 := UiKit.button("Levar", func(): _comprar_comida(id, preco), 13)
		b2.custom_minimum_size = Vector2(84, 36)
		h.add_child(b2)
		_col.add_child(h)


## Preço de um equipamento: o da tabela SHOP, ou nível e atributos. Chefe custa o triplo.
static func item_price(id: String) -> int:
	var o = Ajustes.secao("itens").get(id.get_slice("~", 0).get_slice("#", 0), {})
	if o.has("preco"):
		return int(o.preco)
	for linha in SHOP:
		if String(linha[0]) == id:
			return int(linha[1])
	var it := ItemDB.get_item(id)
	if it == null:
		return 0
	if id.begins_with("chefe_"):
		return Lojas.preco_chefe(it)
	var soma := 0
	for k in it.stats:
		soma += int(it.stats[k])
	return int(round(float(40 + it.level_req * it.level_req * 6 + soma * 10) / 5.0)) * 5


func _stats_short(d: Dictionary) -> String:
	var nomes := {"vida": "vida", "mana": "mana", "defesa": "defesa", "magia": "magias", "ataque": "ataque", "velocidade": "velocidade"}
	var partes := PackedStringArray()
	for k in d:
		var chave := str(k)
		var nm: String = nomes.get(chave, Rules.skill_name(chave).to_lower())
		partes.append("+%d %s" % [int(d[k]), nm])
	return ", ".join(partes)


func _buy_item(id: String, price: int) -> void:
	if player.gold < price:
		call("_render", "Isso custa %d de ouro, e você só tem %d." % [price, player.gold])
		return
	if player.cheia():
		call("_render", "Sua mochila está cheia. Venda alguma coisa antes.")
		return
	player.gold -= price
	player.give_item(Aneis.copia(Aneis.ordem(id)) if Aneis.eh(id) else ItemVariants.sortear(id))
	call("_render", "Bom uso! Equipe no painel de equipamento (tecla I ou Menu → Equipamento).")


func _equip_row(item: EquipmentItem) -> HBoxContainer:
	var id := String(item.id)
	var preco := item_price(id)
	var ja_tem := player.owns_base(id) and not Aneis.eh(id)  # anel: pode ter vários
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.custom_minimum_size.y = 36
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := ItemSlot.new()
	s.custom_minimum_size = Vector2(32, 32)
	s.set_item(item, item.slot)
	s.disabled = true
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nome := UiKit.label(item.display_name, 14, GOLD)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(nome)
	var nv := UiKit.label("nv %d" % item.level_req, 12, Color(1, 0.35, 0.3) if player.level < item.level_req else DIM)
	nv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(nv)
	var st := _stats_short(item.stats)
	if st != "":
		var sl := UiKit.label(st, 12, DIM)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid.add_child(sl)
	row.add_child(mid)
	var direita := VBoxContainer.new()
	direita.add_theme_constant_override("separation", 2)
	direita.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	direita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ouro := UiKit.label("%d ouro" % preco, 12, Color(1, 0.85, 0.35))
	ouro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ouro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ouro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	direita.add_child(ouro)
	var comprar := UiKit.button("Já tem" if ja_tem else "Comprar", _buy_item.bind(id, preco), 13)
	comprar.disabled = ja_tem
	comprar.custom_minimum_size = Vector2(84, 36)
	comprar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ja_tem:
		comprar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	direita.add_child(comprar)
	row.add_child(direita)
	return row


func _equip_shop() -> void:
	var lista := ScrollContainer.new()
	lista.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lista.custom_minimum_size = Vector2(0, 260)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_col.add_child(lista)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lista.add_child(box)
	var itens: Array[EquipmentItem] = []
	for it in ItemDB.items.values():
		if it is EquipmentItem and not String(it.id).contains("#") and not String(it.id).begins_with("serie."):
			itens.append(it)
	# conjuntos por nível da classe: o que o jogador já alcança e o próximo
	var atual := clampi(player.level / 10, 1, LIMITE_LOJA)  # as lojas vendem até o nível 250
	var ordens := [atual]
	if atual < LIMITE_LOJA:
		ordens.append(atual + 1)
	if _loja() == "druida":
		ordens = range(1, Lojas.NIVEL_DRUIDA / 10 + 1)  # varinhas até o nível 50
	for ordem in ordens:
		for peca in player.Series.PECAS:
			itens.append(ItemDB.get_item(player.Series.id_de(ordem, player.classe, peca)))
		itens.append(ItemDB.get_item(Aneis.id_de(ordem)))
		itens.append(ItemDB.get_item(Amuletos.id_de(ordem)))
	var loja := _loja()
	itens.assign(itens.filter(func(x): return Lojas.vende(loja, x)))
	if itens.is_empty():
		var vazio := UiKit.label("Não há equipamentos à venda.", 14, DIM)
		vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vazio.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(vazio)
		return
	itens.sort_custom(func(a, b):
		if a.slot != b.slot:
			return a.slot < b.slot
		if a.level_req != b.level_req:
			return a.level_req < b.level_req
		return String(a.display_name) < String(b.display_name)
	)
	var ultimo := -1
	for it in itens:
		if it.slot != ultimo:
			if ultimo != -1:
				var espaco := Control.new()
				espaco.custom_minimum_size = Vector2(0, 6)
				espaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
				box.add_child(espaco)
			ultimo = it.slot
			var hdr := UiKit.label(EquipSlot.slot_name(it.slot), 12, Color(1, 0.82, 0.4))
			hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(hdr)
		box.add_child(_equip_row(it))


## As três recompensas à escolha, com raridade e atributos.
func _premios_page() -> void:
	_col.add_child(_lbl("Escolha UMA recompensa:", 15, Color(1, 0.82, 0.4)))
	for x in player.premios:
		var id := str(x)
		var it := ItemDB.get_item(id)
		if it == null:
			continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := ItemSlot.new()
		ic.custom_minimum_size = Vector2(40, 40)
		ic.set_item(it, it.slot)
		ic.disabled = true
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var r := ItemRewards.raridade(id)
		var cor: Color = ItemRewards.RARIDADES[r][2] if r > 0 else Color(0.35, 0.95, 0.45)
		var l := UiKit.label("%s  (nv %d)\n%s\n%s" % [it.display_name, it.level_req, _stats_short(it.stats), EquipSlot.slot_name(it.slot) if r > 0 else it.detalhes + " · " + EquipSlot.slot_name(it.slot)], 13, cor)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b := UiKit.button("Escolher", func():
			if player.escolher_premio(id):
				call("_render", "É seu. Equipe no painel de equipamento."), 13)
		b.custom_minimum_size = Vector2(90, 38)
		h.add_child(b)
		_col.add_child(h)


func _sell(id: String, q: int) -> void:
	q = mini(q, int(player.loot.get(id, 0)))
	if q <= 0:
		return
	var g := q * Loot.preco(id)
	player.loot[id] = int(player.loot[id]) - q
	if int(player.loot[id]) <= 0:
		player.loot.erase(id)
	player.gold += g
	player.save()
	call("_render", "Negócio fechado: %d %s por %d de ouro." % [q, Loot.nome(id), g])


## Padaria: compra só comida.
func _vender_comida() -> void:
	var achou := false
	for k in player.loot.keys():
		var id := str(k)
		if not Comida.eh(id):
			continue
		achou = true
		var q := int(player.loot[k])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := ItemSlot.new()
		ic.custom_minimum_size = Vector2(40, 40)
		ic.set_loot(id, q)
		ic.disabled = true
		h.add_child(ic)
		var l := UiKit.label("%s ×%d
%d ouro cada" % [Loot.nome(id), q, Loot.preco(id)], 13)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b1 := UiKit.button("Vender 1", func(): _sell(id, 1), 13)
		b1.custom_minimum_size = Vector2(86, 36)
		h.add_child(b1)
		var b2 := UiKit.button("Todos", func(): _sell(id, int(player.loot.get(id, 0))), 13)
		b2.custom_minimum_size = Vector2(70, 36)
		h.add_child(b2)
		_col.add_child(h)
	if not achou:
		_col.add_child(_lbl("Você não tem comida para vender.", 14, DIM))
	_venda_bau()


## O que esta loja leva no "vender tudo": só o mercador leva o saque.
func _equips_do_lote() -> Array:
	var loja := _loja()
	return player.equipamentos_para_vender().filter(func(id): return Lojas.compra(loja, ItemDB.get_item(id)))


func _sell_item(id: String) -> void:
	if _confirmar_item != id:
		_confirmar_item = id
		call("_render", "")
		return
	_confirmar_item = ""
	var it := ItemDB.get_item(id)
	if it == null or not player.bag.has(id) or player.equipment.to_ids().values().has(id) or not Lojas.compra(_loja(), it):
		return
	var g: int = player.preco_de_venda(it)
	player.bag.erase(id)
	player.gold += g
	player.save()
	call("_render", "Fico com %s por %d de ouro." % [it.display_name, g])


## Vende direto do baú da casa: materiais (o que a loja compra) e equipamentos.
func _sell_bau(id: String, q: int) -> void:
	q = mini(q, int(HouseStore.saque.get(id, 0)))
	if q <= 0:
		return
	var g := q * Loot.preco(id)
	var resta := int(HouseStore.saque[id]) - q
	if resta > 0:
		HouseStore.saque[id] = resta
	else:
		HouseStore.saque.erase(id)
	HouseStore.salvar()
	player.gold += g
	player.save()
	call("_render", "Negócio fechado (do baú): %d %s por %d de ouro." % [q, Loot.nome(id), g])


func _sell_item_bau(id: String) -> void:
	var chave := "bau:" + id
	if _confirmar_item != chave:
		_confirmar_item = chave
		call("_render", "")
		return
	_confirmar_item = ""
	var it := ItemDB.get_item(id)
	if it == null or not HouseStore.itens.has(id) or not Lojas.compra(_loja(), it):
		return
	var g: int = player.preco_de_venda(it)
	HouseStore.itens.erase(id)
	HouseStore.salvar()
	player.gold += g
	player.save()
	call("_render", "Fico com %s (do baú) por %d de ouro." % [it.display_name, g])


func _venda_bau() -> void:
	if not HouseStore.ilimitado():
		return
	HouseStore.carregar()
	var loja := _loja()
	var cabe := func(id: String) -> bool:
		if loja == "mercador":
			return not Comida.eh(id)
		if loja == "padaria":
			return Comida.eh(id)
		return Lojas.aceita_material(loja, id)
	var mats: Array = HouseStore.saque.keys().filter(func(k): return Loot.DATA.has(str(k)) and cabe.call(str(k)))
	var itens: Array = HouseStore.itens.filter(func(i): return ItemDB.get_item(str(i)) != null and Lojas.compra(loja, ItemDB.get_item(str(i))))
	if mats.is_empty() and itens.is_empty():
		return
	_col.add_child(_lbl("No baú da sua casa:", 14, Color(1, 0.82, 0.4)))
	for k in mats:
		var id := str(k)
		var q := int(HouseStore.saque[k])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var l := UiKit.label("%s ×%d\n%d ouro cada" % [Loot.nome(id), q, Loot.preco(id)], 13)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b1 := UiKit.button("Vender 1", func(): _sell_bau(id, 1), 13)
		b1.custom_minimum_size = Vector2(86, 36)
		h.add_child(b1)
		var b2 := UiKit.button("Todos", func(): _sell_bau(id, int(HouseStore.saque.get(id, 0))), 13)
		b2.custom_minimum_size = Vector2(70, 36)
		h.add_child(b2)
		_col.add_child(h)
	for i in itens:
		var id2 := str(i)
		var it := ItemDB.get_item(id2)
		var h2 := HBoxContainer.new()
		h2.add_theme_constant_override("separation", 8)
		var l2 := UiKit.label("%s  (nv %d)\n%d ouro" % [it.display_name, it.level_req, player.preco_de_venda(it)], 13)
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h2.add_child(l2)
		var conf := _confirmar_item == "bau:" + id2
		var b3 := UiKit.button("Confirmar?" if conf else "Vender", _sell_item_bau.bind(id2), 13, conf)
		b3.custom_minimum_size = Vector2(96, 36)
		h2.add_child(b3)
		_col.add_child(h2)


## Equipamentos guardados que a loja aceita, um por um (com confirmação no segundo toque).
func _venda_avulsa() -> void:
	player.compactar_bolsa()
	_venda_bau()
	var loja := _loja()
	var vestidos := player.equipment.to_ids().values()
	var lista := []
	for id in player.bag:
		var it := ItemDB.get_item(str(id))
		if it != null and not vestidos.has(str(id)) and Lojas.compra(loja, it):
			lista.append(str(id))
	if lista.is_empty():
		return
	_col.add_child(_lbl("Equipamentos guardados:", 14, Color(1, 0.82, 0.4)))
	for id in lista:
		var it := ItemDB.get_item(id)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := ItemSlot.new()
		ic.custom_minimum_size = Vector2(40, 40)
		ic.set_item(it, it.slot)
		ic.disabled = true
		h.add_child(ic)
		var l := UiKit.label("%s  (nv %d)\n%d ouro" % [it.display_name, it.level_req, player.preco_de_venda(it)], 13)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b := UiKit.button("Confirmar?" if _confirmar_item == id else "Vender", _sell_item.bind(id), 13, _confirmar_item == id)
		b.custom_minimum_size = Vector2(96, 36)
		h.add_child(b)
		_col.add_child(h)
