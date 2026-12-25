extends Node2D
## Portal: quem fica em cima por um instante vai para o destino. Só mexe no jogador local
## (a posição chega aos outros pela rede, como em qualquer passo). Sem class_name.

const ESPERA := 1.0
const RAIO := 1.1
## Portal que abre a lista de destinos: parou em cima, abriu. Quem só passa andando não é interrompido.
const ESPERA_LISTA := 0.12
const ESPERA_PASSANDO := 1.8   # dá para atravessar o portal inteiro andando
const RAIO_LISTA := 1.6
const OBJ := "res://assets/objetos/"
## Medidas do arco (ferramentas/desenhar_portal.py), na escala do jogo.
const APOIO := Vector2(110, 235)
const VAO := 50.0
const RETO := 75.0
const REDEMOINHO := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 cor : source_color;
uniform float carga = 0.0;
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 100.0, (1.0 - UV.y) * 125.0);
	float borda = p.y < 75.0 ? 50.0 - abs(p.x) : 50.0 - length(p - vec2(0.0, 75.0));
	vec2 d = (p - vec2(0.0, 68.0)) * vec2(1.0, 0.8);
	float r = length(d) / 60.0;
	float a = atan(d.y, d.x);
	float braco = 0.5 + 0.5 * sin(a * 3.0 + r * 15.0 - TIME * (3.0 + carga * 7.0));
	float fino = 0.5 + 0.5 * sin(a * 7.0 - r * 26.0 + TIME * 2.0);
	vec3 c = mix(cor.rgb * 0.16, cor.rgb, braco * braco * (1.1 - r * 0.5));
	c += cor.rgb * fino * fino * fino * 0.35;
	c = mix(c, vec3(1.0), clamp(1.0 - r * (3.2 - carga * 1.6), 0.0, 1.0));
	c += vec3(1.0) * smoothstep(7.0, 0.0, borda) * 0.25;
	COLOR = vec4(c, smoothstep(0.0, 3.0, borda) * (0.86 + 0.14 * braco));
}
"""

var isl: Node2D
var origem := Vector2.ZERO   # tiles
var destino := Vector2.ZERO  # tiles
var titulo := ""
var nivel := 0
## Com isto, pisar no portal abre a escolha de destino em vez de atravessar direto.
var ao_entrar := Callable()
var carga := 0.0
var cor := Color(0.65, 0.4, 1.0)
var _vortice: ShaderMaterial
var _runas: Sprite2D
var _armado := false  # só carrega depois que o jogador esteve fora (quem chega em cima não volta na hora)
var _t := 0.0


func montar(ilha: Node2D, de: Vector2, para: Vector2, nome_portal: String, nivel_rec: int) -> void:
	isl = ilha
	origem = de
	destino = para
	titulo = nome_portal
	nivel = nivel_rec
	position = Iso.to_screen(de)
	add_to_group("portais")
	var luz := LightKit.make(cor, 1.1, 2.4, false, 0.15)
	luz.range_item_cull_mask = 3
	luz.position = Vector2(0, -80)
	add_child(luz)
	_montar_arco()
	isl.entities.add_child(self)


## O piso é chão; o arco fica um pouco atrás de quem está no meio do portal, e quem passa
## por trás é coberto pelas pedras.
func _montar_arco() -> void:
	var piso := Node2D.new()
	piso.position = position
	piso.z_index = -1  # decalque de chão: fica sob quem pisa nele
	piso.add_child(_imagem("portal_chao", Vector2.ZERO))
	isl.entities.add_child(piso)
	var arco := Node2D.new()
	arco.position = position + Vector2(0, -10)
	var sh := Shader.new()
	sh.code = REDEMOINHO
	_vortice = ShaderMaterial.new()
	_vortice.shader = sh
	_vortice.set_shader_parameter("cor", cor)
	var vao := ColorRect.new()
	vao.material = _vortice
	vao.position = Vector2(-VAO, 10.0 - RETO - VAO)
	vao.size = Vector2(VAO * 2.0, RETO + VAO)
	vao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arco.add_child(vao)
	arco.add_child(_imagem("portal_arco", Vector2(0, 10)))
	_runas = _imagem("portal_runas", Vector2(0, 10))
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_runas.material = m
	arco.add_child(_runas)
	isl.entities.add_child(arco)
	# os dois pilares barram a passagem
	for lado in [-1.0, 1.0]:
		var corpo := StaticBody2D.new()
		corpo.collision_mask = 0
		corpo.position = position + Vector2(lado * 63.0, -8)
		var forma := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 11.0
		forma.shape = c
		corpo.add_child(forma)
		isl.entities.add_child(corpo)


func _imagem(nome: String, deslocar: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(OBJ + nome + ".png")
	s.centered = false
	s.scale = Vector2(0.5, 0.5)
	s.position = deslocar - APOIO
	return s


func _process(delta: float) -> void:
	_t += delta
	var pl = isl.get("player")
	if pl == null or not is_instance_valid(pl) or pl.dead:
		carga = 0.0
		return
	var d := Iso.to_grid(pl.global_position).distance_to(origem)
	var lista := ao_entrar.is_valid()
	var raio := RAIO_LISTA if lista else RAIO
	var espera := ESPERA
	if lista:
		var sozinho: bool = pl.caminho != null and is_instance_valid(pl.caminho) and pl.caminho.ativo()
		if sozinho and pl.caminho.portal_para() == Vector2.INF:
			carga = 0.0          # andando sozinho para outro lugar: passa sem abrir
			return
		var veio_aqui: bool = pl.target != null and Iso.to_grid(pl.target).distance_to(origem) <= raio
		espera = ESPERA_LISTA if sozinho or veio_aqui or pl.velocity.length() < 12.0 else ESPERA_PASSANDO
	if d > raio + 0.5:
		_armado = true
		carga = 0.0
	elif d <= raio and _armado:
		if carga == 0.0 and nivel > 0 and pl.level < nivel:
			pl._msg("Cuidado: as ilhas são para o nível %d ou mais" % nivel, Color(1.0, 0.5, 0.35))
		carga += delta
		if carga >= espera:
			if ao_entrar.is_valid():
				carga = 0.0
				_armado = false
				ao_entrar.call(pl)
			else:
				atravessar(pl, destino)
	if d < 30.0:
		var k := minf(1.0, carga / ESPERA)
		_vortice.set_shader_parameter("carga", k)
		_runas.modulate = Color(cor.lightened(0.2), 0.65 + 0.2 * sin(_t * 2.4) + 0.3 * k)
		queue_redraw()


func atravessar(pl, para: Vector2) -> void:
	carga = 0.0
	_armado = false
	pl.target = null
	pl.velocity = Vector2.ZERO
	pl.global_position = Iso.to_screen(para)
	pl.reset_physics_interpolation()
	if pl.camera:
		pl.camera.reset_smoothing()
	# as invocações vêm junto
	var i := 0
	for sm in pl.summons.values():
		if is_instance_valid(sm) and not sm.dead:
			sm.global_position = pl.global_position + Vector2(-40 + 80 * (i % 2), 14 + 14 * i)
			i += 1
	SpellFx.ring(pl.get_parent(), pl.global_position, 1.8, cor, 0.5)
	pl.save()


func _draw() -> void:
	var forca := 0.55 + 0.15 * sin(_t * 3.0) + 0.3 * minf(1.0, carga / ESPERA)
	for k in 9:
		var f := fmod(_t * 0.45 + k / 9.0, 1.0)
		var x := sin(k * 2.4 + _t) * 46.0
		draw_circle(Vector2(x, 6.0 - f * 140.0), 2.4 * (1.0 - f) + 0.5, Color(cor.lightened(0.45), (1.0 - f) * forca * 1.2))
	var fonte := ThemeDB.fallback_font
	var larg := fonte.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var p := Vector2(-larg * 0.5, -196)
	draw_string_outline(fonte, p, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.9))
	draw_string(fonte, p, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, cor.lightened(0.65))
