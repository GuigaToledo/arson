extends RefCounted
## Renderização em outro núcleo (só no app do Windows, opcional). O jogo gasta quase todo o tempo
## numa thread só (a principal) enquanto a placa de vídeo fica quase parada; com a renderização em
## outra thread, os desenhos vão para a placa em paralelo; a física 2D também roda em outra thread. É um teste: o Godot lê o arquivo
## override.cfg (ao lado do Arson.exe) ao abrir. Se o jogo não abrir direito com ela ligada, na
## abertura seguinte ela é desligada sozinha. Sem class_name: quem usa faz preload.

const TENTANDO := "user://render_thread_tentando.txt"
const FALHOU := "user://render_thread_falhou.txt"
## O usuário já escolheu (ligar ou desligar): daí em diante o jogo não decide mais sozinho.
const DECIDIDO := "user://render_thread_decidido.txt"
const CONTEUDO := "[rendering]\n\ndriver/threads/thread_model=2\n\n[physics]\n\n2d/run_on_separate_thread=true\n"


static func disponivel() -> bool:
	return OS.has_feature("arsonpc")


static func _arquivo() -> String:
	return OS.get_executable_path().get_base_dir().path_join("override.cfg")


static func ligada() -> bool:
	return FileAccess.file_exists(_arquivo())


## Primeiro passo de cada abertura: se a abertura anterior com a renderização separada não terminou
## (o jogo não chegou a entrar), desliga e avisa.
static func verificar() -> void:
	if not disponivel():
		return
	# a renderização em outra thread deixava o jogo sem abrir em alguns PCs: nunca fica ligada
	if ligada():
		DirAccess.remove_absolute(_arquivo())
	return
	# padrão: ligada (a placa de vídeo fica quase parada porque tudo roda numa thread só). Liga
	# sozinha uma vez; se a abertura com ela falhar, desliga e nunca mais liga sozinha.
	if not FileAccess.file_exists(DECIDIDO):
		var d := FileAccess.open(DECIDIDO, FileAccess.WRITE)
		if d:
			d.store_string("1")
			d = null
		# (a v0.19.121 deixou de ligar sozinha: no PC do usuário o jogo parou de abrir com ela)
		if ligada():
			DirAccess.remove_absolute(_arquivo())
	# versão nova do arquivo (agora também com a física em outra thread): atualiza o que já existe
	if ligada() and not FileAccess.file_exists(TENTANDO) and FileAccess.get_file_as_string(_arquivo()) != CONTEUDO:
		var n := FileAccess.open(_arquivo(), FileAccess.WRITE)
		if n:
			n.store_string(CONTEUDO)
			n = null
	if FileAccess.file_exists(TENTANDO):
		DirAccess.remove_absolute(TENTANDO)
		if ligada():
			DirAccess.remove_absolute(_arquivo())
			var f := FileAccess.open(FALHOU, FileAccess.WRITE)
			if f:
				f.store_string("1")
	elif ligada():
		var g := FileAccess.open(TENTANDO, FileAccess.WRITE)
		if g:
			g.store_string("1")


## O jogo entrou direitinho: a tentativa deu certo.
static func deu_certo() -> void:
	if FileAccess.file_exists(TENTANDO):
		DirAccess.remove_absolute(TENTANDO)


static func falhou_antes() -> bool:
	return FileAccess.file_exists(FALHOU)


## Liga ou desliga (vale na próxima abertura). Devolve verdadeiro se conseguiu.
static func alternar() -> bool:
	var d := FileAccess.open(DECIDIDO, FileAccess.WRITE)
	if d:
		d.store_string("1")
		d = null
	if ligada():
		return DirAccess.remove_absolute(_arquivo()) == OK
	if FileAccess.file_exists(FALHOU):
		DirAccess.remove_absolute(FALHOU)
	var f := FileAccess.open(_arquivo(), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(CONTEUDO)
	return true
