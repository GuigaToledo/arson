## Parte 15 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p14.gd"


func _tex_array(names: Array, normals := false) -> Texture2D:
	# PC (navegador ou não): sempre 1024, a qualidade máxima fica guardada; celular 512
	var sz := 512 if Settings.is_mobile() else 1024
	if Settings.safe_mode():
		sz = 256
	# celular: relevo do chão (normais) em tamanho mínimo, quase não aparece e economiza vídeo
	if normals and Settings.is_mobile():
		sz = 64
	var pad := maxi(4, sz / 32)
	var cell := sz + pad * 2
	var atlas := Image.create(cell * 3, cell * 3, false, Image.FORMAT_RGB8)
	for i in names.size():
		var nm: String = names[i]
		var path: String = nm if nm.begins_with("res://") else TEX + nm
		# as texturas do chão são importadas como imagem (não vão para a placa de vídeo sozinhas)
		var res = load(path + ".jpg")
		var im: Image = (res as Image).duplicate() if res is Image else (res as Texture2D).get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGB8)
		if im.get_width() != sz or im.get_height() != sz:
			im.resize(sz, sz, Image.INTERPOLATE_LANCZOS)
		var o := Vector2i((i % 3) * cell, (i / 3) * cell)
		# a textura no meio e pedaços dela mesma em volta (repete sem emenda)
		_blit_wrapped(atlas, im, o, sz, pad)
	atlas.generate_mipmaps()
	atlas_tile = sz
	atlas_pad = pad
	return ImageTexture.create_from_image(atlas)


## (borda, tamanho) de uma célula do último atlas, em fração do atlas (para o shader).
func _cell_uv() -> Vector2:
	var full := float((atlas_tile + atlas_pad * 2) * 3)
	return Vector2(atlas_pad / full, atlas_tile / full)


func _build_ground() -> void:
	var mat := ShaderMaterial.new()
	var simples := Settings.very_safe()
	mat.shader = load("res://shaders/terrain_simples.gdshader" if simples else "res://shaders/terrain.gdshader")
	DayNight.chao = mat
	var w := map.weight_textures()
	mat.set_shader_parameter("map_size", Vector2(map.w, map.h))
	mat.set_shader_parameter("w0", w[0])
	mat.set_shader_parameter("w1", w[1])
	mat.set_shader_parameter("neve", w[2])
	if not simples:
		# Visual Factory: texturas ambientCG em 1024 (512 no celular), 9 camadas com variações
		var vf := ["grama_a", "terra", "areia", "calcamento", "floresta_a", "rocha", "grama_b", "floresta_b", "cemiterio"]
		Boot.step("texturas do chão")
		mat.set_shader_parameter("cores", _tex_array(vf.map(func(x): return VF + x + "_c")))
		mat.set_shader_parameter("cell_c", _cell_uv())
		Boot.step("relevo do chão")
		mat.set_shader_parameter("normais", _tex_array(vf.map(func(x): return VF + x + "_n"), true))
		mat.set_shader_parameter("cell_n", _cell_uv())
		_ground_mat = mat
	var ground := Node2D.new()
	ground.name = "Chao"
	ground.z_index = -20
	add_child(ground)
	# em pedaços, para cada luz só afetar o pedaço próximo
	for cy in range(-MARGIN, map.h + MARGIN, CHUNK):
		for cx in range(-MARGIN, map.w + MARGIN, CHUNK):
			var p := Polygon2D.new()
			p.polygon = PackedVector2Array([g(cx, cy), g(cx + CHUNK, cy), g(cx + CHUNK, cy + CHUNK), g(cx, cy + CHUNK)])
			p.material = mat
			# no celular o Perf esconde os pedaços longe da tela (são mais de três mil)
			p.set_meta("area", Rect2(g(cx, cy + CHUNK).x, g(cx, cy).y, g(cx + CHUNK, cy).x - g(cx, cy + CHUNK).x, g(cx + CHUNK, cy + CHUNK).y - g(cx, cy).y))
			p.add_to_group("chao_pedacos")
			ground.add_child(p)


func _build_details() -> void:
	# caixotes e barris ao lado das casas
	for r: Rect2 in map.blocks("H"):
		var cx := Vector2(r.end.x + 0.55, r.position.y + 0.5)
		if map.walkable_grid(cx):
			piece("caixotes", cx, cx - Vector2(0.32, 0.32), Vector2(0.8, 0.64))
		var bx := Vector2(r.end.x + 0.45, r.position.y + 1.5)
		if map.walkable_grid(bx):
			piece("barril", bx, bx - Vector2(0.23, 0.23), Vector2(0.46, 0.46))

## Há prédio (chão 'I') a até 2 tiles? Árvores não crescem junto das paredes (a copa cobriria o telhado).
func _perto_predio(x: int, y: int) -> bool:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if map.at(x + dx, y + dy) == "I":
				return true
	return false


func _build_buildings() -> void:
	# casas (desenhadas por código), alternando modelo e lado
	var k := 0
	for r: Rect2 in map.blocks("H"):
		var og := r.position + Vector2(0.15, 0.15)
		var p := piece("casa" if k % 2 == 0 else "casa2", og, r.position + Vector2(0.1, 0.1), r.size - Vector2(0.2, 0.2), k % 3 == 1)
		if r.position.y < 58 or CASAS_LUZ.has(r.position):
			var door := LightKit.make(Color(1.0, 0.6, 0.25), 0.7, 1.1, false, 0.1)
			door.position = Iso.to_screen(r.end) - p.position + Vector2(0, -30)
			p.add_child(door)
		k += 1
	# templo de pedra com torre do sino
	for r: Rect2 in map.blocks("T"):
		var t := piece("templo", r.position, r.position + Vector2(0.05, 0.05), Vector2(5.8, 2.85))
		t.name = "Templo"
		var tower := StaticBody2D.new()
		var cp := CollisionPolygon2D.new()
		var t0 := r.position + Vector2(5.75, 0.58)
		cp.polygon = PackedVector2Array([Iso.to_screen(t0), Iso.to_screen(t0 + Vector2(1.55, 0)), Iso.to_screen(t0 + Vector2(1.55, 1.55)), Iso.to_screen(t0 + Vector2(0, 1.55))])
		tower.add_child(cp)
		add_child(tower)
	# árvores, pinheiros e pedras espalhados conforme o terreno
	var kinds := ["arvore", "arvore_outono", "arvore_escura"]
	for y in mini(map.h, CONT_Y):
		for x in map.base_w:
			var ch := map.enfeite(x, y)
			var r1 := map.tile_rand(x, y)
			var j := Vector2(map.tile_rand(x, y, 1), map.tile_rand(x, y, 2)) * 0.6 + Vector2(0.2, 0.2)
			var og := Vector2(x, y) + j
			var flip := map.tile_rand(x, y, 4) > 0.5
			var sc := 0.85 + map.tile_rand(x, y, 3) * 0.35
			if _perto_predio(x, y):
				continue
			if (ch == "f" and r1 < 0.26) or (ch == "." and r1 < 0.025):
				var nm: String = kinds[int(map.tile_rand(x, y, 5) * 3) % 3] if map.tile_rand(x, y, 6) > 0.25 else "pinheiro"
				var tr := piece(nm, og, og - Vector2(0.17, 0.17), Vector2(0.34, 0.34), flip, false, sc)
				tr.fade_when_behind = true
			elif ch == "r" and r1 < 0.12:
				piece("pinheiro" if map.tile_rand(x, y, 7) > 0.6 else ("pedra" if flip else "pedra2"), og, og - Vector2(0.3, 0.3), Vector2(0.6, 0.6), flip, false, sc)
			elif ch == "." and r1 > 0.985:
				piece("pedra2", og, og - Vector2(0.25, 0.25), Vector2(0.5, 0.5), flip, false, 0.7)
			elif (ch == "f" and r1 < 0.29) or (ch == "." and r1 < 0.04):
				piece("arbusto" if ch == "f" else "flores", og, og, Vector2(0.05, 0.05), flip, false, sc)
## Baú (e placa) de cada casa à venda, no lugar do baú desenhado no interior.
func _build_casas() -> void:
	var ferraria: Building = predios.get("ferraria")
	if ferraria != null:
		load("res://scripts/world/oficina.gd").montar(self, ferraria)
		load("res://scripts/world/oficina.gd").bancada(self, ferraria, false)
	load("res://scripts/world/oficina.gd").pedras(self)
	load("res://scripts/world/oficina.gd").criadouro(self)
	load("res://scripts/world/cemiterio.gd").montar(self)
	load("res://scripts/world/colmeia.gd").espalhar(self)
	add_child(load("res://scripts/game/relogio.gd").new())
	load("res://scripts/world/oficina.gd").plantacao(self)
	var sitios = load("res://scripts/world/sitios.gd").new()  # os que o jogador ergueu
	sitios.ilha = self
	add_child(sitios)
	if predios.has("joalheiro"):  # a joalheria da Rubi
		load("res://scripts/world/oficina.gd").bancada(self, predios["joalheiro"], false, "joalheria", "mov_joalheria", Vector2(-1, -1))
	if predios.has("casa_elyra"):  # a biblioteca de Corvin: escrever e encantar livros
		load("res://scripts/world/oficina.gd").bancada(self, predios["casa_elyra"], false, "escrita", "mov_escrita", Vector2(-1, -1))
	if predios.has("casa_zaira"):  # a casa da Zaira: papel e livros (pilão, prensa e montagem)
		load("res://scripts/world/oficina.gd").bancada(self, predios["casa_zaira"], false, "livraria", "mov_prensa", Vector2(-1, -1))
	if predios.has("casa_lira"):  # a casa da Aveline: junta a varinha com a pedra e encanta
		load("res://scripts/world/oficina.gd").bancada(self, predios["casa_lira"], false, "uniao", "mov_mesa_trabalho", Vector2(-1, -1))
	if predios.has("casa_tarek"):  # a tecelagem de Joana e Mara
		load("res://scripts/world/oficina.gd").bancada(self, predios["casa_tarek"], false, "tear", "mov_tear", Vector2(-1, -1))
		load("res://scripts/world/oficina.gd").bancada(self, predios["casa_tarek"], false, "corte", "mov_corte", Vector2(-1, -1), 1)
	if predios.has("casa_12"):  # a casa do Caio e do Tobias, os lenhadores, é a serraria
		load("res://scripts/world/oficina.gd").bancada(self, predios["casa_12"], false, "marcenaria", "mov_serra", Vector2(-1, -1))
		load("res://scripts/world/oficina.gd").bancada(self, predios["casa_12"], false, "curtume", "mov_curtume", Vector2(-1, -1), 1)
	load("res://scripts/world/vila_mundo.gd").oficinas(self)
	for casa_id in HouseStore.casas():
		if predios.has(casa_id):
			load("res://scripts/world/oficina.gd").bancada(self, predios[casa_id], true)
	for id in HouseStore.casas():
		var b: Building = predios.get(id)
		if b == null:
			continue
		var canto := b.medida() * 0.5
		for mv in b.moveis():
			if str(mv[0]) == "mov_bau":
				canto = Vector2(float(mv[1]) + float(mv[3]) * 0.5, float(mv[2]) + float(mv[4]) * 0.5)
		var h := HouseChest.new()
		h.id = id
		h.predio = b
		h.position = Iso.to_screen(b.og + b.local(canto)) + Vector2(0, 2)
		h.acordar = Iso.to_screen(b.npc_spot())
		entities.add_child(h)


## Portões da muralha (vãos de 4 tiles, abrem para dentro).
func _build_portoes() -> void:
	for d: Dictionary in CityData.lista("portoes"):
		var gt := Gate.new()
		var r: Array = d.vao
		gt.rect = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
		gt.inward = CityData.v(d.dentro)
		gt.build(self, entities)


## Muralhas (M) em segmentos de 2 tiles, quinas (pilar onde duas direções se encontram) e
## torres (Q, blocos de 3x3), lidos do mapa.
func _build_muralhas() -> void:
	var feitos := {}
	var e_mur := func(x: int, y: int) -> bool: return map.at(x, y) == "M" and not feitos.has(Vector2i(x, y))
	# quinas primeiro: saem das corridas retas e ganham a peça própria
	var quinas: Array = []
	for y in map.h:
		for x in map.w:
			if map.at(x, y) != "M":
				continue
			var hz := "MQ".contains(map.at(x - 1, y)) or "MQ".contains(map.at(x + 1, y))
			var vt := "MQ".contains(map.at(x, y - 1)) or "MQ".contains(map.at(x, y + 1))
			if hz and vt:
				quinas.append(Vector2i(x, y))
	for q: Vector2i in quinas:
		feitos[q] = true
	for y in map.h:
		for x in map.w:
			if not e_mur.call(x, y):
				continue
			var horiz := "MQ".contains(map.at(x - 1, y)) or "MQ".contains(map.at(x + 1, y))
			if horiz:
				var n := 0
				while e_mur.call(x + n, y):
					feitos[Vector2i(x + n, y)] = true
					n += 1
				var i := 0
				while i < n:
					var px := mini(x + i, x + n - 2) if n >= 2 else x
					piece("muralha_x", Vector2(px, y), Vector2(px, y), Vector2(mini(2, n), 1), false, false)
					i += 2
			else:
				var n2 := 0
				while e_mur.call(x, y + n2) and not "MQ".contains(map.at(x - 1, y + n2)) and not "MQ".contains(map.at(x + 1, y + n2)):
					feitos[Vector2i(x, y + n2)] = true
					n2 += 1
				var j := 0
				while j < n2:
					var py := mini(y + j, y + n2 - 2) if n2 >= 2 else y
					piece("muralha_y", Vector2(x, py), Vector2(x, py), Vector2(1, mini(2, n2)), false, false)
					j += 2
	for q: Vector2i in quinas:
		var qp := piece("muralha_quina", Vector2(q), Vector2(q), Vector2.ONE, false, false)
		qp.name = "Quina_%d_%d" % [q.x, q.y]
	# torres por último (aparecem na frente das muralhas que encostam nelas)
	for r: Rect2 in map.blocks("Q"):
		var area: Array = CityData.tudo().get("castelo", [0, 0, 0, 0])
		var castelo := Rect2(float(area[0]), float(area[1]), float(area[2]), float(area[3])).has_point(r.position)
		var t := piece("torre_castelo" if castelo else "torre_cidade", r.position, r.position, r.size, false, false)
		t.name = "Torre"


## Prédios entráveis da cidade (data/predios.json, gerado por ferramentas/gerar_cidade.py).
func _build_cidade() -> void:
	var lst = JSON.parse_string(FileAccess.get_file_as_string("res://data/predios.json"))
	for d in (lst if lst is Array else []):
		var b := Building.new()
		b.id = str(d["id"])
		b.tipo = str(d["tipo"])
		b.rect = Rect2(float(d["x"]), float(d["y"]), float(d["w"]), float(d["h"]))
		b.sem_porta = b.id.begins_with("vila_") or not bool(d.get("porta", true))
		b.giro = bool(d.get("giro", false))
		b.usar_arrumacao(d)
		# foto de teste (?teste=girar): vira duas casas só nesta partida
		if "--teste-girar" in _test_args() and ["casa_nadira", "casa_tarek"].has(b.id):
			b.giro = true
			b.rect.size = Vector2(b.rect.size.y, b.rect.size.x)
		add_child(b)
		b.build(self, fundos, entities)
		predios[b.id] = b
	_build_muralhas()
	_build_portoes()
	_build_casas()
	# lampiões
	for c: Vector2 in CityData.pontos(CityData.lista("lampioes")):
		if not map.walkable_grid(c):
			continue
		var post := piece("lampiao", c, c - Vector2(0.07, 0.07), Vector2(0.14, 0.14), false, false)
		var l := LightKit.make(Color(1.0, 0.65, 0.3), 1.0, 1.7, false, 0.12)
		l.range_item_cull_mask = 3
		l.position = post.tex_foot + Vector2(25, -85)
		post.add_child(l)
	# poços, tendas, bancos e enfeites
	for o: Dictionary in CityData.lista("objetos"):
		var col := Vector2(float(o.cx), float(o.cy))
		var tam := Vector2(float(o.w), float(o.h))
		if not map.walkable_grid(col + tam * 0.5) and not bool(o.get("agua", false)):
			continue
		var onde := Vector2(float(o.x), float(o.y))
		if o.get("chao", false):      # tábuas do píer: chão pintado, anda-se por cima
			_piso(str(o.nome), onde)
			continue
		var pc := piece(str(o.nome), onde, col, tam, bool(o.get("flip", false)), bool(o.get("sombra", true)), float(o.get("escala", 1.0)))
		if str(o.nome) == "moinho" and anchors.get("moinho_pas") is Array:
			load("res://scripts/world/moinho.gd").por(pc, onde, anchors["moinho_pas"])
		elif str(o.nome).begins_with("barco"):  # balança na água
			var balanco := pc.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			balanco.tween_property(pc, "position:y", pc.position.y + 3.0, 1.7 + fmod(onde.x, 0.6))
			balanco.tween_property(pc, "position:y", pc.position.y, 1.7 + fmod(onde.x, 0.6))


func _piso(nome: String, onde: Vector2) -> void:
	var t: Texture2D = load("res://assets/objetos/%s.png" % nome)
	if t == null:
		return
	var a: Array = anchors.get(nome, [0, 0])
	var sp := Sprite2D.new()
	sp.texture = t
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.centered = false
	sp.scale = Vector2(0.5, 0.5)
	sp.offset = -Vector2(float(a[0]), float(a[1]))
	sp.position = Iso.to_screen(onde)
	fundos.add_child(sp)


func _build_lights() -> void:
	pass  # os lampiões e fogueiras da cidade vêm de cidade.json e dos prédios


## Brilhos do mapa: cogumelos verdes nas florestas, cristais coloridos nas cavernas,
## poças de lava no meio dos morros de pedra.
func _build_glow() -> void:
	var n := [0, 0, 0]
	for y in mini(map.h, CONT_Y):
		for x in map.base_w:
			var ch := map.enfeite(x, y)
			var r := map.tile_rand(x, y, 41)
			var j := Vector2(map.tile_rand(x, y, 42), map.tile_rand(x, y, 43)) * 0.6 + Vector2(0.2, 0.2)
			var gp := Vector2(x, y) + j
			match ch:
				"f", "j":
					if r < 0.018:
						GlowProps.mushrooms(entities, Iso.to_screen(gp), x * 131 + y * 7)
						n[0] += 1
				"k":
					if r < 0.045:
						GlowProps.crystal(entities, Iso.to_screen(gp), x * 17 + y * 3)
						n[1] += 1
				"l":
					pass  # a lava do mapa é um rio só (scripts/world/lava_campo.gd), montado depois do laço
				"r":
					# lava só nas colinas de pedra do continente (longe da vila)
					if r < 0.3 and (x >= 58 or y >= 58):
						var rn := 0
						for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
							if map.at(x + d.x, y + d.y) == "r":
								rn += 1
						if rn >= 3:
							GlowProps.lava_pool(entities, Iso.to_screen(Vector2(x + 0.5, y + 0.5)), x * 7 + y * 13, 44.0 + r * 120.0)
							n[2] += 1
	# lava do mapa: tiles juntos viram um rio contínuo
	n[2] += load("res://scripts/world/lava_campo.gd").construir(entities, map.base_w, map.h, func(lx: int, ly: int) -> bool:
		return lx >= 0 and ly >= 0 and lx < map.w and ly < map.h and map.at(lx, ly) == "l")
	print("brilhos: %d cogumelos, %d cristais, %d poças de lava" % n)


func _build_regions() -> void:
	var cj = JSON.parse_string(FileAccess.get_file_as_string("res://data/continente.json"))
	continente = cj if cj is Dictionary else {}
	if not continente.is_empty():
		continente_decor = ContinentDecor.new()
		continente_decor.ilha = self
		continente_decor.y0 = CONT_Y
		add_child(continente_decor)
	var txt := FileAccess.get_file_as_string("res://data/regioes.json")
	var parsed = JSON.parse_string(txt) if txt != "" else null
	regioes = parsed if parsed is Array else []
	for y in mini(map.h, CONT_Y):
		for x in map.base_w:
			if x < 58:
				continue
			var ch := map.enfeite(x, y)
			var r1 := map.tile_rand(x, y, 21)
			var r2 := map.tile_rand(x, y, 22)
			var j := Vector2(map.tile_rand(x, y, 1), map.tile_rand(x, y, 2)) * 0.6 + Vector2(0.2, 0.2)
			var og := Vector2(x, y) + j
			var flip := map.tile_rand(x, y, 4) > 0.5
			var sc := 0.85 + map.tile_rand(x, y, 3) * 0.35
			match ch:
				"g":
					if r1 < 0.11:
						piece(["lapide", "lapide_cruz", "cruz"][int(r2 * 3.0)], og, og - Vector2(0.15, 0.08), Vector2(0.3, 0.16), flip, false)
					elif r1 < 0.14:
						var dt := piece("arvore_morta", og, og - Vector2(0.15, 0.15), Vector2(0.3, 0.3), flip, false, sc)
						dt.fade_when_behind = true
					elif r1 > 0.98:
						piece("ossos", og, og, Vector2(0.05, 0.05), flip, false)
				"R":
					var edge := false
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if map.walkable_grid(Vector2(x + d.x + 0.5, y + d.y + 0.5)):
							edge = true
					if edge or r1 < 0.15:
						piece("rochedo" if r2 < 0.5 else "rochedo2", Vector2(x + 0.5, y + 0.5), Vector2(x + 0.1, y + 0.1), Vector2(0.8, 0.8), flip, false, 0.9 + r2 * 0.3)
				"k":
					# chão livre: sem estalagmites (a caverna é um salão aberto)
					if r1 > 0.985:
						piece("ossos", og, og, Vector2(0.05, 0.05), flip, false)
				"j":
					if r1 < 0.15:
						var nm: String = ["arvore_selva", "arvore_selva2", "arvore_escura"][int(r2 * 3.0)]
						var jt := piece(nm, og, og - Vector2(0.2, 0.2), Vector2(0.4, 0.4), flip, false, sc)
						jt.fade_when_behind = true
					elif r1 < 0.22:
						piece("samambaia", og, og, Vector2(0.05, 0.05), flip, false, sc)
				"y", "r":
					if r1 < (0.05 if ch == "y" else 0.09):
						piece("pedregulho", og, og - Vector2(0.4, 0.4), Vector2(0.8, 0.8), flip, false, sc)
	# cripta no meio do cemitério
	var cg := Vector2(85.0, 7.0)
	if map.at(int(cg.x), int(cg.y)) == "g":
		piece("cripta", cg, cg, Vector2(1.67, 1.41))
	# acampamentos: fogueira no centro, tendas em volta, totens e paliçadas nas bordas
	for ch in CAMPS:
		var c: Vector2 = CAMPS[ch]
		var camp := piece("fogueira", c, c - Vector2(0.4, 0.4), Vector2(0.8, 0.8), false, false)
		camp.fade_when_behind = false
		Fx.fire(camp, camp.tex_foot + Vector2(0, -6), 0.5)
		var fl := LightKit.make(Color(1.0, 0.55, 0.2), 1.2, 2.2, false, 0.2)
		fl.range_item_cull_mask = 3
		fl.position = camp.tex_foot + Vector2(0, -12)
		camp.add_child(fl)
		var tent := "tenda_orc" if ch == "o" else "tenda_couro"
		for k in 4:
			var a := k * PI * 0.5 + 0.6
			var tp := c + Vector2(cos(a), sin(a)) * 3.4
			if map.walkable_grid(tp):
				piece(tent, tp, tp - Vector2(0.65, 0.65), Vector2(1.3, 1.3), k % 2 == 1)
		for k in 3:
			var a2 := k * TAU / 3.0 + 1.3
			var tt := c + Vector2(cos(a2), sin(a2)) * 1.9
			if map.walkable_grid(tt):
				piece("totem" if ch != "y" else "pedregulho", tt, tt - Vector2(0.15, 0.15), Vector2(0.3, 0.3), false, false)
		if ch != "y":
			var x0 := c.x - 6.0
			while x0 < c.x + 5.0:
				for yy in [c.y - 6.5, c.y + 6.0]:
					var pp := Vector2(x0, yy)
					if map.walkable_grid(pp + Vector2(1.0, 0)) and map.at(int(pp.x + 1.0), int(pp.y)) != ":":
						piece("palicada", pp, pp, Vector2(1.8, 0.25), false, false)
				x0 += 2.1
