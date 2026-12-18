extends Node2D
## Árvore em chamas: magias de fogo, lava ou raio que caem perto acendem a copa. As folhas queimam
## até sobrarem os galhos carbonizados; depois de um minuto ela começa a brotar e leva mais um
## minuto para voltar ao normal (o mapa nunca perde árvores). É só visual.
## Filho da própria árvore (Prop). Usado com preload (sem class_name).

const ElemArt := preload("res://scripts/world/elem_art.gd")
const LightKit := preload("res://scripts/world/light_kit.gd")

const Vento := preload("res://scripts/world/vento_arvores.gd")
const MAXIMO := 7  # árvores queimando ao mesmo tempo (cada uma custa centenas de desenhos por quadro)
const LUZES := 4
const PEGA := 0.7
const ARDE := 9.0
const APAGA := 2.0
const GALHOS_DURA := 60.0  # só os galhos queimados, contado de quando o fogo apaga
const BROTA_DURA := 60.0   # tempo brotando até voltar ao normal
const QUEIMA_FOLHAS := 7.0 # segundos de chama para consumir a copa toda
const TOSTADA := Color(0.3, 0.23, 0.2)

## Copa durante a queima e o rebrote (só acima de onde começa o tronco).
## Queimando: as folhas somem aos pedaços, com `brasa` acendendo a borda.
## Brotando (`broto` de 0 a 1): a copa se refaz folha por folha. Cada folhinha tem um lugar,
## um ângulo e uma hora de nascer; sai pequena e verde-clara e cresce até a copa fechar.
const SHADER := "shader_type canvas_item;
uniform float corte = 0.7;
uniform float folhas = 1.0;
uniform float brasa = 0.0;
uniform float broto = -1.0;
uniform float amp = 1.5;
varying vec4 tom;
void vertex() {
	tom = COLOR;" + Vento.VERTICE + "}
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	if (UV.y < corte + 0.01) {
		if (broto < 0.0) {
			float n = clamp((ruido(UV * vec2(11.0, 13.0)) * 0.65 + ruido(UV * 37.0) * 0.35 - 0.18) / 0.64, 0.0, 1.0);
			float limite = folhas * 1.08 - 0.04;
			if (n > limite) {
				discard;
			}
			COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.42, 0.06), smoothstep(limite - 0.09, limite, n) * brasa);
		} else {
			vec2 grade = vec2(34.0, 39.0);
			vec2 g = UV * grade;
			vec2 base_cel = floor(g);
			vec4 folha = vec4(0.0);
			float por_cima = -1.0;
			for (int j = -1; j <= 1; j++) {
				for (int i = -1; i <= 1; i++) {
					vec2 cel = base_cel + vec2(float(i), float(j));
					vec2 centro = cel + 0.5 + (vec2(h(cel), h(cel + 7.3)) - 0.5) * 0.75;
					vec2 uvc = centro / grade;
					float idade = clamp((broto - h(cel + 3.1) * 0.68) / 0.26, 0.0, 1.0);
					if (idade <= 0.0 || uvc.y > corte) {
						continue;
					}
					vec4 cor_base = texture(TEXTURE, uvc);
					if (cor_base.a < 0.5) {
						continue;
					}
					float ang = (h(cel + 11.7) - 0.5) * 3.0;
					vec2 d = g - centro;
					d = vec2(cos(ang) * d.x + sin(ang) * d.y, cos(ang) * d.y - sin(ang) * d.x);
					float comp = 1.12 * idade;
					float x = d.x / comp;
					if (abs(x) >= 1.0 || abs(d.y) >= 0.62 * idade * (1.0 - x * x)) {
						continue;
					}
					float ordem = h(cel + 23.0);
					if (ordem <= por_cima) {
						continue;
					}
					por_cima = ordem;
					float luz = 0.65 + 0.7 * h(cel + 5.0);
					vec3 nova = vec3(0.20, 0.34, 0.08) * luz;
					vec3 cor = mix(nova, cor_base.rgb * (0.7 + 0.6 * luz), smoothstep(0.55, 1.0, broto));
					cor *= (d.y > 0.0 ? 0.74 : 1.06) * (0.85 + 0.3 * ruido(UV * 190.0));
					if (abs(d.y) < 0.055 && x < 0.75) {
						cor *= 1.25;
					}
					folha = vec4(cor, 1.0);
				}
			}
			vec4 pronta = texture(TEXTURE, UV);
			float cheia = smoothstep(0.84, 1.0, broto);
			vec4 res = vec4(pronta.rgb, pronta.a * cheia);
			if (folha.a > 0.0) {
				res = vec4(mix(folha.rgb, pronta.rgb, cheia * pronta.a), 1.0);
			}
			COLOR = res * tom;
		}
	}
}
"
static var _shader: Shader
static var _pontos := {}  # textura -> pontos da copa (fração da imagem)

var arvore: Prop
var _t := 0.0
var _desenho := 0.0
var _chamas: Array = []  # [posição, tamanho, fase]
var _luz: PointLight2D
var _raio_t := 0.0
var _topo := Vector2.ZERO
var _fogo: Node2D  # as chamas somam luz (mistura aditiva)
var _folhas := 1.0 # quanto da copa ainda tem folha (1 = inteira)
var _mat: ShaderMaterial
var _mat_antes: Material
var _galhos: Node2D  # galhos carbonizados, desenhados atrás da árvore
var _ramos: Array = []  # [de, até, grossura]
var _passo := 0.0


## Uma magia de fogo ou raio caiu em `pos` com `r` quadrados de alcance.
static func atingir(parent: Node, pos: Vector2, r: float, raio_eletrico: bool) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var queimando := parent.get_tree().get_nodes_in_group("arvores_em_chamas").size()
	for p in Prop.arvores_perto(pos, r + 0.6):
		var f = p.get_meta("fogo") if p.has_meta("fogo") else null
		if f != null and is_instance_valid(f):
			f.reacender(raio_eletrico)
			continue
		if queimando >= MAXIMO:
			continue
		queimando += 1
		var n: Node2D = load("res://scripts/world/fogo_arvore.gd").new()
		n.arvore = p
		p.set_meta("fogo", n)
		p.add_child(n)
		if raio_eletrico:
			n._raio_t = 0.35


func reacender(raio_eletrico: bool) -> void:
	# só galhos não têm mais o que queimar; queimando ganha tempo, e brotando pega fogo outra vez
	var apagada := _t > PEGA + ARDE + APAGA
	if _t > PEGA and not (apagada and _folhas < 0.25):
		_t = PEGA if _t < PEGA + ARDE else 0.25
		add_to_group("arvores_em_chamas")
	if raio_eletrico:
		_raio_t = 0.35


## 0 apagada .. 1 em plenas chamas.
func forca() -> float:
	if _t < PEGA:
		return _t / PEGA
	return clampf((PEGA + ARDE + APAGA - _t) / APAGA, 0.0, 1.0)


static func _copa(t: Texture2D) -> Array:
	var key := t.resource_path
	if _pontos.has(key):
		return _pontos[key]
	var lista: Array = []
	var im := t.get_image()
	if im != null:
		if im.is_compressed():
			im.decompress()
		var corte := Prop.trunk_cut(t)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var tent := 0
		while lista.size() < 30 and tent < 900:
			tent += 1
			var uv := Vector2(rng.randf_range(0.05, 0.95), rng.randf_range(0.08, corte))
			if im.get_pixel(int(uv.x * (im.get_width() - 1)), int(uv.y * (im.get_height() - 1))).a < 0.6:
				continue
			# espalhadas pela copa, sem amontoar
			if lista.any(func(o: Vector2): return o.distance_to(uv) < 0.075):
				continue
			lista.append(uv)
	if lista.is_empty():
		lista = [Vector2(0.5, 0.35), Vector2(0.38, 0.5), Vector2(0.62, 0.45)]
	_pontos[key] = lista
	return lista


func _ready() -> void:
	add_to_group("arvores_em_chamas")
	var r := arvore._tex_rect()
	var k := clampf(r.size.x / 110.0, 0.55, 1.5)
	var i := 0
	_topo = Vector2(0, 1e9)
	for uv: Vector2 in _copa(arvore.tex):
		var p := r.position + uv * r.size
		if arvore.tex_flip:
			p.x = -p.x
		p += arvore.tex_foot
		if p.y < _topo.y:
			_topo = p
		_chamas.append([p, k * randf_range(0.7, 1.25), i * 1.7 + randf() * 3.0])
		i += 1
	# poucas chamas, maiores: a árvore pega fogo do mesmo jeito e pesa 3x menos
	var poucas: Array = []
	for j in _chamas.size():
		if j % 3 == 0:
			_chamas[j][1] = float(_chamas[j][1]) * 1.45
			poucas.append(_chamas[j])
	_chamas = poucas
	# as de baixo por último, para ficarem na frente
	_chamas.sort_custom(func(a, b): return a[0].y < b[0].y)
	_fogo = Node2D.new()
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	soma.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_fogo.material = soma
	_fogo.draw.connect(_desenhar_chamas)
	add_child(_fogo)
	_preparar_queima(r)
	var acesas := 0
	for o in get_tree().get_nodes_in_group("arvores_em_chamas"):
		if o != self and o._luz != null:
			acesas += 1
	if acesas < LUZES:
		_luz = LightKit.make(Color(1.0, 0.5, 0.15), 0.0, 1.1, false, 0.35)
		_luz.position = arvore.tex_foot + Vector2(0, r.position.y * 0.55)
		add_child(_luz)


func _process(delta: float) -> void:
	_t += delta
	_raio_t -= delta
	var f := forca()
	var fim := PEGA + ARDE + APAGA
	var brota := (_t - fim - GALHOS_DURA) / BROTA_DURA  # 0..1 depois do minuto só nos galhos
	if brota >= 1.0:
		_restaurar()
		return
	var tostado := clampf(_t / (PEGA + ARDE * 0.6), 0.0, 1.0)
	if _t < fim:
		if _t > PEGA + 0.8:
			_folhas = maxf(0.0, _folhas - delta / QUEIMA_FOLHAS * clampf(f * 2.0, 0.0, 1.0))
	elif brota > 0.0:
		# folhas novas: nascem uma a uma e o carvão some logo no começo
		_folhas = maxf(_folhas, brota)
		tostado = 1.0 - clampf(brota / 0.08, 0.0, 1.0)
	else:
		_folhas = 0.0
	arvore.self_modulate = Color.WHITE.lerp(TOSTADA, tostado)
	_passo -= delta
	if _passo <= 0.0:
		_passo = 0.1
		_mat.set_shader_parameter("amp", Vento.amplitude)
		_mat.set_shader_parameter("folhas", _folhas)
		_mat.set_shader_parameter("brasa", f)
		_mat.set_shader_parameter("broto", brota if brota > 0.0 and _t > fim else -1.0)
		_galhos.visible = _folhas < 0.95
		_galhos.modulate.a = arvore._fade
		if _t > fim and _t < fim + 14.0:
			_galhos.queue_redraw()  # brasas esfriando nas pontas
	if f <= 0.0 and is_in_group("arvores_em_chamas"):
		remove_from_group("arvores_em_chamas")
	if _luz != null:
		_luz.base_energy = 1.1 * f
		_luz.visible = f > 0.01
	if _t > fim + 1.5 and _raio_t <= 0.0:
		# só a árvore tostada: nada mais a desenhar
		if _desenho > -100.0:
			_desenho = -1000.0
			queue_redraw()
			_fogo.queue_redraw()
		return
	_desenho -= delta
	if _desenho <= 0.0:
		_desenho = 0.08
		queue_redraw()
		_fogo.queue_redraw()


## Fumaça por baixo (mistura normal) e brilho do raio.
func _draw() -> void:
	var fim := PEGA + ARDE + APAGA
	var macio := LightKit.radial()
	# fumaça subindo, que continua um instante depois das chamas
	var fumo := clampf((fim + 1.5 - _t) / 1.5, 0.0, 1.0) * clampf(_t / 1.0, 0.0, 1.0)
	if fumo > 0.0:
		for i in range(0, _chamas.size(), 2):
			var c: Array = _chamas[i]
			var o := fmod(_t * 0.4 + c[2] * 0.31, 1.0)
			var p: Vector2 = c[0] + Vector2(sin(_t * 1.3 + c[2]) * 9.0 + o * 24.0, -16.0 - o * 90.0)
			var tam: float = (22.0 + 40.0 * o) * c[1]
			draw_texture_rect(macio, Rect2(p - Vector2(tam, tam) * 0.5, Vector2(tam, tam)), false, Color(0.1, 0.09, 0.09, 0.75 * sin(PI * o) * fumo))
	if _raio_t > 0.0:
		var pts := PackedVector2Array()
		for i in 8:
			var y := lerpf(-240.0, 0.0, i / 7.0)
			pts.append(_topo + Vector2(0.0 if i == 7 else randf_range(-14.0, 14.0), y))
		draw_polyline(pts, Color(0.6, 0.55, 1.0, 0.55), 7.0)
		draw_polyline(pts, Color(0.96, 0.96, 1.0), 2.2)
		ElemArt.circle(self, _topo, 14.0, Color(0.85, 0.85, 1.0, 0.7))


## Chamas: manchas de luz que nascem na copa, sobem afinando e passam do amarelo ao vermelho.
func _desenhar_chamas() -> void:
	var t0 := Prof.t()
	_desenhar_chamas_inner()
	Prof.add("arvores_fogo", t0)


func _desenhar_chamas_inner() -> void:
	var f := forca()
	if f <= 0.0:
		return
	var macio := LightKit.radial()
	for c: Array in _chamas:
		var s: float = c[1] * (0.4 + 0.6 * f)
		var fase: float = c[2]
		var p: Vector2 = c[0]
		# calor preso na folhagem
		var brilho := (34.0 + 5.0 * sin(_t * 7.0 + fase)) * s
		_fogo.draw_texture_rect(macio, Rect2(p - Vector2(brilho, brilho) * 0.5, Vector2(brilho, brilho)), false, Color(1.0, 0.25, 0.02, 0.5 * f))
		for k in 4:
			var o := fmod(_t * (1.25 + 0.2 * sin(fase)) + fase * 0.37 + k * 0.25, 1.0)
			var w := lerpf(25.0, 7.0, o) * s
			var h := w * (1.7 + 1.1 * o)
			var q := p + Vector2(sin(_t * 5.0 + fase + o * 4.0) * 8.0 * o, 4.0 - o * 52.0 * s)
			var cor := Color(1.0, 0.78, 0.28).lerp(Color(1.0, 0.32, 0.02), minf(1.0, o * 1.8)).lerp(Color(0.6, 0.06, 0.0), maxf(0.0, o * 2.0 - 1.0))
			cor.a = minf(1.0, o * 6.0) * (1.0 - o * o) * f
			var area := Rect2(q - Vector2(w * 0.5, h * 0.7), Vector2(w, h))
			_fogo.draw_texture_rect(macio, area, false, cor)
			if o < 0.55:
				# miolo claro da chama
				_fogo.draw_texture_rect(macio, area.grow_individual(-w * 0.22, -h * 0.18, -w * 0.22, -h * 0.1), false, Color(1.0, 0.82, 0.4, cor.a * (1.0 - o / 0.55)))
		# brasa que se solta
		var b := fmod(_t * 0.7 + fase * 0.47, 1.0)
		_fogo.draw_circle(p + Vector2(sin(fase + b * 7.0) * 16.0, -20.0 - b * 65.0), 1.4, Color(1.0, 0.65, 0.2, (1.0 - b) * f))


## Troca o material da árvore pelo da queima e monta os galhos que aparecem por baixo das folhas.
func _preparar_queima(r: Rect2) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var corte := Prop.trunk_cut(arvore.tex)
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("corte", corte)
	_mat_antes = arvore.material
	arvore.material = _mat
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(arvore.global_position)
	var ponto := func(uv: Vector2) -> Vector2:
		var p := r.position + uv * r.size
		if arvore.tex_flip:
			p.x = -p.x
		return p + arvore.tex_foot
	var grosso := clampf(r.size.x * 0.085, 6.0, 15.0)
	# o tronco continua para cima, afinando até perto do alto da copa
	var base: Vector2 = ponto.call(Vector2(0.5, minf(0.95, corte + 0.05)))
	var topo: Vector2 = ponto.call(Vector2(0.5 + rng.randf_range(-0.05, 0.05), 0.16))
	var meio := base.lerp(topo, 0.5) + Vector2(rng.randf_range(-6.0, 6.0), 0)
	_ramos = [[base, meio, grosso], [meio, topo, grosso * 0.55]]
	# um galho para cada região da copa, saindo do tronco um pouco abaixo da ponta
	var alvos: Array = []
	for uv: Vector2 in _copa(arvore.tex):
		if alvos.size() >= 9:
			break
		if absf(uv.x - 0.5) > 0.12 and not alvos.any(func(o: Vector2): return o.distance_to(uv) < 0.17):
			alvos.append(uv)
	for uv: Vector2 in alvos:
		var ponta: Vector2 = ponto.call(Vector2(lerpf(0.5, uv.x, 0.88), uv.y))
		var alt := clampf((base.y - (ponta.y + r.size.y * 0.14)) / maxf(1.0, base.y - topo.y), 0.05, 0.85)
		var no := base.lerp(meio, alt * 2.0) if alt < 0.5 else meio.lerp(topo, alt * 2.0 - 1.0)
		var cot := no.lerp(ponta, 0.55) + Vector2(rng.randf_range(-7.0, 7.0), rng.randf_range(-9.0, 4.0))
		var g := grosso * (0.6 - alt * 0.25)
		_ramos.append([no, cot, g])
		_ramos.append([cot, ponta, g * 0.55])
		for k in 2:  # gravetos
			var de := cot.lerp(ponta, rng.randf_range(0.1, 0.8))
			var dir := (ponta - no).normalized().rotated((-1.0 if k == 0 else 1.0) * rng.randf_range(0.6, 1.2))
			_ramos.append([de, de + dir * r.size.x * rng.randf_range(0.07, 0.13), g * 0.28])
	_galhos = Node2D.new()
	_galhos.show_behind_parent = true
	_galhos.visible = false
	_galhos.draw.connect(_desenhar_galhos)
	arvore.add_child(_galhos)


func _desenhar_galhos() -> void:
	for g: Array in _ramos:
		var de: Vector2 = g[0]
		var ate: Vector2 = g[1]
		var w: float = g[2]
		_galhos.draw_line(de, ate, Color(0.045, 0.032, 0.028), w, true)
		_galhos.draw_circle(ate, w * 0.42, Color(0.045, 0.032, 0.028))
		if w > 2.5:  # filete claro de cinza, para o galho ter volume
			_galhos.draw_line(de + Vector2(-w * 0.22, 0), ate + Vector2(-w * 0.16, 0), Color(0.24, 0.2, 0.18, 0.8), maxf(1.0, w * 0.22), true)
	var calor := clampf(1.0 - (_t - PEGA - ARDE - APAGA) / 14.0, 0.0, 1.0)
	if calor > 0.0:
		for i in range(2, _ramos.size(), 3):
			var brilho := calor * (0.6 + 0.4 * sin(_t * 6.0 + i))
			_galhos.draw_circle(_ramos[i][1], 1.8, Color(1.0, 0.45, 0.08, brilho))


func _restaurar() -> void:
	arvore.self_modulate = Color.WHITE
	arvore.material = _mat_antes
	_galhos.queue_free()
	arvore.remove_meta("fogo")
	queue_free()
