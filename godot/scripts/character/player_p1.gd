## Parte 1 de 7 de player.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends Actor

## Jogador: clique/toque para andar (segurar = seguir o dedo), botão direito ou 1 = bola de fogo,
## WASD/setas também andam, R liga e desliga a corrida, Shift dá um dash. Espaço mira o monstro mais próximo; clicar num
## monstro também o seleciona. O ataque básico sai sozinho quando o alvo está ao alcance.

var target = null
var run_toggle := false
## Esquiva: passo curto e rápido, sem levar dano no começo.
const ESQ_TEMPO := 0.22
const ESQ_IMUNE := 0.32
const ESQ_RECARGA := 1.2
const ESQ_VEL := 540.0
var esq_cd := 0.0
var _esq_t := 0.0
var _esq_imune := 0.0
var _esq_dir := Vector2.ZERO
var _esq_sombra := 0.0
## Caído (multijogador): fica no chão esperando um aliado reanimar; depois disso morre de vez.
const CAIDO_TEMPO := 30.0
const REVIVER_TEMPO := 3.0
const REVIVER_ALCANCE := 2.2  # tiles
var caido_t := 0.0
var _caido_por := ""
## Aliado caído ao alcance, e o quanto da reanimação já foi feito (o HUD mostra e segura o botão).
var rev_alvo: Node2D = null
var rev_prog := 0.0
var rev_segura := false
var _rev_espera := 0.0
## Retorno: canaliza 3 s parado e volta para o templo (ou para a casa onde mora).
const RET_TEMPO := 3.0
var ret_t := 0.0  # segundos que faltam (0 = não está retornando)
var _ret_anel: ReturnRing
var _ret_templo := false
## Variante escolhida de cada magia (id -> chave em Variantes.LISTA).
var variantes := {}
## Poder da explosão quando o escudo "explosivo" quebrar (0 = escudo comum).
var shield_boom := 0.0
var shield_prim := false     # Escudo Primordial: a armadura do Guardião no lugar dos escudos dos elementos
## Combo preparado (ver Combos) e quanto tempo ainda vale.
var combo := {}
var combo_t := 0.0
## Poder da última magia lançada (usado pelos testes).
var ultimo_poder := 0.0
## Direção do joystick virtual (o HUD preenche).
var joy := Vector2.ZERO
var marker: TapMarker
var camera: Camera2D
var max_hp := 100.0
var hp := 100.0
var max_mp := 100.0
var mp := 100.0
const CAST_COST := 12.0
const ATTACK_RANGE := 6.5  # tiles

## Classe de mago (fogo, agua, vento, terra) — escolhida na tela inicial.
var classe := "fogo"
## "arcanista" ou "druida" (Pilares.VOCACOES); "" = Mago antigo, com todos os pilares.
var vocacao := ""
## Raça, pele, cabelo, barba e olhos (ver character/aparencia.gd).
var aparencia := {}
var level := 1
var xp := 0
var gold := 0
var dead := false
## Monstro selecionado como alvo.
var foe: Node2D = null
var spawn_pos := Vector2.ZERO
## Casa própria onde o personagem acorda ("" = no templo).
var casa := ""
var _atk_cd := 0.0
var _save_t := 10.0
## Tarefa da sacerdotisa: {type, need, count} (vazio = nenhuma).
var task := {}
## Missões da Elyra já entregues (define a próxima da cadeia).
var quests_done := 0
## Chefes de passagem já derrotados (liberam os teleportes) e áreas visitadas: nome -> [x, y].
var chefes_mortos: Array = []
var pontos := {}
## Profissões (nome -> XP) e ferramentas compradas.
var prof := {}
var ferramentas: Array = []
## Criadouro de aranhas (game/aranhas.gd) e o último instante contado, em ms.
var fazenda := {}
## Colheita de almas do Necromancer (game/almas.gd) e o poder sombrio que ele veste, em % (sangue, osso, sombra).
var colheita := {}
var sombrio := {"sangue": 0, "osso": 0, "sombra": 0}
var _roubo := 0.0
var fazenda_tick := 0
## Plantação de papiro (game/livros.gd).
var plantio := {}
## Coleta "sem parar" ligada ("mineracao" ou "corte"): fica salva e volta depois de recarregar.
var coleta_auto := ""
## Vida na cidade: reputação, encomendas do dia e melhor marca da arena (game/cidade_viva.gd).
var cidade := {}
var quests_ilhas := 0  # quantas missões da fila das Ilhas do Fim já foram entregues
## Recompensas esperando escolha no balcão da Elyra (ids dos itens oferecidos).
var premios: Array = []
## Versão do mapa (o mapa mudou numa atualização = volta para o início da vila).
static var map_hash := 0
## Onde estava ao sair (grade) e em qual versão do mapa.
var saved_pos := Vector2(-1, -1)
var saved_map := 0
## NPC com quem vai conversar ao chegar perto.
var _talk: Node2D = null


# ------------------------------------------------------------ progresso
const Series := preload("res://scripts/equipment/item_series.gd")
const Registro := preload("res://scripts/game/registro.gd")
var MontariaDe: GDScript = load("res://scripts/world/montaria.gd")      # load: ela conhece Actor, e preload aqui daria a volta
const Posses := preload("res://scripts/game/posses.gd")

## Game Master: multiplicadores de velocidade e de dano (1 = normal; só o GM mexe nisto).
var gm_vel := 1.0
var gm_dano := 1.0


## Itens que o jogador tem (a bolsa). Equipar só o que tem e com o nível pedido.
var bag: Array = []
## PvP ligado: só fere e é ferido por quem também ligou, fora da cidade e fora do grupo. Não fica salvo: cada entrada começa desligado.
var pvp := false
## Quem me bateu há pouco: nome da criatura -> instante. No PvP é o que tira as invocações do adversário (summon.gd).
var feriu_t := {}
var pvp_t := 0.0            # segundos desde a luta, contando para trás: enquanto houver, não dá para desligar
var _sem_perda := false     # quem o derrubou foi outro jogador
## Quem estou seguindo (game/seguir em player.gd).
var seguindo: Node2D
var _seg_t := 0.0
## Perseguir o alvo (Settings.auto.perseguir, tecla X): em player.gd.
var alvo_mao: Node2D        # o alvo que o jogador escolheu com o clique ou a tecla
var _pers_anda := false
var _coleta_parada := ""      # o "sem parar" da coleta, guardado enquanto a tecla Pause segura tudo
var _pers_ponto := Vector2.INF
var _pers_pausa := 0.0
var _pers_preso := 0.0
var _pers_rota := false
## Espaços a mais das bolsas de antes (hoje a bolsa só vem de missão).
var espaco_bolsa := 0
const START_BAG := []


## Bolsa de saque: id do material -> quantidade (vende no Brann).
var loot: Dictionary = {}
## Troca que mexe também no baú de casa: a gravação espera ela terminar (posses.gd) e leva o recibo (HouseStore.gravar_com).
var segura_save := 0
var bau_recibo := {}


# ------------------------------------------------------------ mochila (espaços da bolsa)
const Mochilas := preload("res://scripts/game/mochilas.gd")
## Ordem da mochila vestida: 0 é a de partida.
var mochila := 0
## Missão de mochila aceita na guilda: {"ordem": n, "feito": bool}.
var mochila_missao := {}
var _aviso_cheia := -100000


const Ranking := preload("res://scripts/equipment/ranking.gd")


## MODO TESTE (Rules.TESTE_NIVEL_100): todos os personagens no nível 100 e todos os elementos
## (magias) no nível 100. Não é salvo: o arquivo continua com o progresso real, então ao
## desligar o modo teste cada personagem volta exatamente como estava.
var _real := {}


## Saque ao matar: materiais da criatura (mais no elite) e chance de equipamento.
## Chefes deixam o troféu e podem deixar o equipamento único deles.
## Magias primordiais (game/prim_ctl.gd): voo, aceleração, eco e a carga do Colapso no modo automático.
var acel_t := 0.0
var eco_t := 0.0
var auto_cast := false
var prim: Node2D
var _eco_replay := false
var _eco_x := 1.0


## Grupo (party): id do grupo ("" = sem grupo). Ver game/grupo.gd e ui/grupo_panel.gd.
var grupo := ""


## Mago Primordial: a promoção com o rei (nível 60) dobra a regeneração e abre as magias primordiais.
var mago_real := false
const Primordiais := preload("res://scripts/game/primordiais.gd")
## Fome: segundos de barriga cheia que restam (veja game/comida.gd).
var saciedade := 0.0
## Sede: de 0 a 100 (%). O cantil é infinito por enquanto: aos 10% o personagem bebe e volta a 100.
var sede := 100.0
const SEDE_SEG := 1800.0
const Comida := preload("res://scripts/game/comida.gd")
const Aneis := preload("res://scripts/equipment/aneis.gd")
const Amuletos := preload("res://scripts/equipment/amuletos.gd")
const ComerFx := preload("res://scripts/game/comer_fx.gd")
var _come_cd := 0.0


# ------------------------------------------------------------ efeitos dos monstros no jogador
## tipo -> [tempo restante, força]. veneno (dano por segundo), lento, preso, atordoado.
var debuffs := {}
var _poison_acc := 0.0
var _tinted := false
const DEBUFF_TXT := {"veneno": ["envenenado", Color(0.5, 0.95, 0.3)], "lento": ["lento", Color(0.6, 0.8, 1.0)],
	"preso": ["preso", Color(0.85, 0.85, 0.8)], "atordoado": ["atordoado", Color(1, 0.9, 0.4)]}


## Barra de magias: 8 casas com ids do catálogo (Spells). Personalizável no menu → Magias.
var bar: Array = []
## Magias que já entraram na barra sozinhas uma vez (id -> true): quem o jogador tirar depois não volta.
var barra_vistas := {}
var cds := {}
## Uso de cada magia (id -> vezes usada). O nível da magia sobe sem parar; 5 melhorias.
var spell_pts := {}
const UPGRADES := [3, 6, 10, 16, 25]
## Habilidades: nome -> [nível, pontos]. Sobem com o uso e sem limite.
var skills := {}
## Escudo mágico (absorve dano), bênçãos e estados da Luz.
var shield_hp := 0.0
var shield_max := 1.0
var shield_t := 0.0
var shield_col := Color.WHITE
## Elemento(s) do escudo atual (desenho: chamas, rocha com lava, bolha d'água, gelo, vento, raios, pedra, casca).
var shield_els: Array = []
var hot_t := 0.0
var spirit_t := 0.0
var _spirit_acc := 0.0
var buff_t := 0.0
var invis := false
## Retorno da Luz: golpes e veneno dos últimos JANELA_DANO segundos [instante em ms, dano].
var _dano_rec: Array = []
const JANELA_DANO := 6.0


func anotar_dano(n: int) -> void:
	if n > 0:
		_dano_rec.append([Time.get_ticks_msec(), n])


func dano_recente() -> int:
	var limite := Time.get_ticks_msec() - int(JANELA_DANO * 1000.0)
	_dano_rec = _dano_rec.filter(func(d): return int(d[0]) >= limite)
	var total := 0
	for d in _dano_rec:
		total += int(d[1])
	return total
var immortal_t := 0.0
## Necromancer (game/necro_golpes2.gd): Pacto de Sangue, Casulo de Sangue e a travessia em corvos {de, ate, t}.
var pacto_t := 0.0
var pacto_x := 0.30
var casulo_t := 0.0
var corvos := {}
## Bônus do grupo (game/necro_golpes3.gd): nome -> segundos que faltam, e nome -> valor.
var nbuf := {}
var _noite_ver := 1.0
var nval := {}
const NecroEstados := preload("res://scripts/game/necro_estados.gd")
## Fotos da inspeção visual: imortal sem desenhar as asas.
var photo_mode := false
var _aura: StatusAura
## Invocações vivas: elemento (ou "fus") -> Summon.
var summons := {}
## Invocação morta em combate: chave -> quando pode voltar (ms). Dispensada pelo botão não espera.
const VOLTA_INVOCACAO := 10.0
var summons_volta := {}
## Necromancer (game/necromante.gd): mortos levantados, níveis de quem ainda sobe da cova [comuns, chefes] e chamados a caminho.
var sombras: Array = []
var _subindo := [[], []]
var _subiu_ms := 0          # quando o último começou a subir (quem não ficou de pé a tempo não ocupa vaga)
var barra_antes: Array = []  # a barra como estava antes de arrumar por elemento, para dar para voltar
var barra_braco := false     # já foi arrumada por elemento uma vez
var _chamando := 0
var _necro_ate := 0


## Saves de antes do esquema novo: soma todos os pontos de magia já ganhos nos dois elementos
## e redistribui na ordem certa (primeiro elemento até o 31, o resto no segundo).
## A barra volta para a padrão e as melhorias passam a vir do nível.
var spells_migrated := false


## Que magia abre e melhora em cada nível do personagem.
const Progressao := preload("res://scripts/game/progressao.gd")
const Teclas := preload("res://scripts/game/teclas.gd")
## Treinamento de quem acabou de chegar (game/vila.gd).
static var Vila: GDScript = load("res://scripts/game/vila.gd")
const BarraMagias := preload("res://scripts/game/barra_magias.gd")


## Casas da barra de magias: quatro fileiras de 14. De baixo para cima:
## teclas 1 a 9 e 0, Alt + número, Ctrl + número e F1 a F10 (dá para trocar em Ajustes, Teclas; game/teclas.gd).
## Cada fileira é de um braço da espiral (game/barra_magias.gd), até o jogador mudar.
const BARRA := 56
const POR_FILEIRA := 12


var hp_pot := 5
var mp_pot := 5
var _pot_cd := 0.0
const CidadeViva := preload("res://scripts/game/cidade_viva.gd")
const Recargas := preload("res://scripts/game/recargas.gd")
## Magia apertada um instante antes de a recarga acabar: sai sozinha assim que puder.
var _fila := ""
var _fila_t := 0.0


## Segundos que faltam para esta magia poder sair (a recarga dela ou a do grupo).
func recarga(id: String) -> float:
	return Recargas.falta(cds, id, Spells.get_spell(id, self.classe)) if id != "" else 0.0
var _auto_t := 0.0


## Círculo no chão que se fecha enquanto o retorno é canalizado.
class ReturnRing:
	extends Node2D
	var cor := Color.WHITE
	var progresso := 0.0
	var _t := 0.0

	func _ready() -> void:
		z_index = -4

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		var c := cor.lightened(0.35)
		ElemArt.circle(self, Vector2.ZERO, 46.0, Color(c, 0.12 + 0.18 * progresso))
		ElemArt.arc(self, Vector2.ZERO, 46.0, 0, TAU, 40, Color(c, 0.35), 2.0)
		ElemArt.arc(self, Vector2.ZERO, 46.0, -PI / 2, -PI / 2 + TAU * progresso, 40, Color(c, 0.95), 5.0)
		for i in 6:
			var a := _t * 2.4 + TAU * i / 6.0
			ElemArt.circle(self, Vector2(cos(a), sin(a)) * lerpf(52.0, 16.0, progresso), 3.5, Color(1, 1, 0.9, 0.9))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Marcador no chão onde você tocou para andar.
class TapMarker:
	extends Node2D
	var _t := 1.0

	func show_at(p: Vector2) -> void:
		global_position = p
		_t = 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		if _t < 1.0:
			_t += delta * 1.8
			queue_redraw()

	func _draw() -> void:
		if _t >= 1.0:
			return
		var a := 1.0 - _t
		var r := 10.0 + _t * 10.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
		ElemArt.arc(self, Vector2.ZERO, r, 0, TAU, 24, Color(1, 0.75, 0.35, a), 2.0)
		ElemArt.arc(self, Vector2.ZERO, r * 0.5, 0, TAU, 16, Color(1, 0.75, 0.35, a * 0.6), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Brilhos dos estados: escudo (elipse na cor do elemento), espírito de luz no ombro,
## bênção (cura contínua) e asas de luz na imortalidade.
class StatusAura:
	extends Node2D
	var shield := false
	var shield_col := Color.WHITE
	var shield_els: Array = []
	## Fração do escudo que resta (a aura enfraquece quando está quase quebrando).
	var force := 1.0
	## Tamanho da aura do escudo: altura e alargamento horizontal (deixa a forma quase redonda).
	const AURA_ALT := 94.0
	const AURA_LARG := 1.45
	var spirit := false
	var immortal := false
	## Asas da Ascensão: uma de cada elemento que o mago domina.
	var wing_cols := [Color(1, 0.95, 0.7), Color(1, 0.95, 0.7)]
	var hot := false
	var _t := 0.0

	func _ready() -> void:
		material = SpellFx._add_mat()
		z_index = 3

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	## Escudo com a cara do elemento.
	func _draw_shield(el: String) -> void:
		if AnimeArt.tem(el):
			AnimeArt.escudo(self, el, _t)
			return
		var c := Vector2(0, -36)
		match el:
			"fogo":  # Escudo de Chamas: línguas de fogo em volta
				for i in 14:
					var a := TAU * i / 14.0 + _t * 1.5
					var p := c + Vector2(cos(a) * 26, sin(a) * 30)
					var h := 10 + sin(_t * 9 + i) * 5
					SpellArt.poly(self, PackedVector2Array([p + Vector2(-4, 0), p + Vector2(0, -h), p + Vector2(4, 0)]), Color(1, 0.5 + 0.2 * sin(i), 0.1, 0.55))
			"lava":  # placas de rocha com veios de lava girando
				for i in 5:
					var a := TAU * i / 5.0 + _t * 0.8
					var p := c + Vector2(cos(a) * 28, sin(a) * 16)
					SpellArt.rock(self, p, 7, Color(0.2, 0.08, 0.05), i, a)
					draw_line(p + Vector2(-3, 0), p + Vector2(3, 1), Color(1, 0.5, 0.1), 1.5)
			"agua":  # bolha d'água com ondulação
				draw_set_transform(c, 0.0, Vector2(1.0, 1.25))
				ElemArt.circle(self, Vector2.ZERO, 30, Color(0.3, 0.6, 1, 0.12))
				for i in 2:
					ElemArt.arc(self, Vector2.ZERO, 30 - i * 3 + sin(_t * 4 + i) * 1.5, 0, TAU, 40, Color(0.6, 0.85, 1, 0.45), 2.0, SpellArt.AA)
				ElemArt.arc(self, Vector2(-10, -12), 8, PI, PI * 1.5, 10, Color(1, 1, 1, 0.6), 2.0, SpellArt.AA)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"gelo":  # Armadura de Gelo: cristais em volta
				for i in 9:
					var a := TAU * i / 9.0
					var p := c + Vector2(cos(a) * 22, sin(a) * 28)
					var tip := p + Vector2(cos(a), sin(a)) * 10
					SpellArt.poly(self, PackedVector2Array([p + Vector2(-3, 0), tip, p + Vector2(3, 0)]), Color(0.8, 0.95, 1, 0.75))
			"vento":  # vento girando
				for i in 3:
					var a0 := _t * 5.0 + i * 2.1
					draw_set_transform(c, 0.0, Vector2(1.0, 1.25))
					ElemArt.arc(self, Vector2.ZERO, 26 + i * 3, a0, a0 + 2.0, 16, Color(0.85, 1, 0.95, 0.55), 2.0, SpellArt.AA)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"raio":  # arcos elétricos
				for i in 3:
					var a := randf() * TAU
					var p1 := c + Vector2(cos(a) * 26, sin(a) * 32)
					var p2 := c + Vector2(cos(a + 0.8) * 26, sin(a + 0.8) * 32)
					SpellArt.jag(self, p1, p2, Color(0.8, 0.8, 1, 0.9), 1.3, 4, 5.0)
			"terra":  # Pele de Pedra: placas de pedra no corpo
				for i in 6:
					var p := c + Vector2((i % 2) * 12 - 6, -18 + i * 9)
					SpellArt.rock(self, p, 6, Color(0.45, 0.4, 0.35, 0.8), i + 11)
			"natureza":  # Casca de Árvore: vinhas e casca em volta
				for i in 4:
					var a := TAU * i / 4.0 + _t * 0.4
					SpellArt.root(self, Vector2(cos(a) * 16, 4 + sin(a) * 6), 60, 10, 1.0, Color(0.35, 0.28, 0.15, 0.8), 2.5)
			_:
				draw_set_transform(c, 0.0, Vector2(1.0, 1.25))
				ElemArt.arc(self, Vector2.ZERO, 30, 0, TAU, 40, Color(shield_col, 0.4), 3.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw() -> void:
		if shield and not (get_parent() != null and (get_parent().has_meta("guardiao") or get_parent().has_meta("fogo_cupula") or get_parent().has_meta("lava_cupula") or get_parent().has_meta("agua_cupula") or get_parent().has_meta("gelo_cupula") or get_parent().has_meta("vento_cupula") or get_parent().has_meta("raio_cupula") or get_parent().has_meta("casca_armadura") or get_parent().has_meta("terra_cupula"))):
			# escudo mágico: aura de ki envolvendo o corpo todo, nas cores do(s) elemento(s) do escudo
			var c1: Color = shield_col
			var c2: Color = shield_col.lightened(0.5)
			if shield_els.size() >= 1 and Spellbook.ELEMENTS.has(str(shield_els[0])):
				c1 = Spellbook.ELEMENTS[str(shield_els[0])].cor
				c2 = c1.lightened(0.25)
			if shield_els.size() >= 2 and Spellbook.ELEMENTS.has(str(shield_els[1])):
				c2 = (Spellbook.ELEMENTS[str(shield_els[1])].cor as Color).lightened(0.3)
			# arredondada e larga: cobre todo o sprite (correndo, lançando magia, em qualquer direção)
			draw_set_transform(Vector2(0, -46), 0.0, Vector2(AURA_LARG, 1.0))
			SpellArt.ki_aura(self, Vector2.ZERO, AURA_ALT, c1, c2, _t, force, str(shield_els[0]) if shield_els.size() > 0 else "")
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# e por cima, a cara de cada elemento (chamas, rocha com lava, bolha, cristais, vento, raios, pedra, vinhas)
			for e in shield_els:
				_draw_shield(str(e))


## Efeitos ruins no corpo do jogador: veneno (bolhas verdes estourando e pingando de partes
## do corpo), lento (gosma/geada escorrendo nas pernas), preso (fios de teia e raízes
## enrolando as pernas), atordoado (estrelas girando na cabeça).
class DebuffFx:
	extends Node2D
	var pl: Node
	var _t := 0.0
	const PTS := [Vector2(0, -80), Vector2(-11, -64), Vector2(11, -64), Vector2(-16, -46), Vector2(16, -46), Vector2(0, -52), Vector2(-6, -30), Vector2(6, -30), Vector2(-6, -12), Vector2(6, -12)]

	func _ready() -> void:
		z_index = 2

	func _process(d: float) -> void:
		_t += d
		visible = not pl.debuffs.is_empty() and not pl.dead
		if visible:
			queue_redraw()

	func _draw() -> void:
		var db: Dictionary = pl.debuffs
		if db.has("veneno"):
			for i in PTS.size():
				var p: Vector2 = PTS[i]
				var f := fmod(_t * (0.7 + (i % 3) * 0.2) + i * 0.29, 1.0)
				if f < 0.7:
					var r := 1.5 + f * 4.0
					ElemArt.circle(self, p + Vector2(0, -f * 6.0), r, Color(0.45, 0.95, 0.3, 0.6))
					ElemArt.arc(self, p + Vector2(-1, -f * 6.0 - 1), r * 0.6, PI * 1.1, PI * 1.6, 6, Color(0.9, 1, 0.8, 0.8), 1.0)
				else:
					var q := (f - 0.7) / 0.3
					ElemArt.drop(self, p + Vector2(0, q * 26.0), Vector2(0, 300), 2.0, Color(0.4, 0.85, 0.25, 0.8 * (1.0 - q)))
			for i in 3:
				var f2 := fmod(_t * 0.5 + i * 0.33, 1.0)
				ElemArt.puff(self, Vector2(sin(_t + i * 2.0) * 10.0, -50 - f2 * 40.0), 6.0 + f2 * 8.0, Color(0.4, 0.8, 0.25, 0.18 * (1.0 - f2)))
		if db.has("lento"):
			for i in 5:
				var x := (i - 2) * 5.0
				var f := fmod(_t * 0.6 + i * 0.21, 1.0)
				ElemArt.ribbon(self, PackedVector2Array([Vector2(x, -26), Vector2(x + sin(i) * 2.0, -26 + 10.0 + f * 14.0)]), 2.5, 1.0, Color(0.7, 0.85, 1.0, 0.55))
				ElemArt.drop(self, Vector2(x, -26 + 10.0 + f * 14.0), Vector2(0, 250), 1.8, Color(0.75, 0.9, 1.0, 0.7 * (1.0 - f)))
		if db.has("preso"):
			for i in 5:
				var a := TAU * i / 5.0 + _t * 0.3
				var b := Vector2(cos(a) * 14.0, sin(a) * 6.0)
				var lp := PackedVector2Array()
				for j in 8:
					var f := j / 7.0
					lp.append(b.lerp(Vector2(sin(a + f * 3.0) * 7.0, -8 - f * 26.0), f))
				ElemArt.polyline(self, lp, Color(0.95, 0.95, 0.9, 0.75), 1.2)
				ElemArt.vine(self, lp, 1.0, 2.2, i * 17, 0.8, false)
		if db.has("atordoado"):
			for i in 3:
				var a := _t * 5.0 + TAU * i / 3.0
				ElemArt.star(self, Vector2(cos(a) * 13.0, -96 + sin(a) * 4.0), 4.5, Color(1, 0.9, 0.4), _t * 3.0)


## Atributos somados dos itens equipados.
func gear() -> Dictionary:
	if equipment == null:
		return {}
	var g := equipment.total_stats()
	for extra: Dictionary in [ItemSets.bonus(equipment), Series.bonus(equipment), ItemDB.Classe.bonus(equipment)]:
		for k in extra:
			g[k] = g.get(k, 0) + extra[k]
	return g


func _recalc() -> void:
	var g := gear()
	max_hp = Ajustes.classe(classe, "vida_base") + Ajustes.classe(classe, "vida_nivel") * (level - 1) + float(g.get("vida", 0))
	max_mp = Ajustes.classe(classe, "mana_base") + Ajustes.classe(classe, "mana_nivel") * (level - 1) + float(g.get("mana", 0))
	for k: String in sombrio:
		sombrio[k] = int(g.get(k, 0)) if vocacao == "necromancer" else 0
	var v := (1.0 + float(g.get("velocidade", 0)) / 100.0) * Ajustes.classe(classe, "velocidade") * gm_vel
	v *= 1.0 + 0.01 * float(level - 1)  # pedido: a velocidade total sobe 1% a cada nível
	if MontariaDe.de(self) != null:
		v *= MontariaDe.RAPIDO
	walk_speed = 120.0 * v
	run_speed = 210.0 * v
	hp = minf(hp, max_hp)
	mp = minf(mp, max_mp)
