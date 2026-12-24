class_name PlayerIdentity
extends Node
## Identificação sem contas: cada instalação do jogo ganha um id aleatório (128 bits) guardado no aparelho.
## O id vai ao servidor (Cloudflare Worker) ao entrar; o SERVIDOR registra, confere banimentos e decide.
## Limites conhecidos: quem apagar os dados do jogo vira uma instalação nova; o IP pode ser compartilhado;
## nada de MAC, série de disco ou hardware é coletado. Registros somem após 180 dias sem uso (LGPD).

const API := "https://arson-sinal.arson-rpg.workers.dev"
const ARQ := "user://instalacao.id"
const SENHA_VISIVEL := false

static var _id := ""

var player: Player
var _t := 10.0
var _desde := 0
var _tela: CanvasLayer
var _entrou := false


static func instalacao_id() -> String:
	if _id != "":
		return _id
	if FileAccess.file_exists(ARQ):
		var s := FileAccess.get_file_as_string(ARQ).strip_edges()
		if s.length() == 32:
			_id = s
			return _id
	var b := Crypto.new().generate_random_bytes(16)
	_id = b.hex_encode()
	var f := FileAccess.open(ARQ, FileAccess.WRITE)
	if f:
		f.store_string(_id)
	return _id


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("identidade")
	_desde = int(Time.get_unix_time_from_system() * 1000.0) - 60000


func conferir_ja() -> void:
	_t = 0.0


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or player == null or not is_instance_valid(player) or _tela != null:
		return
	_t = 60.0
	var nome := str(player.display_name).substr(0, 16).uri_encode()
	if not _entrou:
		_entrou = true
		_pedir("/entrar", HTTPClient.METHOD_POST, {"inst": instalacao_id(), "nome": str(player.display_name).substr(0, 16)}, _resposta_status)
	_pedir("/pulso?inst=%s&nome=%s&desde=%d" % [instalacao_id(), nome, _desde], HTTPClient.METHOD_GET, {}, _resposta_pulso)


func _pedir(rota: String, metodo: int, corpo: Dictionary, cb: Callable) -> void:
	var h := HTTPRequest.new()
	h.timeout = 10.0
	add_child(h)
	h.request_completed.connect(func(_r, codigo: int, _hd, dados: PackedByteArray):
		h.queue_free()
		if codigo == 200:
			var j = JSON.parse_string(dados.get_string_from_utf8())
			if j != null:
				cb.call(j))
	var hd := PackedStringArray(["content-type: application/json"])
	h.request(API + rota, hd, metodo, JSON.stringify(corpo) if metodo == HTTPClient.METHOD_POST else "")


func _resposta_pulso(j) -> void:
	if not j is Dictionary:
		return
	_resposta_status(j)
	_resposta_avisos(j.get("avisos", []))
	_resposta_pendencias(j.get("pendencias", []))


func _resposta_status(j) -> void:
	if j is Dictionary and bool(j.get("banido", false)):
		_bloquear(str(j.get("motivo", "")), float(j.get("ate", 0)))


func _resposta_avisos(lista) -> void:
	if not lista is Array:
		return
	for a in lista:
		if a is Dictionary:
			_desde = maxi(_desde, int(a.get("t", 0)))
			_aviso_global(str(a.get("nome", "?")), int(a.get("minutos", 0)))


func _resposta_pendencias(lista) -> void:
	if not lista is Array or player == null:
		return
	for d in lista:
		if not d is Dictionary:
			continue
		aplicar_acao(player, d)
		player.save()


## Ação do GM em outro jogador. Só chega pelo servidor, que exige o token de administrador.
static func aplicar_acao(p: Player, d: Dictionary) -> bool:
	var v := int(d.get("valor", 0))
	var aviso := ""
	match str(d.get("tipo", "")):
		"ouro":
			p.gold = maxi(0, p.gold + v)
			aviso = "Presente da administração: +%d ouro" % v if v >= 0 else "A administração tirou %d ouro" % -v
		"item":
			if ItemDB.get_item(str(d.get("item", ""))) == null or not p.give_item(str(d.item), true):
				return false
			aviso = "Presente da administração: %s" % ItemDB.get_item(str(d.item)).display_name
		"material":
			if not Loot.DATA.has(str(d.get("item", ""))) or v < 1:
				return false
			p.add_loot(str(d.item), v)
			aviso = "Presente da administração: %s ×%d" % [Loot.nome(str(d.item)), v]
		"nivel":
			if v < 1:
				return false
			p.xp = Rules.xp_to_reach(v)
			p.level = Rules.level_for(p.xp)
			p._recalc()
			p.hp = p.max_hp
			p.mp = p.max_mp
			aviso = "A administração mudou seu nível para %d" % p.level
		"magia":
			if v < 1:
				return false
			for k in p.skills:
				if k != "defesa":
					p.skills[k] = [v, 0.0]
			p._recalc()
			aviso = "A administração mudou seu nível mágico para %d" % v
		"xp":
			if v < 1:
				return false
			p.gain_xp(v, 0, "administração", 1, false)
			aviso = "A administração te deu %d de experiência" % v
		"curar":
			if p.dead:
				return false
			p.hp = p.max_hp
			p.mp = p.max_mp
			p.debuffs.clear()
			aviso = "A administração restaurou sua vida e mana"
		"reviver":
			if p.caido_t <= 0.0:
				return false
			p._levantar("a administração")
			aviso = "A administração te reviveu"
		"teleportar":
			var destino := Iso.to_screen(Vector2(float(d.get("x", 0)), float(d.get("y", 0))))
			if Actor.walkable.is_valid() and not Actor.walkable.call(destino):
				return false
			p.global_position = destino
			p.reset_physics_interpolation()
			aviso = "A administração te chamou"
		_:
			return false
	CombatText.add(p.global_position + Vector2(0, -150), aviso, Color(0.8, 0.65, 1.0), true)
	return true


## Aviso vermelho no centro da tela para todos os jogadores online.
func _aviso_global(nome: String, minutos: int) -> void:
	var cl := CanvasLayer.new()
	cl.layer = 90
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.45, 0.02, 0.03, 0.93)
	sb.border_color = Color(1, 0.25, 0.2)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(22)
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	var dur := "PERMANENTE" if minutos <= 0 else ("%d minuto%s" % [minutos, "" if minutos == 1 else "s"])
	l.text = "⚠ AVISO DA ADMINISTRAÇÃO\n\nJOGADOR BANIDO!\n\nO jogador %s foi banido do servidor.\n\nDURAÇÃO: %s" % [nome, dur]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color(1, 0.9, 0.9))
	p.add_child(l)
	c.add_child(p)
	cl.add_child(c)
	get_tree().root.add_child(cl)
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2(0.85, 0.85)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(p, "scale", Vector2.ONE, 0.25)
	tw.tween_interval(6.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(cl.queue_free)


## Tela "ACESSO BLOQUEADO": o contador usa o horário real de expiração (UTC) registrado no servidor.
func _bloquear(motivo: String, ate_ms: float) -> void:
	if _tela != null:
		return
	_tela = CanvasLayer.new()
	_tela.layer = 100
	_tela.process_mode = Node.PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.color = Color(0.03, 0.0, 0.0, 0.97)
	_tela.add_child(fundo)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	var mk := func(t: String, fs: int, col: Color) -> Label:
		var l := Label.new()
		l.text = t
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", fs)
		l.add_theme_color_override("font_color", col)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(520, 0)
		v.add_child(l)
		return l
	mk.call("ACESSO BLOQUEADO", 34, Color(1, 0.25, 0.2))
	mk.call("Você está offline por conta do ban.", 18, Color(1, 0.9, 0.9))
	mk.call("Sua conexão com Arson foi encerrada pela administração.", 15, Color(0.9, 0.8, 0.8))
	mk.call("Motivo: %s" % (motivo if motivo != "" else "não informado"), 16, Color(1, 0.85, 0.6))
	var cont: Label = mk.call("", 20, Color(1, 1, 1))
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	_tela.add_child(timer)
	var botao := Button.new()
	botao.text = "Tentar entrar de novo"
	botao.visible = false
	botao.pressed.connect(func():
		_tela.queue_free()
		_tela = null
		get_tree().paused = false
		_entrou = false
		_t = 0.0)
	v.add_child(botao)
	var atualizar := func() -> void:
		if ate_ms <= 0.0:
			cont.text = "DURAÇÃO: PERMANENTE."
			return
		var resta := int((ate_ms - Time.get_unix_time_from_system() * 1000.0) / 1000.0)
		if resta <= 0:
			cont.text = "O banimento acabou. Você já pode tentar entrar de novo."
			botao.visible = true
		else:
			cont.text = "Tempo restante: %02d:%02d:%02d" % [resta / 3600, (resta / 60) % 60, resta % 60]
	timer.timeout.connect(atualizar)
	atualizar.call()
	get_tree().root.add_child(_tela)
	get_tree().paused = true
