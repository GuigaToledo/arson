extends Node2D
## A rede de captura no ar e no chão: sai da mão girando, cai por cima da aranha, a aranha se debate embaixo dela e quem jogou passa por
## cima para recolher. Em 15 segundos ela rasga a rede e foge. Desenho: ferramentas/rede_captura.py. Sem class_name: quem usa faz load.

const FOLHA := preload("res://assets/objetos/rede_captura.webp")
const LADO := 192.0
const COLUNAS := 7
const VOO := 0.45
const PRESA := 15.0
const PEGA := 1.35                 # quadrados: passar por cima

enum F { VOA, CAI, PRESA, RECOLHE, SOLTA }

var alvo: Node2D
var dono: Node2D                   # quem recolhe (só no jogo dele); null = rede de outro jogador
var pegou := true                  # a rede acertou?
var fase := F.VOA
var t := 0.0
var _de := Vector2.ZERO
var _para := Vector2.ZERO
var _arte: Sprite2D
var _x0 := 0.0
var _colmeia := false
var ao_pegar: Callable
var ao_fugir: Callable


static func lancar(quem: Node2D, m: Node2D, acertou: bool, meu: bool) -> Node2D:
	var r = load("res://scripts/game/rede_captura.gd").new()
	r.alvo = m
	r.dono = quem if meu else null
	r.pegou = acertou
	r._colmeia = m.is_in_group("colmeias")
	r._de = quem.global_position
	r._para = m.global_position + (Vector2.ZERO if acertou else Vector2(46, 20))
	r.position = r._de
	quem.get_parent().add_child(r)
	return r


func _ready() -> void:
	_arte = Sprite2D.new()
	_arte.texture = FOLHA
	_arte.hframes = COLUNAS
	_arte.vframes = 4
	_arte.offset = Vector2(0, -LADO * 0.12)      # o chão da rede fica em 62% do quadro
	add_child(_arte)
	_quadro(0, 0.0)


func _quadro(linha: int, f: float) -> void:
	_arte.frame = linha * COLUNAS + clampi(int(f * COLUNAS), 0, COLUNAS - 1)


func _vale() -> bool:
	return alvo != null and is_instance_valid(alvo) and (_colmeia or not alvo.dead or float(alvo.nocaute_t) > 0.0)


## Segundos que faltam para a aranha fugir.
func resta() -> float:
	return PRESA - t if fase == F.PRESA else 0.0


func _troca(f: int) -> void:
	fase = f
	t = 0.0


func _process(delta: float) -> void:
	t += delta
	match fase:
		F.VOA:
			var f := minf(1.0, t / VOO)
			if pegou and _vale():
				_para = alvo.global_position
			global_position = _de.lerp(_para, f) + Vector2(0, 1)
			_arte.position.y = -52.0 * (1.0 - f) - sin(f * PI) * 46.0 - (64.0 if _colmeia else 0.0) * f
			_arte.scale = Vector2.ONE * lerpf(0.3, 1.0, sqrt(f))
			_quadro(0, fmod(t * 3.0, 1.0))
			if f >= 1.0:
				_arte.scale = Vector2.ONE
				if not _colmeia:
					_arte.position.y = 0.0
				_troca(F.CAI)
		F.CAI:
			_quadro(1, t / 0.4)
			if t >= 0.4:
				if not pegou:
					_troca(F.SOLTA)
				elif _colmeia:
					_troca(F.RECOLHE)
				elif _vale():
					_x0 = alvo.visual.position.x
					_troca(F.PRESA)
				else:
					_troca(F.SOLTA)
		F.PRESA:
			if not _vale():      # quem jogou já recolheu, ou ela sumiu
				_troca(F.SOLTA)
				return
			global_position = alvo.global_position + Vector2(0, 1)
			# aos trancos: descansa e força, cada vez mais forte perto do fim
			var forca := maxf(0.0, sin(t * 2.3)) * (0.6 + 0.8 * t / PRESA)
			_quadro(2, fmod(t * (0.7 + forca), 1.0))
			var tranco := sin(t * 31.0) * 2.4 * forca
			alvo.visual.position.x = _x0 + tranco
			_arte.position.x = tranco * 0.8
			_arte.rotation = sin(t * 23.0) * 0.025 * forca
			if dono != null and is_instance_valid(dono) and not dono.dead and Rules.gdist(dono.global_position, alvo.global_position) <= PEGA:
				_solta_visual()
				_troca(F.RECOLHE)
				if ao_pegar.is_valid():
					ao_pegar.call()
			elif t >= PRESA:
				_solta_visual()
				_troca(F.SOLTA)
				if ao_fugir.is_valid():
					ao_fugir.call()
		F.RECOLHE:
			var g := minf(1.0, t / 0.5)
			_quadro(3, g)
			# a trouxa pula para as costas de quem recolheu
			if t > 0.5:
				var h := minf(1.0, (t - 0.5) / 0.35)
				var ate: Vector2 = dono.global_position if dono != null and is_instance_valid(dono) else _para
				global_position = _para.lerp(ate, h)
				_arte.position.y = -sin(h * PI) * 40.0 - 30.0 * h
				_arte.scale = Vector2.ONE * lerpf(1.0, 0.35, h)
				_arte.modulate.a = 1.0 - maxf(0.0, h - 0.7) / 0.3
			if t >= 0.85:
				queue_free()
		F.SOLTA:
			_quadro(1, 1.0)
			_arte.scale.y = maxf(0.45, 1.0 - t * 1.6)      # vazia, ela murcha no chão
			_arte.modulate.a = clampf(1.6 - t, 0.0, 1.0)
			if t >= 1.6:
				queue_free()


func _solta_visual() -> void:
	_para = alvo.global_position
	alvo.visual.position.x = _x0
	_arte.position.x = 0.0
	_arte.rotation = 0.0


func _exit_tree() -> void:
	if fase == F.PRESA and alvo != null and is_instance_valid(alvo):
		alvo.visual.position.x = _x0
