class_name Conta
extends RefCounted
## Conta do jogador (usuário e senha). A senha não sai deste computador: daqui sai só o
## resultado de um PBKDF2. O servidor guarda outro resumo, com um sal dele.
## Personagens da conta ficam em user://contas/<usuário>/ e sobem a cada minuto e meio.
## Todas as funções que falam com o servidor devolvem {"ok": bool, "erro": String, ...} e são chamadas com await.

const API := "https://arson-sinal.arson-rpg.workers.dev"
const SESSAO := "user://conta_sessao.json"
const ITER := 2500

static var _usuario := ""
static var _token := ""
static var _estado := ""
static var _marca := {}


static func logado() -> bool:
	return _token != "" and _usuario != ""


static func usuario() -> String:
	return _usuario


static func estado() -> String:
	return _estado if logado() else ""


static func conferir_usuario(u: String) -> String:
	var t := u.strip_edges()
	if t == "":
		return "Escreva um usuário."
	if t.length() < 3:
		return "Use pelo menos 3 caracteres."
	if t.length() > 20:
		return "No máximo 20 caracteres."
	for i in t.length():
		var c := t.unicode_at(i)
		var letra := (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 95 or (c >= 48 and c <= 57) or c > 127
		if not letra:
			return "Use letras, números e _."
	return ""


static func conferir_senha(u: String, s: String) -> String:
	if s.length() < 8:
		return "A senha precisa de 8 caracteres ou mais."
	if s.length() > 72:
		return "Senha longa demais."
	if u.strip_edges() != "" and s.strip_edges().to_lower() == u.strip_edges().to_lower():
		return "A senha não pode ser igual ao usuário."
	return ""


static func conferir_nome(nome: String) -> String:
	var t := _limpar_nome(nome)
	if t == "":
		return "Escreva um nome."
	if t.length() > 16:
		return "No máximo 16 caracteres."
	var c0 := t.unicode_at(0)
	if c0 < 48 or (c0 > 57 and c0 < 65) or (c0 > 90 and c0 < 97 and c0 < 128):
		return "O nome começa com uma letra ou um número."
	return ""


static func restaurar() -> void:
	if not FileAccess.file_exists(SESSAO):
		return
	var j = JSON.parse_string(FileAccess.get_file_as_string(SESSAO))
	if not j is Dictionary or str(j.get("token", "")) == "" or str(j.get("usuario", "")) == "":
		return
	_usuario = str(j.usuario)
	_token = str(j.token)
	_usar_pasta()


static func criar(u: String, s: String) -> Dictionary:
	var eu := conferir_usuario(u)
	if eu != "":
		return {"ok": false, "erro": eu}
	var es := conferir_senha(u, s)
	if es != "":
		return {"ok": false, "erro": es}
	var sal := Crypto.new().generate_random_bytes(16)
	var resumo := await _derivar(s, sal)
	var r := await _pedir("/conta/criar", HTTPClient.METHOD_POST, {"usuario": u.strip_edges(), "sal": sal.hex_encode(), "resumo": resumo})
	if r.get("ok", false):
		_assumir(str(r.get("usuario", u.strip_edges())), str(r.get("token", "")))
	return r


static func entrar(u: String, s: String, lembrar := true) -> Dictionary:
	var eu := conferir_usuario(u)
	if eu != "":
		return {"ok": false, "erro": eu}
	var es := conferir_senha(u, s)
	if es != "":
		return {"ok": false, "erro": es}
	var sal := await _sal(u)
	if sal.is_empty():
		return {"ok": false, "erro": "Sem internet."}
	var r := await _pedir("/conta/entrar", HTTPClient.METHOD_POST, {"usuario": u.strip_edges(), "resumo": await _derivar(s, sal), "lembrar": lembrar})
	if r.get("ok", false):
		_assumir(str(r.get("usuario", u.strip_edges())), str(r.get("token", "")), lembrar)
	return r


static func recuperar(u: String, codigo: String, nova: String) -> Dictionary:
	var es := conferir_senha(u, nova)
	if es != "":
		return {"ok": false, "erro": es}
	var sal := Crypto.new().generate_random_bytes(16)
	var r := await _pedir("/conta/recuperar", HTTPClient.METHOD_POST, {
		"usuario": u.strip_edges(), "codigo": codigo.strip_edges(), "sal": sal.hex_encode(), "resumo": await _derivar(nova, sal),
	})
	if r.get("ok", false):
		_assumir(str(r.get("usuario", u.strip_edges())), str(r.get("token", "")))
	return r


static func trocar_senha(atual: String, nova: String) -> Dictionary:
	if not logado():
		return {"ok": false, "erro": "Entre na conta primeiro."}
	var es := conferir_senha(_usuario, nova)
	if es != "":
		return {"ok": false, "erro": es}
	var sal_velho := await _sal(_usuario)
	if sal_velho.is_empty():
		return {"ok": false, "erro": "Sem internet."}
	var sal := Crypto.new().generate_random_bytes(16)
	return await _pedir("/conta/senha", HTTPClient.METHOD_POST, {
		"resumo": await _derivar(atual, sal_velho), "sal": sal.hex_encode(), "resumo_novo": await _derivar(nova, sal),
	})


static func sair() -> void:
	if logado():
		await _pedir("/conta/sair", HTTPClient.METHOD_POST, {})
	_usuario = ""
	_token = ""
	_estado = ""
	_marca.clear()
	Chars.raiz = "user://"
	HouseStore.arquivo = "user://arson_casa.cfg"
	HouseStore._lido = ""
	if FileAccess.file_exists(SESSAO):
		DirAccess.remove_absolute(SESSAO)


static func preparar(vaga: int) -> Dictionary:
	if not logado():
		return {"ok": true, "erro": ""}
	_estado = "guardando"
	var r := await _pedir("/conta/preparar", HTTPClient.METHOD_POST, {"vaga": vaga})
	if not r.get("ok", false):
		_estado = "sem_internet" if str(r.get("erro", "")) == "Sem internet." else "guardado"
		return r
	_aplicar(vaga, r, true)
	_estado = "guardado"
	return r


static func nome_livre(nome: String) -> Dictionary:
	var erro := conferir_nome(nome)
	if erro != "":
		return {"ok": true, "livre": false, "erro": erro}
	return await _pedir("/conta/nome?n=%s" % _limpar_nome(nome).uri_encode(), HTTPClient.METHOD_GET)


static func ranking(categoria: String) -> Dictionary:
	var nome := Chars.nome.uri_encode()
	return await _pedir("/conta/ranking?c=%s&nome=%s" % [categoria.uri_encode(), nome], HTTPClient.METHOD_GET)


static func apagar(vaga: int) -> Dictionary:
	if not logado():
		return {"ok": true, "erro": ""}
	return await _pedir("/conta/apagar", HTTPClient.METHOD_POST, {"vaga": vaga})


static func soltar(vaga: int) -> Dictionary:
	if not logado():
		return {"ok": true, "erro": ""}
	var r := await _pedir("/conta/soltar", HTTPClient.METHOD_POST, {"vaga": vaga})
	return r


## Sobe o personagem se o arquivo mudou; senão só avisa que continua aberto aqui.
static func guardar(vaga: int, forcar := false) -> Dictionary:
	if not logado():
		return {"ok": true, "erro": ""}
	Medidor.dps()
	Medidor.hps()
	var marca := _marca_de(vaga)
	if not forcar and str(_marca.get(vaga, "")) == marca and marca != "":
		_estado = "guardando"
		var p := await _pedir("/conta/pulso", HTTPClient.METHOD_POST, {"vaga": vaga})
		_estado = "guardado" if p.get("ok", false) else "sem_internet"
		return p
	_estado = "guardando"
	var info := Chars.info(vaga)
	var r := await _pedir("/conta/guardar", HTTPClient.METHOD_POST, {
		"vaga": vaga,
		"revisao": _ler_num(_rev_arq(vaga)),
		"revisao_casa": _ler_num(_rev_casa_arq()),
		"nome": str(info.get("nome", "")),
		"classe": str(info.get("classe", "")),
		"vocacao": str(info.get("vocacao", "")),
		"nivel": int(info.get("nivel", 1)),
		"cfg": _b64(Chars.path(vaga)),
		"mapa": _b64(Chars.mapa(vaga)),
		"casa": _b64(HouseStore.arquivo),
		"recordes": _recordes(vaga),
	})
	if r.get("ok", false):
		_gravar_num(_rev_arq(vaga), int(r.get("revisao", 0)))
		if int(r.get("revisao_casa", 0)) > 0 and str(r.get("casa", "")) == "":
			_gravar_num(_rev_casa_arq(), int(r.revisao_casa))
		elif str(r.get("casa", "")) != "":
			_gravar_b64(HouseStore.arquivo, str(r.casa))
			_gravar_num(_rev_casa_arq(), int(r.get("revisao_casa", 0)))
			HouseStore._lido = ""
			HouseStore.carregar()
		_marca[vaga] = _marca_de(vaga)
		_estado = "guardado"
	elif str(r.get("cfg", "")) != "":
		_copia(Chars.path(vaga))
		_aplicar(vaga, r, false)
		_estado = "guardado"
	else:
		_estado = "sem_internet" if str(r.get("erro", "")) == "Sem internet." else "guardado"
	return r


## Leva os personagens deste computador para a conta. Os originais continuam em user://
## e uma segunda cópia fica na pasta da conta.
static func importar_deste_computador() -> Dictionary:
	if not logado():
		return {"ok": false, "erro": "Entre na conta primeiro."}
	var copia := Chars.raiz + "copia_deste_computador/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(copia))
	for n in range(1, Chars.MAX + 1):
		_copiar("user://arson_p%d.cfg" % n, copia + "arson_p%d.cfg" % n)
		_copiar("user://arson_p%d.cfg" % n, Chars.path(n))
		_copiar("user://arson_mapa_p%d.bin" % n, copia + "arson_mapa_p%d.bin" % n)
		_copiar("user://arson_mapa_p%d.bin" % n, Chars.mapa(n))
	_copiar("user://arson_casa.cfg", copia + "arson_casa.cfg")
	_copiar("user://arson_casa.cfg", HouseStore.arquivo)
	HouseStore._lido = ""
	HouseStore.carregar()
	var ultimo := {"ok": true, "erro": ""}
	for n in range(1, Chars.MAX + 1):
		if FileAccess.file_exists(Chars.path(n)):
			ultimo = await guardar(n, true)
			if not ultimo.get("ok", false):
				return ultimo
	return ultimo


static func tem_local() -> bool:
	for n in range(1, Chars.MAX + 1):
		if FileAccess.file_exists("user://arson_p%d.cfg" % n):
			return true
	return false


static func vazia(lista: Array) -> bool:
	for p in lista:
		if p is Dictionary and str(p.get("nome", "")) != "":
			return false
	return true


static func teste() -> bool:
	var ok := conferir_usuario("") != "" and conferir_usuario("ab") != "" and conferir_usuario("abc") == ""
	ok = ok and conferir_usuario("a b") != "" and conferir_usuario("ana_1") == ""
	ok = ok and conferir_senha("ana", "1234567") != "" and conferir_senha("segredo1", "segredo1") != ""
	ok = ok and conferir_senha("ana", "segredo1") == ""
	ok = ok and conferir_nome(" ") != "" and conferir_nome("Ana") == "" and conferir_nome("Ana-2") == ""
	var sal := PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16])
	var a := await _derivar("segredo1", sal)
	var b := await _derivar("segredo1", sal)
	var c := await _derivar("segredo2", sal)
	ok = ok and a.length() == 64 and a == b and a != c
	ok = ok and _limpar_nome(" Ana   Luz ") == "Ana Luz"
	return ok


static func _assumir(nome: String, token: String, lembrar := true) -> void:
	_usuario = nome
	_token = token
	_usar_pasta()
	if lembrar:
		_gravar_sessao(true)
	elif FileAccess.file_exists(SESSAO):
		DirAccess.remove_absolute(SESSAO)
	_estado = "guardado"


static func _usar_pasta() -> void:
	Chars.raiz = _pasta()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Chars.raiz))
	HouseStore.arquivo = Chars.raiz + "arson_casa.cfg"
	HouseStore._lido = ""


static func _pasta() -> String:
	var s := _usuario.strip_edges().to_lower()
	var seguro := s != ""
	for i in s.length():
		var c := s.unicode_at(i)
		if not ((c >= 97 and c <= 122) or (c >= 48 and c <= 57) or c == 95):
			seguro = false
			break
	if not seguro:
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		h.update(s.to_utf8_buffer())
		s = "u" + h.finish().hex_encode().substr(0, 16)
	return "user://contas/%s/" % s


static func _gravar_sessao(lembrar: bool) -> void:
	var f := FileAccess.open(SESSAO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"usuario": _usuario, "token": _token, "lembrar": lembrar}))


static func _sal(u: String) -> PackedByteArray:
	var r := await _pedir("/conta/sal?u=%s" % u.strip_edges().uri_encode(), HTTPClient.METHOD_GET)
	var s := str(r.get("sal", ""))
	if not r.get("ok", false) or s.length() != 32:
		return PackedByteArray()
	return s.hex_decode()


static func _pedir(rota: String, metodo: int, corpo := {}) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 20.0
	(Engine.get_main_loop() as SceneTree).root.add_child(http)
	var hd := PackedStringArray(["Content-Type: application/json"])
	if _token != "":
		hd.append("x-conta: " + _token)
	var err := http.request(API + rota, hd, metodo, "" if metodo == HTTPClient.METHOD_GET else JSON.stringify(corpo))
	if err != OK:
		http.queue_free()
		return {"ok": false, "erro": "Sem internet."}
	var res: Array = await http.request_completed
	if is_instance_valid(http):
		http.queue_free()
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "erro": "Sem internet."}
	var j = JSON.parse_string(PackedByteArray(res[3]).get_string_from_utf8())
	if not j is Dictionary:
		return {"ok": false, "erro": "O servidor de contas ainda não respondeu."}
	if int(res[1]) != 200 and str(j.get("erro", "")) == "":
		j["ok"] = false
		j["erro"] = "O servidor não aceitou o pedido."
	return j


static func _derivar(senha: String, sal: PackedByteArray) -> String:
	# em fatias, para a tela não congelar enquanto a senha é embaralhada
	var chave := senha.to_utf8_buffer()
	var bloco := _hmac(chave, _juntar(sal, PackedByteArray([0, 0, 0, 1])))
	var acc := bloco.duplicate()
	for i in range(1, ITER):
		bloco = _hmac(chave, bloco)
		for k in acc.size():
			acc[k] = acc[k] ^ bloco[k]
		if i % 40 == 0:
			await Engine.get_main_loop().process_frame
	return acc.hex_encode()


## HMAC-SHA256. O Godot 4.4 não traz o PBKDF2 pronto; _derivar usa isto.
static func _hmac(chave: PackedByteArray, msg: PackedByteArray) -> PackedByteArray:
	var k := chave
	if k.size() > 64:
		var hc := HashingContext.new()
		hc.start(HashingContext.HASH_SHA256)
		hc.update(k)
		k = hc.finish()
	k = k.duplicate()
	k.resize(64)
	var ipad := PackedByteArray()
	var opad := PackedByteArray()
	ipad.resize(64)
	opad.resize(64)
	for i in 64:
		ipad[i] = k[i] ^ 0x36
		opad[i] = k[i] ^ 0x5c
	var h1 := HashingContext.new()
	h1.start(HashingContext.HASH_SHA256)
	h1.update(ipad)
	h1.update(msg)
	var interno := h1.finish()
	var h2 := HashingContext.new()
	h2.start(HashingContext.HASH_SHA256)
	h2.update(opad)
	h2.update(interno)
	return h2.finish()


static func _juntar(a: PackedByteArray, b: PackedByteArray) -> PackedByteArray:
	var o := a.duplicate()
	o.append_array(b)
	return o


static func _limpar_nome(nome: String) -> String:
	var t := nome.strip_edges()
	while t.contains("  "):
		t = t.replace("  ", " ")
	return t


static func _rev_arq(vaga: int) -> String:
	return Chars.raiz + "revisao_p%d.txt" % vaga


static func _rev_casa_arq() -> String:
	return Chars.raiz + "revisao_casa.txt"


static func _ler_num(caminho: String) -> int:
	if not FileAccess.file_exists(caminho):
		return 0
	return int(FileAccess.get_file_as_string(caminho).strip_edges())


static func _gravar_num(caminho: String, n: int) -> void:
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f:
		f.store_string(str(n))


static func _b64(caminho: String) -> String:
	if not FileAccess.file_exists(caminho):
		return ""
	return Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(caminho))


static func _gravar_b64(caminho: String, b64: String) -> void:
	if b64 == "":
		return
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f:
		f.store_buffer(Marshalls.base64_to_raw(b64))


static func _copia(caminho: String) -> void:
	if FileAccess.file_exists(caminho):
		DirAccess.copy_absolute(caminho, caminho + ".antes_conta")


static func _copiar(de: String, para: String) -> void:
	if FileAccess.file_exists(de):
		DirAccess.copy_absolute(de, para)


static func _aplicar(vaga: int, r: Dictionary, so_se_mais_novo: bool) -> void:
	var rev := int(r.get("revisao", 0))
	if str(r.get("cfg", "")) != "" and (not so_se_mais_novo or rev > _ler_num(_rev_arq(vaga))):
		_copia(Chars.path(vaga))
		_gravar_b64(Chars.path(vaga), str(r.cfg))
		if str(r.get("mapa", "")) != "":
			_gravar_b64(Chars.mapa(vaga), str(r.mapa))
		_gravar_num(_rev_arq(vaga), rev)
	var rc := int(r.get("revisao_casa", 0))
	if str(r.get("casa", "")) != "" and (not so_se_mais_novo or rc > _ler_num(_rev_casa_arq())):
		_copia(HouseStore.arquivo)
		_gravar_b64(HouseStore.arquivo, str(r.casa))
		_gravar_num(_rev_casa_arq(), rc)
		HouseStore._lido = ""
		HouseStore.carregar()


static func _marca_de(vaga: int) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	for p in [Chars.path(vaga), Chars.mapa(vaga), HouseStore.arquivo]:
		h.update(FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray())
	return h.finish().hex_encode()


static func _recordes(vaga: int) -> Array:
	var c := ConfigFile.new()
	if c.load(Chars.path(vaga)) != OK:
		return []
	var nivel := int(c.get_value("jogador", "nivel", 1))
	var hab = c.get_value("jogador", "habilidades", {})
	var magia := 1
	if hab is Dictionary and hab.get("magia") is Array and not hab.magia.is_empty():
		magia = int(hab.magia[0])
	var out: Array = [{"categoria": "nivel", "valor": nivel}, {"categoria": "magia", "valor": magia}]
	var prof = c.get_value("jogador", "profissoes", {})
	var maior := 1
	if prof is Dictionary:
		var tabela = load("res://scripts/game/profissoes.gd")
		for k in prof:
			var nv: int = tabela.nivel(int(prof[k]))
			maior = maxi(maior, nv)
			if nv > 1:
				out.append({"categoria": "producao:" + str(k), "valor": nv})
	out.append({"categoria": "producao", "valor": maior})
	if Medidor.max_dps > 0:
		out.append({"categoria": "dano", "valor": Medidor.max_dps})
	if Medidor.max_hps > 0:
		out.append({"categoria": "cura", "valor": Medidor.max_hps})
	return out
