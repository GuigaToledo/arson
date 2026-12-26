extends Node
## Montarias do nível 50: a lhama do Arcanista, o cavalo de ossos do Necromancer e o tigre dentes-de-sabre branco em que o Druida se
## transforma. Filha de quem monta (jogador ou jogador da rede), com o nome "Montaria". Montado se anda mais rápido e se lança tudo.
## Folhas: ferramentas/sprites3d/montarias.py (linha = direção; colunas = parada, andar, galope e, no tigre, ataque). A lhama e o cavalo têm
## duas: a de trás inteira e a da frente ("f") com o que passa por cima de quem monta. Sem class_name: use preload.

const PASTA := "res://assets/vf/montaria/montaria_%s.webp"
const NIVEL := 50
const RAPIDO := 1.45               # vezes a velocidade de quem monta
const POR_CLASSE := {"arcanista": "mont:lhama", "druida": "mont:tigre", "necromancer": "mont:cavalo"}
## quadro no jogo, ponto da sela e linha do chão nele (px); "anda": quanto a sela vai para a frente e para cima em cada coluna.
const BICHOS := {
	"lhama": {"nome": "Lhama do Viajante", "quadro": Vector2(264, 288), "sela": Vector2(132, 128.5), "chao": 213.8, "colunas": 20, "comprido": 46.0,
		"cor": Color(1.0, 0.78, 0.42), "cor2": Color(0.45, 0.62, 1.0),
		"desc": "Uma lhama de sela bordada vem até você. Montado, você anda 45% mais rápido e continua lançando magias. Usar de novo desce. Entrar em casa, minerar e colher também descem.",
		"anda": [[0.0, 0.0], [-0.1, -0.3], [-0.1, -0.5], [-0.1, -0.2], [-3.6, -4.7], [-3.6, -3.9], [-2.8, -5.2], [-2.3, -6.0], [-2.1, -5.1], [-2.7, -3.8], [-2.7, -4.3], [-3.1, -5.4],
			[-0.6, 4.2], [-2.7, 3.2], [-5.8, 0.6], [-5.5, -0.4], [-3.4, -0.8], [0.4, 0.4], [7.2, 2.8], [3.8, 3.4]]},
	"cavalo": {"nome": "Cavalo de Ossos", "quadro": Vector2(320, 288), "sela": Vector2(160, 106.3), "chao": 209.5, "colunas": 20, "comprido": 62.0,
		"cor": Color(0.62, 0.35, 1.0), "cor2": Color(0.75, 0.06, 0.14),
		"desc": "Um cavalo morto se levanta da terra, já selado. Montado, você anda 45% mais rápido e continua lançando magias. Usar de novo desce. Entrar em casa, cavar e minerar também descem.",
		"anda": [[0.0, 0.0], [-0.2, -0.3], [-0.1, -0.5], [-0.1, -0.2], [-2.9, -5.5], [-2.9, -4.5], [-2.4, -5.7], [-1.9, -6.6], [-1.6, -5.6], [-2.0, -4.3], [-2.3, -4.9], [-2.8, -6.1],
			[0.3, 4.4], [-1.4, 3.1], [-4.1, 0.0], [-4.7, -2.1], [-3.8, -2.8], [0.2, -1.2], [7.5, 1.9], [5.7, 3.1]]},
	"tigre": {"nome": "Forma do Tigre", "quadro": Vector2(304, 232), "sela": Vector2(152, 116), "chao": 160.9, "colunas": 26, "comprido": 70.0,
		"cor": Color(0.72, 0.95, 0.75), "cor2": Color(0.85, 0.92, 1.0),
		"desc": "Você vira um tigre dentes-de-sabre branco: anda 45% mais rápido e ruge ao lançar as suas magias, que continuam todas valendo. Usar de novo volta ao normal. Entrar em casa, minerar e colher também voltam."},
}
const ASSENTO := 11.0              # a sela fica isto abaixo da origem de quem está sentado (px)
const ASSENTO_MONTADO := -10.0      # o mesmo na pose de montar, com uma perna de cada lado
const K := 0.68                    # tamanho no jogo: a lhama e o cavalo na proporção de quem monta
const SENTA := 0.22
const PARADA := 4                  # colunas da pose parada; andar e galope têm 8 cada
const ATAQUE := 20

var dono: Actor
var tipo := "cavalo"
var b: Dictionary
var _t := 0.0
var _fase := 0.0
var _coluna := 0
var _dir := 0.0                    # em oitavos de volta, sentido horário a partir da direita
var _golpe := -1.0                 # quadro do ataque do tigre (-1 = não está atacando)
var _anim_antes := ""
var _poeira := 0.0
var _antes := Vector2.ZERO
var _vel := Vector2.ZERO
var _tras: Sprite2D
var _frente: Sprite2D
var _sombra: Node2D


# ------------------------------------------------------------ quem monta
static func de(quem: Node) -> Node:
	return quem.get_node_or_null("Montaria")


## O que os outros jogadores recebem ("" = a pé).
static func na_rede(quem: Node) -> String:
	var m := de(quem)
	return str(m.tipo) if m != null else ""


static func spell(id: String) -> Dictionary:
	var q := id.get_slice(":", 1)
	if not BICHOS.has(q):
		return {}
	var x: Dictionary = BICHOS[q]
	return {"id": id, "tier": 5, "nome": x.nome, "curto": "Tigre" if q == "tigre" else ("Lhama" if q == "lhama" else "Cavalo"), "type": "montaria",
		"kind": "Transformação" if q == "tigre" else "Montaria", "desc": x.desc, "mana": 0, "cd": 0.0, "color": x.cor, "els": [], "base": 0.0, "perL": 0.0, "range": 0.0}


static func chamar(quem: Actor, qual: String) -> void:
	var ja := de(quem)
	if ja != null:
		if str(ja.tipo) == qual:
			return
		ja.dispensar(false)
	if not BICHOS.has(qual):
		return
	var n: Node = load("res://scripts/world/montaria.gd").new()
	n.name = "Montaria"
	n.dono = quem
	n.tipo = qual
	quem.add_child(n)


static func descer(quem: Node, efeito := true) -> void:
	var m := de(quem)
	if m != null:
		m.dispensar(efeito)


func _ready() -> void:
	b = BICHOS[tipo]
	_antes = dono.global_position
	_dir = float(Iso.DIRS.find(dono.facing)) if Iso.DIRS.has(dono.facing) else 2.0
	_sombra = _fazer_sombra()
	dono.add_child(_sombra)
	dono.move_child(_sombra, 0)
	_tras = _folha("")
	if tipo == "tigre":
		dono.add_child(_tras)
		dono.visual.oculto = true
	else:
		_tras.show_behind_parent = true
		dono.visual.add_child(_tras)
		_frente = _folha("f")
		dono.visual.add_child(_frente)
	_sem_sombra(true)
	if dono.has_method("_recalc"):
		dono.call("_recalc")
	_nuvem()


func _folha(parte: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(PASTA % (tipo + parte))
	s.centered = false
	s.region_enabled = true
	var r := recortes(tipo + parte)
	s.set_meta("recortes", r)
	s.scale = Vector2.ONE * (K if tipo != "tigre" else 1.0) / float(r.fator)
	_quadro(s, 0, b.sela if tipo != "tigre" else Vector2(b.sela.x, b.chao))
	s.modulate.a = 0.0
	if tipo == "tigre":
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/bicho_claro.gdshader")
		s.material = m
	return s


static var _guardados := {}


## Onde cada quadro está na folha: {fator: nitidez, recortes: [x, y, largura, altura, dx, dy] por direção * colunas + coluna}.
static func recortes(nome: String) -> Dictionary:
	if not _guardados.has(nome):
		_guardados[nome] = JSON.parse_string(FileAccess.get_file_as_string((PASTA % nome).replace(".webp", ".json")))
	return _guardados[nome]


## Mostra um quadro da folha com o ponto "ancora" (px do jogo no quadro inteiro) na origem.
static func _quadro(s: Sprite2D, n: int, ancora: Vector2) -> void:
	var r: Dictionary = s.get_meta("recortes")
	var j: Array = r.recortes[n]
	s.set_meta("quadro", n)
	s.region_rect = Rect2(j[0], j[1], j[2], j[3])
	s.offset = Vector2(j[4], j[5]) - ancora * float(r.fator)


## Mancha macia no chão, comprida no sentido em que o bicho aponta e achatada pela câmera.
func _fazer_sombra() -> Node2D:
	var chao := Node2D.new()
	chao.scale = Vector2(1.0, 0.5)
	chao.z_index = -1
	var s := Sprite2D.new()
	s.texture = LightKit.radial()
	s.modulate = Color(0, 0, 0, 0)
	s.scale = Vector2(b.comprido * 2.9, 62.0) * (1.0 if tipo == "tigre" else K) / s.texture.get_size()
	chao.add_child(s)
	return chao


func _sem_sombra(liga: bool) -> void:
	dono.body_colors["sem_sombra"] = liga
	if dono.visual.layers.has(-1):
		dono.visual.layers[-1].body_colors["sem_sombra"] = liga
		dono.visual.layers[-1].queue_redraw()


## Chegada e partida: areia dourada, névoa roxa que sobe da terra ou folhas claras.
func _nuvem() -> void:
	var pai := dono.get_parent()
	if pai == null or not dono.is_inside_tree() or not dono.visible:
		return
	for k in 3:
		SpellFx.burst(pai, dono.global_position + Vector2((k - 1) * 26.0, -14.0 - 16.0 * (k % 2)), 14, 62.0, 0.7, 0.16, Color(b.cor, 0.55), Color(b.cor2, 0.0), 34.0)


# ------------------------------------------------------------ cada quadro
func _process(d: float) -> void:
	if d <= 0.0 or not is_instance_valid(dono) or not is_instance_valid(_tras):
		return
	_t += d
	var vis := dono.visual
	var andou := dono.global_position - _antes
	_antes = dono.global_position
	if andou.length() > 160.0:
		andou = Vector2.ZERO
	_vel = _vel.lerp(andou / d, 1.0 - exp(-d * 12.0))
	var rapidez := _vel.length()
	var quer := _dir
	if rapidez > 25.0 and dono.anim != "cast":
		quer = _vel.angle() / TAU * 8.0
	elif Iso.DIRS.has(dono.facing):
		quer = float(Iso.DIRS.find(dono.facing))
	_dir = fposmod(_dir + (fposmod(quer - _dir + 4.0, 8.0) - 4.0) * (1.0 - exp(-d * 12.0)), 8.0)
	var lado := roundi(_dir) % 8
	_escolher_quadro(d, rapidez)
	var na := clampf(_t / 0.25, 0.0, 1.0)
	var no_sprite := lado * int(b.colunas) + _coluna
	if tipo == "tigre":
		_quadro(_tras, no_sprite, Vector2(b.sela.x, b.chao))
	_sombra.get_child(0).rotation = lado * TAU / 8.0
	_sombra.get_child(0).modulate.a = 0.62 * na
	_sombra.visible = dono.visible
	if tipo == "tigre":
		_tras.modulate = Color(1, 1, 1, na * vis.modulate.a)
		_tras.visible = CharacterVisual.view_rect.size.x <= 0.0 or CharacterVisual.view_rect.grow(160.0).has_point(dono.global_position)
		vis.oculto = true
		return
	# a pessoa fica na sela e sobe e desce com ela; o bicho pisa sempre no mesmo chão
	var montado := _t >= SENTA
	vis.montado = true
	vis.sentado = lado * 2.0 if montado else -1.0
	var assento := ASSENTO_MONTADO if vis.cavalga() else ASSENTO
	var a: Array = b.anda[_coluna]
	var r := lado * TAU / 8.0
	var solta := Vector2(cos(r) * a[0], sin(r) * a[0] * 0.5 - a[1]) * K if montado else Vector2.ZERO
	var alto: float = ((b.chao - b.sela.y) * K + assento) * smoothstep(0.0, SENTA + 0.06, _t)
	var y := -alto + solta.y
	dono.set_meta("assento", y)        # game/prim_ctl.gd acerta a altura do corpo por aqui
	vis.position = Vector2(solta.x, y)
	var pe := -vis.position + Vector2(0, -(b.chao - b.sela.y) * K)
	for s: Sprite2D in [_tras, _frente]:
		_quadro(s, no_sprite, b.sela)
		s.position = pe
		s.modulate.a = na
	if _frente.get_index() != vis.get_child_count() - 1:
		vis.move_child(_frente, -1)


func _escolher_quadro(d: float, rapidez: float) -> void:
	if tipo == "tigre":
		if dono.anim == "cast" and _anim_antes != "cast":
			_golpe = 0.0
		_anim_antes = dono.anim
		if _golpe >= 0.0:
			_golpe += d * 15.0
			if _golpe < 6.0 and rapidez < 60.0:
				_coluna = ATAQUE + int(_golpe)
				return
			_golpe = -1.0 if _golpe >= 6.0 else _golpe
	if rapidez < 14.0:
		_fase += d * 3.2
		_coluna = int(_fase) % PARADA
		return
	var galope: bool = dono.anim == "run" or rapidez > 250.0
	var antes := _fase
	_fase += d * minf(rapidez / ((268.0 if galope else 132.0) * (1.0 if tipo == "tigre" else K)) * 8.0, 20.0)      # uma volta das patas cobre este chão
	_coluna = PARADA + (8 if galope else 0) + int(_fase) % 8
	if galope and int(antes / 4.0) != int(_fase / 4.0) and dono.visible and dono.visual.visible or tipo == "tigre" and galope and int(antes / 4.0) != int(_fase / 4.0):
		_pegada()


## Poeira das patas no galope; o cavalo de ossos deixa névoa roxa.
func _pegada() -> void:
	if Settings.modo60() or not dono.is_inside_tree():
		return
	var cor := Color(0.55, 0.47, 0.36, 0.34) if tipo != "cavalo" else Color(0.44, 0.26, 0.72, 0.42)
	SpellFx.burst(dono.get_parent(), dono.global_position - _vel.normalized() * 22.0 + Vector2(0, -3), 5, 26.0, 0.55, 0.13, cor, Color(cor, 0.0), 14.0)


# ------------------------------------------------------------ descer
func dispensar(efeito := true) -> void:
	if is_queued_for_deletion():
		return
	if efeito:
		_nuvem()
	name = "MontariaIndo"
	_limpar()
	queue_free()


func _limpar() -> void:
	name = "MontariaIndo"
	for n in [_tras, _frente, _sombra]:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(dono) and is_instance_valid(dono.visual):
		dono.visual.oculto = false
		dono.visual.sentado = -1.0
		dono.visual.montado = false
		dono.visual.position = Vector2.ZERO
		if dono.has_meta("assento"):
			dono.remove_meta("assento")
		_sem_sombra(false)
		if dono.has_method("_recalc"):
			dono.call("_recalc")      # volta à velocidade de quem está a pé


func _exit_tree() -> void:
	if not is_queued_for_deletion():      # a cena mudou com ela montada
		_limpar()
		queue_free()
