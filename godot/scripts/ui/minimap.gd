extends Control
## Minimapa (canto de cima à direita do HUD).
## Textura de 1 pixel por tile, no mesmo losango isométrico da tela, centrada no jogador.

## WorldMap (godot/scripts/world/world_map.gd): .w, .h, .at(x, y) -> String (1 caractere por tile).
var map
## Jogador (Player): .global_position, .facing (String "E","SE","S",...), .dead.
var player: Node2D

var _tex: ImageTexture
## Névoa (o que já foi percorrido); a mesma para o minimapa e o mapa grande.
var neblina: RefCounted
var slot := 1
## Mapa grande: mostra o mundo inteiro (só o explorado).
var inteiro := false
## Objetivo da missão seguida (posição no mundo); Vector2.INF = sem seta.
var alvo := Vector2.INF
var _ex := Vector2.ZERO
var _ey := Vector2.ZERO
var _origem := Vector2.ZERO
var _acc := 0.0

## No máximo 10 redesenhos por segundo.
const INTERVALO := 0.25
## Tiles de grade até a borda esquerda/direita (em cima e embaixo cabe cerca do dobro, pelo 2:1).
const RAIO_TILES := 45.0
const MOLDURA := UiKit.FIO
const FUNDO := Color(0, 0, 0, 0.6)
const COR_NENHUMA := Color(0.13, 0.12, 0.12)

const C_AGUA := Color(0.07, 0.13, 0.22)
const C_AREIA := Color(0.46, 0.40, 0.26)
const C_GRAMA := Color(0.22, 0.32, 0.16)
const C_TERRA := Color(0.36, 0.28, 0.17)
const C_CALCA := Color(0.56, 0.53, 0.48)
const C_FLORESTA := Color(0.10, 0.22, 0.10)
const C_SELVA := Color(0.05, 0.14, 0.07)
const C_ROCHA := Color(0.33, 0.31, 0.29)
const C_PAREDE := Color(0.04, 0.04, 0.045)
const C_CAVERNA := Color(0.18, 0.16, 0.15)
const C_CINZA := Color(0.26, 0.2, 0.18)
const C_ARENA := Color(0.34, 0.2, 0.14)
const C_LAVA := Color(0.95, 0.38, 0.08)
const C_CEMITERIO := Color(0.22, 0.26, 0.20)
const C_CASA := Color(0.40, 0.25, 0.13)
const C_TEMPLO := Color(0.58, 0.46, 0.18)
const C_PONTE := Color(0.45, 0.32, 0.16)
const C_CAMP_B := Color(0.34, 0.26, 0.15)
const C_CAMP_O := Color(0.30, 0.20, 0.12)
const C_CAMP_Y := Color(0.40, 0.32, 0.17)


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = TEXTURE_FILTER_NEAREST


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = TEXTURE_FILTER_NEAREST
	if _tex != null:
		queue_redraw()


func setup(m, p) -> void:
	map = m
	player = p
	_montar()
	queue_redraw()


## Monta a textura inteira uma vez (1 pixel por tile).
func _montar() -> void:
	_tex = null
	if map == null:
		return
	var mw: int = int(map.w)
	var mh: int = int(map.h)
	if mw < 1 or mh < 1:
		return
	var img := Image.create(mw, mh, false, Image.FORMAT_RGBA8)
	for y in mh:
		for x in mw:
			var ch: String = str(map.at(x, y))
			img.set_pixel(x, y, _cor(ch))
	if neblina != null:
		if neblina.textura == null:
			neblina.montar(img, slot)
		_tex = neblina.textura
	else:
		_tex = ImageTexture.create_from_image(img)


func _cor(ch: String) -> Color:
	match ch:
		"~":
			return C_AGUA
		",":
			return C_AREIA
		".", "@":
			return C_GRAMA
		":":
			return C_TERRA
		"#":
			return C_CALCA
		"n":
			return Color(0.78, 0.83, 0.9)
		"f":
			return C_FLORESTA
		"j":
			return C_SELVA
		"r":
			return C_ROCHA
		"R":
			return C_PAREDE
		"k":
			return C_CAVERNA
		"v", "w":
			return C_CINZA
		"z":
			return C_ARENA
		"l":
			return C_LAVA
		"g":
			return C_CEMITERIO
		"H", "I", "Q", "M":
			return C_CASA
		"T":
			return C_TEMPLO
		"=":
			return C_PONTE
		"b":
			return C_CAMP_B
		"o":
			return C_CAMP_O
		"y":
			return C_CAMP_Y
		_:
			return COR_NENHUMA


func _process(delta: float) -> void:
	_acc += delta
	if _acc < INTERVALO:
		return
	_acc = 0.0
	if neblina != null and not inteiro and player != null and is_instance_valid(player):
		neblina.revelar(Iso.to_grid(player.global_position))
	queue_redraw()


func _exit_tree() -> void:
	if neblina != null:
		neblina.salvar()


## Nomes já escritos neste desenho: um nome novo procura um lado livre e, se não houver, não sai por cima dos outros.
var _nomes: Array = []
## Bolinhas do desenho anterior: o nome evita cobrir a bolinha de outro lugar enquanto houver um lado livre.
var _bolas: Array = []
var _bolas_agora: Array = []
## Dentro da aba Mapa do menu a dica de fechar não aparece.
var na_aba := false


func _nome(p: Vector2, r: float, texto: String, cor: Color) -> void:
	var fonte := ThemeDB.fallback_font
	var w := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	_bolas_agora.append(p)
	for d in [[r + 3, 4.0, true], [-r - 3 - w, 4.0, true], [-w * 0.5, -r - 4, true], [-w * 0.5, r + 12, true], [r + 3, 4.0, false], [-r - 3 - w, 4.0, false], [-w * 0.5, -r - 4, false], [-w * 0.5, r + 12, false]]:
		var q := p + Vector2(float(d[0]), float(d[1]))
		var ret := Rect2(q.x - 1, q.y - 9, w + 2, 12)
		if q.x < 4.0 or q.x + w > size.x - 4.0 or _nomes.any(func(o: Rect2): return o.intersects(ret)):
			continue
		if bool(d[2]) and _bolas.any(func(o: Vector2): return o.distance_to(p) > 1.0 and ret.grow(2.0).has_point(o)):
			continue
		_nomes.append(ret)
		draw_string_outline(fonte, q, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color.BLACK)
		draw_string(fonte, q, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, cor)
		return


func _draw() -> void:
	_nomes.clear()
	_bolas = _bolas_agora
	_bolas_agora = []
	if size.x < 2.0 or size.y < 2.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), FUNDO, true)
	if _tex != null and player != null and is_instance_valid(player):
		_projecao()
		# Losango: eixo X da grade = (1, 0.5)*k, eixo Y = (-1, 0.5)*k. O jogador cai no centro.
		draw_set_transform_matrix(Transform2D(_ex, _ey, _origem))
		draw_texture(_tex, Vector2.ZERO)
		draw_set_transform_matrix(Transform2D())
		_marcadores()
		_portais()
		_lojas()
		_estacoes()
		_rota()
		_seta()
		_objetivo()
	if _bolas.size() != _bolas_agora.size():
		queue_redraw.call_deferred()      # primeira vez: agora já sabe onde ficam as bolinhas
	_moldura()
	if inteiro and not na_aba:
		var fonte := ThemeDB.fallback_font
		draw_string_outline(fonte, Vector2(18, 28), "Mapa — toque num ponto para ir até lá · X ou M fecham", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color.BLACK)
		draw_string(fonte, Vector2(18, 28), "Mapa — toque num ponto para ir até lá · X ou M fecham", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiKit.TEXTO)


## k deixa uns 45 tiles de raio na horizontal, seja qual for o size do Control.
func _projecao() -> void:
	var meio: float = minf(size.x, size.y) * 0.5
	var k: float = meio / (RAIO_TILES * sqrt(2.0))
	var g: Vector2 = Iso.to_grid(player.global_position)
	if inteiro:
		# o losango do mundo inteiro cabe na área
		# mostra só o mapa onde o jogador está: o principal ou o das ilhas
		var x0 := 0.0
		var x1 := float(map.base_w)
		if g.x >= x1:
			x0 = x1
			x1 = float(map.w)
		var lado := x1 - x0 + float(map.h)
		k = minf(size.x / lado, size.y * 2.0 / lado) * 0.98
		g = Vector2((x0 + x1) * 0.5, map.h * 0.5)
	_ex = Vector2(1.0, 0.5) * k
	_ey = Vector2(-1.0, 0.5) * k
	_origem = size * 0.5 - _ex * g.x - _ey * g.y


## Posição de tela (mundo) -> ponto local do minimapa, com a mesma projeção da textura.
func _no_mapa(tela: Vector2) -> Vector2:
	var g: Vector2 = Iso.to_grid(tela)
	return _origem + _ex * g.x + _ey * g.y


## Ponto local do mapa -> posição no mundo (tela), pela mesma projeção do desenho.
func local_para_mundo(p: Vector2) -> Vector2:
	if player == null or not is_instance_valid(player):
		return Vector2.INF
	_projecao()
	var d := p - _origem
	var det := _ex.x * _ey.y - _ex.y * _ey.x
	return Iso.to_screen(Vector2((d.x * _ey.y - d.y * _ey.x) / det, (_ex.x * d.y - _ex.y * d.x) / det))


func _dentro(p: Vector2) -> bool:
	return p.x >= 3.0 and p.y >= 3.0 and p.x <= size.x - 3.0 and p.y <= size.y - 3.0


func _marcadores() -> void:
	var arvore := get_tree()
	if arvore == null:
		return
	_monstros(arvore)
	_pontos(arvore, "npcs", Color(0.95, 0.95, 0.92), 1.8, true)
	_jogadores(arvore)
	for b in arvore.get_nodes_in_group("baus"):
		var q: Vector2 = _no_mapa(b.global_position)
		if _dentro(q) and (neblina == null or neblina.visto(Iso.to_grid(b.global_position))):
			draw_rect(Rect2(q - Vector2(3, 2.5), Vector2(6, 5)), Color(0.2, 0.12, 0.02), true)
			draw_rect(Rect2(q - Vector2(2, 1.5), Vector2(4, 3)), Color(1.0, 0.82, 0.3) if not b.aberto else Color(0.45, 0.4, 0.3), true)


## Marcas das lojas e dos NPCs com função: letra, cor e nome (o nome só no mapa grande).
const SERVICOS := {
	"oficios": ["O", Color(0.35, 0.85, 0.7), "Casa dos Ofícios"],
	"mercador": ["$", Color(1.0, 0.82, 0.25), "Mercador"],
	"ferreiro": ["F", Color(1.0, 0.5, 0.2), "Ferreiro"],
	"botica": ["+", Color(0.95, 0.35, 0.45), "Botica"],
	"joalheiro": ["J", Color(0.4, 0.9, 1.0), "Joalheria"],
	"tecelagem": ["T", Color(0.65, 0.5, 1.0), "Tecelagem"],
	"padaria": ["P", Color(0.95, 0.75, 0.5), "Padaria"],
	"biblioteca": ["B", Color(0.55, 0.75, 1.0), "Biblioteca"],
	"peixaria": ["P", Color(0.6, 0.85, 1.0), "Peixaria"],
	"papelaria": ["Z", Color(0.9, 0.9, 0.6), "Papel e livros"],
	"lenhador": ["L", Color(0.6, 0.85, 0.35), "Serraria"],
	"druida": ["D", Color(0.45, 0.9, 0.8), "Druida"],
	"elfa": ["G", Color(0.45, 0.9, 0.55), "Guilda"],
	"sacerdotisa": ["+", Color(0.6, 0.9, 1.0), "Templo"],
}


## Chave de SERVICOS de um NPC ("" = não tem função).
static func servico(n: Node) -> String:
	if n.has_meta("loja"):
		return str(n.get_meta("loja"))
	var r := str(n.get("role"))
	return r if SERVICOS.has(r) else ""


## Símbolo escuro dentro da marca (sem letras): moeda, bigorna, carretel, pão, espadas, cruz.
func _simbolo_mapa(p: Vector2, r: float, s: String) -> void:
	var c := UiKit.NOITE
	match s:
		"mercador":
			draw_arc(p, r * 0.6, 0, TAU, 12, c, 1.0)
			draw_line(p + Vector2(0, -r * 0.5), p + Vector2(0, r * 0.5), c, 1.0)
		"ferreiro":
			draw_rect(Rect2(p + Vector2(-r, -r * 0.5), Vector2(r * 2.0, r * 0.7)), c)
			draw_rect(Rect2(p + Vector2(-r * 0.4, r * 0.2), Vector2(r * 0.8, r * 0.6)), c)
		"botica":
			draw_circle(p + Vector2(0, r * 0.3), r * 0.6, c)
			draw_line(p + Vector2(0, -r), p, c, 1.6)
		"joalheiro":
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.8, 0), p + Vector2(0, r), p + Vector2(-r * 0.8, 0)]), c)
		"tecelagem":
			draw_line(p + Vector2(-r, -r * 0.5), p + Vector2(r, -r * 0.5), c, 1.0)
			draw_line(p + Vector2(-r, r * 0.5), p + Vector2(r, r * 0.5), c, 1.0)
			draw_line(p + Vector2(-r * 0.6, 0), p + Vector2(r * 0.6, 0), c, 1.4)
		"padaria":
			draw_circle(p, r * 0.8, c)
		"biblioteca":
			draw_rect(Rect2(p + Vector2(-r, -r * 0.6), Vector2(r * 2.0, r * 1.2)), c)
			draw_line(p + Vector2(0, -r * 0.6), p + Vector2(0, r * 0.6), Color(0.55, 0.75, 1.0), 1.0)
		"elfa":
			draw_line(p + Vector2(-r, -r), p + Vector2(r, r), c, 1.2)
			draw_line(p + Vector2(r, -r), p + Vector2(-r, r), c, 1.2)
		"sacerdotisa":
			draw_line(p + Vector2(0, -r), p + Vector2(0, r), c, 1.4)
			draw_line(p + Vector2(-r * 0.7, -r * 0.2), p + Vector2(r * 0.7, -r * 0.2), c, 1.4)
		_:
			draw_circle(p, r * 0.5, c)


## Portais: cheio = ativado, vazado = ainda não (o da cidade é roxo, os de área são verdes).
func _portais() -> void:
	var arvore := get_tree()
	if arvore == null:
		return
	for n in arvore.get_nodes_in_group("portais"):
		if not is_instance_valid(n) or not (n is Node2D):
			continue
		var p: Vector2 = _no_mapa((n as Node2D).global_position)
		if not _dentro(p):
			continue
		var campo: bool = n.has_meta("area")
		var ativo: bool = not campo or (player.get("pontos") is Dictionary and player.pontos.has(str(n.get_meta("area"))))
		var cor := Color(0.3, 0.9, 0.7) if campo else Color(0.75, 0.5, 1.0)
		var r := 4.2 if inteiro else 3.0
		ElemArt.circle(self, p, r + 1.0, Color(0.03, 0.04, 0.06))
		if ativo:
			ElemArt.circle(self, p, r, cor)
			ElemArt.circle(self, p, r * 0.45, Color(0.04, 0.1, 0.12))
		else:
			ElemArt.arc(self, p, r - 0.6, 0, TAU, 14, cor, 1.4)
		if inteiro:
			var nome: String = str(n.get_meta("area")) if campo else str(n.get("titulo"))
			_nome(p, r, nome, cor if ativo else Color(0.62, 0.72, 0.74))


const Cemiterio := preload("res://scripts/world/cemiterio.gd")
const ESTACOES := {
	"forja": "Forja", "bigorna": "Bigorna", "joalheria": "Joalheria", "marcenaria": "Serraria (bancada)",
	"curtume": "Curtume", "escrita": "Escrita de livros", "livraria": "Papel e livros", "uniao": "Junção de varinhas",
	"tear": "Tear", "corte": "Mesa de corte", "runa": "Pedra rúnica", "criadouro": "Criadouro de aranhas",
	"plantacao": "Plantação de papiro",
}


## O Cemitério Velho aparece com o nome no mapa grande; os altares dele não levam losango.
func _cemiterio() -> void:
	var g: Vector2 = Cemiterio.meio()
	var p: Vector2 = _no_mapa(Iso.to_screen(g))
	if not inteiro or not _dentro(p) or (neblina != null and not neblina.visto(g)):
		return
	_nome(p, 3.0, "Cemitério Velho", Color(0.66, 0.95, 0.78))


## Estações de produção (bancadas, forja, pedras, criadouro, plantação): losango dourado, nome no mapa grande.
func _estacoes() -> void:
	var arvore := get_tree()
	if arvore == null:
		return
	var feitos: Array = []
	_cemiterio()
	var nomes := {}
	for n in arvore.get_nodes_in_group("oficinas"):
		if not is_instance_valid(n) or not (n is Node2D) or bool(n.get("em_casa")) or not ESTACOES.has(str(n.get("tipo"))) or str(n.get("elemento")) in ["sangue", "osso", "sombra"]:
			continue
		var g: Vector2 = Iso.to_grid((n as Node2D).global_position)
		if neblina != null and not neblina.visto(g):
			continue
		var p: Vector2 = _no_mapa((n as Node2D).global_position)
		if not _dentro(p) or feitos.any(func(q: Vector2): return q.distance_to(p) < 4.0):
			continue
		feitos.append(p)
		var r := 3.4 if inteiro else 2.4
		var cor := Color(0.95, 0.72, 0.25)
		ElemArt.poly(self, PackedVector2Array([p + Vector2(0, -r - 1), p + Vector2(r + 1, 0), p + Vector2(0, r + 1), p + Vector2(-r - 1, 0)]), UiKit.NOITE)
		ElemArt.poly(self, PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), cor)
		var nome: String = ESTACOES[str(n.get("tipo"))]
		if inteiro and not nomes.has(nome):
			nomes[nome] = true
			_nome(p, r, nome, cor)


## Aparecem sempre (mesmo em lugar não explorado); os ajudantes dividem a marca do dono.
func _lojas() -> void:
	var arvore := get_tree()
	if arvore == null:
		return
	var feitos := {}
	for n in arvore.get_nodes_in_group("npcs"):
		if not (n is Node2D):
			continue
		var s := servico(n)
		if s == "" or feitos.has(s):
			continue
		feitos[s] = true
		var p: Vector2 = _no_mapa((n as Node2D).global_position)
		if not _dentro(p):
			continue
		var info: Array = SERVICOS[s]
		var r := 4.0 if inteiro else 2.8
		ElemArt.circle(self, p, r + 0.8, UiKit.NOITE)
		ElemArt.circle(self, p, r, info[1])
		_simbolo_mapa(p, r * 0.75, s)
		if inteiro:
			_nome(p, r, str(info[2]), info[1])


var _na_tela := Rect2()


func _monstros(arvore: SceneTree) -> void:
	_na_tela = player.view_world_rect()
	var lista := arvore.get_nodes_in_group("monsters")
	for i in lista.size():
		var n: Node = lista[i]
		if not is_instance_valid(n) or not (n is Node2D):
			continue
		if bool(n.get("dead")):
			continue
		var corpo := n as Node2D
		# só os monstros que estão aparecendo na tela do jogador
		if not corpo.visible or not _na_tela.has_point(corpo.global_position):
			continue
		var p: Vector2 = _no_mapa(corpo.global_position)
		if not _dentro(p):
			continue
		if bool(n.get("boss")):
			# Contorno escuro + miolo vermelho-alaranjado, maior que o monstro comum.
			ElemArt.circle(self, p, 4.2, Color(0.22, 0.07, 0.03))
			ElemArt.circle(self, p, 2.7, Color(0.88, 0.34, 0.10))
		else:
			ElemArt.circle(self, p, 1.7, Color(0.75, 0.16, 0.12))


## Outros jogadores: os do meu grupo em qualquer lugar do mapa (azul; fora do quadro, na borda); os outros, só quando estão perto.
const PERTO := 25.0


func _jogadores(arvore: SceneTree) -> void:
	for n in arvore.get_nodes_in_group("remote_players"):
		if not is_instance_valid(n) or n.invis:
			continue
		var meu: bool = str(player.get("grupo")) != "" and str(n.grupo) == str(player.get("grupo"))
		if not meu and Rules.gdist(n.global_position, player.global_position) > PERTO:
			continue
		var p: Vector2 = _no_mapa(n.global_position)
		if not _dentro(p):
			if not meu:
				continue
			p = p.clamp(Vector2(5, 5), size - Vector2(5, 5))
		var cor := Color(0.35, 0.72, 1.0) if meu else (Color(0.95, 0.25, 0.2) if n.adversario() else Color(0.30, 0.74, 0.32))
		if meu:
			ElemArt.circle(self, p, 3.6, Color(0, 0, 0, 0.6))
		ElemArt.circle(self, p, 2.6 if meu else 2.1, cor)


func _pontos(arvore: SceneTree, grupo: String, cor: Color, raio: float, so_visto := false) -> void:
	var lista := arvore.get_nodes_in_group(grupo)
	for i in lista.size():
		var n: Node = lista[i]
		if not is_instance_valid(n) or not (n is Node2D):
			continue
		var corpo := n as Node2D
		var p: Vector2 = _no_mapa(corpo.global_position)
		if not _dentro(p) or (so_visto and neblina != null and not neblina.visto(Iso.to_grid(corpo.global_position))):
			continue
		ElemArt.circle(self, p, raio, cor)


## Triângulo na direção da tela de player.facing (Iso.dir_vector). Sombra para ler em chão claro.
func _seta() -> void:
	var face := str(player.get("facing"))
	if not Iso.DIRS.has(face):
		face = "S"
	var dir: Vector2 = Iso.dir_vector(face)
	if dir.length_squared() < 0.01:
		dir = Vector2.DOWN
	dir = dir.normalized()
	var c := _no_mapa(player.global_position) if inteiro else size * 0.5
	var lado := Vector2(-dir.y, dir.x)
	var sombra := PackedVector2Array([
		c + dir * 8.2,
		c - dir * 5.2 + lado * 5.0,
		c - dir * 5.2 - lado * 5.0,
	])
	var pts := PackedVector2Array([
		c + dir * 6.6,
		c - dir * 4.2 + lado * 3.8,
		c - dir * 4.2 - lado * 3.8,
	])
	ElemArt.poly(self, sombra, UiKit.NOITE)
	ElemArt.poly(self, pts, Color(1.0, 0.91, 0.48))


## O caminho que o personagem está fazendo sozinho: pontinhos claros até o destino.
func _rota() -> void:
	var c = player.get("caminho")
	if c == null or not is_instance_valid(c) or not c.ativo():
		return
	var passo := 9.0 if inteiro else 7.0
	for linha: PackedVector2Array in c.restante():
		var sobra := passo
		var a := _no_mapa(Iso.to_screen(linha[0]))
		for i in range(1, linha.size()):
			var b := _no_mapa(Iso.to_screen(linha[i]))
			var d := a.distance_to(b)
			while sobra <= d and d > 0.0:
				var p := a.lerp(b, sobra / d)
				if _dentro(p):
					draw_circle(p, 1.9, Color(0.05, 0.03, 0.02, 0.55))
					draw_circle(p, 1.15, Color(1.0, 0.88, 0.55, 0.85))
				sobra += passo
			sobra -= d
			a = b


## Objetivo da missão: marcado com um alvo; fora do minimapa, uma seta na borda aponta o rumo.
func _objetivo() -> void:
	if alvo == Vector2.INF:
		return
	var cor := Color(0.35, 0.95, 1.0)
	var escuro := Color(0.02, 0.08, 0.1)
	var p := _no_mapa(alvo)
	var pulso := 1.0 + 0.2 * sin(Time.get_ticks_msec() / 160.0)
	var dentro := Rect2(Vector2(10, 10), size - Vector2(20, 20))
	var dir := Vector2.DOWN
	var ponta := p - Vector2(0, 7)
	if dentro.has_point(p):
		ElemArt.arc(self, p, 6.0 * pulso, 0, TAU, 20, escuro, 4.0)
		ElemArt.arc(self, p, 6.0 * pulso, 0, TAU, 20, cor, 2.0)
	else:
		var c := size * 0.5 if inteiro else _no_mapa(player.global_position)
		dir = (p - c).normalized()
		var meio := size * 0.5 - Vector2(7, 7)
		var k := minf(meio.x / maxf(0.001, absf(dir.x)), meio.y / maxf(0.001, absf(dir.y)))
		ponta = size * 0.5 + dir * k
	var lado := Vector2(-dir.y, dir.x)
	var base := ponta - dir * 13.0
	ElemArt.poly(self, PackedVector2Array([ponta + dir * 2.0, base + lado * 8.5 - dir, base - lado * 8.5 - dir]), escuro)
	ElemArt.poly(self, PackedVector2Array([ponta, base + lado * 6.5, base - lado * 6.5]), cor)


var _quadro: StyleBox


func _moldura() -> void:
	if na_aba:                       # a página do menu já traz a moldura
		return
	if inteiro:
		if _quadro == null:
			_quadro = UiKit.quadro(0.0)
			_quadro.set("fundo", "")
		draw_style_box(_quadro, Rect2(Vector2.ZERO, size))
		return
	var b := 2.0
	draw_rect(Rect2(0, 0, size.x, b), MOLDURA, true)
	draw_rect(Rect2(0, size.y - b, size.x, b), MOLDURA, true)
	draw_rect(Rect2(0, 0, b, size.y), MOLDURA, true)
	draw_rect(Rect2(size.x - b, 0, b, size.y), MOLDURA, true)
