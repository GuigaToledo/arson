## Parte 1 de 4 de monster.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends Actor

## Monstro: vaga perto de onde nasceu, persegue o jogador que chega perto,
## ataca (corpo a corpo ou à distância), morre, dá experiência e renasce.
## Arte provisória (mesmo boneco em camadas dos personagens).

const BossPhases := preload("res://scripts/game/boss_phases.gd")
const BossMagia := preload("res://scripts/game/boss_magia.gd")
const Dragao := preload("res://scripts/game/dragao.gd")
const Golpes := preload("res://scripts/game/boss_golpes.gd")
## Golpe próprio do chefe: apresentação feita e tempo até o próximo.
var golpe_estado := {}
## Dragões: sono, asas, voo rasante (scripts/game/dragao.gd). Nulo nos outros monstros.
var drag = null

## Tipos de monstro: lidos de data/monstros.json (a wiki do site usa o mesmo arquivo).
static var TYPES := _load_types()

var mtype := ""
## Número fixo do monstro (igual em todos os jogadores: o mapa espalha sempre igual).
var idx := -1
var _rpos := Vector2.ZERO
## Última notícia nova do anfitrião sobre este monstro (convidado).
var _rseen := -100000
var _rquadro := -1
## Acampamentos: tempo fixo até renascer (0 = o normal).
var respawn_fixo := 0.0
## Queda própria deste monstro posto no editor (spawns.json): [[material, chance]] e [[item, chance]]; null = a do tipo.
var saque_fixo = null
var itens_fixo = null
var info: Dictionary = {}
var hp := 1.0
var max_hp := 1.0
## Multiplicador de vida dos chefes de nível alto (Ilhas do Fim). Regeneração, curas e magias de
## percentual da vida dividem por ele, para não crescerem junto.
var vida_mult := 1.0
var home := Vector2.ZERO
var _far := false
var foe: Node2D = null
var mira_rede := ""             # chefe no mundo de um amigo: uid de quem ele persegue
var dead := false
var hurt_t := 0.0
var _respawn := 0.0
var _atk_cd := 0.0
var _scan := 0.0
var _wander := Vector2.ZERO
var _wander_t := 0.0
var _col: CollisionShape2D
## Habilidades (data/monstros.json): tempo de recarga de cada uma, ação em andamento e bônus de grito/uivo.
var _scd := {}
var _busy := 0.0
var _buff_t := 0.0
var provocado_por: Node2D = null      # Provocação do Necromancer: só mira nele até acabar
var provocado_ate := 0
## Tempo restante da animação de morte (só corpos em sprite).
## Segundos que o corpo fica no chão depois da morte (25/12/2026: dobrado, para dar tempo de Levantar os Mortos).
const CORPO_S := 5.2
var morreu_ms := 0
var _death_t := 0.0
## Aranha de criação derrotada: fica nocauteada (caída) por 10 s e pode ser capturada com o laço (clique).
var nocaute_t := 0.0
var rede_t := 0.0      ## debaixo da rede de captura (game/rede_captura.gd)
var _death_tw: Tween


## Elite: versão mais forte de qualquer monstro comum (aura dourada, mais vida, dano e saque).
var elite := false
var boss := false
## Fase do chefe (1 a 3). Líder de acampamento, elite e boneco não usam isto.
var fase := 1
var _fase_cd := 0.0
var _fase_vista := 1
var _ajudantes_chamados := false
## Reservas criadas no início (escondidas). O índice delas é o mesmo em todo jogo.
var reservas: Array = []
var reserva := false
var reserva_ativa := false
## Nível do monstro (data/monstros.json "nivel"; elite +3).
var level := 1


## Acha o tipo pelo nome mostrado (o saque e as tarefas chegam pelo nome, inclusive pela rede).
static var _by_name := {}


## Categoria de balanceamento (data/categorias.json): "elite" e "minichefe" são papéis desta instância;
## as outras vêm do tipo (campo "categoria" em monstros.json).
var lider := false


const CREATURES := ["slime", "quadrupede", "morcego", "aranha", "fantasma", "cobra"]


## Velocidade correndo atrás de alguém: os de 4 patas (e morcegos) são mais rápidos, mas
## ninguém alcança o jogador correndo (210); andando (120) só os rápidos alcançam.
var _vel_cave := 1.0
## Criada pelo Game Master: não renasce; some alguns segundos depois de morrer.
var gm_unico := false


## Tempo acumulado de quando o monstro fora da tela pulou quadros.
var _pulado := 0.0
var _ciclo := 0


## Game Master por perto: a criatura hostil foge (medo curto, renovado pelo GM enquanto ele estiver perto).
var medo_t := 0.0
var medo_de := Vector2.ZERO
## Cegueira (Necromancer): não enxerga ninguém e vaga para um lado qualquer.
var cego_t := 0.0
var _cego_vai := Vector2.ZERO
var _cego_muda := 0.0


## Monstros grandes de corpo a corpo empurram, como a invocação: a cada terceiro golpe.
const GRANDE := 1.5
## O mesmo afastamento da invocação (260 do vento x 30%); os maiores um pouco mais.
const EMPURRAO_BASE := 78.0
var _golpes_perto := 0


# ------------------------------------------------------------ efeitos das magias
var _dot_t := 0.0
var _dot_dps := 0.0
var _dot_acc := 0.0
var _dot_by: Node2D = null
var _dot_aliado := false      # quem causou foi uma invocação de _dot_by
var _dot_batendo := false
var _stun_t := 0.0
## Recarga do controle de grupo: depois de atordoar/congelar/prender, o monstro resiste a novos controles por alguns segundos.
var _cc_cd := {}
## Monstro das ilhas (nível 250+): anda e ataca no ritmo do jogador.
var _ilha := false
var _slow_t := 0.0
var _root_t := 0.0
## Preso pelas mãos de osso do Rei do Abismo: elas já aparecem, então não desenha as raízes.
var preso_por_maos := false
## Magias primordiais (game/prim_ctl.gd): silêncio, lentidão extrema, caos e fraqueza.
var silencio_t := 0.0
var lento_x := 1.0
var lento_t := 0.0
var caos_modo := 0
var caos_t := 0.0
var fraco_t := 0.0
const Prim := preload("res://scripts/game/prim_ctl.gd")
const EstadoFx := preload("res://scripts/world/estado_fx.gd")
const NecroEstados := preload("res://scripts/game/necro_estados.gd")
const Grupo := preload("res://scripts/game/grupo.gd")
var _knock_v := Vector2.ZERO
var _knock_t := 0.0
var _st_col := Color.WHITE
var _st_t := 0.0
var _st_el := ""
var _sfx: Node2D
## Molhado (poça ou magia de água): o raio dói mais.
var molhado_t := 0.0
const RAIO_MOLHADO := 1.5


## Jogadores até esta distância (quadrados) do monstro dividem a experiência.
const XP_SHARE_RANGE := 15.0


## Fagulhas e fumaça subindo do corpo caído (dura cerca de 6 s e se apaga sozinha).
class DeathEmbers:
	extends Node2D
	var _t := 0.0
	var _p := []  # [pos, vel, vida, vida_max, tam, fumaça?]

	func _process(d: float) -> void:
		_t += d
		if _t < 5.2:
			var n := 3 if _t < 3.0 else 1
			for i in n:
				var fumaca := randf() < 0.45
				_p.append([Vector2(randf_range(-46, 46), randf_range(-70, -8)), Vector2(randf_range(-10, 10), randf_range(-44, -20) if not fumaca else randf_range(-26, -12)),
					randf_range(0.9, 1.8), 1.8, randf_range(1.5, 3.2) if not fumaca else randf_range(6, 12), fumaca])
		for q in _p:
			q[2] -= d
			q[0] += q[1] * d
		_p = _p.filter(func(q): return q[2] > 0.0)
		queue_redraw()
		if _t > 7.0 and _p.is_empty():
			set_process(false)

	func _draw() -> void:
		for q in _p:
			var a := clampf(q[2] / q[3], 0.0, 1.0)
			if q[5]:
				draw_circle(q[0], q[4] * (1.6 - a), Color(0.2, 0.18, 0.18, 0.28 * a))
			else:
				draw_circle(q[0], q[4], Color(1.0, 0.55 + 0.3 * a, 0.15, a))


## Aura no chão: dourada no elite, vermelha com runas girando no chefe.
class RankAura:
	extends Node2D
	var boss := false
	var r := 34.0
	var _t := 0.0

	func _ready() -> void:
		z_index = -1
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

	func _process(d: float) -> void:
		_t += d
		var p := get_parent()
		visible = p.visible and not p.dead
		if visible:
			queue_redraw()

	func _draw() -> void:
		var c := Color(1.0, 0.25, 0.15) if boss else Color(1.0, 0.8, 0.3)
		var pulse := 0.75 + 0.25 * sin(_t * 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
		ElemArt.circle(self, Vector2.ZERO, r * 1.1, Color(c, 0.12 * pulse))
		ElemArt.arc(self, Vector2.ZERO, r, 0, TAU, 48, Color(c, 0.55 * pulse), 2.5)
		if boss:
			ElemArt.arc(self, Vector2.ZERO, r * 1.25, 0, TAU, 48, Color(c, 0.3 * pulse), 1.5)
			for i in 6:
				var a := _t * 0.8 + i * TAU / 6.0
				ElemArt.circle(self, Vector2(cos(a), sin(a)) * r * 1.12, 3.0, Color(1, 0.6, 0.3, 0.8 * pulse))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _load_types() -> Dictionary:
	var txt := FileAccess.get_file_as_string("res://data/monstros.json")
	var raw = JSON.parse_string(txt)
	if not raw is Dictionary:
		push_error("monstros.json inválido")
		return {}
	for k in raw:
		var m: Dictionary = raw[k]
		if m.has("colors"):
			var c: Dictionary = m.colors
			for ck in c:
				if c[ck] is String and str(c[ck]).begins_with("#"):
					c[ck] = Color.html(c[ck])
		if m.has("proj") and m.proj is String:
			m.proj = Color.html(m.proj)
		if not m.has("items"):
			m.items = []
	return raw


## Aranhas de criação são macho ou fêmea (a mesma para todos os jogadores): ela maior e avermelhada, ele menor e mais escuro.
func macho() -> bool:
	return hash(idx if idx >= 0 else get_instance_id()) % 2 == 0


func tem_sexo() -> bool:
	return not boss and _Sexo.TIPOS.has(mtype)


const _Sexo := preload("res://scripts/game/aranhas.gd")
const TAM_SEXO := [1.12, 0.84]
const COR_SEXO := [Color(1.12, 0.92, 0.92), Color(0.76, 0.80, 0.94)]


func _ready() -> void:
	if tem_sexo():
		body_colors = body_colors.duplicate()
		var tn = body_colors.get("tinta", [1.0, 1.0, 1.0])
		var ct := (Color(tn[0], tn[1], tn[2]) if tn is Array else Color(str(tn))) * (COR_SEXO[int(macho())] as Color)
		body_colors["tinta"] = [ct.r, ct.g, ct.b]
	# já nasce ao lado de alguém: carrega o corpo na hora
	for p in get_tree().get_nodes_in_group("player"):
		if Rules.gdist(position, p.global_position) < 24.0:
			corpo_depois = false
	super()
	add_to_group("monsters")
	for i in info.get("habilidades", []).size():
		_scd[i] = randf() * float(info.habilidades[i].get("cd", 6.0)) * 0.6
	visual.scale = Vector2.ONE * float(info.scale) * (float(TAM_SEXO[int(macho())]) if tem_sexo() else 1.0)
	if elite or boss:
		var au := RankAura.new()
		au.boss = boss
		au.r = 34.0 * float(info.scale)
		add_child(au)
		move_child(au, 0)
		GlowProps.cull(au, Rect2(-au.r * 1.4, -au.r, au.r * 2.8, au.r * 2.0))
	for c in get_children():
		if c is CollisionShape2D:
			_col = c
	if reserva and not reserva_ativa:
		visible = false
		dead = true
		if _col:
			_col.disabled = true
	if not reserva and Dragao.eh_dragao(self):
		drag = Dragao.new()
		drag.iniciar(self)


## Nível de quem bate/apanha (jogador, amigo, ou o dono da invocação).
static func level_of(n) -> int:
	if n == null or not is_instance_valid(n):
		return 1
	if n.get("owner_p") != null and is_instance_valid(n.owner_p):
		return int(n.owner_p.get("level")) if n.owner_p.get("level") != null else 1
	return int(n.get("level")) if n.get("level") != null else 1


static func lookup(nome: String) -> Dictionary:
	if _by_name.is_empty():
		for k in TYPES:
			_by_name[str(TYPES[k].name)] = k
	var el := nome.ends_with(" Elite")
	var base := nome.trim_suffix(" Elite")
	if not _by_name.has(base):
		return {}
	return {"t": _by_name[base], "elite": el}


## O mesmo bicho num nível diferente do original (áreas do continente). Mantém o jeito dele
## (mais duro, mais forte ou mais frágil que a média), dentro de limites.
static func em_nivel(base: Dictionary, nivel: int) -> Dictionary:
	var d := base.duplicate(true)
	var l0 := float(maxi(1, int(base.get("nivel", 1))))
	var l1 := float(nivel)
	var chefe := bool(base.get("chefe", false))
	d["nivel"] = nivel
	d["hp"] = Rules.mon_hp(l1) * clampf(float(base.hp) / Rules.mon_hp(l0), 0.7, 9.0 if chefe else 2.2)
	d["atk"] = Rules.zona_atk(l1) * clampf(float(base.atk) / Rules.mon_atk(l0), 0.75, 1.5 if chefe else 1.3)
	d["xp"] = int(round(Rules.zona_xp(l1) * clampf(float(base.xp) / Rules.mon_xp(l0), 0.8, 12.0 if chefe else 2.2)))
	d["def"] = l1 * clampf(float(base.def) / l0, 0.08, 0.28)
	var k := pow(l1 / l0, 1.2)
	d["gold"] = [int(float(base.gold[0]) * k), maxi(1, int(float(base.gold[1]) * k))]
	return d


func _chase_speed(ws: float) -> float:
	if _ilha:
		return ws * 1.75  # correr do jogador (210 contra 120 de andar)
	var four := ["quadrupede", "morcego"].has(str(info.get("body", "humano")))
	return minf(ws * (1.3 if four else 1.15), (175.0 if four else 135.0) * _vel_cave)
