extends Node2D
## Forja e bigorna da ferraria: tocar (estando dentro) leva até ela e abre o painel. A batida do
## martelo é desenhada por código sobre o personagem. Sem class_name: quem usa faz preload.

const Ferraria := preload("res://scripts/game/ferraria.gd")
const ALCANCE := 2.0  # tiles
const Joalheria := preload("res://scripts/game/joalheria.gd")
const Marcenaria := preload("res://scripts/game/marcenaria.gd")
const Runas := preload("res://scripts/game/runas.gd")
const Series_ := preload("res://scripts/equipment/item_series.gd")
const Aranhas := preload("res://scripts/game/aranhas.gd")
const Decor := preload("res://scripts/world/continent_decor.gd")
const Livros := preload("res://scripts/game/livros.gd")
const Construcoes := preload("res://scripts/game/construcoes.gd")
const Couro := preload("res://scripts/game/couro.gd")
const Receitas := preload("res://scripts/world/oficina_receitas.gd")
const Vitrine := preload("res://scripts/ui/vitrine.gd")
const Profissoes := preload("res://scripts/game/profissoes.gd")
const Sitio := preload("res://scripts/world/sitio.gd")
## Onde fica a plantação: ao sul das muralhas.
const PLANTACAO := Vector2(304.5, 383.5)
var _tipo_escrita := "alvo"
var _livro_escolhido := ""
const PROFISSOES := {"ferraria": "Ferraria", "joalheria": "Joalheria", "marcenaria": "Marcenaria", "criacao": "Criação", "alfaiataria": "Alfaiataria", "cultivo": "Cultivo", "encadernacao": "Encadernação", "curtume": "Curtume"}
## Onde fica o criadouro: a oeste das muralhas.
const CRIADOURO := Vector2(258.5, 322.5)
var elemento := ""  # das pedras rúnicas
## Bancada de joalheiro: imagem e onde fica na ferraria (nas casas, o primeiro canto livre).
const BANCADA_FERRARIA := Vector2(5.9, 2.7)
const BANCADA_TAM := Vector2(1.6, 0.8)
var em_casa := false
var lugar := 0        # qual criadouro ou plantação (0 a -3 = os da cidade)
var sitio: Node2D     # o desenho dele
var _segunda := ""  # segunda gema do colar

var tipo := "forja"
var predio: Node
var _painel: CanvasLayer
var _col: VBoxContainer
var _pl
var _ordem := 1
var _ocupado := false


## Cria as duas estações nos lugares da forja e da bigorna do interior.
static func montar(isl: Node2D, b) -> void:
	for mv in b.moveis():
		var t := "forja" if str(mv[0]) == "mov_forja" else ("bigorna" if str(mv[0]) == "mov_bigorna" else "")
		if t == "":
			continue
		var o = load("res://scripts/world/oficina.gd").new()
		o.tipo = t
		o.predio = b
		o.position = Iso.to_screen(b.og + b.local(Vector2(float(mv[1]) + float(mv[3]) * 0.5, float(mv[2]) + float(mv[4]) * 0.5)))
		isl.entities.add_child(o)


## As 8 pedras rúnicas, uma por elemento, num anel em volta da cidade.
static func pedras(isl: Node2D) -> void:
	var centro := Vector2(isl.CIDADE.position) + Vector2(isl.CIDADE.size) * 0.5
	for i in Runas.ELEMENTOS.size():
		var ang := TAU * i / Runas.ELEMENTOS.size() + 0.4
		var alvo := (centro + Vector2(cos(ang) * 33.0, sin(ang) * 49.0)).floor() + Vector2(0.5, 0.5)
		var o = load("res://scripts/world/oficina.gd").new()
		o.tipo = "runa"
		o.elemento = Runas.ELEMENTOS[i]
		# cidade.json "runas": {elemento: [x, y]} é o lugar escolhido no editor de mapas
		var postas = CityData.tudo().get("runas", {})
		if postas is Dictionary and postas.get(Runas.ELEMENTOS[i]) is Array:
			alvo = CityData.v(postas[Runas.ELEMENTOS[i]])
		var onde := _chao_livre(isl, alvo)
		Decor.clareiras.append(Vector3(onde.x, onde.y, 3.5))
		o.position = Iso.to_screen(onde)
		isl.entities.add_child(o)


static func criadouro(isl: Node2D) -> void:
	_da_cidade(isl, "criadouro", CRIADOURO)


static func plantacao(isl: Node2D) -> void:
	_da_cidade(isl, "plantacao", PLANTACAO)


## Os lugares da cidade: 0 é o de sempre (cidade.json "criadouro" e "plantacao", que o editor muda); os outros têm os números -1, -2 e -3
## (cidade.json "criadouros" e "plantacoes", a partir do segundo). Cada um guarda as próprias aranhas ou plantas.
static func _da_cidade(isl: Node2D, qual: String, padrao: Vector2) -> void:
	var pontos := [_lugar(qual, padrao)]
	pontos.append_array(CityData.pontos(CityData.lista("criadouros" if qual == "criadouro" else "plantacoes").slice(1)))
	for i in mini(pontos.size(), Aranhas.DA_CIDADE):
		sitio_em(isl, qual, -i, _area_livre(isl, pontos[i], Construcoes.KITS[qual].meia))


## Ergue um criadouro ou plantação com o centro em `centro`: o desenho (sitio.gd) e a estação, que fica no portão.
static func sitio_em(isl: Node2D, qual: String, n: int, centro: Vector2) -> Node2D:
	var m: float = Construcoes.KITS[qual].meia
	Decor.clareiras.append(Vector3(centro.x, centro.y, m + 1.4))
	for c in isl.entities.get_children():  # o que já nasceu ali: mato e árvores saem
		if c is Prop:
			var d: Vector2 = (Iso.to_grid(c.global_position) - centro).abs()
			if d.x < m + 1.0 and d.y < m + 1.0:
				c.queue_free()
	var s = Sitio.new()
	s.tipo = qual
	s.lugar = n
	s.meia = m
	s.position = Iso.to_screen(centro)
	var o = load("res://scripts/world/oficina.gd").new()
	o.tipo = qual
	o.lugar = n
	o.sitio = s
	s.parceiro = o
	o.position = Iso.to_screen(centro + Vector2(0, m + 0.4))
	isl.entities.add_child(s)
	isl.entities.add_child(o)
	return o


## Área aberta (quadrado de lado 2 × meia) mais perto do lugar pedido, longe das outras estações e das muralhas.
static func _area_livre(isl: Node2D, alvo: Vector2, meia: float) -> Vector2:
	var m := meia + 0.5
	var outras: Array = isl.entities.get_children().filter(func(n): return n.is_in_group("oficinas") and n.tipo in ["runa", "criadouro", "plantacao"])
	for r in 26:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var p := alvo + Vector2(dx, dy)
				if isl.CIDADE.grow(2).intersects(Rect2i(Vector2i((p - Vector2(m, m)).floor()), Vector2i(ceili(m * 2.0), ceili(m * 2.0 + 1.0)))):
					continue
				var livre := true
				for i in 9:
					for j in 9:
						livre = livre and isl.map.walkable_grid(p + Vector2(-m + m * i / 4.0, -m + m * j / 4.0))
				for o in outras:
					var c: Vector2 = Iso.to_grid(o.position)
					var folga: float = m + 0.8
					if o.sitio != null:
						c = Iso.to_grid(o.sitio.position)
						folga = m + o.sitio.meia + 0.8
					livre = livre and not (absf(c.x - p.x) < folga and absf(c.y - p.y) < folga)
				if livre:
					return p
	return alvo


## Onde o editor de mapas pôs a estação (cidade.json); sem isso, o lugar de sempre.
static func _lugar(chave: String, padrao: Vector2) -> Vector2:
	var a = CityData.tudo().get(chave)
	return CityData.v(a) if a is Array and a.size() >= 2 else padrao


## Chão aberto (3×3) mais perto de um ponto.
static func _chao_livre(isl: Node2D, alvo: Vector2) -> Vector2:
	for r in 14:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var p := alvo + Vector2(dx, dy)
				var livre := true
				for y in range(-1, 2):
					for x in range(-1, 2):
						livre = livre and isl.map.walkable_grid(p + Vector2(x, y))
				if livre:
					return p
	return alvo


## Bancada de joalheiro: na ferraria (sempre) ou numa casa (só depois de comprada).
static func bancada(isl: Node2D, b, casa: bool, qual := "joalheria", desenho := "mov_joalheria", lugar := BANCADA_FERRARIA, pular := 0) -> void:
	var o = load("res://scripts/world/oficina.gd").new()
	o.tipo = qual
	o.predio = b
	o.em_casa = casa
	var canto: Vector2 = _canto_livre(b, pular) if casa or lugar.x < 0.0 else lugar
	var proprio = b.bancadas_proprias.get(qual)  # [x, y, virada] escolhidos no editor de mapas
	var virada := false
	if proprio is Array and proprio.size() >= 2:
		canto = Vector2(float(proprio[0]), float(proprio[1]))
		virada = proprio.size() > 2 and int(proprio[2]) == 1
	var ocupa := Vector2(BANCADA_TAM.y, BANCADA_TAM.x) if virada else BANCADA_TAM
	o.position = Iso.to_screen(b.og + b.local(canto + ocupa * 0.5))
	var anc = JSON.parse_string(FileAccess.get_file_as_string("res://assets/objetos/ancoras.json"))
	var img := Sprite2D.new()
	img.texture = load("res://assets/objetos/%s.png" % desenho)
	img.centered = false
	img.scale = Vector2(-0.5 if bool(b.giro) != virada else 0.5, 0.5)
	var a: Array = anc.get(desenho, [0, 0])
	img.offset = (Iso.to_screen(b.og - BANCADA_TAM * 0.5) - Iso.to_screen(b.og)) / 0.5 - Vector2(float(a[0]), float(a[1]))
	o.add_child(img)
	isl.entities.add_child(o)


## Primeiro lugar do interior sem móvel, longe da porta.
static func _canto_livre(b, pular := 0) -> Vector2:
	var ocupados: Array = b.moveis()
	if b.atras:  # não pôr bancada na frente da porta dos fundos
		ocupados = ocupados + [["porta", b.door_u - 0.9, 0.0, 1.8, 1.4]]
	return canto_livre(ocupados, b.medida(), pular)


static func canto_livre(moveis: Array, tam: Vector2, pular := 0) -> Vector2:
	var ocupados: Array = []
	for mv in moveis:
		ocupados.append(Rect2(float(mv[1]), float(mv[2]), float(mv[3]), float(mv[4])).grow(0.15))
	var y := 0.6
	while y < tam.y - 2.0:
		var x := 0.5
		while x < tam.x - BANCADA_TAM.x - 0.4:
			var r := Rect2(Vector2(x, y), BANCADA_TAM)
			if not ocupados.any(func(q): return q.intersects(r)):
				if pular <= 0:
					return r.position
				pular -= 1
				ocupados.append(r.grow(0.15))
			x += 0.25
		y += 0.25
	return Vector2(0.6, 0.6)


func _ready() -> void:
	add_to_group("oficinas")
	material = DayNight.aceso()  # o nome no chão não escurece à noite
	if tipo == "runa":
		add_child(Sitio.desenho("runa_" + elemento))
		var luz := LightKit.make(Runas.cor_el(elemento), 0.55, 0.55, false, 0.25)
		luz.position = Vector2(-4, -52)
		add_child(luz)
	if em_casa:
		_atualizar_casa()


func ao_ar_livre() -> bool:
	return tipo in ["runa", "criadouro", "plantacao"]


func jogador_dentro(pl: Node2D) -> bool:
	if ao_ar_livre():
		return true
	var g := Iso.to_grid(pl.global_position)
	return Rect2(predio.og, predio.medida()).has_point(g)


## Perto o bastante para trabalhar: junto da estação ou dentro do cercado dela.
func perto(pl: Node2D, folga := 0.0) -> bool:
	return Rules.gdist(pl.global_position, global_position) <= ALCANCE + folga or (sitio != null and sitio.dentro(Iso.to_grid(pl.global_position)))


## Toque na posição `p` acerta esta estação? No cercado, qualquer ponto dele serve para quem está do lado de fora.
func tocada(pl: Node2D, p: Vector2) -> bool:
	if not visible or not jogador_dentro(pl):
		return false
	if sitio != null and sitio.dentro(Iso.to_grid(p)) and not sitio.dentro(Iso.to_grid(pl.global_position)):
		return true
	var alto := 118.0 if ao_ar_livre() else 82.0
	return absf(p.x - global_position.x) < 46.0 and p.y < global_position.y + 18.0 and p.y > global_position.y - alto


func abrir(pl) -> void:
	fechar()
	_pl = pl
	if tipo == "criadouro":
		load("res://scripts/game/vila.gd").evento(pl, "teia")
	_ordem = clampi((pl.nivel_de(_profissao()) - 1) / 10 + 1, 1, 50)
	_mudar(0, false)
	_memoria = {}
	_painel = CanvasLayer.new()
	_painel.layer = 60
	add_child(_painel)
	_col = UiKit.montar_janela(_painel, Vector2(900, 520), fechar)
	_render("")


func _profissao() -> String:
	return str({"criadouro": "criacao", "plantacao": "cultivo", "livraria": "encadernacao", "escrita": "encadernacao", "uniao": "marcenaria", "tear": "alfaiataria",
		"corte": "alfaiataria", "joalheria": "joalheria", "marcenaria": "marcenaria", "curtume": "curtume"}.get(tipo, "ferraria"))


## Nome no chão de quem fica ao ar livre, só com o jogador por perto.
func _draw() -> void:
	if not ao_ar_livre() or not _nome_visivel:
		return
	var txt: String = (("Altar de " if Runas.SOMBRIOS.has(elemento) else "") + Runas.nome_el(elemento)) if tipo == "runa" else NOMES[tipo]
	var cor: Color = Runas.cor_el(elemento).lightened(0.3) if tipo == "runa" else UiKit.TEXTO
	var fonte := ThemeDB.fallback_font
	draw_string_outline(fonte, Vector2(-100, 24), txt, HORIZONTAL_ALIGNMENT_CENTER, 200, 13, 4, Color(0, 0, 0, 0.85))
	draw_string(fonte, Vector2(-100, 24), txt, HORIZONTAL_ALIGNMENT_CENTER, 200, 13, cor)


func fechar() -> void:
	if _painel != null and is_instance_valid(_painel):
		_painel.queue_free()
	_painel = null


func _unhandled_input(ev: InputEvent) -> void:
	if _painel != null and ev.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()


var _t_casa := 0.0
var _nome_visivel := false


func _atualizar_casa() -> void:
	visible = HouseStore.bancada and HouseStore.tem(predio.id)


func _process(delta: float) -> void:
	_t_casa -= delta
	if _t_casa <= 0.0:
		_t_casa = 0.5
		if em_casa:
			_atualizar_casa()
		elif ao_ar_livre():
			var p = get_tree().get_first_node_in_group("player")
			var ver: bool = p != null and Rules.gdist(p.global_position, global_position) < 11.0
			if ver != _nome_visivel:
				_nome_visivel = ver
				queue_redraw()
	# saiu de perto: o painel fecha
	if _painel != null and (not is_instance_valid(_pl) or _pl.dead or not perto(_pl, 2.0)):
		fechar()


const NOMES := {"forja": "Forja", "bigorna": "Bigorna", "joalheria": "Bancada de joalheiro", "marcenaria": "Serraria", "uniao": "Junção e encantamento de varinhas", "escrita": "Escrita e encantamento de livros",
	"runa": "Pedra rúnica", "criadouro": "Criadouro de aranhas", "tear": "Tear", "corte": "Mesa de corte", "plantacao": "Plantação de papiro", "livraria": "Papel e livros", "curtume": "Curtume"}
var _memoria := {}


func _render(aviso: String) -> void:
	if _painel == null:
		return
	for f in _col.get_children():
		_col.remove_child(f)
		f.queue_free()
	_barra = null
	_barra_txt = null
	var nome: String = ("Altar" if tipo == "runa" and Runas.SOMBRIOS.has(elemento) else str(NOMES[tipo])) + (" de " + Runas.nome_el(elemento) if tipo == "runa" else "")
	_col.add_child(UiKit.cabeca(nome + (" %d" % (lugar + 1) if lugar > 0 else ""), 22))
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 14)
	topo.custom_minimum_size.y = 34
	_col.add_child(topo)
	topo.add_child(_nivel_da_profissao())
	Receitas.cabecalho(self, topo)
	if aviso != "":
		var ruim := aviso.begins_with("Falta") or aviso.begins_with("Sem ") or aviso.begins_with("Não") or aviso.contains(" pede ")
		_col.add_child(UiKit.label(aviso, 14, UiKit.AVISO if ruim else Color(0.72, 0.95, 0.66)))
	var vit := Vitrine.new()
	vit.vazio = Receitas.vazio(self)
	_col.add_child(vit)
	vit.montar(Receitas.entradas(self), _pl, _memoria)


## Quantas receitas ou bichos a vitrine desta estação mostra (para os testes).
func entradas_n() -> int:
	return Receitas.entradas(self).size()


func _nivel_da_profissao() -> Control:
	var prof := _profissao()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.custom_minimum_size.x = 190
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UiKit.label("%s · nível %d" % [PROFISSOES[prof], _pl.nivel_de(prof)], 14, UiKit.TITULO))
	var b := _nova_barra(8)
	b.value = Profissoes.progresso(int(_pl.prof.get(prof, 0)))
	v.add_child(b)
	return v


func _nova_barra(alto: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = 1.0
	b.step = 0.001
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, alto)
	b.add_theme_stylebox_override("background", UiKit.inner(UiKit.POCO, UiKit.FIO, 3, 0))
	b.add_theme_stylebox_override("fill", UiKit.inner(UiKit.ARCANO, UiKit.FIO_LUZ, 3, 0))
	return b


func _trocar_segunda(minhas: Array) -> void:
	var opcoes: Array = [""] + minhas
	_segunda = opcoes[(opcoes.find(_segunda) + 1) % opcoes.size()]
	_render("")


## As faixas que esta bancada mostra: as joias vão de 10 em 10 níveis; o resto, só onde muda o conjunto da classe.
func ordens() -> Array:
	var da_classe: Array = ItemDB.Classe.ordens(_pl.vocacao) if tipo != "joalheria" else []
	return da_classe if not da_classe.is_empty() else range(1, 51)


func _mudar(passo: int, desenhar := true) -> void:
	var lista := ordens()
	var i := 0
	while i + 1 < lista.size() and int(lista[i + 1]) <= _ordem:
		i += 1
	_ordem = int(lista[clampi(i + passo, 0, lista.size() - 1)])
	if desenhar:
		_render("")


## O personagem trabalha um instante (martelo desenhado) e então o resultado sai.
## Tempo de trabalho: lingote 5 s cada; item 1 s por nível dele (nível 50 = 50 s). O resultado só
## sai no fim; fechar o painel ou sair de perto cancela sem gastar nada.
func _tr(segundos: float, fazer: Callable, gesto := "") -> Callable:
	return _trabalhar.bind(fazer, segundos, gesto)


## Trabalho no cercado, um por um (game/lida.gd): o painel fecha e o personagem vai a cada lugar. Se não der, o painel diz por quê.
func na_lida(comecar: Callable) -> Callable:
	return func():
		if _ocupado:
			return
		var recusa := str(comecar.call())
		if recusa == "":
			fechar()
		else:
			_render(recusa)


## O movimento e a ferramenta de cada ofício (CharacterVisual.FERRAMENTAS).
const GESTOS := {"forja": "forge", "bigorna": "forge", "joalheria": "forge", "runa": "forge", "uniao": "forge", "marcenaria": "saw", "tear": "weave", "corte": "scissor",
	"livraria": "pestle", "escrita": "quill", "curtume": "scrape", "criadouro": "scissor", "plantacao": "reap"}
## A cor do que salta da bancada a cada golpe.
const LASCAS := {"forja": Color(1.0, 0.62, 0.2), "bigorna": Color(1.0, 0.7, 0.3), "joalheria": Color(0.8, 0.9, 1.0), "marcenaria": Color(0.85, 0.65, 0.38), "curtume": Color(0.55, 0.36, 0.2),
	"livraria": Color(0.75, 0.8, 0.5), "corte": Color(0.8, 0.78, 0.85), "tear": Color(0.85, 0.88, 0.95), "criadouro": Color(0.9, 0.93, 1.0), "plantacao": Color(0.5, 0.75, 0.3)}


func _bater(gesto: String) -> void:
	_pl.play_action(gesto if gesto != "" else str(GESTOS.get(tipo, "forge")), 0.55)
	var cor = Runas.cor_el(elemento) if tipo in ["runa", "uniao"] and elemento != "" else LASCAS.get(tipo)
	if cor == null or randf() < 0.5:
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 7
	p.lifetime = 0.55
	p.explosiveness = 0.95
	p.direction = Vector2(0, -1)
	p.spread = 65.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 75.0
	p.gravity = Vector2(0, 220)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	p.color = cor
	p.z_index = 3
	p.position = (global_position - _pl.global_position).limit_length(26.0) + Vector2(0, -34)
	_pl.add_child(p)
	p.finished.connect(p.queue_free)


var _trabalho := 0  # número do trabalho em curso (para cancelar)
var _barra: ProgressBar
var _barra_txt: Label


func _trabalhar(fazer: Callable, segundos := 1.0, gesto := "") -> void:
	if _ocupado:
		return
	_ocupado = true
	_trabalho += 1
	var meu := _trabalho
	segundos = 0.0 if Rules.craft_instantaneo else maxf(segundos, 1.0)
	_pl.facing = Iso.dir_from_vector(global_position - _pl.global_position)
	_render_ocupado(segundos)
	var t := 0.0
	var prox_golpe := 0.0
	var prox_fx := 0.0
	while t < segundos:
		await get_tree().process_frame
		if meu != _trabalho or _painel == null or not is_instance_valid(_pl):
			_ocupado = false
			if is_instance_valid(_pl) and CharacterVisual.FERRAMENTAS.has(_pl.anim):
				_pl.play_action("idle", 0.0)
			return  # cancelado
		var dt := get_process_delta_time()
		t += dt
		prox_golpe -= dt
		prox_fx -= dt
		if prox_golpe <= 0.0:
			prox_golpe = 0.4
			_bater(gesto)
		if _barra != null and is_instance_valid(_barra):
			_barra.value = t / segundos
			_barra_txt.text = "Trabalhando... %d s" % int(ceil(segundos - t))
	_ocupado = false
	if CharacterVisual.FERRAMENTAS.has(_pl.anim):
		_pl.play_action("idle", 0.0)  # guarda o martelo
	_render(str(fazer.call()))


## Vários de uma vez (lingotes): cada unidade leva `cada` segundos e sai pronta uma a uma, somando
## no total. Fechar o painel ou sair de perto para; o que já saiu fica com você.
func _serie(quantos: int, cada: float, um: Callable, rotulo := "Lingote") -> void:
	if _ocupado or quantos < 1:
		return
	if Rules.craft_instantaneo:
		cada = 0.0
	_ocupado = true
	_trabalho += 1
	var meu := _trabalho
	_pl.facing = Iso.dir_from_vector(global_position - _pl.global_position)
	_render_ocupado(cada)
	var feitos := 0
	var ultimo := ""
	var parou := false
	for i in quantos:
		var t := 0.0
		var prox_golpe := 0.0
		while t < cada:
			await get_tree().process_frame
			if meu != _trabalho or _painel == null or not is_instance_valid(_pl):
				_ocupado = false
				if is_instance_valid(_pl) and CharacterVisual.FERRAMENTAS.has(_pl.anim):
					_pl.play_action("idle", 0.0)
				return
			var dt := get_process_delta_time()
			t += dt
			prox_golpe -= dt
			if prox_golpe <= 0.0:
				prox_golpe = 0.4
				_bater("")
			if _barra != null and is_instance_valid(_barra):
				_barra.value = t / cada
				_barra_txt.text = "%s %d de %d · %d s · prontos: %d de %d" % [rotulo, i + 1, quantos, int(ceil(cada - t)), feitos, quantos]
		ultimo = str(um.call())
		if ultimo.begins_with("Falta") or ultimo.begins_with("Sem espaço") or ultimo.contains("pede"):
			parou = true
			break
		feitos += 1
	_ocupado = false
	if CharacterVisual.FERRAMENTAS.has(_pl.anim):
		_pl.play_action("idle", 0.0)
	_render("%d de %d prontos." % [feitos, quantos] + (" " + ultimo if parou else ""))


## Painel com a barra de tempo enquanto trabalha.
func _render_ocupado(segundos: float) -> void:
	_render("")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	_barra = _nova_barra(18)
	_barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_barra)
	_barra_txt = UiKit.label("Trabalhando... %d s" % int(ceil(segundos)), 13, UiKit.TEXTO)
	h.add_child(_barra_txt)
	h.add_child(UiKit.botao("Parar", _cancelar, 12))
	_col.add_child(h)


func _cancelar() -> void:
	_trabalho += 1
	_ocupado = false
	if is_instance_valid(_pl) and CharacterVisual.FERRAMENTAS.has(_pl.anim):
		_pl.play_action("idle", 0.0)
	_render("")
