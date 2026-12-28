class_name AppUpdate
extends CanvasLayer
## Atualização automática: o jogo reinicia sozinho e volta no mesmo lugar (hora_boa, guardar_retorno).
## Jogo instalado no Windows: ao abrir, confere se tem versão nova do jogo. Se tiver, mostra um aviso no topo
## com o botão "Atualizar", que baixa só o pacote do jogo e reinicia. Se a mudança exigir o
## instalador novo, ele é baixado e instalado sozinho.

## Terminou: sem novidade, sem internet ou o jogador tocou em "Depois".
signal done

const BASE := "https://github.com/guigatoledo/arson/releases/download/pc/"
## Windows: marca que o jogo está abrindo com o pacote baixado (apagada quando abre bem).
const PC_ABRINDO := "user://pc_abrindo.txt"
const PC_PASTA := "user://pacotes"
const GOLD := Color(0.80, 0.76, 1.0)

var _http: HTTPRequest
var _box: PanelContainer
var _msg: Label
var _bar: ProgressBar
var _row: HBoxContainer
var _remote := {}
var _baixando := false
## Dentro do jogo: confere sozinho a cada minuto e, se tiver versão nova, baixa e reinicia no mesmo
## personagem. Na abertura (em_jogo = false) confere uma vez.
var em_jogo := false
const RETOMAR := "user://retomar.txt"


## O servidor dedicado roda o mesmo pacote, mas quem o atualiza é a máquina dele (servidor-jogo/maquina/atualizar.sh).
static func no_pc() -> bool:
	return (OS.has_feature("arsonpc") or OS.has_environment("ARSON_TESTE_PC")) and not OS.get_cmdline_user_args().has("--servidor")


## Argumentos para o Windows reabrir o jogo usando um pacote baixado.
static func args_pc(arquivo: String) -> PackedStringArray:
	# sempre pela primeira janela, no básico: é ela que abre no modo de vídeo guardado e socorre se ele cair
	var a := ModoVideo.args("opengl3")
	a.append_array(PackedStringArray(["--main-pack", ProjectSettings.globalize_path(arquivo), "--", "--pacote"]))
	return a


## Reabrir a mesma versão, passando de novo pela escolha do modo de vídeo.
static func args_reabrir() -> PackedStringArray:
	var arquivo := str(_info().get("arquivo", "")) if OS.get_cmdline_user_args().has("--pacote") else ""
	return args_pc(arquivo) if arquivo != "" and FileAccess.file_exists(arquivo) else ModoVideo.args("opengl3")


static func _info() -> Dictionary:
	if not FileAccess.file_exists(Boot.INFO):
		return {}
	var d = JSON.parse_string(Boot._read(Boot.INFO))
	return d if d is Dictionary else {}


## Windows, na abertura: o pacote baixado válido que deve ser usado ("" = o que veio instalado).
## Pacote de outra instalação ou assinatura, ou que falhou duas vezes ao abrir, é ignorado.
static func pc_pacote(sig: String) -> String:
	if not no_pc():
		return ""
	var info := _info()
	var arquivo := str(info.get("arquivo", ""))
	if OS.get_cmdline_user_args().has("--pacote"):
		return arquivo if FileAccess.file_exists(arquivo) else ""      # esta janela já é do pacote: segue com ele
	_limpar_pacotes(arquivo)
	if arquivo == "" or not FileAccess.file_exists(arquivo):
		return ""
	if str(info.get("assinatura", "")) != sig or str(info.get("base", "")) != Boot._read("res://app/jogo.txt"):
		return ""
	var tentativas := int(Boot._read(PC_ABRINDO)) if FileAccess.file_exists(PC_ABRINDO) else 0
	if tentativas >= 2:
		return ""  # abre a versão instalada; a próxima atualização tenta de novo
	var f := FileAccess.open(PC_ABRINDO, FileAccess.WRITE)
	if f:
		f.store_string(str(tentativas + 1))
		f = null
	return arquivo


## Fecha o jogo de vez, abrindo antes o novo (`reabrir` = argumentos dele). Desmontar o motor com o mundo e a conexão
## vivos às vezes caía e às vezes congelava, e o jogo novo nem abria (dono, 25/12/2026). Quem chama já gravou tudo:
## o novo abre primeiro, o desenho para, a conexão se despede e o processo termina sem desmontar nada.
static var _fim: Thread

static func encerrar(arvore: SceneTree, reabrir := PackedStringArray()) -> void:
	if _fim != null:
		return
	if not reabrir.is_empty():
		OS.create_instance(reabrir)
	if not no_pc() and not OS.get_cmdline_user_args().has("--teste-encerrar"):
		arvore.quit()
		return
	arvore.paused = true   # nada mais grava depois daqui
	# noutra linha: termina mesmo se a principal ficar presa
	_fim = Thread.new()
	_fim.start(func():
		OS.delay_msec(700)
		OS.kill(OS.get_process_id()))
	RenderingServer.render_loop_enabled = false
	arvore.call_group("rede_nativa", "_kill")


## Apaga pacotes antigos (nunca o atual nem o que está em uso).
static func _limpar_pacotes(atual: String, em_uso := "") -> void:
	var d := DirAccess.open(PC_PASTA)
	if d == null:
		return
	for nm in d.get_files():
		if PC_PASTA + "/" + nm != atual and PC_PASTA + "/" + nm != em_uso:
			d.remove(nm)


## O jogo abriu bem.
static func pc_ok() -> void:
	if no_pc() and FileAccess.file_exists(PC_ABRINDO):
		DirAccess.remove_absolute(PC_ABRINDO)


## Momento tranquilo para reiniciar: vivo e sem monstro por perto.
static func hora_boa(arvore: SceneTree) -> bool:
	var p = arvore.get_first_node_in_group("player")
	if p == null:
		return true  # tela inicial
	if p.dead or p.caido_t > 0.0:
		return false
	for m in arvore.get_nodes_in_group("monsters"):
		if not m.dead and not m.info.get("dummy", false) and m.process_mode != Node.PROCESS_MODE_DISABLED and Rules.gdist(m.global_position, p.global_position) < 7.0:
			return false
	return true


## Espera 3 s tranquilos (depois de 90 s vai assim mesmo; nunca com o personagem morto).
static func esperar_hora_boa(arvore: SceneTree) -> void:
	var inicio := Time.get_ticks_msec()
	var calmo := 0
	while calmo < 3:
		await arvore.create_timer(1.0).timeout
		var p = arvore.get_first_node_in_group("player")
		var vivo: bool = p == null or not (p.dead or p.caido_t > 0.0)
		calmo = calmo + 1 if hora_boa(arvore) or (vivo and Time.get_ticks_msec() - inicio > 90000) else 0


## Anota onde o jogador está para voltar exatamente ali depois de reiniciar.
static func guardar_retorno(arvore: SceneTree) -> void:
	var p = arvore.get_first_node_in_group("player")
	if p == null:
		return
	p.save()
	var g := Iso.to_grid(p.global_position)
	var f := FileAccess.open(RETOMAR, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"slot": Chars.slot, "x": g.x, "y": g.y, "vida": p.hp / maxf(1.0, p.max_hp),
			"mana": p.mp / maxf(1.0, p.max_mp), "cheia": DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN}))
		f = null


## O que foi anotado antes de reiniciar (vazio se não houve atualização).
static func ler_retorno() -> Dictionary:
	if not FileAccess.file_exists(RETOMAR):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(RETOMAR))
	DirAccess.remove_absolute(RETOMAR)
	return d if d is Dictionary else {}


func _ready() -> void:
	layer = 30
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	# baixa fora do desenho da tela e em blocos grandes (antes um pacote levava mais de um minuto)
	_http.use_threads = true
	_http.download_chunk_size = 1 << 20
	add_child(_http)
	if em_jogo:
		add_to_group("atualizador")
		var tm := Timer.new()
		tm.wait_time = 60.0
		tm.autostart = true
		tm.timeout.connect(_checar)
		add_child(tm)
	else:
		_checar()


## O servidor do jogo já está na versão nova: não espera o próximo minuto.
func conferir_ja() -> void:
	_checar()


func _checar() -> void:
	if _baixando or _box != null:
		return
	_http.request_completed.connect(_on_versao)
	_http.request(BASE + "versao.json?t=%d" % Time.get_unix_time_from_system())


func _process(_d: float) -> void:
	if _baixando and _bar:
		var tot := int(_remote.get("tam", 0))
		if tot <= 0:
			tot = _http.get_body_size()
		if tot > 0:
			_bar.value = 100.0 * _http.get_downloaded_bytes() / tot
			_msg.text = "Baixando a atualização… %d%%  (%.1f de %.1f MB)" % [int(_bar.value), _http.get_downloaded_bytes() / 1048576.0, tot / 1048576.0]


func _on_versao(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	_http.request_completed.disconnect(_on_versao)
	# dentro do jogo não anota passo: o último passo do registro tem que continuar "ok", senão o app
	# conta como "fechou sozinho" (e a cada minuto o registro enchia de repetições)
	var bt := get_node_or_null("/root/Boot")
	if bt and not em_jogo:
		bt.step("resposta da atualização %d/%d" % [result, code])
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		if not em_jogo:
			done.emit()
		return  # sem internet ou sem resposta: joga a versão que já tem
	var d = JSON.parse_string(body.get_string_from_utf8())
	if typeof(d) != TYPE_DICTIONARY:
		if not em_jogo:
			done.emit()
		return
	_remote = d
	var atual := Boot._read("res://app/jogo.txt")
	if str(d.get("jogo", "")) == atual or atual == "":
		if not em_jogo:
			done.emit()
		return
	var boot := get_node_or_null("/root/Boot")
	var sig: String = boot.app_sig if boot else ""
	if str(_info().get("jogo", "")) == str(d.get("jogo", "")) and FileAccess.file_exists(str(_info().get("arquivo", ""))):
		if not em_jogo:
			done.emit()
		return
	if str(d.get("assinatura", "")) == sig:
		# atualização automática: baixa sozinha, sem precisar tocar em nada
		# jogando: baixa quieto, sem interromper
		if not em_jogo:
			_show("Atualizando o jogo…", "Atualizar", _baixar)
		_baixar()
	else:
		_instalar_pc()


## Windows: quando a atualização precisa do instalador, baixa e instala sozinho, e o jogo reabre.
func _instalar_pc() -> void:
	if _baixando:
		return
	_baixando = true
	_http.download_file = "user://Arson-Instalador.exe"
	_http.timeout = 0.0
	_http.request_completed.connect(_on_instalador, CONNECT_ONE_SHOT)
	_http.request(BASE + "Arson-Instalador.exe?t=%d" % Time.get_unix_time_from_system())


func _on_instalador(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	var destino := "user://Arson-Instalador.exe"
	_http.download_file = ""
	_http.timeout = 20.0
	var f := FileAccess.open(destino, FileAccess.READ)
	var tam := f.get_length() if f else 0
	f = null
	# só roda o instalador se ele for exatamente o anunciado em versao.json
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or tam < 1000000 \
			or not _confere(destino, "sha256_instalador"):
		DirAccess.remove_absolute(destino)
		_baixando = false
		if not em_jogo:
			done.emit()
		return
	if em_jogo:
		await esperar_hora_boa(get_tree())
		guardar_retorno(get_tree())
	_show("Atualizando o jogo… ele fecha e abre sozinho.", "Aguarde", Callable())
	_row.visible = false
	await get_tree().create_timer(1.5).timeout
	OS.create_process(ProjectSettings.globalize_path(destino), ["/S", "/ABRIR"])
	encerrar(get_tree())


func _show(text: String, label: String, cb: Callable) -> void:
	# esperando a escolha do jogador (Atualizar / Depois): se fechar aqui, não é queda. Se travar depois, as etapas seguintes vêm depois deste ok.
	var bt0 := get_node_or_null("/root/Boot")
	if bt0:
		bt0.step("ok")
	_box = PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.030, 0.033, 0.066, 0.95)
	st.border_color = Color(0.40, 0.44, 0.62)
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	_box.add_theme_stylebox_override("panel", st)
	_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.position.y = 10
	add_child(_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_box.add_child(v)
	_msg = Label.new()
	_msg.text = text
	_msg.add_theme_font_size_override("font_size", 17)
	_msg.add_theme_color_override("font_color", GOLD)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_msg)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(380, 14)
	_bar.show_percentage = false
	_bar.visible = false
	v.add_child(_bar)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 12)
	v.add_child(_row)
	_row.add_child(_btn(label, cb, true))
	_row.add_child(_btn("Depois", func():
		_box.queue_free()
		done.emit(), false))


func _btn(text: String, cb: Callable, main: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 44)
	b.add_theme_font_size_override("font_size", 18)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.46, 0.36, 0.92) if main else Color(0.10, 0.105, 0.19)
	st.border_color = Color(0.40, 0.44, 0.62)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", st)
	b.add_theme_color_override("font_color", Color(0.97, 0.96, 1.0) if main else GOLD)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


func _baixar() -> void:
	if _baixando:
		return
	_baixando = true
	if _box:
		_row.visible = false
		_bar.visible = true
	_http.download_file = "user://jogo_novo.pck"
	_http.timeout = 0.0
	_http.request_completed.connect(_on_pack)
	_http.request(BASE + "jogo.pck?t=%d" % Time.get_unix_time_from_system())


func _on_pack(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	_baixando = false
	var novo := "user://jogo_novo.pck"
	var tam := int(_remote.get("tam", 0))
	var f := FileAccess.open(novo, FileAccess.READ)
	var got := f.get_length() if f else 0
	f = null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or got == 0 or (tam > 0 and got != tam) \
			or not _confere(novo, "sha256"):
		DirAccess.remove_absolute(novo)
		_http.request_completed.disconnect(_on_pack)
		_http.download_file = ""
		_http.timeout = 20.0
		if _box == null:
			return
		_msg.text = "Não deu para baixar (internet?). Tente de novo."
		_row.visible = true
		_bar.visible = false
		_baixando = false
		return
	DirAccess.make_dir_recursive_absolute(PC_PASTA)
	var destino := "%s/jogo_%s.pck" % [PC_PASTA, str(_remote.get("jogo", "novo"))]
	if FileAccess.file_exists(destino):
		DirAccess.remove_absolute(destino)
	DirAccess.rename_absolute(novo, destino)
	_http.request_completed.disconnect(_on_pack)
	_http.download_file = ""
	_http.timeout = 20.0
	# "base": a versão que veio instalada (no Windows, reinstalar descarta o pacote baixado)
	var base := Boot._read("res://app/jogo.txt")
	if OS.get_cmdline_user_args().has("--pacote"):
		base = str(_info().get("base", ""))
	# guarda só o que está em uso e o novo (cada pacote ocupa ~60 MB)
	_limpar_pacotes(destino, str(_info().get("arquivo", "")))
	var inf := FileAccess.open(Boot.INFO, FileAccess.WRITE)
	inf.store_string(JSON.stringify({"jogo": _remote.get("jogo", ""), "assinatura": _remote.get("assinatura", ""), "base": base, "arquivo": destino}))
	inf = null
	DirAccess.remove_absolute(PC_ABRINDO)
	if em_jogo:
		# reinicia sozinho num momento tranquilo e volta no mesmo lugar
		_baixando = true  # não procura outra versão enquanto espera
		await esperar_hora_boa(get_tree())
		_baixando = false
	_reiniciar(destino)


## O arquivo baixado tem o SHA-256 anunciado em versao.json? Sem o campo, não aceita
## (pacote corrompido ou trocado no caminho nunca é aberto).
func _confere(arquivo: String, campo: String) -> bool:
	var esperado := str(_remote.get(campo, "")).to_lower()
	if esperado.length() != 64:
		return false
	return FileAccess.get_sha256(arquivo) == esperado


func _reiniciar(destino: String) -> void:
	if _box == null:
		_show("Atualizando o jogo…", "Reiniciar", func(): pass)
	_row.visible = false
	_bar.visible = false
	_msg.text = "Atualizando o jogo… você volta no mesmo lugar."
	if em_jogo:
		guardar_retorno(get_tree())
	await get_tree().create_timer(1.5).timeout
	# fechar para atualizar não é falha: sem isso o app contava como "fechou sozinho" e, na
	# segunda vez, apagava a atualização (ficava pedindo para atualizar sem parar)
	var bt := get_node_or_null("/root/Boot")
	if bt:
		bt.step("ok")
	encerrar(get_tree(), args_pc(destino))
