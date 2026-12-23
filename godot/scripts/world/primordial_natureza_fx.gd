extends RefCounted
## Primordiais de Natureza no visual aprovado (prompts/previa-primordial-natureza-isometrico.html): Planeta
## Morto (Singularidade), Colunas Ancestrais (Lei da Matéria) e Árvore da Vida (Gênese). A armadura do Escudo
## Primordial está em guardiao_fx.gd. Só desenho: não mexe em dano. Sem class_name: use preload. As peças 3D
## saem de ferramentas/sprites3d/primordial_natureza_pecas.py.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const FogoFx := preload("res://scripts/world/primordial_fogo_fx.gd")
const VentoFx := preload("res://scripts/world/primordial_vento_fx.gd")
const SOLO := preload("res://shaders/primnat_solo.gdshader")
const PLANETA := preload("res://shaders/primnat_planeta.gdshader")
const PONTO := preload("res://shaders/primnat_ponto.gdshader")
const TERRA := preload("res://shaders/primnat_terra.gdshader")
const COLUNA := preload("res://shaders/primnat_coluna.gdshader")
const ELOS := preload("res://shaders/primnat_elos.gdshader")
const LINHA := preload("res://shaders/primnat_linha.gdshader")
const FAISCA := preload("res://shaders/primnat_faisca.gdshader")
const ARVORE := preload("res://shaders/primnat_arvore.gdshader")
const CAMPO := preload("res://shaders/primnat_campo.gdshader")
const RAIZ := preload("res://shaders/primnat_raiz.gdshader")
const GARRA := preload("res://shaders/primnat_garra.gdshader")
const FOLHA := preload("res://shaders/primnat_folha.gdshader")
const CURADO := preload("res://shaders/primnat_curado.gdshader")
const UC := 267.0            # pixels por unidade do que está preso ao corpo
const JADE := Color(0.22, 1.0, 0.52)
const VIO := Color(0.58, 0.22, 1.0)
const ALTO := 109.0          # Singularidade: altura do núcleo
const KC := 0.27             # colunas: unidades por metro
const TOPO := [0.281, 0.25, 0.25, 0.356, 0.25, 0.356, 0.281]   # altura em que a corrente prende em cada coluna
const TIPO := [1.0, 2.0, 3.0, 0.0, 3.0, 0.0, 1.0]              # 0 inteira, 1 quebrada, 2 baixa, 3 lança


## Folhas grandes: só entram na memória na primeira vez que a magia é usada.
static func _tex(nome: String) -> Texture2D:
	return load("res://assets/vf/magia/primnat_%s.webp" % nome)


static func _daqui(pai: Node, s: float, fn: Callable) -> void:
	FogoFx._daqui(pai, s, fn)


static func _p(q: Node2D, nome: String, v) -> void:
	(q.material as ShaderMaterial).set_shader_parameter(nome, v)


static func _seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


static func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


static func _un(v: Vector2) -> Vector2:
	return FogoFx._un(v)


static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


static func _move(q: Node2D, fn: Callable) -> void:
	q.mover = fn
	fn.call(0.0)


## Rochas arrancadas do chão, desenhadas direto da folha (8 tipos x 8 giros).
## fn(t) devolve uma lista de [posição, tamanho em px, tipo, giro, alfa, cor].
class Pedras:
	extends Node2D
	var folha: Texture2D
	var fn: Callable
	var dur := 1.0
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		if t >= dur:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		for i in fn.call(t):
			if float(i[4]) <= 0.0:
				continue
			var m: float = i[1]
			var c: Color = i[5]
			draw_texture_rect_region(folha, Rect2(i[0] - Vector2(m, m) * 0.5, Vector2(m, m)),
				Rect2((int(i[3]) & 7) * 128, (int(i[2]) & 7) * 128, 128, 128), Color(c.r, c.g, c.b, clampf(float(i[4]), 0.0, 1.0)))


static func _pedras(pai: Node, pos: Vector2, dur: float, z: int, fn: Callable) -> Node2D:
	var n := Pedras.new()
	n.folha = _tex("pedras")
	n.dur = dur
	n.fn = fn
	n.position = pos
	n.z_index = z
	pai.add_child(n)
	return n


## Nuvem de poeira. fn(t) devolve [deslocamento, raio x, raio y, força] em pixels.
static func _terra(pai: Node, pos: Vector2, maior: Vector2, dur: float, fn: Callable, cor := Color.BLACK, z := 5) -> void:
	var q := Fx._quadro(pai, pos, TERRA, Fx._quad(maior.x * 1.9, maior.y * 1.9), dur, {"sem": float(randi() % 60), "cor_": _v3(cor)}, z)
	_move(q, func(t: float):
		var e: Array = fn.call(t)
		q.position = pos + e[0]
		_p(q, "u_r", Vector2(e[1], e[2]) / Fx.U)
		_p(q, "u_f", e[3]))


static func faisca(pai: Node, pos: Vector2, cor := JADE, tam := 1.0) -> void:
	Fx._quadro(pai, pos, FAISCA, Fx._quad(90.0 * tam, 90.0 * tam), 0.6, {"cor_": _v3(cor), "sem": float(randi() % 40), "u": Fx.U * tam}, 5)


static func _folha(pai: Node, de: Vector2, dur: float, cor: Color, tam: float, fn: Callable, z := 5) -> void:
	var an := randf() * TAU
	var r := tam * 4.0 * Fx.U
	var q := Fx._quadro(pai, de, FOLHA, Fx._quad(r, r), dur, {"cor_": _v3(cor), "u_s": tam}, z)
	_move(q, func(t: float):
		var e: Array = fn.call(t)
		q.position = e[0]
		_p(q, "u_f", e[1])
		_p(q, "u_an", an + t * 2.4))


# ------------------------------------------------------------ Singularidade: Planeta Morto
## `dur`: segundos até a implosão (é quando vem o dano). `puxa`: raio em que ela puxa, em quadrados.
static func singularidade(pai: Node, pos: Vector2, dur: float, puxa: float) -> void:
	var fecha := dur - 1.0
	var ponto := dur - 0.45
	var forca := func(t: float) -> float: return _seg(t, 0.15, 1.4) * (1.0 - _seg(t, fecha + 0.2, ponto))
	Fx.selo_chao(pai, pos, 0.26 * Fx.U, 1.5, false, false, false, false, true)
	SpellArt.shake(pai, 4.0, 0.6)
	# chão: racha, escurece, vira cratera; o ar de toda a área é puxado
	var fora := puxa * Fx.TILE_RX / Fx.U
	var g := Fx._quadro(pai, pos, SOLO, Fx._quad(fora * Fx.U * 1.12, fora * Fx.U * 0.56), dur + 2.7, {"sem": 3.0, "u_fora": fora}, -3)
	_move(g, func(t: float):
		var f: float = forca.call(t)
		var b := t - dur
		_p(g, "raio_", 0.95 * _ease(_seg(t, 0.4, 2.6)))
		_p(g, "u_ab", maxf(f, (1.0 - _seg(b, 1.5, 2.7)) if b >= 0.0 else 0.0))
		_p(g, "u_crat", _seg(t, 0.6, 3.0) * (1.0 - _seg(b, 1.7, 2.7)))
		_p(g, "u_ff", f)
		_p(g, "luz_", Vector3(0.24, 0.12, 0.42) * (0.55 * f + 0.3 * _seg(t, fecha, ponto) * (1.0 - _seg(t, ponto, dur)) + (1.6 * (1.0 - _seg(b, 0.0, 1.0)) if b >= 0.0 else 0.0)))
		_p(g, "u_onda", 1.35 * _ease(b))
		_p(g, "u_of", 1.0 - _seg(b, 0.35, 1.0) if b >= 0.0 else 0.0)
		_p(g, "cor_", _v3(VIO).lerp(Vector3(1.0, 0.55, 0.9), 0.6 * (1.0 - _seg(b, 0.0, 1.5)) if b >= 0.0 else 0.0)))
	# planeta: metade de trás com o núcleo e metade da frente; o nó fica no chão, o desenho sobe
	for lado: float in [-1.0, 1.0]:
		var q := Fx._quadro(pai, pos + Vector2(0, lado * 2.0), PLANETA, Rect2(-145, -145 - ALTO, 290, 290), dur,
			{"folha_": _tex("planetaa" if lado < 0.0 else "planetab"), "lado_": lado}, 0)
		_move(q, func(t: float):
			var esm := _seg(t, fecha, ponto)
			_p(q, "u_y", (ALTO + lado * 2.0) / Fx.U)
			_p(q, "u_r", 0.082 * _ease(_seg(t, 0.15, 1.0)) * (1.0 - 0.92 * esm))
			_p(q, "u_n", _seg(t, 0.5, fecha) * 63.0)
			_p(q, "u_esm", esm)
			_p(q, "u_disco", _seg(t, 0.15, 0.6) * (1.0 - _seg(t, fecha * 0.55, fecha * 0.8)))
			_p(q, "u_fim", _seg(t, fecha - 0.9, fecha))
			_p(q, "u_sil", _seg(t, ponto - 0.1, ponto + 0.08))
			_p(q, "u_forca", forca.call(t)))
	# rochas e poeira sobem em espiral até o núcleo
	var luz := Color(0.95, 0.85, 1.12)
	for lado: float in [-1.0, 1.0]:
		_pedras(pai, pos + Vector2(0, lado * 3.0), ponto, 0, func(t: float) -> Array:
			var s := []
			for i in 26:
				var h := fmod(i * 0.618, 1.0)
				var ve := 0.17 + 0.10 * fmod(i * 0.377, 1.0)
				var c0 := fmod(h + t * ve, 1.0)
				var an := i * 2.4 + t * 0.9 + c0 * 5.5
				var r := lerpf(0.62 if i < 17 else 1.25, 0.05, pow(c0, 0.75))
				if signf(-sin(an)) * lado > 0.0:
					continue
				var o := Vector2(cos(an) * r, sin(an) * r * 0.5) * Fx.U
				o.y -= ALTO * smoothstep(0.05, 0.95, c0) + lado * 3.0
				s.append([o, (0.055 + 0.085 * h * h) * (1.0 - 0.5 * c0) * Fx.U, i, t * (5.0 + 4.0 * h) + i, float(forca.call(t)) * smoothstep(0.0, 0.1, c0) * smoothstep(1.0, 0.9, c0), luz])
			return s)
	for i in 8:
		_terra(pai, pos, Vector2(36, 23), ponto, func(t: float) -> Array:
			var c0 := fmod(t * 0.5 + i * 0.27, 1.0)
			var an := i * 1.7 + t * 2.2
			return [Vector2(cos(an), sin(an) * 0.5) * lerpf(0.5, 0.08, c0) * Fx.U + Vector2(0, -0.30 * c0 * c0 * Fx.U), 36.0 * (1.0 - 0.5 * c0), 23.0, float(forca.call(t)) * 0.42 * sin(PI * c0)],
			Color(0.04, 0.0, 0.07), 0)
	# esmagado num ponto: um instante de silêncio
	_daqui(pai, fecha, func():
		var q := Fx._quadro(pai, pos + Vector2(0, -ALTO), PONTO, Fx._quad(620, 420), 1.0, {}, 6)
		_move(q, func(t: float):
			_p(q, "u_sil", _seg(t, 0.45, 0.65))
			_p(q, "u_anel", 0.5 * (1.0 - _ease(_seg(t, 0.05, 0.6))))
			_p(q, "u_af", _seg(t, 0.0, 0.3) * (1.0 - _seg(t, 0.5, 0.65)))))
	_daqui(pai, dur, func(): _implode(pai, pos))


static func _implode(pai: Node, pos: Vector2) -> void:
	SpellArt.shake(pai, 15.0, 0.9)
	var alto := pos + Vector2(0, -ALTO)
	SpellFx.flash(pai, alto, Color(0.85, 0.65, 1.0), 4.0, 3.6, 0.6)
	Fx._quadro(pai, alto + Vector2(0, 20), FAISCA, Fx._quad(330, 330), 0.5, {"cor_": Vector3(0.9, 0.75, 1.0), "u": Fx.U * 3.4}, 5)
	VentoFx._estouro(pai, alto + Vector2(0, 16), 0.50, 0)
	_daqui(pai, 0.06, func(): VentoFx._estouro(pai, alto + Vector2(6, 42), 0.34, 2))
	for i in 12:
		var e := Vector2.from_angle(i * TAU / 12.0 + 0.2) * Vector2(1, 0.5)
		_terra(pai, pos, Vector2(120, 62), 2.0, func(t: float) -> Array:
			var rr := 1.35 * _ease(t)
			return [e * (rr * 0.72 + 0.03) * Fx.U + Vector2(0, -13), 46.0 + 33.0 * t, 26.0 + 16.0 * t, (1.0 - _seg(t, 0.5, 2.0)) * 0.85 * _seg(t, 0.0, 0.06)], Color(0.06, 0.02, 0.1))
	# o planeta em pedaços: voam, caem e ficam um pouco no chão
	var ds := []
	for i in 26:
		var an := i * 2.4 + randf()
		ds.append([Vector2(cos(an), sin(an) * 0.55) * randf_range(0.45, 1.0), randf(), randf_range(0.06, 0.18)])
	_pedras(pai, pos, 2.7, 4, func(t: float) -> Array:
		var s := []
		var f := 1.0 - _seg(t, 0.35, 1.1)
		for i in 26:
			var h: float = ds[i][1]
			var v0 := 0.35 + 0.75 * h
			var cai := (v0 + sqrt(v0 * v0 + 2.046)) / 3.1
			var tq := minf(t, cai)
			var z := maxf(0.0, 0.33 + v0 * tq - 1.55 * tq * tq)
			var o: Vector2 = ds[i][0] * tq * 0.95 * Fx.U + Vector2(0, -z * Fx.U)
			s.append([o, float(ds[i][2]) * Fx.U, i, tq * (9.0 + 9.0 * h) + i, 1.0 - _seg(t, 1.7, 2.6), Color(1.0 + 0.6 * f, 1.0 + 0.25 * f, 1.0 + 0.8 * f)])
		return s)


## Raízes que enlaçam um alvo e o seguem enquanto `ativo` devolver verdadeiro. `ate`: quanto elas sobem (1 = tudo).
static func enlaca(pai: Node, m: Node2D, ativo: Callable, ate := 1.0, demora := 0.0) -> void:
	var tam := FogoFx._tam(m)
	var r := 160.0 * tam
	for lado: float in [0.0, 1.0]:
		var q := Fx._quadro(pai, m.global_position, GARRA, Rect2(-r * 0.5, -r * 0.78, r, r), 0.0, {"folha_": _tex("garra"), "lado_": lado, "u": UC * tam}, 0)
		var est := {"fim": -1.0}
		_move(q, func(t: float):
			if float(est.fim) < 0.0 and not (is_instance_valid(m) and not m.get("dead") and ativo.call()):
				est.fim = t
			if float(est.fim) >= 0.0:
				_p(q, "u_f", 1.0 - (t - float(est.fim)) / 0.45)
				if t - float(est.fim) >= 0.45:
					q.queue_free()
				return
			q.position = m.global_position + Vector2(0, lado * 4.0 - 2.0)
			_p(q, "u_g", _seg(t, demora, demora + 0.8) * ate * 0.999))


# ------------------------------------------------------------ Lei da Matéria: Colunas Ancestrais
## `pes`: [índice 0..6, posição no chão] de cada coluna que nasceu; some em `dur` segundos.
static func colunas(pai: Node, pes: Array, dur: float) -> void:
	if pes.is_empty():
		return
	var meio := Vector2.ZERO
	for e in pes:
		meio += e[1]
	meio /= pes.size()
	var nasce := func(i: int) -> float: return 0.15 + 0.09 * absi(i - 3)
	var quebra := func(i: int) -> float: return dur - 1.35 + 0.14 * absi(i - 3)
	SpellArt.shake(pai, 7.0, 0.6)
	# linha de força no chão, por onde as colunas sobem; é ela que vigia quem bate na parede
	var ponta: Vector2 = pes[-1][1] - pes[0][1]
	var pl := Vector2(ponta.x, -ponta.y * 2.0) / Fx.U
	var ql := maxf(pl.length() * 0.5, 0.15) + 0.12
	var d := pl.normalized() if pl.length() > 0.01 else Vector2.RIGHT
	var meia := Vector2(absf(ponta.x) * 0.5 + 280.0, absf(ponta.y) * 0.5 + 170.0)
	var g := Fx._quadro(pai, meio, LINHA, Fx._quad(meia.x, meia.y), dur + 0.6, {"u_d": d, "u_l": ql}, -3)
	var cols := {}
	var visto := {}
	var est := {"prox": 1.2, "bate": 0.0, "t": 0.0}
	_move(g, func(t: float):
		est.bate = maxf(0.0, float(est.bate) - (t - float(est.t)) * 3.0)
		est.t = t
		var some := 1.0 - _seg(t, dur - 1.35, dur - 0.7)
		_p(g, "u_li", _ease(_seg(t, 0.0, 0.4)))
		_p(g, "u_f", _seg(t, 0.0, 0.1) * (1.0 - 0.75 * _seg(t, 0.6, 1.3)) * some)
		_p(g, "u_luz", 0.65 * _seg(t, 0.8, 1.7) * some + float(est.bate) + 0.6 * _seg(t, dur - 1.35, dur - 1.1) * (1.0 - _seg(t, dur - 0.7, dur)))
		if t >= float(est.prox) and t < dur - 1.4:
			est.prox = t + 0.25
			for m in pai.get_tree().get_nodes_in_group("monsters"):
				if m.dead or m.global_position.distance_squared_to(meio) > 160000.0 or t < float(visto.get(m.get_instance_id(), 0.0)):
					continue
				for i in cols:
					var dif: Vector2 = m.global_position - cols[i].position
					if (dif * Vector2(1, 2)).length() < 46.0:
						visto[m.get_instance_id()] = t + 1.6
						est.bate = 0.6
						for j in cols:
							cols[j].set_meta("hit", maxf(float(cols[j].get_meta("hit", 0.0)), exp(-1.1 * absi(i - j))))
						faisca(pai, cols[i].position + dif * 0.4 + Vector2(0, -40))
						break)
	for e in pes:
		var i: int = e[0]
		var p: Vector2 = e[1]
		if i % 2 == 0:
			var rq := 0.32 * Fx.U
			var c := Fx._quadro(pai, p, SOLO, Fx._quad(rq * 1.4, rq * 0.7), dur + 0.4, {"sem": i * 5.0, "cor_": _v3(JADE) * 0.75}, -3)
			_move(c, func(t: float):
				_p(c, "raio_", 0.32 * _seg(t, nasce.call(i), nasce.call(i) + 0.5))
				_p(c, "u_ab", (1.0 - _seg(t, dur - 0.6, dur + 0.4)) * (0.35 + 0.65 * (1.0 - _seg(t, 0.8, 2.3)))))
		_daqui(pai, nasce.call(i), func():
			var vida: float = float(quebra.call(i)) - float(nasce.call(i))
			var larg := 1.7 * KC * Fx.U
			var q := Fx._quadro(pai, p, COLUNA, Rect2(-larg * 0.5, -larg * 1.36, larg, larg * 1.6), vida + 1.15,
				{"folha_": _tex("colunas"), "u_tp": TIPO[i], "u_k": KC, "u_quebra": vida, "u_i": float(i)}, 0)
			cols[i] = q
			_move(q, func(_t: float):
				var h := float(q.get_meta("hit", 0.0))
				if h > 0.0:
					h = maxf(0.0, h - q.get_process_delta_time() * 3.0)
					q.set_meta("hit", h)
				_p(q, "u_hit", h))
			_terra(pai, p + Vector2(0, 8), Vector2(62, 34), 1.2, func(t: float) -> Array: return [Vector2.ZERO, 42.0 + 17.0 * t, 16.0 + 14.0 * t, (1.0 - t / 1.2) * 0.95], Color(0.01, 0.06, 0.03))
			var giro := randf() * TAU
			_pedras(pai, p, 0.8, 5, func(t: float) -> Array:
				var s := []
				for j in 4:
					var v := Vector2.from_angle(giro + j * 1.7) * Vector2(80, 18)
					s.append([v * t + Vector2(0, -(0.66 * t - 1.05 * t * t) * Fx.U), (0.040 + 0.012 * j) * Fx.U, i + j, t * 14.0 + j, 1.0 - _seg(t, 0.55, 0.8), Color(0.95, 1.12, 1.0)])
				return s))
		_daqui(pai, quebra.call(i), func():
			cols.erase(i)
			SpellArt.shake(pai, 3.0, 0.25)
			_terra(pai, p, Vector2(80, 60), 1.4, func(t: float) -> Array: return [Vector2(0, -7.0 - 16.0 * t), 46.0 + 33.0 * t, 25.0 + 23.0 * t, (1.0 - t / 1.4) * 0.7], Color(0.02, 0.1, 0.05)))
	# correntes de energia de uma coluna para a vizinha
	for k in pes.size() - 1:
		var i: int = pes[k][0]
		if pes[k + 1][0] != i + 1:
			continue
		var de: Vector2 = pes[k][1]
		var ate: Vector2 = pes[k + 1][1]
		var ini: float = maxf(nasce.call(i), nasce.call(i + 1)) + 1.0
		var fim: float = minf(quebra.call(i), quebra.call(i + 1))
		_daqui(pai, ini, func():
			var m := (de + ate) * 0.5
			var a := _un(de - m) + Vector2(0, TOPO[i])
			var b := _un(ate - m) + Vector2(0, TOPO[i + 1])
			var area := Rect2(Vector2(a.x, -a.y) * Fx.U, Vector2.ZERO).expand(Vector2(b.x, -b.y) * Fx.U).grow(24.0)
			area.size.y += 0.118 * Fx.U + 12.0
			var q := Fx._quadro(pai, m, ELOS, area, fim - ini, {"u_a": a, "u_b": b, "sem": float(i)}, 0)
			_move(q, func(t: float):
				_p(q, "u_g", 1.05 * _ease(_seg(t, 0.0, 0.55)))
				_p(q, "u_f", _seg(t, 0.0, 0.3))))


# ------------------------------------------------------------ Gênese: Árvore da Vida
## `amigos`: devolve a lista de quem está sendo curado agora (jogador, aliados, invocações).
static func genese(pai: Node, pos: Vector2, raio_tiles: float, dur: float, amigos: Callable) -> void:
	Fx.selo_chao(pai, pos, 0.25 * Fx.U, 1.6, false, false, false, true)
	SpellArt.shake(pai, 5.0, 0.9)
	var r := raio_tiles * Fx.TILE_RX
	var viva := func(t: float) -> float: return _seg(t, 0.7, 1.6) * (1.0 - _seg(t, dur, dur + 1.0))
	var c := Fx._quadro(pai, pos, CAMPO, Fx._quad(r * 1.25, r * 0.63), dur + 1.6, {"raio_": r / Fx.U}, -3)
	_move(c, func(t: float):
		_p(c, "u_cresce", _ease(_seg(t, 0.3, 1.9)))
		_p(c, "u_some", 1.0 - _seg(t, dur, dur + 1.6))
		_p(c, "u_luz", 0.12 * _seg(t, 0.0, 0.4) + 0.62 * float(viva.call(t)))
		_p(c, "u_anel", _seg(t, 0.3, 0.5) * (1.0 - _seg(t, 1.8, 2.8))))
	var est := {"prox": 1.3}
	var a := Fx._quadro(pai, pos, ARVORE, Rect2(-0.52 * Fx.U, -1.02 * Fx.U, 1.04 * Fx.U, 1.24 * Fx.U), dur + 1.6, {"folha_": _tex("arvore")}, 0)
	_move(a, func(t: float):
		_p(a, "u_n", _seg(t, 0.05, 1.35) * 9.0)
		_p(a, "u_some", 1.0 - _seg(t, dur, dur + 1.6))
		_p(a, "u_luz", viva.call(t))
		if t < float(est.prox) or t > dur:
			return
		# folhas de luz saem da copa e vão até quem está sendo curado
		est.prox = t + 0.16
		for alvo in (amigos.call() as Array).slice(0, 6):
			_leva(pai, pos, alvo))
	_terra(pai, pos, Vector2(60, 24), 1.4, func(t: float) -> Array: return [Vector2.ZERO, 53.0, 20.0, _seg(t, 0.0, 0.15) * (1.0 - _seg(t, 0.8, 1.4)) * 0.8], Color(0.01, 0.07, 0.04))
	_daqui(pai, dur, func():
		for i in 18:
			var o := pos + Vector2(randf_range(-0.3, 0.3), -randf_range(0.18, 0.60)) * Fx.U
			var at := 0.9 * randf()
			_folha(pai, o, at + 1.3, Color(0.55, 1.0, 0.35) if i % 2 == 0 else Color(1.0, 0.9, 0.4), 0.017, func(t: float) -> Array:
				var k := t - at
				return [o + Vector2(0.05 * sin(k * 3.0 + i), -0.22 * maxf(k, 0.0)) * Fx.U, _seg(k, 0.0, 0.15) * (1.0 - _seg(k, 0.7, 1.3))]))


static func _leva(pai: Node, pos: Vector2, alvo: Node2D) -> void:
	if not is_instance_valid(alvo):
		return
	var de := pos + Vector2(randf_range(-0.23, 0.23), -randf_range(0.36, 0.58)) * Fx.U
	var fase := randf() * TAU
	var est := {"p": alvo.global_position}
	_folha(pai, de, 1.6, Color(1.0, 0.9, 0.4) if randf() < 0.4 else Color(0.55, 1.0, 0.35), 0.0165, func(t: float) -> Array:
		if is_instance_valid(alvo):
			est.p = alvo.global_position
		var k := t / 1.6
		return [de.lerp(est.p + Vector2(0, -38), smoothstep(0.0, 1.0, k)) + Vector2(13.0 * sin(k * 9.0 + fase), -30.0 * sin(PI * k)), smoothstep(0.0, 0.1, k) * smoothstep(1.0, 0.92, k)])


## Raiz da árvore até um inimigo. O chefe não fica preso: anda com ela agarrada no corpo.
static func genese_alvo(pai: Node, pos: Vector2, m: Node2D, ativo: Callable) -> void:
	var chefe: bool = m.get("boss") == true
	enlaca(pai, m, ativo, 0.55 if chefe else 1.0, 0.55)
	var q := Fx._quadro(pai, pos, RAIZ, Rect2(-10, -10, 20, 20), 0.0, {"folha_": _tex("raizes"), "sem": float(randi() % 6)}, -2)
	var est := {"fim": -1.0, "p": m.global_position}
	_move(q, func(t: float):
		if float(est.fim) < 0.0:
			if is_instance_valid(m) and not m.get("dead") and ativo.call():
				est.p = m.global_position
			else:
				est.fim = t
		if float(est.fim) >= 0.0:
			_p(q, "u_f", 1.0 - (t - float(est.fim)) / 0.6)
			if t - float(est.fim) >= 0.6:
				q.queue_free()
			return
		var b: Vector2 = est.p - pos
		_p(q, "u_b", _un(b))
		_p(q, "u_g", _ease(_seg(t, 0.0, 0.7)))
		_p(q, "u_seiva", _seg(t, 0.8, 1.3))
		q.area = Rect2(Vector2.ZERO, Vector2.ZERO).expand(b).grow(62.0)
		q.queue_redraw())


## Marca de cura em quem recebe a vida (fica nos pés e acompanha).
static func curado(alvo: Node2D, dur: float) -> void:
	if not is_instance_valid(alvo) or alvo.has_meta("primnat_cura"):
		return
	alvo.set_meta("primnat_cura", true)
	var q := Fx._quadro(alvo, Vector2.ZERO, CURADO, Rect2(-75, -115, 150, 165), dur, {"sem": float(randi() % 20)}, 1)
	q.tree_exited.connect(func():
		if is_instance_valid(alvo):
			alvo.remove_meta("primnat_cura"))
	_move(q, func(t: float): _p(q, "u_f", _seg(t, 0.0, 0.4) * (1.0 - _seg(t, dur - 0.5, dur))))
