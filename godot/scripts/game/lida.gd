extends Node2D
## Lida no campo: plantar e colher um por um. O painel fecha, o personagem entra no cercado, vai a cada canteiro ou armação,
## faz o gesto e só então aquilo muda. Andar, escolher outro destino, apanhar ou morrer para; o que já foi feito fica.
## Filho do jogador. Sem class_name: quem usa faz preload.

const Livros := preload("res://scripts/game/livros.gd")
const Aranhas := preload("res://scripts/game/aranhas.gd")
const CHEGOU := 16.0      # pixels até o lugar do passo
const PRESO := 2.5        # segundos sem sair do lugar: faz dali mesmo ou desiste

var pl: Node2D
var sitio: Node2D
var gesto := "hoe"
var cada := 0.7                    # segundos em cada um
var passos: Array = []             # [onde (quadrados no mapa), Callable do começo, Callable do fim (falso = para tudo)]
var fim := Callable()              # recebe quantos foram feitos
var feitos := 0
var _total := 0
var _rota: Array = []              # lugares por onde passar antes do passo atual
var _t := -1.0                     # tempo no gesto (menor que 0 = andando)
var _meu = null                    # o destino que esta lida deu ao personagem
var _parado := 0.0
var _antes := Vector2.ZERO
var _vida := 0.0
var _onde := Vector2.ZERO


static func comecar(jogador, lugar: Node2D, gesto_: String, cada_: float, passos_: Array, fim_: Callable) -> Node2D:
	parar_de(jogador)
	var l = load("res://scripts/game/lida.gd").new()
	l.name = "Lida"
	l.pl = jogador
	l.sitio = lugar
	l.gesto = gesto_
	l.cada = 0.12 if Rules.craft_instantaneo else cada_
	l.passos = passos_
	l._total = passos_.size()
	l.fim = fim_
	l.z_index = 2
	jogador.add_child(l)
	return l


static func de(jogador) -> Node:
	return jogador.get_node_or_null("Lida")


static func parar_de(jogador) -> void:
	var l = de(jogador)
	if l != null:
		l._acabar()


## Vai e vem pelas fileiras, a partir do portão.
static func em_vaivem(lugares: Array, onde: Callable) -> Array:
	var filas := {}
	for i in lugares:
		var y: float = (onde.call(i) as Vector2).y
		filas[y] = filas.get(y, []) + [i]
	var ys: Array = filas.keys()
	ys.sort()
	ys.reverse()
	var res := []
	for k in ys.size():
		var f: Array = filas[ys[k]]
		f.sort_custom(func(a, b): return (onde.call(a) as Vector2).x < (onde.call(b) as Vector2).x)
		if k % 2 == 1:
			f.reverse()
		res.append_array(f)
	return res


# ------------------------------------------------------------ os trabalhos
static func plantar(p, s: Node2D, faixa: int, vezes: int) -> String:
	Livros.atualizar(p)
	var recusa := Livros.falta_plantar(p, faixa, s.lugar)
	if recusa != "":
		return recusa
	var livres: Array = Livros.livres(p, s.lugar)
	livres = livres.slice(0, mini(vezes, mini(livres.size(), Posses_.quantos(p, "semente_%d" % faixa))))
	var ps := []
	for i: int in em_vaivem(livres, s.canteiro):
		ps.append([s.canteiro(i), func(): s.abrir_terra(i), func():
			var ok: bool = Livros.plantar_em(p, faixa, s.lugar, i)
			s.atualizar(p)
			return ok])
	comecar(p, s, "hoe", 0.8, ps, func(n: int):
		if n > 0:
			p.save()
			p._msg("Plantado: %d × %s" % [n, Livros.nome(faixa)], Color(0.72, 0.95, 0.66)))
	return ""


static func colher_papiro(p, s: Node2D) -> String:
	Livros.atualizar(p)
	var prontos: Array = Livros.vagas_prontas(p, s.lugar)
	if prontos.is_empty():
		return "Nada pronto para colher."
	var soma := [0, 0]
	var ps := []
	for i: int in em_vaivem(prontos, s.canteiro):
		ps.append([s.canteiro(i), Callable(), func():
			var r: Array = Livros.colher_em(p, s.lugar, i)
			if r[0] <= 0:
				p._msg("Sem espaço na mochila", UiKit.AVISO)
				return false
			soma[0] += r[0]
			soma[1] += r[1]
			s.ceifar(i, p)
			s.atualizar(p)
			return true])
	comecar(p, s, "reap", 0.75, ps, func(n: int):
		if n > 0:
			p.save()
			p._msg("Colhidos %d papiros e %d sementes" % soma, Color(0.72, 0.95, 0.66)))
	return ""


static func colher_teias(p, s: Node2D) -> String:
	Aranhas.atualizar(p)
	s.atualizar(p)
	var total: int = Aranhas.teias_prontas(p, s.lugar)
	if total == 0:
		return "Não há teias para colher."
	var cheias: Array = s.teias_cheias(total)
	var soma := [0]
	var ps := []
	var ordem := em_vaivem(cheias, s.armacao)
	for k in ordem.size():
		var i: int = ordem[k]
		ps.append([s.armacao(i), func(): s.enrolar(i, 0.85), func():
			var quer := ceili(float(Aranhas.teias_prontas(p, s.lugar)) / float(ordem.size() - k))
			var n: int = Aranhas.colher_ate(p, s.lugar, quer)
			if n <= 0:
				s.vazias.erase(i)
				s.atualizar(p)
				p._msg("Sem espaço na mochila", UiKit.AVISO)
				return false
			soma[0] += n
			s.novelo(i, p)
			s.atualizar(p)
			return true])
	comecar(p, s, "scissor", 0.95, ps, func(n: int):
		s.vazias.clear()
		s.atualizar(p)
		if n > 0:
			p.save()
			p._msg("Colhidas %d teias" % soma[0], Color(0.72, 0.95, 0.66)))
	return ""


const Posses_ := preload("res://scripts/game/posses.gd")


# ------------------------------------------------------------ andar e fazer
func _ready() -> void:
	_vida = pl.hp
	pl.target = null
	pl.foe = null
	_ir()


## Monta o caminho até o passo da vez: de fora, passa pelo portão.
func _ir() -> void:
	_t = -1.0
	_rota.clear()
	_parado = 0.0
	_antes = pl.global_position
	if passos.is_empty():
		_acabar()
		return
	var centro := Iso.to_grid(sitio.global_position)
	if not sitio.dentro(Iso.to_grid(pl.global_position)):
		_rota.append(centro + Vector2(0.0, sitio.meia + 0.45))
		_rota.append(centro + Vector2(0.0, sitio.meia - 0.4))
	_rota.append(centro + (passos[0][0] as Vector2) + Vector2(0.0, 0.46))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(sitio) or pl.dead or pl._direcao_entrada() != Vector2.ZERO or pl.hp < _vida - pl.max_hp * 0.02:
		_acabar()
		return
	_vida = pl.hp
	queue_redraw()
	if _t >= 0.0:
		if pl.target != null or pl.global_position.distance_to(_onde) > 30.0:      # escolheu outro destino ou foi empurrado
			_acabar()
			return
		_t += delta
		if _t >= cada:
			feitos += 1
			var certo = (passos.pop_front()[2] as Callable).call()
			if certo == false:
				feitos -= 1
				_acabar()
				return
			_ir()
		return
	if pl.target != null and _meu != null and pl.target != _meu:
		_meu = null
		_acabar()
		return
	var alvo := Iso.to_screen(_rota[0])
	if pl.global_position.distance_to(alvo) < CHEGOU:
		_rota.pop_front()
		if _rota.is_empty():
			_fazer()
		return
	_meu = alvo
	pl.target = alvo
	_parado += delta
	if pl.global_position.distance_to(_antes) > 10.0:
		_antes = pl.global_position
		_parado = 0.0
	elif _parado > PRESO:
		if _rota.size() == 1 and pl.global_position.distance_to(alvo) < 90.0:
			_fazer()
		else:
			_acabar()


func _fazer() -> void:
	_meu = null
	pl.target = null
	_onde = pl.global_position
	_t = 0.0
	pl.facing = Iso.dir_from_vector(Iso.to_screen(Iso.to_grid(sitio.global_position) + passos[0][0]) - pl.global_position)
	pl.play_action(gesto, cada + 0.05)
	var c: Callable = passos[0][1]
	if c.is_valid():
		c.call()


func _acabar() -> void:
	if is_queued_for_deletion():
		return
	if _meu != null and pl.target == _meu:
		pl.target = null
	if CharacterVisual.FERRAMENTAS.has(pl.anim):
		pl.play_action("idle", 0.0)
	name = "LidaFim"
	queue_free()
	if fim.is_valid():
		fim.call(feitos)


## Quantos já foram, numa barrinha em cima do personagem.
func _draw() -> void:
	var u := (float(feitos) + clampf(_t / cada, 0.0, 1.0)) / float(maxi(1, _total))
	var r := Rect2(-26, -112, 52, 5)
	draw_rect(r.grow(1.5), Color(0.04, 0.03, 0.05, 0.85))
	draw_rect(Rect2(r.position, Vector2(r.size.x * u, r.size.y)), Color(0.55, 0.78, 0.36))
	var f := ThemeDB.fallback_font
	var txt := "%d/%d" % [feitos, _total]
	draw_string_outline(f, Vector2(-40, -117), txt, HORIZONTAL_ALIGNMENT_CENTER, 80, 11, 4, Color.BLACK)
	draw_string(f, Vector2(-40, -117), txt, HORIZONTAL_ALIGNMENT_CENTER, 80, 11, UiKit.TEXTO)
