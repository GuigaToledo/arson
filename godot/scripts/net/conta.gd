class_name Conta
extends RefCounted
## Conta do jogador (usuário e senha): os personagens ficam guardados no servidor e abrem em qualquer computador.
## Todas as funções que falam com o servidor devolvem {"ok": bool, "erro": String, ...} e são chamadas com await.

const DESLIGADA := {"ok": false, "erro": "As contas ainda não estão ligadas."}


static func logado() -> bool:
	return false


## Nome da conta como a pessoa escreveu ("" sem conta).
static func usuario() -> String:
	return ""


## "" quando serve; senão, o motivo em uma frase curta (para mostrar embaixo do campo).
static func conferir_usuario(_u: String) -> String:
	return ""


static func conferir_senha(_u: String, _s: String) -> String:
	return ""


## Devolve também "recuperacao": o código que a pessoa anota para trocar a senha se esquecer (só aparece uma vez).
static func criar(_u: String, _s: String) -> Dictionary:
	await Engine.get_main_loop().process_frame
	return DESLIGADA


## lembrar = continuar conectado neste computador.
static func entrar(_u: String, _s: String, _lembrar := true) -> Dictionary:
	await Engine.get_main_loop().process_frame
	return DESLIGADA


static func recuperar(_u: String, _codigo: String, _nova: String) -> Dictionary:
	await Engine.get_main_loop().process_frame
	return DESLIGADA


static func trocar_senha(_atual: String, _nova: String) -> Dictionary:
	await Engine.get_main_loop().process_frame
	return DESLIGADA


static func sair() -> void:
	pass


## Antes de entrar no mundo com o personagem da vaga: traz a cópia mais nova do servidor.
static func preparar(_vaga: int) -> Dictionary:
	await Engine.get_main_loop().process_frame
	return {"ok": true, "erro": ""}


## Situação do personagem no servidor: "guardado", "guardando", "sem_internet" ou "" (sem conta).
static func estado() -> String:
	return ""


## Os 100 primeiros de uma categoria: "nivel", "magia", "producao", "producao:<oficio>", "dano" ou "cura".
## Traz também "lista": [{"pos", "nome", "classe", "vocacao", "valor", "nivel"}], "eu": {"pos", "valor"} ou {} e "quando".
static func ranking(_categoria: String) -> Dictionary:
	await Engine.get_main_loop().process_frame
	return DESLIGADA


## O nome do personagem é único no servidor. Traz também "livre": bool.
static func nome_livre(_nome: String) -> Dictionary:
	await Engine.get_main_loop().process_frame
	return DESLIGADA
