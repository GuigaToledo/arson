extends Node
## Baixa os pacotes dos conjuntos por classe (um de cada vez) e avisa quando uma folha fica pronta. Criado por conj_arte.gd.

signal chegou(conj: String, peca: String)

## conj_arte.gd (quem sabe os nomes, os SHA-256 e monta as folhas)
var arte
var fila: Array = []
var atual := ""
var tentou := {}
var http: HTTPRequest
## folha em leitura -> [tarefa]: o jogo espera por elas antes de fechar
var lendo := {}


func _ready() -> void:
	name = "ConjArte"
	process_mode = Node.PROCESS_MODE_ALWAYS
	http = HTTPRequest.new()
	http.use_threads = false      # com linha separada o jogo caía ao fechar depois de um download
	http.timeout = 180.0
	http.download_chunk_size = 1 << 18
	add_child(http)
	http.request_completed.connect(_baixou)
	_proximo()


func pedir(conj: String) -> void:
	if conj == atual or fila.has(conj) or int(tentou.get(conj, 0)) >= 4:
		return
	fila.append(conj)
	if is_inside_tree():
		_proximo()


func _proximo() -> void:
	if atual != "" or fila.is_empty():
		return
	atual = fila.pop_front()
	tentou[atual] = int(tentou.get(atual, 0)) + 1
	DirAccess.make_dir_recursive_absolute(arte.PASTA)
	http.download_file = arte.PASTA + "/baixando.tmp"
	if http.request(arte.BASE + arte.nome_no_site(atual)) != OK:
		_falhou.call_deferred()


func _baixou(res: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	var tmp: String = arte.PASTA + "/baixando.tmp"
	if res != HTTPRequest.RESULT_SUCCESS or code != 200 or FileAccess.get_sha256(tmp) != str(arte.lista()[atual].sha256):
		DirAccess.remove_absolute(tmp)
		_falhou()
		return
	var fim: String = arte.PASTA + "/" + arte.nome_no_site(atual)
	if FileAccess.file_exists(fim):
		DirAccess.remove_absolute(fim)
	DirAccess.rename_absolute(tmp, fim)
	var conj := atual
	atual = ""
	chegou.emit(conj, "")
	_proximo()


## Sem internet ou arquivo estragado: tenta de novo daqui a pouco, até 4 vezes.
func _falhou() -> void:
	var conj := atual
	atual = ""
	_proximo()
	await get_tree().create_timer(20.0).timeout
	pedir(conj)


## Fechar o jogo com uma leitura no meio derrubava o programa: espera terminar.
func _exit_tree() -> void:
	for id: Array in lendo.values():
		WorkerThreadPool.wait_for_task_completion(id[0])
	lendo.clear()


func pronta(chave: String, imgs: Array, tarefa: int) -> void:
	lendo.erase(chave)
	WorkerThreadPool.wait_for_task_completion(tarefa)
	if arte.guardar(chave, imgs):
		chegou.emit(chave.get_slice("/", 0), chave.get_slice("/", 1))
