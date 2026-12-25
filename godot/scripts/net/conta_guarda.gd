extends Node
## Enquanto a conta está aberta, manda o personagem ao servidor a cada minuto e meio, ao voltar para a tela inicial e
## ao fechar o jogo. Fica na raiz, então sobrevive à troca de tela.

const FECHAR_ATE := 5.0      # sem internet, o jogo não fica preso fechando

var _t := 25.0
var _fechando := false
var _no_mundo := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _jogador() -> Player:
	for p in get_tree().get_nodes_in_group("player"):
		if p is Player and not p.is_queued_for_deletion():
			return p
	return null


func _process(delta: float) -> void:
	if _fechando or not Conta.logado():
		return
	var pl := _jogador()
	if pl == null:
		if _no_mundo:
			_no_mundo = false
			_largar()
		return
	if not _no_mundo:
		_no_mundo = true
		_t = 5.0          # logo na entrada: o nome de um personagem novo fica reservado na hora
	_t -= delta
	if _t > 0.0:
		return
	_t = 90.0
	pl.save()
	Conta.guardar(Chars.slot)


## Voltou para a tela inicial: guarda e deixa a conta livre para outro computador.
func _largar() -> void:
	await Conta.guardar(Chars.slot)
	if not _no_mundo:
		await Conta.soltar(Chars.slot)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and Conta.logado():
		get_tree().auto_accept_quit = false
		fechar()


func fechar() -> void:
	if _fechando:
		return
	_fechando = true
	var arvore := get_tree()
	arvore.create_timer(FECHAR_ATE, true, false, true).timeout.connect(func(): AppUpdate.encerrar(arvore))
	var pl := _jogador()
	if pl != null:
		pl.save()
		await Conta.guardar(Chars.slot, false, FECHAR_ATE - 1.0)
		await Conta.soltar(Chars.slot)
	AppUpdate.encerrar(arvore)
