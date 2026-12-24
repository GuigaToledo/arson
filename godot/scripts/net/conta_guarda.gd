extends Node
## Enquanto a conta está aberta, manda o personagem ao servidor a cada minuto e meio
## e de novo ao fechar o jogo. Fica na raiz, então sobrevive à volta para a tela inicial.

var _t := 25.0
var _fechando := false


func _process(delta: float) -> void:
	if _fechando or not Conta.logado():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 90.0
	_enviar(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and Conta.logado() and not _fechando:
		_fechando = true
		get_tree().auto_accept_quit = false
		_enviar(true)


func _enviar(fechar: bool) -> void:
	var r: Dictionary = await Conta.guardar(Chars.slot)
	if fechar:
		await Conta.soltar(Chars.slot)
		if not r.get("ok", false) and str(r.get("erro", "")) != "":
			push_warning("Conta: " + str(r.erro))
		get_tree().quit()
