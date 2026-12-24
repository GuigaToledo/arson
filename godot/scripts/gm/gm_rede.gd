extends RefCounted
## A equipe do servidor, do lado do jogo: guarda a chave de GM deste computador, prova ao servidor oficial que a tem e leva as
## ordens até ele. A chave nunca sai daqui: o servidor sorteia um número e recebe de volta a conta feita com ela.
## Sem class_name: quem usa faz preload.

const Guarda := preload("res://scripts/net/net_guarda.gd")
const Registro := preload("res://scripts/game/registro.gd")
const ARQ := "user://gm.chave"

signal mudou

var rede                           # NetSync
var papel := ""                    # "", "gm" ou "admin": quem diz é o servidor
var nome := ""
var _espera := {}                  # número da ordem -> o que fazer com a resposta
var _seq := 0
var _espia := 0.0                  # tempo no mundo atual, antes de me apresentar
var _disse := false


func _init(r) -> void:
	rede = r


## [nome, código] ou vazio.
static func chave() -> PackedStringArray:
	var p := FileAccess.get_file_as_string(ARQ).strip_edges().split(":") if FileAccess.file_exists(ARQ) else PackedStringArray()
	return p if _vale(p) else PackedStringArray()


static func _vale(p: PackedStringArray) -> bool:
	return p.size() == 2 and p[0] != "" and p[0] == Guarda.codigo(p[0], 16) and p[1].length() == 64 and p[1].is_valid_hex_number()


static func tem() -> bool:
	return chave().size() == 2


static func guardar(txt: String) -> bool:
	var p := txt.strip_edges().split(":")
	if not _vale(p):
		return false
	var f := FileAccess.open(ARQ, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(p[0] + ":" + p[1])
	return true


## A cada quadro. Espera um segundo no mundo: antes disso o servidor ainda não sabe quem eu sou.
func passo(delta: float) -> void:
	if not rede.net_ready or rede.is_host:
		if papel != "" or _disse:
			_sair()
		_espia = 0.0
		return
	if _disse or rede._net.dono_do_mundo.is_empty():
		return
	_espia += delta
	if _espia >= 1.0:
		apresentar()


func apresentar() -> void:
	_disse = true
	if rede._net.confiavel() and not rede.is_host and tem():
		rede.send({"t": "gm", "k": "ola", "n": chave()[0]})


func _sair() -> void:
	papel = ""
	_disse = false
	_espera.clear()
	mudou.emit()


func receber(e: Dictionary) -> void:
	match str(e.get("k", "")):
		"desafio":
			var c := chave()
			if c.size() == 2:
				rede.send({"t": "gm", "k": "prova", "h": Guarda.prova(c[1], str(e.get("x", "")), rede.uid)})
		"ok":
			papel = "admin" if str(e.get("papel", "")) == "admin" else "gm"
			nome = Guarda.texto(e.get("n", ""), 16)
			Registro.add("gm", "O servidor reconheceu você como %s. Digite /gm para ligar o modo GM; F2 abre o painel." % ("administrador" if papel == "admin" else "Game Master"))
			mudou.emit()
		"nao":
			Registro.add("aviso", "O servidor não reconheceu a sua chave de GM.")
		"fim":
			papel = ""
			Registro.add("aviso", "A sua chave de GM não vale mais neste servidor.")
			mudou.emit()
		"resp":
			var id := int(Guarda.num(e.get("id")))
			var cb: Callable = _espera.get(id, Callable())
			_espera.erase(id)
			if cb.is_valid():
				cb.call(e)


## Manda uma ordem. `cb` recebe {ok, msg, d}; sem ele, a resposta aparece no registro.
func ordem(o: Dictionary, cb := Callable()) -> void:
	_seq += 1
	_espera[_seq] = cb if cb.is_valid() else func(r): Registro.add("gm", "Servidor: %s" % Guarda.texto(r.get("msg", ""), 200))
	rede.send({"t": "gm", "k": "ordem", "id": _seq, "o": o})
