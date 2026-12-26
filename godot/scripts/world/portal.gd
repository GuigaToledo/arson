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
const Travessia := preload("res://scripts/world/travessia.gd")
## Desenhos do portal (ferramentas/sprites3d/portal3d.py): 4 px por px do jogo; os pés da moldura ficam em APOIO.
const APOIO := Vector2(64, 122)
const FUNDO := Vector2(0, -10)      # a moldura fica um pouco atrás de quem está no meio do portal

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
	luz.position = Vector2(0, -54)
	add_child(luz)
	_montar_arco()
	isl.entities.add_child(self)


## O piso é chão; o arco fica um pouco atrás de quem está no meio do portal, e quem passa
## por trás é coberto pelas pedras.
func _montar_arco() -> void:
	var piso := Node2D.new()
	piso.position = position + FUNDO
	piso.z_index = -1  # decalque de chão: fica sob quem pisa nele
	piso.add_child(_imagem("portal_piso"))
	isl.entities.add_child(piso)
	var arco := Node2D.new()
	arco.position = position + FUNDO
	var vao := Travessia.veu(cor, false)
	_vortice = vao.material
	arco.add_child(vao)
	arco.add_child(_imagem("portal_arco"))
	_runas = _imagem("portal_runas")
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_runas.material = m
	arco.add_child(_runas)
	isl.entities.add_child(arco)


func _imagem(nome: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(OBJ + nome + ".png")
	s.centered = false
	s.scale = Vector2(0.25, 0.25)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position = -APOIO
	return s


func _process(delta: float) -> void:
	_t += delta
	var pl = isl.get("player")
	if pl == null or not is_instance_valid(pl) or pl.dead:
		carga = 0.0
		return
	if pl.travessia != null:
		carga = 0.0
		_vortice.set_shader_parameter("carga", pl.travessia.clarao if pl.travessia.entrada == position + FUNDO else 0.0)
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
		_vortice.set_shader_parameter("carga", k * 0.35)
		_runas.modulate = Color(cor.lightened(0.2), 0.65 + 0.2 * sin(_t * 2.4) + 0.3 * k)
		queue_redraw()


func atravessar(pl, para: Vector2) -> void:
	carga = 0.0
	_armado = false
	Travessia.passar(pl, Iso.to_screen(para), cor, position + FUNDO)


func _draw() -> void:
	var forca := 0.55 + 0.15 * sin(_t * 3.0) + 0.3 * minf(1.0, carga / ESPERA)
	for k in 6:
		var f := fmod(_t * 0.4 + k / 6.0, 1.0)
		var x := sin(k * 2.4 + _t) * 20.0
		draw_circle(Vector2(x, -14.0 - f * 88.0), 1.6 * (1.0 - f) + 0.4, Color(cor.lightened(0.45), (1.0 - f) * forca * 1.2))
	var fonte := ThemeDB.fallback_font
	var larg := fonte.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var p := Vector2(-larg * 0.5, -138)
	draw_string_outline(fonte, p, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.9))
	draw_string(fonte, p, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, cor.lightened(0.65))
