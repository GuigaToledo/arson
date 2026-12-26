extends RefCounted
## Desenha a aparência (character/aparencia.gd) por cima do personagem montado em camadas: cabelo, barba, orelhas, presas e chifres
## em folhas próprias (assets/classe/pacotes/aparencia.conj) e a cor da pele, dos olhos e da sobrancelha por máscara no corpo.
## Uma por CharacterVisual, que chama quadro() a cada pose nova. Sem class_name: quem usa faz load.

const Arte := preload("res://scripts/equipment/conj_arte.gd")
const FIO := preload("res://shaders/aparencia_fio.gdshader")
const PELE := preload("res://shaders/aparencia_pele.gdshader")
const OSSO := preload("res://shaders/aparencia_osso.gdshader")
## O morto-vivo é um esqueleto: corpo próprio, com e sem a mão do escudo.
const ESQUELETO := "res://assets/personagens/esqueleto/sprites.json"
const ESQUELETO_ESCUDO := "res://assets/personagens/esqueleto_escudo/sprites.json"
const TINTA_OSSO := {"palida": Color(1.0, 1.0, 1.0), "esverdeada": Color(0.84, 0.90, 0.72), "osso": Color(0.98, 0.84, 0.62)}
var _fundo := -1.0
const REFERENCIA := "parda"            # a cor de pele com que o corpo foi desenhado
const NAO_HUMANA := ["cinza", "azulada", "violeta", "verde", "oliva", "pedra", "carvao", "palida", "esverdeada", "osso"]
## Direções em que o cabelo das costas fica atrás do corpo (de frente para a câmera).
const DE_FRENTE := ["SE", "S", "SW"]

static var _mascaras := {}              # folha do corpo -> máscara dela

var dono: CharacterVisual
var a: Dictionary = {}
var _sp := {}                           # peça -> AnimatedSprite2D
var _it := {}                           # peça -> folha
var _querem: Array = []                 # [[peça, folha, cor, lustro]]
var _mat: ShaderMaterial
var _corpo_de: AnimatedSprite2D
var _folha_mascara := ""


func _init(v: CharacterVisual) -> void:
	dono = v
	Arte.no().chegou.connect(_chegou)


func vestir(nova: Dictionary) -> void:
	a = Aparencia.valida(nova)
	var d := Aparencia.dados()
	var cab := Color(str(d.cores_cabelo[a.cor_cabelo]))
	var pele := Color(str(d.peles[a.pele]))
	_querem = []
	if a.cabelo != "nenhum":
		_querem.append([str(a.cabelo) + "_tras", cab, 0.35])
		_querem.append([str(a.cabelo) + "_topo", cab, 0.35])
	if a.barba != "nenhuma" and not esqueleto():
		_querem.append([str(a.barba) + "_topo", cab, 0.25])
	for r in d.racas:
		if r.id == a.raca:
			for p: String in r.pecas:
				_querem.append([p + "_topo", {"chifres": Color(0.16, 0.12, 0.12), "presas": Color(0.86, 0.80, 0.66)}.get(p, pele), 0.8 if p in ["chifres", "presas"] else 0.12])
	for p in _sp.keys():
		if not _querem.any(func(q): return q[0] == p):
			_sp[p].queue_free()
			_sp.erase(p)
			_it.erase(p)
	for q in _querem:
		if _sp.has(q[0]):
			_pintar(_sp[q[0]], q)
		else:
			_montar(q)
	_mat = null
	var alvo := _linear(pele)
	var ref := _linear(Color(str(d.peles[REFERENCIA])))
	if esqueleto():
		_mat = ShaderMaterial.new()
		_mat.shader = OSSO
		_mat.set_shader_parameter("tinta", TINTA_OSSO.get(a.pele, Color.WHITE))
		_fundo = -1.0
	elif a.pele != REFERENCIA or a.olhos != "castanho" or a.cor_cabelo != "castanho":
		_mat = ShaderMaterial.new()
		_mat.shader = PELE
		_mat.set_shader_parameter("ganho", Vector3(alvo.r / ref.r, alvo.g / ref.g, alvo.b / ref.b))
		_mat.set_shader_parameter("cinza", 1.0 if a.pele in NAO_HUMANA else 0.0)
		_mat.set_shader_parameter("iris", Color(str(d.olhos[a.olhos])))
		_mat.set_shader_parameter("pelo", cab)
	_corpo_de = null
	_folha_mascara = ""


static func _linear(c: Color) -> Color:
	return c.srgb_to_linear()


func esqueleto() -> bool:
	return str(a.get("raca", "")) == "morto_vivo"


## A pele não é a que vem pintada nas folhas de conjunto inteiro?
func pele_propria() -> bool:
	return esqueleto() or str(a.get("pele", REFERENCIA)) != REFERENCIA


## Corpo dos ossos (null se não for o caso ou se a folha não veio).
func corpo(escudo: bool) -> EquipmentItem:
	return Actor.sprite_body(ESQUELETO_ESCUDO if escudo else ESQUELETO) if esqueleto() else null


## Com túnica ou calça por cima, o corpo ressecado aparece atrás dos ossos (a roupa é recortada pelo corpo cheio).
func _vestido() -> float:
	for s: int in [EquipSlot.Slot.CHEST, EquipSlot.Slot.LEGS]:
		if dono.layers.has(s) and dono.layers[s].visible and dono.layers[s].item != null:
			return 1.0
	return 0.0


func _pintar(s: AnimatedSprite2D, q: Array) -> void:
	(s.material as ShaderMaterial).set_shader_parameter("cor", q[1])
	(s.material as ShaderMaterial).set_shader_parameter("lustro", q[2])


func _montar(q: Array) -> void:
	if not Arte.tem("aparencia", q[0]):
		return                           # ainda está abrindo: _chegou monta
	var it := Arte.folha("aparencia/" + str(q[0]))
	if it == null or not is_instance_valid(dono):
		return
	var s := AnimatedSprite2D.new()
	s.name = "Apar_" + str(q[0])
	s.sprite_frames = it.sprite_frames
	s.offset = it.anchor
	s.scale = Vector2.ONE * it.sprite_scale
	s.light_mask = 2
	s.visible = false
	s.material = ShaderMaterial.new()
	(s.material as ShaderMaterial).shader = FIO
	_pintar(s, q)
	_sp[q[0]] = s
	_it[q[0]] = it
	dono.add_child(s)
	dono.refazer()


func _chegou(conj: String, _peca: String) -> void:
	if conj != "aparencia" or not is_instance_valid(dono):
		return
	for q in _querem:
		if not _sp.has(q[0]):
			_montar(q)


## O cabelo fica à mostra? (elmo vestido e mostrado cobre tudo; a armadura mágica também)
func _cabeca_livre() -> bool:
	return dono.armadura == null and dono.conjunto == null and not dono.elmo_a_mostra()


func quadro(anim: String, dir: String, q: int) -> void:
	var livre := _cabeca_livre()
	for p: String in _sp:
		var s: AnimatedSprite2D = _sp[p]
		var emprestada: bool = anim == "ride" and not (_it[p] as EquipmentItem).supports("ride")
		s.position = CharacterVisual.MONTAR_SOBE if emprestada else Vector2.ZERO
		var r: Dictionary = (_it[p] as EquipmentItem).resolve("sit" if emprestada else anim, dir)
		var nm: String = r.name
		s.visible = livre and nm != "" and s.sprite_frames.has_animation(nm)
		if s.visible:
			if s.animation != nm:
				s.animation = nm
			s.frame = q % maxi(1, s.sprite_frames.get_frame_count(nm))
	_pele()


## A máscara acompanha a folha do corpo: idle.png -> idle_m.webp, com o mesmo recorte (golpes emprestados usam a da folha deles).
func _pele() -> void:
	var l: EquipLayer = dono.layers.get(-1)
	if l == null or l._sprite == null or l._sprite.sprite_frames == null:
		return
	var s := l._sprite
	var folha := ""
	if _mat != null and s.sprite_frames.has_animation(s.animation):
		var at := s.sprite_frames.get_frame_texture(s.animation, s.frame) as AtlasTexture
		if at != null and at.atlas != null:
			folha = at.atlas.resource_path
	if _mat != null and _mat.shader == OSSO:
		var f := _vestido() + (2.0 if dono.elmo_a_mostra() else 0.0)
		if f != _fundo:
			_fundo = f
			_mat.set_shader_parameter("fundo", 1.0 if fmod(f, 2.0) > 0.5 else 0.0)
			_mat.set_shader_parameter("elmo", 1.0 if f >= 2.0 else 0.0)
	if s == _corpo_de and folha == _folha_mascara:
		return
	_corpo_de = s
	_folha_mascara = folha
	var m := _mascara(folha)
	if m == null:
		s.material = null
		return
	_mat.set_shader_parameter("mascara", m)
	s.material = _mat


static func _mascara(folha: String) -> Texture2D:
	if not folha.begins_with("res://assets/personagens/base") and not folha.begins_with("res://assets/personagens/esqueleto"):
		return null
	if not _mascaras.has(folha):
		var arq := folha.get_basename() + "_m.webp"
		_mascaras[folha] = load(arq) if ResourceLoader.exists(arq) else null
	return _mascaras[folha]


## Ordem entre as camadas do corpo (character_visual.gd, _reorder).
func profundidade(p: String, dir: String) -> float:
	if p.ends_with("_tras"):
		return -0.05 if dir in DE_FRENTE else 0.62
	if p.begins_with("chifres"):
		return 0.60
	if p.begins_with("orelhas"):
		return 0.55
	if p.begins_with("presas"):
		return 0.47
	for b in ["curta_", "cheia_", "longa_"]:
		if p.begins_with(b):
			return 0.52
	return 0.58
