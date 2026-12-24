extends Node2D
## Lava do mapa (tiles "l"): vários tiles juntos viram UM rio de lava contínuo, sem emendas, com o
## brilho correndo de um tile para o outro. Cada pedaço do mapa (bloco de tiles) é uma malha com
## um shader que usa a posição no mundo, então o desenho passa liso por cima dos limites dos tiles.
## Nas bordas (onde a lava encontra o chão) a malha vai escurecendo em crosta, com um contorno
## irregular. Sem class_name: quem usa faz preload.

const BLOCO := 20
const SHADER := """
shader_type canvas_item;
// brilha sozinha: só as luzes mais perto ficam acesas, e à noite metade do rio aparecia apagada
render_mode unshaded;
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
#include \"res://shaders/sorteio.gdshaderinc\"
float h(vec2 p) { return sorteio(mod(p, 512.0)); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int k = 0; k < 4; k++) { v += a * n(p); p = p * 2.03 + 7.1; a *= 0.5; } return v; }
void fragment() {
	float t = TIME * 0.09;
	// correnteza: o padrão desliza devagar na diagonal do mapa
	vec2 p = wp * vec2(0.010, 0.020);
	float a = fbm(p + vec2(t, t * 0.5));
	float b = fbm(p * 2.2 - vec2(t * 0.9, t * 0.3) + a * 1.6);
	float dentro = smoothstep(0.0, 0.62, COLOR.a);
	vec3 crosta = vec3(0.13, 0.04, 0.025);
	vec3 magma = mix(vec3(0.72, 0.12, 0.01), vec3(1.0, 0.58, 0.1), smoothstep(0.3, 0.8, b));
	float placa = smoothstep(0.52, 0.62, a + 0.12 * (1.0 - dentro));
	vec3 c = mix(magma, crosta, placa * 0.8);
	c += vec3(1.0, 0.75, 0.25) * pow(b, 5.0) * 0.7 * (1.0 - placa);
	c = mix(crosta, c, dentro);
	// contorno irregular: o ruído morde a borda reta do tile (a margem vira uma costa, não um losango)
	float rasgo = (fbm(wp * vec2(0.045, 0.09) + 3.7) - 0.5) * 0.9 + (fbm(wp * vec2(0.14, 0.28)) - 0.5) * 0.35;
	COLOR = vec4(c, 0.97 * smoothstep(0.04, 0.2, COLOR.a + rasgo * (1.0 - dentro * 0.6)));
}
"""

static var _material: ShaderMaterial


static func _mat() -> ShaderMaterial:
	if _material == null:
		var sh := Shader.new()
		sh.code = SHADER
		_material = ShaderMaterial.new()
		_material.shader = sh
	return _material


## Monta toda a lava do mapa. `tem(x, y)` diz se o tile é de lava.
static func construir(pai: Node, largura: int, altura: int, tem: Callable) -> int:
	var blocos := {}
	var total := 0
	for y in altura:
		for x in largura:
			if tem.call(x, y):
				var k := Vector2i(x / BLOCO, y / BLOCO)
				if not blocos.has(k):
					blocos[k] = []
				blocos[k].append(Vector2i(x, y))
				total += 1
	for k in blocos:
		var n: Node2D = (load("res://scripts/world/lava_campo.gd") as GDScript).new()
		n.name = "LavaCampo_%d_%d" % [k.x, k.y]
		pai.add_child(n)
		n.montar(blocos[k], tem)
	return total


## Deslocamento fixo de um canto da grade (o mesmo para os tiles que dividem o canto).
static func _desvio(cx: int, cy: int) -> Vector2:
	var h1 := fposmod(sin(float(cx) * 12.9898 + float(cy) * 78.233) * 43758.5453, 1.0)
	var h2 := fposmod(sin(float(cx) * 39.3468 + float(cy) * 11.135) * 24634.6345, 1.0)
	return Vector2(h1 - 0.5, h2 - 0.5) * 0.5


func montar(tiles: Array, tem: Callable) -> void:
	z_index = -1

	var vs := PackedVector2Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	var corpo := StaticBody2D.new()
	add_child(corpo)
	for t: Vector2i in tiles:
		# cantos do tile e se são de "dentro" (os 4 tiles em volta do canto são lava)
		var cantos := [Vector2i(t.x, t.y), Vector2i(t.x + 1, t.y), Vector2i(t.x + 1, t.y + 1), Vector2i(t.x, t.y + 1)]
		var base := vs.size()
		vs.append(Iso.to_screen(Vector2(t.x + 0.5, t.y + 0.5)))
		cs.append(Color(1, 1, 1, 1))
		for c: Vector2i in cantos:
			var dentro: bool = tem.call(c.x - 1, c.y - 1) and tem.call(c.x, c.y - 1) and tem.call(c.x - 1, c.y) and tem.call(c.x, c.y)
			var g := Vector2(c.x, c.y)
			if not dentro:
				g += _desvio(c.x, c.y)
			vs.append(Iso.to_screen(g))
			cs.append(Color(1, 1, 1, 1.0 if dentro else 0.0))
		for i in 4:
			ix.append(base)
			ix.append(base + 1 + i)
			ix.append(base + 1 + (i + 1) % 4)
		# o rio não se atravessa (como antes: um círculo achatado por tile)
		var cf := CollisionShape2D.new()
		var sh := CircleShape2D.new()
		sh.radius = 34.0
		cf.shape = sh
		cf.scale = Vector2(1, 0.5)
		cf.position = Iso.to_screen(Vector2(t.x + 0.5, t.y + 0.5))
		corpo.add_child(cf)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_INDEX] = ix
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance2D.new()
	mi.mesh = malha
	mi.material = _mat()
	add_child(mi)
	# luz de brasa: uma a cada poucos tiles (a qualidade do jogo liga só as mais perto da tela)
	for t: Vector2i in tiles:
		if (t.x * 7 + t.y * 13) % 4 == 0:
			var l := LightKit.make(Color(1.0, 0.45, 0.12), 1.4, 2.2, false, 0.18)
			l.position = Iso.to_screen(Vector2(t.x + 0.5, t.y + 0.5)) + Vector2(0, -10)
			add_child(l)
	# só desenha e processa quando está perto da tela
	var vis := VisibleOnScreenNotifier2D.new()
	vis.rect = Rect2(Iso.to_screen(Vector2(tiles[0].x, tiles[0].y)) - Vector2(1400, 900), Vector2(2800, 1800))
	add_child(vis)
