extends Node2D
## O desenho dos baús dos acampamentos (world/camp.gd), por cima da peça que guarda a colisão. Três tipos pelo nível: madeira, ossos e
## inferno. Folhas: ferramentas/sprites3d/bau_drops.py (10 quadros da tampa abrindo). Pronto para abrir, ele treme e deixa escapar luz;
## aberto, as moedas saltam e voam até o jogador. Sem class_name: use preload.

const PASTA := "res://assets/vf/bau/bau_%s.webp"
const MOEDA := preload("res://assets/vf/bau/moeda.webp")
const QUADRO := Vector2(270, 290)
const PE := Vector2(135, 223.5)       # ponto do quadro que encosta no chão
const QUADROS := 10
const ABRE := 0.62
const TIPOS := {
	"madeira": {"ate": 100, "cor": Color(1.0, 0.76, 0.34), "moedas": 14},
	"ossos": {"ate": 200, "cor": Color(0.78, 0.55, 1.0), "moedas": 20},
	"inferno": {"ate": 1 << 30, "cor": Color(1.0, 0.42, 0.16), "moedas": 28},
}

var tipo := "madeira"
var cor: Color
var _folha: Sprite2D
var _brilho: Sprite2D
var _raio: Sprite2D
var _t := 0.0
var _q := 0.0                      # quadro da tampa (0 = fechada)
var _alvo := 0.0
var _pronto := false
var _clarao := 0.0
var _moedas: Array = []
var _quem: Node2D
var _camada: Node2D                # moedas: por cima de tudo em volta


static func tipo_do_nivel(nv: int) -> String:
	for t: String in TIPOS:
		if nv < int(TIPOS[t].ate):
			return t
	return "inferno"


func _init(nv := 1) -> void:
	tipo = tipo_do_nivel(nv)
	cor = TIPOS[tipo].cor


func _ready() -> void:
	_brilho = _luz(Vector2(150, 74), Vector2(0, 0))
	_brilho.show_behind_parent = true
	_folha = Sprite2D.new()
	_folha.texture = load(PASTA % tipo)
	_folha.hframes = QUADROS
	_folha.centered = false
	_folha.offset = -PE
	_folha.scale = Vector2.ONE * 0.5
	add_child(_folha)
	_raio = _luz(Vector2(120, 150), Vector2(0, -62))
	_camada = Node2D.new()
	_camada.z_index = 3
	_camada.draw.connect(_desenha_moedas)
	add_child(_camada)
	set_process(false)


func _luz(tam: Vector2, onde: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = LightKit.radial()
	s.scale = tam / s.texture.get_size()
	s.position = onde
	s.modulate = Color(cor, 0.0)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	add_child(s)
	return s


## O líder caiu: o baú espera alguém abrir.
func pronto(liga: bool) -> void:
	if liga == _pronto:
		return
	_pronto = liga
	set_process(true)


func abrir(quem: Node2D) -> void:
	_quem = quem
	_alvo = QUADROS - 1.0
	_clarao = 1.0
	_pronto = false
	var n := int(TIPOS[tipo].moedas)
	if Settings.modo60():
		n = n / 2
	for i in n:
		var lado := randf_range(-1.0, 1.0)
		_moedas.append({"p": Vector2(lado * 14.0, -38.0), "v": Vector2(lado * 95.0, randf_range(-250.0, -150.0)), "chao": randf_range(6.0, 30.0),
			"t": -0.16 - i * 0.016, "g": randf_range(9.0, 17.0), "f": randf() * 8.0, "vai": randf_range(0.85, 1.25), "s": randf_range(0.30, 0.42)})
	set_process(true)


## O líder voltou: a tampa desce.
func fechar() -> void:
	_alvo = 0.0
	set_process(true)


func aberto() -> bool:
	return _alvo > 0.0


func _process(d: float) -> void:
	_t += d
	_q = move_toward(_q, _alvo, d * (QUADROS - 1.0) / ABRE)
	_folha.frame = int(roundf(_q))
	_clarao = maxf(0.0, _clarao - d * 0.62)
	var treme := 0.0
	if _pronto:                      # dois trancos curtos e uma pausa: alguma coisa quer sair
		var c := fmod(_t, 1.7)
		treme = sin(_t * 62.0) * maxf(0.0, 1.0 - absf(c - 0.18) / 0.16) + sin(_t * 71.0) * maxf(0.0, 1.0 - absf(c - 0.52) / 0.12)
	_folha.position = Vector2(treme * 1.3, -absf(treme) * 1.6)
	_folha.rotation = treme * 0.022
	var pulso := 0.42 + 0.14 * sin(_t * 3.6) if _pronto else 0.0
	var abre := _q / (QUADROS - 1.0)
	_brilho.modulate.a = move_toward(_brilho.modulate.a, maxf(pulso, maxf(0.20 * abre, _clarao * 0.8)), d * 2.4)
	_raio.modulate.a = abre * (0.10 + 0.62 * _clarao)
	_raio.scale = Vector2(120.0 + 60.0 * _clarao, 130.0 + 150.0 * _clarao) / _raio.texture.get_size()
	_raio.position.y = -58.0 - 26.0 * _clarao
	_andar_moedas(d)
	if not _pronto and _q == _alvo and _clarao <= 0.0 and _moedas.is_empty() and absf(_brilho.modulate.a - 0.20 * abre) < 0.01:
		set_process(false)


func _andar_moedas(d: float) -> void:
	if _moedas.is_empty():
		return
	var fim := Vector2(0, -40)
	if is_instance_valid(_quem):
		fim = to_local(_quem.global_position) + Vector2(0, -44)
	for m: Dictionary in _moedas:
		m.t += d
		if m.t < 0.0:
			continue
		m.f += d * m.g
		if m.t < m.vai:
			m.v.y += 760.0 * d
			m.p += m.v * d
			if m.p.y > m.chao and m.v.y > 0.0:      # quica no chão
				m.p.y = m.chao
				m.v = Vector2(m.v.x * 0.55, -m.v.y * 0.38)
				m.g *= 0.7
		else:
			var k: float = (m.t - m.vai) / 0.34
			m.p = (m.p as Vector2).lerp(fim, clampf(k * k * 0.55 + d * 4.0, 0.0, 1.0))
	_moedas = _moedas.filter(func(m): return m.t < m.vai + 0.36)
	_camada.queue_redraw()


func _desenha_moedas() -> void:
	for m: Dictionary in _moedas:
		if m.t < 0.0:
			continue
		var some := clampf((m.vai + 0.36 - m.t) / 0.12, 0.0, 1.0)
		var tam := Vector2.ONE * 72.0 * float(m.s)
		_camada.draw_texture_rect_region(MOEDA, Rect2(m.p - tam * 0.5, tam), Rect2(72.0 * (int(m.f) % 8), 0, 72, 72), Color(1, 1, 1, some))
