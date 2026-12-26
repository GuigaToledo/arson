extends RefCounted
## Neve que junta nos telhados, nas copas e em cima das peças do cenário. O material dos prédios e das peças só é
## ligado enquanto há neve (sem ela, tudo continua desenhado em lote como antes). Quem chama é o ClimaChao.
## Sem class_name: quem usa faz preload.

const Vento := preload("res://scripts/world/vento_arvores.gd")
const PREDIOS := "res://assets/predios/"

static var _peca: ShaderMaterial
static var _penhasco: ShaderMaterial   # as pedras do paredão se encostam: nada de contorno branco em cada uma
static var _casas := {}        # pele -> material
static var _ligado := false
static var _valor := -1.0


## nevado de 0 a 1.
static func ajustar(tree: SceneTree, nevado: float) -> void:
	if absf(nevado - _valor) < 0.004 and (nevado > 0.0) == (_valor > 0.0):
		return
	_valor = nevado
	Vento.material().set_shader_parameter("nevado", nevado)
	if _peca == null:
		_peca = ShaderMaterial.new()
		_peca.shader = Shader.new()
		_peca.shader.code = "shader_type canvas_item;\n" + Vento.NEVE
		_penhasco = ShaderMaterial.new()
		_penhasco.shader = _peca.shader
		_penhasco.set_shader_parameter("borda", 0.12)
	_peca.set_shader_parameter("nevado", nevado)
	_penhasco.set_shader_parameter("nevado", nevado)
	for k in _casas:
		_casas[k].set_shader_parameter("nevado", nevado)
	var quer := nevado > 0.02
	if quer != _ligado:
		_ligado = quer
		for n in tree.get_nodes_in_group("cenario"):
			vestir_peca(n)
		for b in tree.get_nodes_in_group("predios"):
			vestir_casa(b)


static func vestir_peca(n: Node) -> void:
	if not "trunk_solid" in n or n.trunk_solid or n.tex == null:
		return
	if _ligado and n.material == null:
		var mat := _da_casa(String(n.tex.resource_path).get_file().get_basename())
		n.material = mat if mat != null else (_penhasco if n.bloco else _peca)
		n.set_meta("neve", true)
	elif not _ligado and n.has_meta("neve"):
		n.material = null
		n.remove_meta("neve")


## Material com a máscara de um prédio ou peça da cidade (null se não tem máscara).
static func _da_casa(nome: String) -> ShaderMaterial:
	if not _casas.has(nome):
		var arq := PREDIOS + nome + "_neve.webp"
		if nome == "" or not ResourceLoader.exists(arq):
			return null
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/neve_casa.gdshader")
		mat.set_shader_parameter("mascara", load(arq))
		mat.set_shader_parameter("nevado", _valor)
		_casas[nome] = mat
	return _casas[nome]


static func vestir_casa(b: Node) -> void:
	if b.pele == "" or b.atras:
		return
	var mat: ShaderMaterial = null
	if _ligado:
		mat = _da_casa(b.pele)
	for t in b._tiras:
		if t.tex != null and not b._acesas.has(t):
			t.material = mat
