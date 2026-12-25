extends Node2D
## Asas do jogador, presas ao osso das costas nas 8 direções: as da Ascensão (Luz) e as do trovão
## (Aceleração Ancestral). As da Ascensão usam duas camadas, atrás e na frente do corpo; as do trovão já
## vêm recortadas pelo corpo e ficam por cima dele. Usado com preload.

var pl: Node
## Esta camada desenha as asas que ficam na frente do corpo?
var frente := false
var _t := 0.0

# Ascensão: asas pintadas, renderizadas presas ao osso das costas (ferramentas/sprites3d/asas_luz.py)
const PASTA := "res://assets/vf/magia/luz/"
const DIRS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
static var _meta: Dictionary = {}
var _aberta := 0.0


func _desenha_ascensao() -> void:
	if _meta.is_empty():
		_meta = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "asas.json"))
	var corpo = pl.get("visual")
	if corpo == null:
		return
	var di: int = maxi(0, DIRS.find(str(corpo.dir)))
	# de frente as asas ficam atrás do corpo (e da roupa); de lado e de costas, por cima
	if frente == (str(corpo.dir) in ["S", "SE", "SW"]):
		return
	var anim: String = "sit" if corpo.anim == "ride" else str(corpo.anim)
	var k: int = corpo._frame if anim != "sit" else int(_t * 10.0)
	if _aberta < 0.4 or pl.immortal_t < 0.4:
		anim = "abrir"
		k = clampi(int(minf(_aberta, pl.immortal_t) / 0.1), 0, 3)
	elif not _meta.anims.has(anim):
		anim = "idle"
	var m: Dictionary = _meta.anims[anim]
	var q := Vector2(m.quadro[0], m.quadro[1])
	var esc: float = _meta.escala
	draw_texture_rect_region(preload("res://scripts/world/luz_tex.gd").tex("asas_" + anim), Rect2(-Vector2(m.pe[0], m.pe[1]) * esc, q * esc),
		Rect2(Vector2((k % int(m.n)) * q.x, di * q.y), q))


func _ready() -> void:
	z_index = 3 if frente else -1


func _process(d: float) -> void:
	_t += d
	_aberta = _aberta + d if pl != null and pl.immortal_t > 0.0 else 0.0
	if frente:
		_trovao(d)
	visible = pl != null and (pl.immortal_t > 0.0 or _do_trovao != null) and not pl.dead and not pl.get("sem_asas")
	if visible:
		var corpo: Node2D = pl.get("visual")
		position.y = corpo.position.y if corpo != null else 0.0   # voando, sobem com o corpo
		if corpo != null and corpo.sentado >= 0.0 and pl.immortal_t > 0.0:
			position.y += SENTADO
		queue_redraw()


func _draw() -> void:
	if pl != null and pl.immortal_t > 0.0:
		_desenha_ascensao()


# ------------------------------------------------------------ asas do trovão (Aceleração Ancestral)
const Fx := preload("res://scripts/world/fogo_fx.gd")
const VentoFx := preload("res://scripts/world/primordial_vento_fx.gd")
const Nuvem := preload("res://scripts/world/nuvem_voadora.gd")
const TROVAO := preload("res://shaders/primvento_asas.gdshader")
const FOLHAS := "res://assets/vf/magia/primvento_asas"
const SENTADO := 26.0       # sentado na nuvem, as costas ficam mais baixas que em pé
const ABRE := 0.33          # as asas abrem quando os raios caem
static var _trovao_meta: Dictionary = {}
static var _trovao_tex: Dictionary = {}
var _do_trovao: Node2D
var _idade := 0.0


func _trovao(d: float) -> void:
	var corpo = pl.get("visual") if pl != null else null
	if corpo == null or pl.acel_t <= 0.0 or pl.dead or pl.immortal_t > 0.0:     # as da Ascensão têm prioridade
		if _do_trovao != null:
			_do_trovao.queue_free()
			_do_trovao = null
			_trovao_tex.clear()
		_idade = 0.0 if pl == null or pl.acel_t <= 0.0 else _idade
		return
	_idade += d
	if _trovao_meta.is_empty():
		_trovao_meta = JSON.parse_string(FileAccess.get_file_as_string(FOLHAS + ".json"))
	if _do_trovao == null:
		_do_trovao = Fx._quadro(self, Vector2.ZERO, TROVAO, Rect2(0, 0, 1, 1), 0.0, {"u": VentoFx.UC}, 0)
		_do_trovao.z_index = -z_index      # na mesma altura do corpo, logo depois dele
	var anim: String = "sit" if corpo.anim == "ride" else (str(corpo.anim) if _trovao_meta.anims.has(corpo.anim) else "idle")
	var k: int = corpo._frame
	var k2 := k
	var mistura := 0.0
	if anim == "sit":
		var n := _t * 8.0
		k = int(n)
		k2 = k + 1
		mistura = smoothstep(0.25, 0.75, n - floorf(n))
	var abre := clampf((_idade - ABRE) / 0.7, 0.0, 1.0)
	var fecha := clampf(pl.acel_t / 0.6, 0.0, 1.0)
	if (abre < 1.0 or fecha < 1.0) and anim != "sit":
		var n := 7.0 * minf(abre, fecha)
		anim = "abrir"
		k = int(n)
		k2 = mini(k + 1, 7)
		mistura = smoothstep(0.25, 0.75, n - floorf(n))
	var m: Dictionary = _trovao_meta.anims[anim]
	var nq := int(m.n)
	var di := maxi(0, DIRS.find(str(corpo.dir)))
	if not _trovao_tex.has(anim):
		_trovao_tex[anim] = load(FOLHAS + "_" + anim + ".webp")
	var e: float = _trovao_meta.escala
	var pe := Vector2(m.pe[0], m.pe[1]) * e
	var q := Vector2(m.quadro[0], m.quadro[1]) * e
	var area := Rect2(-pe, q).grow(6.0)
	if _do_trovao.area != area:
		_do_trovao.area = area
		_do_trovao.queue_redraw()
	_do_trovao.position.y = Nuvem.CENTRO if anim == "sit" else 0.0
	_do_trovao.rotation = corpo.rotation
	VentoFx._p(_do_trovao, "folha_", _trovao_tex[anim])
	VentoFx._p(_do_trovao, "u_grade", Vector2(nq, 8))
	VentoFx._p(_do_trovao, "u_n", float(di * nq + k % nq))
	VentoFx._p(_do_trovao, "u_n2", float(di * nq + k2 % nq))
	VentoFx._p(_do_trovao, "u_k", mistura)
	VentoFx._p(_do_trovao, "u_area", Vector4(-pe.x, pe.y, q.x, q.y) / VentoFx.UC)
	VentoFx._p(_do_trovao, "u_costas", Vector2(0.0, 0.135 if anim == "sit" else 0.21))
	VentoFx._p(_do_trovao, "u_f", smoothstep(0.0, 0.1, abre) * smoothstep(0.0, 0.25, fecha))
	VentoFx._p(_do_trovao, "u_pulso", (1.0 - clampf((_idade - ABRE) / 0.45, 0.0, 1.0)) + 0.35 * float(pl.anim == "cast"))
