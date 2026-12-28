class_name ModoVideo
extends RefCounted
## Escolhe sozinho o modo de vídeo que funciona no computador (pedido do dono, 28/12/2026).
## O jogo sempre começa no básico (OpenGL, que abre em qualquer PC). Essa primeira janela abre o jogo de verdade no melhor
## modo que a placa suporta e só sai quando ele entrou; se ele cair ou for recusado, desce para o próximo na mesma hora.
## Fica guardado em user://modo_video.json e é refeito quando muda a placa ou o driver.

const ARQ := "user://modo_video.json"
## Do melhor para o mais simples.
const ORDEM := ["vulkan", "d3d12", "opengl3"]
const NOMES := {"auto": "Automático", "vulkan": "Vulkan", "d3d12": "DirectX 12", "opengl3": "OpenGL (básico)"}
const MOTIVOS := {"recusado": "a placa não aceita", "caiu": "fechou sozinho ao abrir", "carregando": "fechou duas vezes ao carregar"}
## Quanto a primeira janela espera pelo jogo aberto (PC fraco demora mais de um minuto).
const ESPERA := 150.0


static func ler() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ)) if FileAccess.file_exists(ARQ) else null
	var e: Dictionary = d if d is Dictionary else {}
	for k: Array in [["escolha", "auto"], ["placa", ""], ["falhas", {}], ["bons", {}], ["abrindo", ""], ["fase", ""], ["pesos", {}]]:
		if typeof(e.get(k[0])) != typeof(k[1]):
			e[k[0]] = k[1]
	return e


static func gravar(e: Dictionary) -> void:
	var f := FileAccess.open(ARQ + ".novo", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(e))
	f.close()
	DirAccess.rename_absolute(ARQ + ".novo", ARQ)


static func _log(t: String) -> void:
	print("ARSONVIDEO ", t)


## Placa e driver: se mudar, tudo é testado de novo.
static func placa() -> String:
	return "%s | %s" % [RenderingServer.get_video_adapter_name(), " ".join(OS.get_video_adapter_driver_info())]


## O modo pedido para esta janela ("" = primeira janela, ainda sem escolha).
static func pedido() -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--video="):
			return str(a).trim_prefix("--video=")
	return ""


## O modo que está valendo mesmo (o motor pode ter trocado sozinho).
static func atual() -> String:
	var m := RenderingServer.get_current_rendering_driver_name()
	return "opengl3" if m.begins_with("opengl3") else m


static func args(modo: String) -> PackedStringArray:
	return PackedStringArray(["--rendering-method", "gl_compatibility" if modo == "opengl3" else "forward_plus", "--rendering-driver", modo])


## Acerta o que ficou da abertura anterior: modo que caiu fica de fora.
static func revisar(e: Dictionary, placa_agora: String) -> void:
	if e.placa != placa_agora:
		if e.placa != "":
			_log("placa ou driver mudou: testando tudo de novo")
		e.placa = placa_agora
		e.falhas = {}
		e.bons = {}
		e.pesos = {}
		e.abrindo = ""
	if e.abrindo != "" and e.abrindo != "opengl3":
		falhou(e, e.abrindo, "carregando" if e.fase == "entrou" else "caiu")
	e.abrindo = ""
	e.fase = ""


## Marca a falha. Cair já com o jogo carregando pode ser o jogador fechando: só conta na segunda vez seguida.
static func falhou(e: Dictionary, modo: String, motivo: String) -> void:
	if motivo == "carregando":
		e.pesos[modo] = int(e.pesos.get(modo, 0)) + 1
		if int(e.pesos[modo]) < 2:
			_log("%s fechou enquanto carregava (1ª vez): mais uma chance" % modo)
			return
	e.falhas[modo] = motivo
	e.bons.erase(modo)
	if e.escolha == modo:
		e.escolha = "auto"
	_log("%s fora: %s" % [modo, MOTIVOS.get(motivo, motivo)])


static func escolher(e: Dictionary) -> String:
	if e.escolha != "auto" and ORDEM.has(e.escolha) and not e.falhas.has(e.escolha):
		return e.escolha
	for m: String in ORDEM:
		if not e.falhas.has(m):
			return m
	return "opengl3"      # o básico nunca fica de fora


## Rodando pelo Godot (testes), a outra janela precisa saber onde está o projeto.
static func projeto() -> PackedStringArray:
	var a := PackedStringArray(["--path", ProjectSettings.globalize_path("res://")]) if OS.has_feature("editor") else PackedStringArray()
	a.append_array(OS.get_environment("ARSON_TESTE_ARGS").split(" ", false))      # testes: sem som, em outro monitor
	return a


static func marcar(modo: String) -> void:
	var e := ler()
	e.abrindo = modo
	e.fase = "lancado"
	gravar(e)


## Janela do jogo já com o modo pedido: confere se é ele mesmo. Devolve false se o motor recusou (a primeira janela tenta outro).
static func entrou() -> bool:
	var p := pedido()
	if p == "":
		return true
	if p in OS.get_environment("ARSON_TESTE_QUEDA").split(",", false):      # testes: finge que este modo derruba o jogo
		OS.kill(OS.get_process_id())
	var e := ler()
	var certo := atual() == p
	e.abrindo = p
	e.fase = "entrou" if certo else "recusado"
	gravar(e)
	_log("pedido %s, em uso %s (%s)" % [p, RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	return certo


## O mundo já desenhou alguns quadros: este modo serve.
static func deu_certo() -> void:
	var e := ler()
	if e.abrindo == "" and e.bons.has(atual()):
		return
	e.bons[atual()] = true
	e.pesos.erase(atual())
	e.falhas.erase(atual())
	e.abrindo = ""
	e.fase = ""
	gravar(e)
	_log("funcionando em %s" % atual())


## Primeira janela: abre o jogo no melhor modo e espera ele entrar. Devolve true se o jogo abriu noutra janela (esta deve
## fechar) e false para seguir aqui mesmo, no básico. `pacote` = o que esta janela ainda não usa e a outra precisa abrir;
## `em_uso` = o pacote desta janela, que a outra também leva.
static func abrir_no_melhor(arvore: SceneTree, pacote: PackedStringArray, extras: PackedStringArray, aviso := Callable(), em_uso := PackedStringArray()) -> bool:
	var e := ler()
	revisar(e, placa())
	gravar(e)
	while true:
		e = ler()
		var modo := escolher(e)
		_log("abrindo em %s (escolha: %s; fora: %s)" % [modo, e.escolha, e.falhas])
		if modo == "opengl3" and pacote.is_empty():
			return false      # esta janela já é o básico
		if aviso.is_valid():
			aviso.call(NOMES[modo])
		marcar(modo)
		var a := args(modo)
		a.append_array(projeto())
		a.append_array(em_uso if pacote.is_empty() else pacote)
		a.append("--")
		a.append("--video=" + modo)
		a.append_array(extras)
		var pid := OS.create_instance(a)
		if pid <= 0:
			_log("não consegui abrir outra janela: sigo no básico")
			e = ler()
			e.abrindo = ""
			gravar(e)
			return false
		var r := await esperar(arvore, pid)
		if r == "entrou" or modo == "opengl3":
			return true
		e = ler()
		falhou(e, modo, r)
		e.abrindo = ""
		e.fase = ""
		gravar(e)
	return false


## Espera o jogo aberto dizer que entrou. Devolve "entrou", "recusado" ou "caiu".
static func esperar(arvore: SceneTree, pid: int) -> String:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA * 1000.0:
		await arvore.create_timer(0.1).timeout
		var fase := str(ler().fase)
		if fase == "entrou" or fase == "recusado":
			return fase
		if not OS.is_process_running(pid):
			fase = str(ler().fase)      # pode ter escrito no último instante
			return fase if fase == "entrou" or fase == "recusado" else "caiu"
	return "entrou"      # vivo e muito lento: deixa seguir


# ------------------------------------------------------------ Teste de um modo só (menu Gráficos)
const SONDA := "user://video_sonda_%s.txt"


## Abre uma janelinha no modo pedido, desenha e fecha. Devolve se ele roda neste PC (e guarda).
static func testar(arvore: SceneTree, modo: String) -> bool:
	var e := ler()
	if modo == atual() or e.bons.has(modo):
		return true
	var arq := SONDA % modo
	if FileAccess.file_exists(arq):
		DirAccess.remove_absolute(arq)
	var a := args(modo)
	a.append_array(projeto())
	a.append_array(PackedStringArray(["--windowed", "--resolution", "160x90", "--audio-driver", "Dummy", "--", "--video-sonda=" + modo]))
	var pid := OS.create_instance(a)
	var t0 := Time.get_ticks_msec()
	while pid > 0 and OS.is_process_running(pid) and Time.get_ticks_msec() - t0 < 60000 and not FileAccess.file_exists(arq):
		await arvore.create_timer(0.2).timeout
	await arvore.create_timer(0.1).timeout
	var ok := FileAccess.file_exists(arq) and FileAccess.get_file_as_string(arq) == "ok"
	var lento := not FileAccess.file_exists(arq) and pid > 0 and OS.is_process_running(pid)
	if pid > 0 and OS.is_process_running(pid):
		OS.kill(pid)      # a janelinha que esta mesma função abriu
	if lento or pid <= 0:      # demorar não é falhar: fica sem resposta e testa de novo na próxima vez
		_log("teste de %s: sem resposta" % modo)
		return false
	e = ler()
	if ok:
		e.bons[modo] = true
		e.falhas.erase(modo)
	else:
		e.falhas[modo] = "recusado"
		e.bons.erase(modo)
	gravar(e)
	_log("teste de %s: %s" % [modo, "roda" if ok else "não roda"])
	return ok


static func sonda() -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--video-sonda="):
			return str(a).trim_prefix("--video-sonda=")
	return ""


## Dentro da janelinha: desenha alguns quadros, lê um de volta e escreve o resultado.
static func rodar_sonda(arvore: SceneTree) -> void:
	var modo := sonda()
	var cor := ColorRect.new()
	cor.color = Color(1, 0.2, 0.1)
	cor.size = Vector2(4000, 4000)
	arvore.root.add_child.call_deferred(cor)
	for i in 12:
		await arvore.process_frame
	await RenderingServer.frame_post_draw
	var im := arvore.root.get_texture().get_image()
	var ok := atual() == modo and im != null and not im.is_empty() and im.get_pixel(im.get_width() / 2, im.get_height() / 2).r > 0.5
	var f := FileAccess.open(SONDA % modo, FileAccess.WRITE)
	if f:
		f.store_string("ok" if ok else "não")
		f.close()
	OS.kill(OS.get_process_id())
