## Parte 1 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends Node2D
const Rocha_ := preload("res://scripts/world/rocha.gd")

## O mundo: um continente de 600x600 com a cidade murada no meio, ilhas e vales que só se
## alcançam por teleporte. Gerado por ferramentas/gerar_mundo.py + ligar_mundo.py.

const MAP_PATH := "res://data/maps/mundo.txt"
const CHUNK := 12
const MARGIN := 10
## Cidade murada: área de dentro das muralhas, em tiles (ligar_mundo.py).
const CIDADE := Rect2i(222, 296, 97, 77)
## O cais (fora do portão norte) e as fazendas (fora do portão sul): são da cidade, sem mato nem monstro.
const PORTO := Rect2i(264, 274, 60, 22)
const FAZENDAS := Rect2i(222, 373, 78, 30)
## Ilhas do Fim (níveis 250 a 500): mapa à parte, alcançado pelo portal da cidade.
const Ilhas := preload("res://scripts/world/ilhas.gd")
const TEX := "res://assets/textures/"

var map: WorldMap
var _ground_mat: ShaderMaterial
var _decals: Node2D
var entities: Node2D
var fundos: Node2D
## Praça da cidade: centro do mundo para as regras de nível.
const VILA_CENTRO := Vector2(289.0, 364.0)
## Campo aberto fora das muralhas, sem monstros por perto: os testes automáticos lutam aqui.
const CAMPO_TESTE := Vector2(410.5, 406.5)
var predios := {}
## Rotina dos moradores pela hora do jogo.
var rotina: CityLife
var empregados: Node
var player: Player


var _cull_t := 0.0
const LONGE_TILES := 34.0
const LONGE_CEL := 21.0


## Junta as 9 texturas do chão num atlas 3x3 (uma textura só). Antes era um Texture2DArray, que
## derrubava o app em alguns celulares Android (o driver de vídeo fechava o app no primeiro desenho).
## Cada célula tem uma borda com a continuação da própria textura, para não vazar a vizinha.
const VF := "res://assets/vf/terreno/"
var atlas_tile := 512
var atlas_pad := 16


const OBJ := "res://assets/objetos/"
const T := 0.643  # tiles por metro (peças desenhadas por código)

var anchors := {}


## Casas da cidade com luz na porta (as que têm morador).
const CASAS_LUZ := [Vector2(269, 311), Vector2(273, 311), Vector2(304, 311), Vector2(308, 311), Vector2(304, 325), Vector2(308, 325)]


var day_night: DayNight


## Regiões do continente (gerar_mapa.py): cemitério, caverna, selva e acampamentos.
## A partir desta linha do mapa a vegetação é montada só em volta do jogador (continent_decor.gd):
## no mundo novo é o mapa inteiro; os monstros são os de spawns.json.
const CONT_Y := 0
## Vila do Cais Velho (treinamento): game/vila.gd.
static var VilaIni: GDScript = load("res://scripts/game/vila.gd")
const ContinentDecor := preload("res://scripts/world/continent_decor.gd")
const Cenario := preload("res://scripts/world/cenario.gd")
var continente := {}
var continente_decor: Node
## Arquivo dos monstros postos à mão (os testes trocam).
static var SPAWNS := "res://data/spawns.json"
const VOLTA_ACAMPAMENTO := 240.0
const CAMPS := {"b": Vector2(76.5, 66.5), "o": Vector2(124.5, 74.5), "y": Vector2(106.5, 104.5)}
var regioes: Array = []


## Faixa de nível de cada área do continente (data/niveis_zonas.json).
static var _faixas := {}


static var _falas_db := {}
const Lojas := preload("res://scripts/game/lojas.gd")


## Casa de chão livre mais perto de um ponto da grade (procura em volta).
## Inspeção visual (Visual Factory): leva o jogador a cenas fixas, de dia e de noite,
## e salva um PNG de cada uma (com e sem a interface) na pasta pedida.
const FOTO_CENAS := [["vila", Vector2(27, 26)], ["vila_casas", Vector2(22, 22)], ["floresta_ilha", Vector2(12, 36)],
	["cidade", Vector2(28, 80)], ["castelo", Vector2(28, 127)], ["guilda_dentro", Vector2(14, 101)], ["templo_dentro", Vector2(35, 100)], ["campos", Vector2(82, 30)], ["cemiterio", Vector2(86, 12)], ["caverna", Vector2(116, 22)],
	["selva", Vector2(96, 84)], ["acampamento_orc", Vector2(124, 77)], ["ciclopes_lava", Vector2(104, 100)]]


## Poste com lampião (provisório).
class LampPost:
	extends Node2D

	func _draw() -> void:
		PlaceholderPainter.ellipse(self, Vector2.ZERO, 6, 3, Color(0, 0, 0, 0.4))
		draw_line(Vector2.ZERO, Vector2(0, -70), Color(0.16, 0.11, 0.07), 4.0)
		draw_line(Vector2(0, -66), Vector2(10, -66), Color(0.16, 0.11, 0.07), 3.0)
		draw_rect(Rect2(5, -64, 10, 13), Color(0.12, 0.1, 0.08))
		draw_rect(Rect2(7, -62, 6, 9), Color(1, 0.75, 0.4))


func g(x: float, y: float) -> Vector2:
	return Iso.to_screen(Vector2(x, y))


func _exit_tree() -> void:
	# solta referências estáticas para a ilha (evita travar ao fechar o jogo)
	Rules.safe_check = Callable()
	Rules.nivel_local = Callable()
	Actor.walkable = Callable()
	CombatText.items.clear()


## Ganchos de teste: linha de comando (-- --teste-x).
func _test_args() -> Array:
	return Array(OS.get_cmdline_user_args())


func _free_tile(near: Vector2) -> Vector2:
	for r in range(0, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var gp := Vector2(floor(near.x) + dx + 0.5, floor(near.y) + dy + 0.5)
				if map.walkable_grid(gp) and gp.distance_to(map.spawn) > 1.2:
					return gp
	return near


## Começa o jogo com o personagem da vaga escolhida (chamado pela tela inicial).
## Depois de uma atualização: devolve o jogador ao ponto exato, com a mesma vida e mana
## (vale mesmo que o mapa tenha mudado, se o lugar ainda for chão livre).
func _voltar_ao_lugar(volta: Dictionary, slot: int) -> void:
	if player == null or int(volta.get("slot", 0)) != slot:
		return
	var g := Vector2(float(volta.get("x", -1)), float(volta.get("y", -1)))
	if g.x >= 0.0:
		player.global_position = Iso.to_screen(g if map.walkable_grid(g) else _free_tile(g))
		player.camera.reset_smoothing()
	player.hp = clampf(float(volta.get("vida", 1.0)), 0.05, 1.0) * player.max_hp
	player.mp = clampf(float(volta.get("mana", 1.0)), 0.0, 1.0) * player.max_mp
	if AppUpdate.no_pc() and volta.has("cheia"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if bool(volta.cheia) else DisplayServer.WINDOW_MODE_MAXIMIZED)


## Depois de alguns quadros desenhados (shaders compilados), marca que o app abriu bem.
func _mark_ok() -> void:
	for i in 20:
		await get_tree().process_frame
		if i == 0 or i == 2 or i == 8:
			Boot.step("quadro %d" % (i + 1))
	(load("res://scripts/app/gpu_threads.gd") as GDScript).deu_certo()
	(load("res://scripts/app/icone_atalho.gd") as GDScript).atualizar()
	Boot.step("ok")
	AppUpdate.pc_ok()
	if AppUpdate.no_pc():
		ModoVideo.deu_certo()


## App Android que fechou sozinho várias vezes seguidas: desliga uma camada a mais a cada vez,
## para descobrir qual derruba o celular (2: chão simples, 3: sem luzes, 4: sem detalhes do chão
## e sem brilhos, 5: sem peças do cenário).
func _safety() -> void:
	var boot := get_node_or_null("/root/Boot")
	var n: int = boot.crashes if boot else 0
	if n >= 3:
		for l in find_children("*", "Light2D", true, false):
			l.visible = false
		Boot.step("sem luzes")
	if n >= 4:
		if _decals:
			_decals.visible = false
		for gnode in get_tree().get_nodes_in_group("luz_extra"):
			gnode.get_parent().visible = false
		Boot.step("sem detalhes")
	if n >= 5:
		for pr in find_children("*", "Prop", true, false):
			pr.visible = false
		Boot.step("sem peças")


func _region_for(ch: String, x: int, y: int) -> Dictionary:
	if x < 58:
		return {}
	for r in regioes:
		if str(r.get("chars", "")).contains(ch):
			return r
	return {}


## Nome do lugar onde está a posição (aparece na tela ao entrar). "" = passagem sem nome.
func nome_regiao(pos: Vector2) -> String:
	var gp := Iso.to_grid(pos)
	var x := int(floor(gp.x))
	var y := int(floor(gp.y))
	if x >= CIDADE.position.x and x <= CIDADE.end.x and y >= CIDADE.position.y and y <= CIDADE.end.y:
		return "Cidade Murada"
	if WorldMap.CAMPO.has_point(Vector2i(x, y)):
		return "Campo de testes"
	var grade: Array = continente.get("grade", [])
	if y < 0 or y >= grade.size() or x < 0 or x >= str(grade[y]).length() or map.at(x, y) == "~":
		return ""
	var z := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij".find(str(grade[y])[x])
	var nomes: Array = continente.get("zonas", [])
	return "" if z <= 0 or z >= nomes.size() else str(nomes[z])


## Teste (--teste-socorro): nomes das regiões, esquiva, queda e reanimação.
func _teste_socorro(hud: Hud) -> void:
	await get_tree().create_timer(2.0).timeout
	var ok := true
	for g in [Vector2(27, 26), Vector2(27, 7), Vector2(28, 99), Vector2(82, 37), Vector2(86, 11), Vector2(132, 22)]:
		print("SOCORRO regiao ", g, " = '", nome_regiao(Iso.to_screen(g)), "'")
	player.global_position = Iso.to_screen(CAMPO_TESTE)
	var p0 := player.global_position
	player.facing = "E"
	player.esquivar()
	player.take_damage(40, "teste")
	var vida := player.hp
	await get_tree().create_timer(0.5).timeout
	var andou := player.global_position.distance_to(p0)
	print("SOCORRO esquiva andou=", int(andou), " vida=", int(vida), "/", int(player.max_hp), " recarga=", snappedf(player.esq_cd, 0.1))
	ok = ok and andou > 40.0 and vida >= player.max_hp - 0.5
	await get_tree().create_timer(1.0).timeout
	player.immortal_t = 0.0
	player.shield_hp = 0.0
	player.take_damage(999999, "teste")
	await get_tree().create_timer(1.5).timeout
	print("SOCORRO caido=", player.caido_t > 0.0, " morto=", player.dead, " anim=", player.anim, " aviso=", hud.caido_lbl.visible, " desistir=", hud.desistir_btn.visible)
	ok = ok and player.caido_t > 0.0 and player.dead
	player.receive_ally({"k": "rev", "de": "Amigo"})
	await get_tree().create_timer(0.3).timeout
	print("SOCORRO reanimado vivo=", not player.dead, " vida=", int(player.hp))
	ok = ok and not player.dead and player.hp > 0.0
	await get_tree().create_timer(2.5).timeout
	player.take_damage(999999, "teste")
	await get_tree().create_timer(0.3).timeout
	player.desistir()
	await get_tree().create_timer(4.0).timeout
	print("SOCORRO desistiu: vivo=", not player.dead, " voltou=", player.global_position.distance_to(player.spawn_pos) < 8.0)
	ok = ok and not player.dead
	print("SOCORRO OK" if ok else "SOCORRO FALHOU")


## Teste com dois jogos na mesma sala: --teste-dupla=cai | socorre.
func _teste_dupla(papel: String) -> void:
	var visto := false
	for i in 120:
		await get_tree().create_timer(1.0).timeout
		var outros: Array = NetSync.inst.remotes.values() if NetSync.inst else []
		if visto or papel == "socorre" or i % 5 == 0:
			print("DUPLA ", papel, " t=", i, " outros=", outros.size(), " caido=", outros.map(func(r): return r.caido), " eu=", int(player.hp), "/", int(player.max_hp), " resta=", int(player.caido_t))
		if papel == "cai":
			player.global_position = Iso.to_screen(VILA_CENTRO)
			if not outros.is_empty() and not visto:
				visto = true
				await get_tree().create_timer(3.0).timeout
				player.take_damage(999999, "teste")
				print("DUPLA cai: caido=", player.caido_t > 0.0)
			elif visto and not player.dead:
				print("DUPLA OK reanimado, vida=", int(player.hp))
				return
		else:
			for r in outros:
				if r.caido > 0:
					player.global_position = r.global_position + Vector2(40, 10)
					player.rev_segura = true
					print("DUPLA socorre: alvo=", player.rev_alvo != null, " prog=", snappedf(player.rev_prog, 0.1), " nome=", r.display_name, " visivel=", r.visible)
	print("DUPLA fim ", papel)


func faixa_de_nivel(pos: Vector2) -> Array:
	if _faixas.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/niveis_zonas.json"))
		_faixas = d if d is Dictionary else {"_": [0, 0]}
	return _faixas.get(nome_regiao(pos), [])


## Nível de um monstro posto no mapa: o escrito no posto; senão, um da faixa da área (sempre o
## mesmo para o mesmo lugar, em todos os jogos). Chefe fica no topo da faixa. 0 = o do tipo.
func nivel_do_posto(t: String, pos: Vector2, gp: Vector2, escrito := 0) -> int:
	if escrito > 0:
		return mini(escrito, 250)
	var f := faixa_de_nivel(pos)
	if f.is_empty():
		return 0
	if bool(Monster.TYPES[t].get("chefe", false)):
		return mini(250, int(f[1]) + 3)
	return int(f[0]) + posmod(int(gp.x) * 73 + int(gp.y) * 151, int(f[1]) - int(f[0]) + 1)


## Monstros postos à mão no editor (data/spawns.json): {tipo, pos, elite, respawn}.
func _spawn_fixos(n: int) -> int:
	var lista = JSON.parse_string(FileAccess.get_file_as_string(SPAWNS))
	for s in (lista if lista is Array else []):
		var t := str(s.get("tipo", ""))
		if not Monster.TYPES.has(t):
			continue
		var gp := CityData.v(s.get("pos", [0, 0]))
		if not map.walkable_grid(gp):
			gp = _free_tile(gp)
		var tela := Iso.to_screen(gp)
		var m := Monster.new().configure(t, tela, bool(s.get("elite", false)), 999, nivel_do_posto(t, tela, gp, int(s.get("nivel", 0))))
		m.respawn_fixo = float(s.get("respawn", 0.0))
		if s.get("saque") is Array:
			m.saque_fixo = s.saque
		if s.get("itens") is Array:
			m.itens_fixo = s.itens
		m.name = "Fixo_%d" % n
		m.idx = n
		entities.add_child(m)
		n += 1
	return n


## Peças com mais de um desenho (nome, nome2, nome3): o lugar no mapa escolhe qual.
const VARIANTES := {"arvore": 3, "arvore_outono": 2, "arvore_escura": 2, "arvore_morta": 2, "pinheiro": 2,
	"pinheiro_neve": 2, "samambaia": 2, "arbusto": 2, "flores": 3, "muralha_x": 3, "muralha_y": 3}


## Cidade, cais e fazendas: ali não nasce mato.
func sem_mato(t: Vector2i) -> bool:
	return CIDADE.grow(3).has_point(t) or PORTO.has_point(t) or FAZENDAS.has_point(t) or VilaIni.sem_mato(Vector2(t))


## Peça desenhada por código: a origem da imagem vai no ponto `og` da grade.
func piece(nm: String, og: Vector2, fpos: Vector2, fsize: Vector2, flip := false, shadow := true, sc := 1.0) -> Prop:
	if anchors.is_empty():
		var txt := FileAccess.get_file_as_string(OBJ + "ancoras.json")
		var parsed = JSON.parse_string(txt) if txt != "" else null
		anchors = parsed if parsed is Dictionary else {"_": 0}
	if VARIANTES.has(nm):
		var qual := 1 + absi(int(og.x * 31.0) ^ int(og.y * 57.0)) % int(VARIANTES[nm])
		if qual > 1:
			nm += str(qual)
	nm = Cenario.nome(map, nm, og)
	var novo: Array = Cenario.dados().get(nm, [])
	var peg := PackedVector2Array()
	if not novo.is_empty() and fsize.x > 0.06:  # mato que se atravessa continua sem colisão
		peg = Cenario.pegada(nm, flip, sc)
		var cx := Cenario.caixa(peg)
		fpos = og + cx.position
		fsize = cx.size
	# pedras e rochas: a colisão acompanha o tamanho da pedra desenhada (antes era um quadradinho
	# fixo no meio e o personagem entrava dentro da pedra)
	if novo.is_empty() and (nm.begins_with("pedra") or nm.begins_with("rochedo") or nm == "pedregulho"):
		var tex: Texture2D = load(OBJ + nm + ".png")
		if tex:
			var wpx := tex.get_width() * 0.5 * sc
			# rochas das paredes da caverna ficam dentro do próprio tile (não fecham passagens)
			var s := clampf(wpx / 64.0 * 0.58, 0.35, 1.0 if nm.begins_with("rochedo") else 1.25)
			fsize = Vector2(s, s)
			fpos = og - fsize * 0.5
	var p := Prop.new().setup("box", fpos, fsize, 60.0, Color(0.3, 0.2, 0.1))
	var a = anchors.get(nm)
	var an := Vector2(a[0], a[1]) if a is Array else Vector2(-1, -1)
	var center := Iso.to_screen(fpos + fsize * 0.5)
	# imagens desenhadas em resolução dupla: escala 0.5 no jogo
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if novo.is_empty():
		p.with_image(OBJ + nm + ".png", 0.5 * sc, Iso.to_screen(og) - center, flip, an)
	else:
		var arq := Cenario.DIR + nm + ".webp"
		p.with_image(arq, float(novo[2]) * sc, Iso.to_screen(og) - center, flip, Vector2(novo[0], novo[1]))
		if not peg.is_empty():
			p.pegada = Transform2D(0.0, og) * peg
		p.bloco = nm.begins_with("macico")
		if float(novo[3]) > 0.0:
			Prop._cuts[arq] = float(novo[3])
	if peg.is_empty():
		p.pegada = Cenario.forma(nm, fpos, fsize, flip)
		if nm == "poco_pedra" or nm == "fonte":
			p.add_to_group("agua_limpa")      # dá para encher o cantil
	p.casts_shadow = shadow
	p.trunk_solid = nm.begins_with("arvore") or nm.begins_with("pinheiro")
	entities.add_child(p)
	if Prop.BRILHA.has(nm) and p.tex != null:
		Prop.acender(p, nm, p.tex_foot, p._tex_rect(), flip)
	if p.trunk_solid and p.tex != null and not Rocha_.arv_estado.is_empty():
		Rocha_.reanexar.call_deferred(p)
	# variação natural (ART_DIRECTION: tom ±8%) para árvores, pedras e plantas não repetirem
	if nm.begins_with("arvore") or nm.begins_with("pedra") or nm.begins_with("rochedo") or nm.begins_with("pinheiro") or nm.begins_with("samambaia") or nm.begins_with("arbusto") or nm == "pedregulho" or nm.begins_with("macico"):
		var hsh := absi(int(og.x * 73.0) ^ int(og.y * 151.0))
		var v := 0.92 + float(hsh % 17) / 100.0
		var w := float((hsh / 17) % 9) / 100.0
		p.modulate = Color(v - w * 0.5, v, v - w, 1.0)
	return p


func _procurar_lugar(area: String, usados: Array, folga: int, dist_chefe: float, dist_outro: float) -> Vector2:
	var chefes: Array = []
	for reg in regioes:
		for b in reg.get("chefes", []):
			chefes.append(Vector2(float(b["pos"][0]), float(b["pos"][1])))
	var melhor := Vector2.ZERO
	var nota := -1.0
	for y in range(3, mini(map.h, CONT_Y) - 3):
		for x in range(3, map.base_w - 3):
			var gp := Vector2(x + 0.5, y + 0.5)
			if area == "vila":
				if x >= 58 or y >= 54 or gp.distance_to(VILA_CENTRO) < 15.0 or gp.distance_to(map.spawn) < 18.0:
					continue
			elif x < 58 or str(_region_for(map.enfeite(x, y), x, y).get("nome", "")) != area:
				continue
			if CIDADE.grow(6).has_point(Vector2i(x, y)):
				continue
			if chefes.any(func(q): return q.distance_to(gp) < dist_chefe) or usados.any(func(q): return q.distance_to(gp) < dist_outro):
				continue
			var livre := true
			for dy in range(-folga, folga + 1):
				for dx in range(-folga, folga + 1):
					if not map.walkable_grid(gp + Vector2(dx, dy)):
						livre = false
						break
				if not livre:
					break
			if not livre:
				continue
			var v := map.tile_rand(x, y, 77)
			if v > nota:
				nota = v
				melhor = gp
	return melhor


## Centro livre para um acampamento da área: chão caminhável em volta e longe dos chefes.
func _lugar_acampamento(area: String, usados: Array) -> Vector2:
	# primeiro exige espaço folgado; em áreas apertadas aceita menos
	for regra in [[2, 11.0, 18.0], [1, 9.0, 12.0], [1, 6.0, 8.0], [0, 5.0, 6.0]]:
		var p := _procurar_lugar(area, usados, int(regra[0]), float(regra[1]), float(regra[2]))
		if p != Vector2.ZERO:
			return p
	return Vector2.ZERO
