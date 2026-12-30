class_name Actor
extends CharacterBody2D
## Base de jogador e NPCs: corpo físico + equipamento + visual em camadas.
## Movimento em 8 direções com velocidade uniforme no chão isométrico.

@export var walk_speed := 120.0
@export var run_speed := 210.0

## Se definido, diz se uma posição (tela) é caminhável. O mapa da ilha define isto.
static var walkable: Callable = Callable()

var display_name := ""
## Última fala no chat e até quando ela aparece acima da cabeça.
var fala := ""
var fala_ate := 0
var body_colors: Dictionary = {}
var start_items: Array = []
## Caminho de um corpo renderizado (assets/personagens/<nome>/corpo.tres), se existir.
var body_path := ""
## Corpo em sprite que só é carregado quando um jogador chega perto (monstros).
var corpo_depois := false
var equipment: EquipmentComponent
var visual: CharacterVisual
var facing := "S"
var anim := "idle"
var _action_time := 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("actors")
	equipment = EquipmentComponent.new()
	equipment.name = "Equipment"
	add_child(equipment)
	for id in start_items:
		var it := ItemDB.get_item(id)
		if it:
			equipment.equip(it)
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 11.0
	col.shape = shape
	add_child(col)
	visual = _make_visual()
	visual.name = "Visual"
	visual.body_colors = body_colors
	visual.so_corpo = body_path.ends_with(".json") and start_items.is_empty()
	if body_path.ends_with(".json"):
		if corpo_depois:
			# sem luzes de olhos/núcleo do desenho provisório enquanto o corpo não chega
			visual.body_colors = body_colors.duplicate()
			visual.body_colors.erase("glow_eyes")
			visual.body_colors.erase("core")
		else:
			visual.body_item = sprite_body(body_path)
	elif body_path != "" and ResourceLoader.exists(body_path):
		visual.body_item = load(body_path)
	add_child(visual)
	visual.setup(equipment)
	_tingir()
	if corpo_depois:
		visual.visible = false


## Tinta do corpo em sprite (variações de cor do mesmo modelo, ex.: dragões do vulcão).
func _tingir() -> void:
	if body_colors.has("tinta") and visual.layers.has(-1):
		var tn = body_colors["tinta"]
		visual.layers[-1].modulate = Color(tn[0], tn[1], tn[2]) if tn is Array else Color(str(tn))


## Carrega o corpo que ficou para depois.
func carregar_corpo() -> void:
	if not corpo_depois or visual == null:
		return
	corpo_depois = false
	visual.set_body(sprite_body(body_path))
	visual.visible = true


## Ficou longe de todo mundo: larga o desenho (volta sozinho quando alguém chegar perto).
func largar_corpo() -> void:
	if corpo_depois or visual == null or not visual.layers.has(-1):
		return
	corpo_depois = true
	visual.visible = false
	visual.body_item = null
	visual.layers[-1].set_item(null)


## Corpo visual (criaturas trocam por outro desenho).
func _make_visual() -> CharacterVisual:
	return CharacterVisual.new()


## d = direção desejada na tela (não precisa ser normalizada).
## Afastamento por um golpe (monstro grande): desliza um pouco, sem atravessar parede.
var _emp_v := Vector2.ZERO
var _emp_t := 0.0


func empurrar(v: Vector2, t := 0.3) -> void:
	_emp_v = v.limit_length(160.0)
	_emp_t = clampf(t, 0.0, 0.5)


func _tick_empurrao(delta: float) -> void:
	if _emp_t <= 0.0:
		return
	_emp_t -= delta
	var np := global_position + _emp_v * delta
	if not walkable.is_valid() or walkable.call(np):
		global_position = np


## Limite do mapa em tiles (a ilha define). Ninguém passa da borda, nem voando.
static var limite := Rect2()


## `p` (tela) trazido para dentro do mapa; igual se já está dentro.
static func dentro_do_mapa(p: Vector2) -> Vector2:
	if not limite.has_area():
		return p
	var g := Iso.to_grid(p)
	var c := g.clamp(limite.position, limite.end)
	return p if c == g else Iso.to_screen(c)


## Voando (magia Voar): passa por cima de água, paredes e obstáculos.
var voando := false
## Voando por cima de um telhado (game/voo_telhado.gd).
var no_alto := false


## Passinho de ajuste no meio da luta (invocação abrindo espaço): anda sem tirar os olhos do alvo.
var passinho := false


## Quem este ator encara quando está parado (jogador e invocações). Andando, olha para onde anda.
func _encara() -> Node2D:
	return null


## Vira de frente para o alvo e acompanha se ele andar. A folga evita tremer entre duas direções vizinhas.
func _olhar_alvo() -> void:
	var a := _encara()
	visual.recua = false
	if a == null:
		return
	var v := a.global_position - global_position
	if v.length() < 6.0:
		return
	if absf(Iso.dir_vector(facing).angle_to(v)) > PI / 8.0 + 0.1:
		facing = Iso.dir_from_vector(v)
	visual.recua = velocity.length() > 1.0 and Iso.dir_vector(facing).dot(velocity.normalized()) < -0.3


func move(d: Vector2, running: bool, delta: float) -> void:
	var olhava := facing
	if d.length_squared() > 0.0001:
		velocity = Iso.ground_velocity(d, run_speed if running else walk_speed)
		if not voando and walkable.is_valid() and not walkable.call(global_position + velocity * delta * 3.0):
			if walkable.call(global_position + Vector2(velocity.x, 0) * delta * 3.0):
				velocity.y = 0.0
			elif walkable.call(global_position + Vector2(0, velocity.y) * delta * 3.0):
				velocity.x = 0.0
			else:
				velocity = Vector2.ZERO
		facing = Iso.dir_from_vector(d)
		if _action_time <= 0.0:
			anim = "run" if running else "walk"
	else:
		velocity = Vector2.ZERO
		if _action_time <= 0.0:
			anim = "idle"
	var t2 := Prof.t()
	_deslizar(delta)
	Prof.add("slide", t2)
	if _action_time > 0.0:
		_action_time -= delta
		if _action_time <= 0.0:
			anim = "idle"
	visual.recua = false
	if (velocity.length() <= 1.0 or passinho) and _encara() != null:
		facing = olhava
		_olhar_alvo()
	visual.tick(delta, facing, moving_anim(anim, velocity.length() > 1.0, running), velocity.length())


## Aplica a velocidade com colisão. Quem está parado não precisa conferir colisão.
func _deslizar(_delta: float) -> void:
	if velocity != Vector2.ZERO or not get_real_velocity().is_zero_approx():
		move_and_slide()


## Magia lançada andando ou correndo: as pernas continuam (animação mista, se o corpo tiver).
func moving_anim(a: String, moving: bool, running: bool) -> String:
	if not moving or a != "cast" or visual == null or visual.body_item == null:
		return a
	var m := "cast_run" if running else "cast_walk"
	if visual.body_item.animations.has(m):
		return m
	return "run" if running else "walk"


## Ponta do cajado apontado na hora da magia (o projétil sai dali): o braço direito estende o
## cajado para a frente. O projétil já se desenha ~40 px acima da posição.
func staff_tip() -> Vector2:
	var d := Iso.dir_vector(facing)
	var chao := Vector2(d.x, d.y * 2.0).normalized()
	var lado := Vector2(-chao.y, chao.x)
	var p := chao * 54.0 + lado * 12.0
	return global_position + Vector2(p.x, p.y * 0.5) + Vector2(0, -26)


func play_action(a: String, duration: float) -> void:
	anim = a
	_action_time = duration


## Corpo em sprites renderizados em 3D (ferramentas/sprites3d): folhas por animação (uma linha por
## direção) + sprites.json (tamanho do quadro, ponto do pé). Monta as animações "<anim>_<direção>".
static var _bodies := {}
## Folhas de corpo pedidas para carregar em segundo plano (caminho -> true).
static var _pedidas := {}


## As folhas do corpo já estão na memória? Se não, pede para carregar em segundo plano (sem travar
## o quadro) e devolve false; chame de novo depois. Decodificar as folhas na hora dava engasgos de
## centenas de milissegundos ao chegar perto de monstros novos.
static func corpo_pronto(json_path: String) -> bool:
	if json_path == "" or _bodies.has(json_path):
		return true
	var txt := FileAccess.get_file_as_string(json_path)
	var d = JSON.parse_string(txt) if txt != "" else null
	if typeof(d) != TYPE_DICTIONARY:
		return true
	var pronto := true
	if d.has("hd"):      # folhas em alta: aparece quando parado e andando estão prontos; os golpes chegam logo depois
		for anim: String in d.anims:
			var tx := FolhaHD.pegar(json_path.get_base_dir() + "/" + anim + ".fhd", Vector2i(int(d.anims[anim].folha[0]), int(d.anims[anim].folha[1])), true)
			if anim in ["idle", "walk"] and not FolhaHD.pronta(tx):
				pronto = false
		return pronto
	for anim in d.anims:
		var tp: String = json_path.get_base_dir() + "/" + anim + ".png"
		if not ResourceLoader.exists(tp):
			tp = json_path.get_base_dir() + "/" + anim + ".webp"
		if not ResourceLoader.exists(tp) or ResourceLoader.has_cached(tp):
			continue
		if not _pedidas.has(tp):
			_pedidas[tp] = true
			ResourceLoader.load_threaded_request(tp)
		var st := ResourceLoader.load_threaded_get_status(tp)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(tp)  # entra no cache: o load() do corpo sai na hora
		elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			pronto = false
	return pronto
const SPRITE_DIRS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
## Animações do jogo que usam outra animação renderizada.
## A primeira animação da lista que o corpo tiver é a usada.
const SPRITE_ALIAS := {"punch": ["cast"], "kick": ["cast"], "spell": ["cast"], "attack": ["punch", "cast"], "headbutt": ["punch", "cast"], "grab": ["punch", "cast"], "spin": ["kick", "cast"], "run": ["walk"], "cast_walk": ["walk"], "cast_run": ["run"], "chop": ["mine"], "forge": ["mine"], "sit": ["idle"],
	"saw": ["craft", "mine"], "scissor": ["craft", "mine"], "pestle": ["craft", "mine"], "quill": ["craft", "mine"], "scrape": ["craft", "mine"], "weave": ["craft", "mine"], "reap": ["collect", "mine"], "fill": ["collect", "mine"], "hoe": ["mine"], "fish": ["mine"]}


## Corpo renderizado de uma classe: o corpo base (roupa de baixo, os itens vestidos aparecem por
## cima em camadas) ou, se ainda não existir, o mago da classe com a roupa fixa.
const CORPO_BASE := "res://assets/personagens/base/sprites.json"


static func class_body(classe: String) -> String:
	if FileAccess.file_exists(CORPO_BASE):
		return CORPO_BASE
	return "res://assets/personagens/mago_%s/sprites.json" % classe


## Solta um corpo carregado (a memória das folhas volta quando ninguém mais usa).
static func soltar_corpo(json_path: String) -> void:
	_bodies.erase(json_path)


const SEM_USO := 45000      # ms que o corpo de um monstro fica guardado sem ninguém usar
static var _parado := {}


## Devolve a memória de vídeo dos monstros que ninguém mais está usando. Retorna quantos saíram.
static func varrer_corpos(espera := SEM_USO) -> int:
	var agora := Time.get_ticks_msec()
	var saiu := 0
	for c: String in _bodies.keys():
		if not c.begins_with("res://assets/monstros/"):
			continue
		var it: RefCounted = _bodies[c]
		if it.get_reference_count() > 2:      # além da lista e desta variável, alguém está usando
			_parado.erase(c)
		elif not _parado.has(c):
			_parado[c] = agora
		if _parado.has(c) and agora - int(_parado[c]) >= espera:
			_bodies.erase(c)
			_parado.erase(c)
			var pasta := c.get_base_dir() + "/"
			FolhaHD.soltar(pasta)
			for t: String in _pedidas.keys():
				if t.begins_with(pasta):
					_pedidas.erase(t)      # da próxima vez carrega de novo em segundo plano
			saiu += 1
	return saiu


## sufixo "_ac": folhas de detalhe das camadas de equipamento (<anim>_ac.png).
static func sprite_body(json_path: String, sufixo := "") -> EquipmentItem:
	if json_path.begins_with("conj:"):      # conjunto por classe: as folhas vêm do pacote dele
		return load("res://scripts/equipment/conj_arte.gd").folha(json_path.substr(5)) if sufixo == "" else null
	var chave := json_path + sufixo
	if _bodies.has(chave):
		return _bodies[chave]
	var txt := FileAccess.get_file_as_string(json_path)
	var d = JSON.parse_string(txt) if txt != "" else null
	if typeof(d) != TYPE_DICTIONARY or (sufixo != "" and d.has("hd")):
		return null
	var dir := json_path.get_base_dir()
	# celular: folhas em meia resolução (um quarto da memória de vídeo)
	var half: bool = Settings.is_mobile()
	var k_res := 0.5 if half else 1.0
	# quadro virtual comum (256x256, pé em 128,200.5): cada animação tem o seu recorte, a margem
	# da AtlasTexture coloca o recorte no lugar certo, e todas as animações ficam com o pé no mesmo ponto
	# (monstros grandes usam quadro maior: sprites.json traz "tamanho" e "pe_quadro")
	var VW := float(d.get("tamanho", 256))
	var VH := VW
	var PX := float(d.pe_quadro[0]) if d.has("pe_quadro") else 128.0
	var PY := float(d.pe_quadro[1]) if d.has("pe_quadro") else 200.5
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.set_meta("nit", float(d.get("nitidez", 1.0)))      # quantas vezes mais nítido que o desenho para o qual os efeitos foram medidos
	if d.has("claro"):
		sf.set_meta("claro", Vector2(float(d.claro[0]), float(d.claro[1])))      # pelo branco: a luz de perto não apaga o desenho
	var anims := PackedStringArray()
	for anim in d.anims:
		var info: Dictionary = d.anims[anim]
		var n := int(info.n)
		var fw := float(info.quadro[0])
		var fh := float(info.quadro[1])
		var tp: String = dir + "/" + anim + sufixo + ".png"
		if not ResourceLoader.exists(tp):
			tp = dir + "/" + anim + sufixo + ".webp"  # folhas dos monstros (menores)
		if not d.has("hd") and not ResourceLoader.exists(tp):
			continue
		var tex: Texture2D = FolhaHD.pegar(dir + "/" + anim + ".fhd", Vector2i(int(info.folha[0]), int(info.folha[1]))) if d.has("hd") else load(tp)
		if tex == null:
			continue
		if half and not d.has("hd"):
			var img := tex.get_image()
			if img.is_compressed():
				img.decompress()
			if img.get_width() > 1 and img.get_height() > 1:
				img.shrink_x2()  # redução direta pela metade: o filtro caprichado levava ~20 s para carregar no celular
			tex = ImageTexture.create_from_image(img)
		var off := Vector2(PX - float(info.pe[0]), PY - float(info.pe[1]))
		# folha com cada quadro cortado justo no corpo: [x, y, larg, alt na folha, x, y no quadro virtual]
		var justos: Array = info.get("recortes", [])
		for di in SPRITE_DIRS.size():
			var nm := "%s_%s" % [anim, SPRITE_DIRS[di]]
			sf.add_animation(nm)
			sf.set_animation_loop(nm, anim != "death")
			for q in n:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(q * fw * k_res, di * fh * k_res, fw * k_res, fh * k_res)
				at.margin = Rect2(off.x * k_res, off.y * k_res, (VW - fw) * k_res, (VH - fh) * k_res)
				if not justos.is_empty():
					var j: Array = justos[di * n + q]
					at.region = Rect2(j[0] * k_res, j[1] * k_res, j[2] * k_res, j[3] * k_res)
					at.margin = Rect2((off.x + j[4]) * k_res, (off.y + j[5]) * k_res, (VW - j[2]) * k_res, (VH - j[3]) * k_res)
				sf.add_frame(nm, at)
		anims.append(anim)
	for a in SPRITE_ALIAS:
		var src := ""
		for op: String in SPRITE_ALIAS[a]:
			if anims.has(op):
				src = op
				break
		if src != "" and not anims.has(a):
			for dd in SPRITE_DIRS:
				var nm2 := "%s_%s" % [a, dd]
				sf.add_animation(nm2)
				for k in sf.get_frame_count("%s_%s" % [src, dd]):
					sf.add_frame(nm2, sf.get_frame_texture("%s_%s" % [src, dd], k))
			anims.append(a)
	var it := EquipmentItem.new()
	it.id = &"corpo_sprite"
	it.sprite_frames = sf
	it.directions = PackedStringArray(SPRITE_DIRS)
	it.animations = anims
	it.sprite_scale = float(d.get("escala", 0.47)) / k_res
	# o sprite é centralizado no quadro virtual: desloca para o pé ficar na origem do personagem
	it.anchor = Vector2(VW * 0.5 - PX, VH * 0.5 - PY) * k_res
	if d.has("sombra"):
		it.set_meta("sombra", Vector2(float(d.sombra[0]), float(d.sombra[1])))
	# altura do desenho acima dos pés (o nome e a barra de vida ficam logo acima)
	if d.anims.has("idle"):
		it.set_meta("topo", float(d.get("topo", float(d.anims.idle.pe[1]) * float(d.get("escala", 0.47)))))
	if anims.is_empty():
		it = null
	_bodies[chave] = it
	return it
