extends Node
## Administração do servidor dedicado: as ordens de quem cuida da máquina (comando "arson"), as da equipe dentro do jogo
## (chave de GM), expulsões, bloqueios, silêncio, eventos, o registro do que aconteceu e o retrato do servidor (estado.json).
## As ordens da máquina chegam como arquivos numa pasta que só ela lê: nenhuma porta fica aberta na internet para isso.
## Sem class_name: quem usa faz preload.

const Guarda := preload("res://scripts/net/net_guarda.gd")
const PASTA := "user://servidor/"
const REGISTRO := PASTA + "registro.log"
const REGISTRO_MAX := 4000000      # bytes; o anterior fica em registro.1.log
const EXPULSO_MIN := 10
const BLOQUEIO_LUGAR := 7 * 86400  # s: o endereço de internet muda de dono, então o bloqueio dele vence antes
const POR_LUGAR := 8               # ligações ao mesmo tempo do mesmo endereço (casa com vários jogadores)
const ENTRADAS_MIN := 30.0         # e por minuto
const CRIATURAS_MAX := 80
const GM_BANE_ATE := 7 * 1440      # minutos: mais que isto, só administrador
## O que cada papel pode pedir de dentro do jogo. A máquina pode tudo.
const DO_GM := ["invasao", "lista", "aviso", "falar", "expulsar", "silenciar", "banir", "desbanir", "banidos", "dar", "criar", "limpar", "renascer", "paralisar", "clima", "hora"]
const DAR_GM := ["curar", "reviver", "teleportar"]

var rede                           # NetSync
var _t_ordens := 0.0
var _t_estado := 0.0
var _t_varre := 0.0
var _banidos: Array = []           # {nome, inst, ipk, ate (0 = sempre), motivo, por, em}
var _mudos: Array = []             # {nome, inst, ate, motivo, por}
var _fora := {}                    # inst ou nome -> até quando (ms) não volta (expulso)
var _entradas := {}                # endereço -> [créditos, ms]
var _suspeito := {}                # uid -> vezes
var _provas := {}                  # uid -> {nonce, nome, erros}
var _criaturas: Array = []
var eventos: Node      # invasões e arena
var _seq := 0
var _xp_ate := 0.0
var _clima := -1
var _hora := -1.0
var _parados := false
var _reinicia := -1.0              # segundos que faltam
var _fechado := false
var _sair := false
var _motivo := ""
var _env := 0
var _rec := 0


func preparar(r) -> void:
	rede = r
	rede.admin = self
	eventos = load("res://scripts/net/eventos.gd").new()
	eventos.adm = self
	add_child(eventos)
	for p in ["", "ordens", "respostas", "gm"]:
		DirAccess.make_dir_recursive_absolute(PASTA + p)
	_banidos = _ler(PASTA + "banidos.json", [])
	_mudos = _ler(PASTA + "silenciados.json", [])
	_avisar_rank()
	# ordens que ficaram de antes de ligar não valem mais
	for a in DirAccess.get_files_at(PASTA + "ordens"):
		DirAccess.remove_absolute(PASTA + "ordens/" + a)
	var n = rede._net
	n.porteiro = _porteiro
	n.calado = _calado
	n.ao_derrubar = func(c: Dictionary): registrar("BARRADO %s: %s" % [str(c.get("nome", c.uid)), c.guarda.motivo])
	registrar("SERVIDOR ligou (versão %s)" % n.minha_versao)


# ------------------------------------------------------------ arquivos
func _ler(arq: String, senao):
	if not FileAccess.file_exists(arq):
		return senao
	var v = JSON.parse_string(FileAccess.get_file_as_string(arq))
	return v if typeof(v) == typeof(senao) else senao


## Grava de uma vez: quem lê nunca pega o arquivo pela metade.
func _gravar(arq: String, v) -> void:
	var f := FileAccess.open(arq + ".novo", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(v))
	f.close()
	DirAccess.rename_absolute(arq + ".novo", arq)


func registrar(texto: String) -> void:
	var f := FileAccess.open(REGISTRO, FileAccess.READ_WRITE if FileAccess.file_exists(REGISTRO) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line("%s  %s" % [Time.get_datetime_string_from_system(false, true), texto.replace("\n", " ")])
	var tam := f.get_length()
	f.close()
	if tam > REGISTRO_MAX:
		DirAccess.rename_absolute(REGISTRO, PASTA + "registro.1.log")


# ------------------------------------------------------------ a cada quadro
func _process(delta: float) -> void:
	_t_ordens -= delta
	if _t_ordens <= 0.0:
		_t_ordens = 0.2
		_ver_ordens()
	_t_estado -= delta
	if _t_estado <= 0.0:
		_t_estado = 2.0
		_retrato()
		_vigiar_niveis()
	_t_varre -= delta
	if _t_varre <= 0.0:
		_t_varre = 10.0
		_varrer()
	if _xp_ate > 0.0 and Time.get_unix_time_from_system() >= _xp_ate:
		_xp(1.0, 0)
	if _reinicia >= 0.0:
		_reinicia -= delta
		if _reinicia < 0.0:
			_fechar()


func _ver_ordens() -> void:
	for a in DirAccess.get_files_at(PASTA + "ordens"):
		if not a.ends_with(".json") or a.begins_with("."):
			continue
		var arq := PASTA + "ordens/" + a
		var o = JSON.parse_string(FileAccess.get_file_as_string(arq))
		DirAccess.remove_absolute(arq)
		if not o is Dictionary:
			continue
		var r := executar(o, "máquina (%s)" % Guarda.texto(o.get("de", "?"), 20), "maquina")
		var id := Guarda.codigo(str(o.get("id", "")), 40)
		if id != "" and not "." in id and not ":" in id:
			_gravar(PASTA + "respostas/%s.json" % id, r)


## Respostas já lidas, contas de quem saiu, bloqueios vencidos.
func _varrer() -> void:
	var agora := Time.get_unix_time_from_system()
	for a in DirAccess.get_files_at(PASTA + "respostas"):
		if agora - FileAccess.get_modified_time(PASTA + "respostas/" + a) > 60.0:
			DirAccess.remove_absolute(PASTA + "respostas/" + a)
	var ms := Time.get_ticks_msec()
	for k in _fora.keys():
		if ms > int(_fora[k]):
			_fora.erase(k)
	for k in _entradas.keys():
		if ms - int(_entradas[k][1]) > 120000:
			_entradas.erase(k)
	for g: Dictionary in [_suspeito, _provas]:
		for u in g.keys():
			if not rede.remotes.has(u):
				g.erase(u)
	var nb := _banidos.filter(_vale)
	if nb.size() != _banidos.size():
		_banidos = nb
		_gravar_banidos()
	var nm := _mudos.filter(_vale)
	if nm.size() != _mudos.size():
		_mudos = nm
		_gravar(PASTA + "silenciados.json", _mudos)
	_criaturas = _criaturas.filter(func(m): return is_instance_valid(m))


func _vale(b) -> bool:
	return b is Dictionary and (float(b.get("ate", 0)) <= 0.0 or float(b.ate) > Time.get_unix_time_from_system())


func _retrato() -> void:
	var n = rede._net
	var vivos := 0
	for m in rede._monsters():
		if not m.dead:
			vivos += 1
	var env: int = n._bytes_env
	var rec: int = n._bytes_rec
	_gravar(PASTA + "estado.json", {
		"estado": "aberto" if rede.is_host and rede.net_ready else str(rede.status), "t": Time.get_unix_time_from_system(), "max": n.MAX_PLAYERS, "monstros": vivos,
		"fps": int(Engine.get_frames_per_second()), "kbs_env": roundi((env - _env) / 2048.0), "kbs_rec": roundi((rec - _rec) / 2048.0),
		"memoria": int(OS.get_static_memory_usage() / 1048576.0), "recusadas": n.recusadas, "barradas": n.barradas, "xp": rede.xp_vezes, "jogadores": _lista(),
	})
	_env = env
	_rec = rec


func _lista() -> Array:
	var l := []
	for u: String in rede.remotes:
		var r = rede.remotes[u]
		var c: Dictionary = rede._net._conns.get(rede._net._de_quem(u), {})
		if not is_instance_valid(r) or c.is_empty():
			continue
		var g: Vector2 = Iso.to_grid(r.global_position)
		var ilha: Node = rede.get_parent()
		l.append({"uid": u, "nome": _nome(u), "nivel": r.level, "classe": r.classe, "vida": r.hp_pct, "gx": int(g.x), "gy": int(g.y),
			"lugar": ilha.nome_regiao(r.global_position) if ilha.has_method("nome_regiao") else "", "tempo": int((Time.get_ticks_msec() - int(c.get("desde", 0))) / 1000.0),
			"gm": str(c.get("papel", "")), "mudo": _calado(u), "suspeito": int(_suspeito.get(u, 0)), "versao": str(c.get("v", ""))})
	return l


# ------------------------------------------------------------ quem é quem
func _conexao(u: String) -> Dictionary:
	return rede._net._conns.get(rede._net._de_quem(u), {})


func _nome(u: String) -> String:
	return str(_conexao(u).get("nome", "?"))


## Como o jogador aparece no registro: nome e o começo da identificação da instalação dele.
func _ficha(u: String) -> String:
	var inst: String = rede._net.instalacao_de(u)
	return _nome(u) + (" [%s]" % inst.substr(0, 8) if inst != "" else "")


## O jogador com este nome (inteiro ou o começo dele). Devolve [uid, erro].
func _achar(nome: String) -> Array:
	var q := nome.strip_edges().to_lower()
	if q == "":
		return ["", "Diga o nome do jogador."]
	var parecidos := []
	for u: String in rede.remotes:
		var n := _nome(u).to_lower()
		if n == q or u == nome:
			return [u, ""]
		if n.begins_with(q):
			parecidos.append(u)
	if parecidos.size() == 1:
		return [parecidos[0], ""]
	return ["", "Ninguém online com o nome \"%s\"." % nome if parecidos.is_empty() else "Mais de um jogador começa com \"%s\": %s." % [nome, ", ".join(parecidos.map(_nome))]]


# ------------------------------------------------------------ porta de entrada
## Chamado antes de abrir a ligação. `de` é o que o servidor de salas carimbou: instalação, marca do endereço e nome.
func _porteiro(de: Dictionary) -> bool:
	if _fechado:
		return false
	var inst := str(de.get("inst", ""))
	var lugar := str(de.get("ipk", ""))
	if lugar != "":
		var juntos := 0
		for c in rede._net._conns.values():
			if str(c.get("de", {}).get("ipk", "")) == lugar:
				juntos += 1
		if juntos >= POR_LUGAR:
			return false
		var agora := Time.get_ticks_msec()
		var q: Array = _entradas.get(lugar, [ENTRADAS_MIN, agora])
		q[0] = minf(ENTRADAS_MIN, float(q[0]) + (agora - int(q[1])) / 60000.0 * ENTRADAS_MIN)
		q[1] = agora
		_entradas[lugar] = q
		if float(q[0]) < 1.0:
			return false
		q[0] = float(q[0]) - 1.0
	# bloqueado: a ligação abre só para ele saber por quê
	var b := _bloqueio(inst, lugar, "")
	if not b.is_empty():
		de["fora"] = _texto_bloqueio(b)
	elif inst != "" and Time.get_ticks_msec() < int(_fora.get(inst, 0)):
		de["fora"] = "Você foi expulso há pouco. Tente de novo em alguns minutos."
	return true


func _bloqueio(inst: String, lugar: String, nome: String) -> Dictionary:
	var agora := Time.get_unix_time_from_system()
	for b in _banidos:
		if not _vale(b):
			continue
		if inst != "" and inst == str(b.get("inst", "")):
			return b
		if lugar != "" and lugar == str(b.get("ipk", "")) and agora - float(b.get("em", 0)) < BLOQUEIO_LUGAR:
			return b
		if nome != "" and str(b.get("inst", "")) == "" and nome.to_lower() == str(b.get("nome", "")).to_lower():
			return b
	return {}


func _texto_bloqueio(b: Dictionary) -> String:
	var ate := float(b.get("ate", 0))
	var quando := "para sempre" if ate <= 0.0 else "por mais " + _tempo(int((ate - Time.get_unix_time_from_system()) / 60.0) + 1)
	return "Você está bloqueado neste servidor %s.%s" % [quando, " Motivo: %s" % b.motivo if str(b.get("motivo", "")) != "" else ""]


static func _tempo(minutos: int) -> String:
	if minutos >= 2880:
		return "%d dias" % roundi(minutos / 1440.0)
	if minutos >= 120:
		return "%d horas" % roundi(minutos / 60.0)
	return "%d minuto%s" % [minutos, "" if minutos == 1 else "s"]


func entrou(u: String) -> void:
	var c := _conexao(u)
	var b := _bloqueio(str(c.get("de", {}).get("inst", "")), str(c.get("de", {}).get("ipk", "")), _nome(u))
	if not b.is_empty() or Time.get_ticks_msec() < int(_fora.get(_nome(u).to_lower(), 0)):
		rede._net.expulsar(rede._net._de_quem(u), _texto_bloqueio(b) if not b.is_empty() else "Você foi expulso há pouco. Tente de novo em alguns minutos.", "ban")
		return
	registrar("ENTROU %s" % _ficha(u))
	if rede.xp_vezes != 1.0:
		_avisar(u, {"tipo": "evento_xp", "vezes": rede.xp_vezes, "min": maxi(1, int((_xp_ate - Time.get_unix_time_from_system()) / 60.0))})
	if _clima >= 0:
		_avisar(u, {"tipo": "clima", "e": _clima})
	if _hora >= 0.0:
		_avisar(u, {"tipo": "hora", "f": _hora})


func saiu(u: String) -> void:
	var r = rede.remotes.get(u)
	registrar("SAIU %s" % (str(r.display_name) if is_instance_valid(r) else u))


## Pedido impossível de um jogador (o golpe já foi cortado): fica anotado para a equipe ver.
func suspeita(u: String, texto: String) -> void:
	_suspeito[u] = int(_suspeito.get(u, 0)) + 1
	registrar("SUSPEITO %s: %s" % [_ficha(u), texto])


## O que passa de mão em mão fica anotado: se alguém reclamar de golpe, dá para ver o que houve.
var _trocas := {}                  # "uid|uid" -> o que foi combinado


func troca(u: String, e: Dictionary) -> void:
	var com := str(e.get("to", ""))
	var par := [u, com]
	par.sort()
	var chave := "%s|%s" % par
	match str(e.get("k", "")):
		"fechar":
			if _trocas.size() > 200:
				_trocas.clear()
			_trocas[chave] = "%s deu [%s] e %s deu [%s]" % [_ficha(u), _monte(e, ""), _ficha(com), _monte(e, "2")]
		"aplicar":
			if _trocas.has(chave):
				registrar("TROCA %s" % _trocas[chave])
				_trocas.erase(chave)
		"reverter":
			registrar("TROCA desfeita entre %s e %s" % [_ficha(u), _ficha(com)])


func _monte(e: Dictionary, lado: String) -> String:
	var l := []
	var itens = e.get("itens" + lado)
	if itens is Array:
		for x in (itens as Array).slice(0, 30):
			l.append(_coisa("i", str(x)))
	var saque = e.get("saque" + lado)
	if saque is Dictionary:
		for x in (saque as Dictionary).keys().slice(0, 30):
			l.append("%s ×%d" % [_coisa("m", str(x)), int(Guarda.num(saque[x]))])
	var ouro := int(Guarda.num(e.get("ouro" + lado)))
	if ouro > 0:
		l.append("%d de ouro" % ouro)
	return ", ".join(l) if not l.is_empty() else "nada"


func _coisa(tipo: String, x: String) -> String:
	if tipo == "m":
		return Loot.nome(x) if Loot.DATA.has(x) else Guarda.texto(x, 30)
	var it = ItemDB.get_item(x)
	return str(it.display_name) if it != null else Guarda.texto(x, 30)


func leilao(u: String, e: Dictionary, r: Dictionary) -> void:
	match str(e.get("op", "")):
		"vender":
			registrar("LEILÃO %s anunciou %s ×%d por %d" % [_ficha(u), _coisa(str(e.get("k", "")), str(e.get("x", ""))), int(Guarda.num(e.get("q"), 1, 1.0e6, 1)), int(Guarda.num(e.get("p")))])
		"comprar":
			registrar("LEILÃO %s comprou %s ×%d por %d" % [_ficha(u), _coisa(str(r.k), str(r.x)), int(r.q), int(r.p)])
		"receber":
			if int(r.ouro) > 0 or not r.itens.is_empty() or not r.mats.is_empty():
				registrar("LEILÃO %s recebeu %d de ouro e %d mercadoria(s) de volta" % [_ficha(u), int(r.ouro), r.itens.size() + r.mats.size()])


## Nível que sobe demais de repente, sem presente da equipe: fica anotado.
var _nivel := {}                   # uid -> [nível, ms]
var _presente := {}                # uid -> até quando (ms) o nível pode mudar


func _vigiar_niveis() -> void:
	var agora := Time.get_ticks_msec()
	for u: String in rede.remotes:
		var r = rede.remotes[u]
		if not is_instance_valid(r) or da_equipe_ou_presente(u, agora):
			_nivel.erase(u)
			continue
		var antes: Array = _nivel.get(u, [])
		if antes.is_empty():
			_nivel[u] = [r.level, agora]
			continue
		if r.level > int(antes[0]) + 60:
			suspeita(u, "subiu do nível %d para o %d em %d s" % [int(antes[0]), r.level, int((agora - int(antes[1])) / 1000.0)])
		if r.level > int(antes[0]) + 60 or agora - int(antes[1]) > 60000:
			_nivel[u] = [r.level, agora]
	for g: Dictionary in [_nivel, _presente]:
		for u in g.keys():
			if not rede.remotes.has(u):
				g.erase(u)


func da_equipe_ou_presente(u: String, agora: int) -> bool:
	return rede.da_equipe(u) or agora < int(_presente.get(u, 0))


func _calado(u: String) -> bool:
	if _mudos.is_empty():
		return false
	var inst: String = rede._net.instalacao_de(u)
	for m in _mudos:
		if _vale(m) and (inst != "" and inst == str(m.get("inst", "")) or str(m.get("inst", "")) == "" and _nome(u).to_lower() == str(m.get("nome", "")).to_lower()):
			return true
	return false


# ------------------------------------------------------------ equipe dentro do jogo
## Quem tem uma chave prova que tem, sem mandá-la: o servidor sorteia um número e o jogo devolve a conta feita com a chave.
func do_jogador(u: String, e: Dictionary) -> void:
	var c := _conexao(u)
	if c.is_empty():
		return
	match str(e.get("k", "")):
		"ola":
			var p: Dictionary = _provas.get(u, {"erros": 0})
			p["nonce"] = Crypto.new().generate_random_bytes(24).hex_encode()
			p["nome"] = Guarda.codigo(e.get("n", ""), 16)
			_provas[u] = p
			_gm(u, {"k": "desafio", "x": p.nonce})
		"prova":
			_provar(u, c, str(e.get("h", "")))
		"ordem":
			var papel := str(c.get("papel", ""))
			var o = e.get("o")
			var r := {"ok": false, "msg": "Você não é da equipe deste servidor."}
			if papel != "" and o is Dictionary:
				r = executar(o, "%s %s" % [papel.to_upper(), str(c.get("chave", ""))], papel, u)
			r["k"] = "resp"
			r["id"] = int(Guarda.num(e.get("id")))
			_gm(u, r)


func _gm(u: String, d: Dictionary) -> void:
	d["t"] = "gm"
	rede.send_to(u, d)


func _provar(u: String, c: Dictionary, h: String) -> void:
	var p: Dictionary = _provas.get(u, {})
	if str(p.get("nonce", "")) == "":
		return
	var nome := str(p.nome)
	var nonce := str(p.nonce)
	p["nonce"] = ""                  # cada número só serve uma vez
	var f: Dictionary = _ler(PASTA + "gm/%s.json" % nome, {}) if nome != "" and nome.is_valid_filename() and not "." in nome else {}
	var chave := str(f.get("chave", ""))
	var certo := Guarda.prova(chave if chave.length() == 64 else "x", nonce, u)
	if chave.length() == 64 and h.length() == 64 and Crypto.new().constant_time_compare(certo.to_utf8_buffer(), h.to_utf8_buffer()):
		c["papel"] = "admin" if str(f.get("papel", "")) == "admin" else "gm"
		c["chave"] = nome
		_provas.erase(u)
		registrar("GM %s entrou como %s (chave %s)" % [_ficha(u), c.papel, nome])
		_gm(u, {"k": "ok", "papel": c.papel, "n": nome})
		return
	p["erros"] = int(p.erros) + 1
	registrar("GM RECUSADO %s tentou a chave \"%s\"" % [_ficha(u), nome])
	_gm(u, {"k": "nao"})
	if int(p.erros) >= 3:
		_expulsar(u, "Chave de GM errada.", 30)


# ------------------------------------------------------------ ordens
func executar(o: Dictionary, quem: String, papel: String, de_uid := "") -> Dictionary:
	var op := str(o.get("op", ""))
	if papel == "gm" and (not op in DO_GM or op == "dar" and not str(o.get("tipo", "")) in DAR_GM):
		return {"ok": false, "msg": "Só um administrador pode fazer isso."}
	if papel == "gm" and op == "banir" and (int(Guarda.num(o.get("min"))) <= 0 or int(Guarda.num(o.get("min"))) > GM_BANE_ATE):
		return {"ok": false, "msg": "GM bloqueia por até 7 dias. Mais que isso, só administrador."}
	var r := _fazer(op, o, quem, de_uid)
	if op != "lista" and op != "banidos":
		registrar("ORDEM de %s: %s -> %s" % [quem, _resumo(op, o), r.msg])
	return r


func _resumo(op: String, o: Dictionary) -> String:
	var t := op
	for k in o:
		if not k in ["op", "id", "de"]:
			t += " %s=%s" % [k, Guarda.texto(str(o[k]), 80)]
	return t


func _fazer(op: String, o: Dictionary, quem: String, de_uid: String) -> Dictionary:
	var texto := Guarda.texto(o.get("texto", ""), 200)
	var motivo := Guarda.texto(o.get("motivo", ""), 120)
	var minutos := clampi(int(Guarda.num(o.get("min"))), 0, 5256000)
	match op:
		"lista":
			return {"ok": true, "msg": "", "d": {"jogadores": _lista(), "xp": rede.xp_vezes, "fps": int(Engine.get_frames_per_second()), "parados": _parados, "criaturas": _criaturas.size()}}
		"invasao":
			return {"ok": eventos.comecar_invasao(), "msg": "Invasão chamada (precisa de alguém jogando e de nenhuma em andamento)."}
		"aviso":
			if texto == "":
				return {"ok": false, "msg": "Diga o texto do aviso."}
			_avisar("", {"tipo": "aviso", "texto": texto})
			rede._net.falar_como("Servidor", texto, "srv")
			return {"ok": true, "msg": "Aviso mostrado para %d jogador(es)." % rede.remotes.size()}
		"falar":
			if texto == "":
				return {"ok": false, "msg": "Diga o texto."}
			rede._net.falar_como("Servidor", texto, "srv")
			return {"ok": true, "msg": "Dito no chat."}
		"banidos":
			var l := _banidos.filter(_vale).map(func(b): return "%s  até %s%s (por %s)" % [b.nome, "sempre" if float(b.ate) <= 0.0 else Time.get_datetime_string_from_unix_time(int(b.ate) + int(Time.get_time_zone_from_system().bias) * 60, true),
				"  motivo: %s" % b.motivo if str(b.motivo) != "" else "", b.por])
			return {"ok": true, "msg": "Ninguém bloqueado." if l.is_empty() else "\n".join(l), "d": {"banidos": _banidos.filter(_vale).map(func(b): return {"nome": b.nome, "ate": b.ate, "motivo": b.motivo})}}
		"desbanir":
			return _desbanir(str(o.get("nome", "")))
		"xp":
			var v := clampf(Guarda.num(o.get("vezes"), 0, 20, 1), 0.0, 20.0)
			if v > 1.0 and minutos <= 0:
				return {"ok": false, "msg": "Diga por quanto tempo (ex.: 1h)."}
			_xp(v if v > 0.0 else 1.0, minutos)
			return {"ok": true, "msg": "Experiência de volta ao normal." if v <= 1.0 else "Experiência %s vezes por %s." % [str(v).trim_suffix(".0"), _tempo(minutos)]}
		"criar":
			return _criar(o, de_uid)
		"limpar":
			var n := 0
			for m in _criaturas:
				if is_instance_valid(m):
					m.queue_free()
					n += 1
			_criaturas.clear()
			return {"ok": true, "msg": "%d criatura(s) de evento tirada(s)." % n}
		"renascer":
			var n2 := 0
			for m in rede._monsters():
				if m.dead and not m.gm_unico and not m.reserva:
					m._respawn = 0.0
					n2 += 1
			return {"ok": true, "msg": "%d monstro(s) voltando." % n2}
		"paralisar":
			_paralisar(bool(o.get("v", true)))
			return {"ok": true, "msg": "Monstros parados." if _parados else "Monstros soltos."}
		"clima":
			_clima = clampi(int(Guarda.num(o.get("e"), -1, 40, -1)), -1, 40)
			_avisar("", {"tipo": "clima", "e": _clima})
			return {"ok": true, "msg": "Clima natural para todos." if _clima < 0 else "Clima mudado para todos."}
		"hora":
			_hora = Guarda.num(o.get("f"), -1.0, 0.999, -1.0)
			_avisar("", {"tipo": "hora", "f": _hora})
			return {"ok": true, "msg": "Hora natural para todos." if _hora < 0.0 else "Hora mudada para todos."}
		"avisar_reinicio", "reiniciar":
			_reinicia = clampf(Guarda.num(o.get("seg"), 0, 3600, 15), 0.0, 3600.0)
			_motivo = motivo if motivo != "" else "O servidor vai reiniciar."
			_sair = op == "reiniciar"      # pedido de dentro do jogo: o próprio jogo fecha e a máquina o liga de novo
			_avisar("", {"tipo": "reinicio", "seg": int(_reinicia), "texto": _motivo})
			return {"ok": true, "msg": "Avisado: %d segundos." % int(_reinicia)}
		"gm_revogar":
			return _revogar(str(o.get("nome", "")))
	# daqui em diante, precisa de um jogador que está online
	var ach := _achar(Guarda.texto(o.get("nome", ""), 24))
	if ach[1] != "":
		if op == "banir" and ach[1].begins_with("Ninguém online"):
			return _banir_ausente(Guarda.texto(o.get("nome", ""), 16), minutos, motivo, quem)
		if op == "silenciar" and minutos == 0:
			return _soltar_voz(str(o.get("nome", "")))
		return {"ok": false, "msg": ach[1]}
	var u: String = ach[0]
	var nome := _nome(u)
	if op in ["expulsar", "silenciar", "banir"] and str(_conexao(u).get("papel", "")) == "admin" and de_uid != "":
		return {"ok": false, "msg": "%s é administrador." % nome}
	match op:
		"expulsar":
			_expulsar(u, "Você foi tirado do servidor.%s" % (" Motivo: %s" % motivo if motivo != "" else ""), EXPULSO_MIN)
			return {"ok": true, "msg": "%s saiu e só volta em %d minutos." % [nome, EXPULSO_MIN]}
		"silenciar":
			if minutos == 0:
				return _soltar_voz(nome)
			_mudos.append({"nome": nome, "inst": rede._net.instalacao_de(u), "ate": Time.get_unix_time_from_system() + minutos * 60.0, "motivo": motivo, "por": quem})
			_gravar(PASTA + "silenciados.json", _mudos)
			_avisar(u, {"tipo": "aviso", "texto": "Você ficou sem falar no chat por %s.%s" % [_tempo(minutos), " Motivo: %s" % motivo if motivo != "" else ""]})
			return {"ok": true, "msg": "%s ficou sem chat por %s." % [nome, _tempo(minutos)]}
		"banir":
			var de: Dictionary = _conexao(u).get("de", {})
			_banir(nome, str(de.get("inst", "")), str(de.get("ipk", "")), minutos, motivo, quem)
			_expulsar(u, _texto_bloqueio(_banidos[-1]), 0, "ban")
			return {"ok": true, "msg": "%s bloqueado %s." % [nome, "para sempre" if minutos == 0 else "por " + _tempo(minutos)]}
		"dar":
			return _dar(u, nome, o)
	return {"ok": false, "msg": "Não conheço a ordem \"%s\"." % op}


func _avisar(u: String, d: Dictionary) -> void:
	d["t"] = "adm"
	for x in ([u] if u != "" else rede.remotes.keys()):
		rede.send_to(x, d.duplicate())


func _expulsar(u: String, texto: String, minutos: int, tipo := "expulso") -> void:
	if minutos > 0:
		var inst: String = rede._net.instalacao_de(u)
		_fora[inst if inst != "" else _nome(u).to_lower()] = Time.get_ticks_msec() + minutos * 60000
	rede._net.expulsar(rede._net._de_quem(u), texto, tipo)


func _gravar_banidos() -> void:
	_gravar(PASTA + "banidos.json", _banidos)
	_avisar_rank()


## Manda a lista de banidos para as contas: eles somem do Top Rank enquanto durar o banimento (dono, 25/12/2026).
func _avisar_rank() -> void:
	var senha: String = rede._senha_do_servidor()
	if senha == "":
		return
	var h := HTTPRequest.new()
	h.timeout = 20.0
	add_child(h)
	h.request_completed.connect(func(_r, code, _h, _b):
		if code != 200:
			print("[arson-admin] Top Rank não recebeu os banidos (", code, ")")
		h.queue_free())
	var lista := _banidos.map(func(b): return {"nome": str(b.nome), "ate": float(b.ate)})
	h.request.call_deferred(Conta.API + "/conta/admin", ["content-type: application/json", "x-servidor: " + senha], HTTPClient.METHOD_POST, JSON.stringify({"op": "banidos", "lista": lista}))


func _banir(nome: String, inst: String, lugar: String, minutos: int, motivo: String, por: String) -> void:
	var agora := Time.get_unix_time_from_system()
	_banidos = _banidos.filter(func(b): return _vale(b) and str(b.nome).to_lower() != nome.to_lower())
	_banidos.append({"nome": nome, "inst": inst, "ipk": lugar, "ate": 0 if minutos == 0 else agora + minutos * 60.0, "motivo": motivo, "por": por, "em": agora})
	_gravar_banidos()


func _banir_ausente(nome: String, minutos: int, motivo: String, por: String) -> Dictionary:
	_banir(nome, "", "", minutos, motivo, por)
	return {"ok": true, "msg": "%s não está online: o nome ficou bloqueado %s." % [nome, "para sempre" if minutos == 0 else "por " + _tempo(minutos)]}


func _desbanir(nome: String) -> Dictionary:
	var q := nome.strip_edges().to_lower()
	var antes := _banidos.size()
	_banidos = _banidos.filter(func(b): return str(b.nome).to_lower() != q)
	_fora.clear()
	if _banidos.size() == antes:
		return {"ok": false, "msg": "\"%s\" não está bloqueado." % nome}
	_gravar_banidos()
	return {"ok": true, "msg": "%s pode voltar." % nome}


func _soltar_voz(nome: String) -> Dictionary:
	var antes := _mudos.size()
	_mudos = _mudos.filter(func(m): return str(m.nome).to_lower() != nome.strip_edges().to_lower())
	_gravar(PASTA + "silenciados.json", _mudos)
	return {"ok": _mudos.size() < antes, "msg": "%s voltou a falar." % nome if _mudos.size() < antes else "\"%s\" não estava em silêncio." % nome}


func _dar(u: String, nome: String, o: Dictionary) -> Dictionary:
	var tipo := str(o.get("tipo", ""))
	var v := int(Guarda.num(o.get("valor"), -1.0e9, 1.0e9))
	var d := {"tipo": tipo, "valor": v}
	var feito := ""
	match tipo:
		"ouro":
			if v == 0:
				return {"ok": false, "msg": "Diga a quantidade."}
			feito = "%d de ouro para %s." % [v, nome]
		"nivel", "magia":
			if v < 1 or v > 9999:
				return {"ok": false, "msg": "Nível de 1 a 9999."}
			feito = "%s agora é nível %d%s." % [nome, v, " de magia" if tipo == "magia" else ""]
		"xp":
			if v < 1:
				return {"ok": false, "msg": "Diga quanta experiência."}
			feito = "%d de experiência para %s." % [v, nome]
		"item", "material":
			var id := _item(str(o.get("item", "")))
			if id == "":
				return {"ok": false, "msg": "Não achei o item \"%s\"." % Guarda.texto(o.get("item", ""), 40)}
			d["item"] = id
			if ItemDB.get_item(id) != null:
				d["tipo"] = "item"
				feito = "%s para %s." % [ItemDB.get_item(id).display_name, nome]
			else:
				d["tipo"] = "material"
				d["valor"] = clampi(v, 1, Loot.STACK)
				feito = "%s ×%d para %s." % [Loot.nome(id), d.valor, nome]
		"curar":
			feito = "%s curado." % nome
		"reviver":
			feito = "%s de pé de novo." % nome
		"teleportar":
			var onde := _chao(Vector2(Guarda.num(o.get("x")), Guarda.num(o.get("y"))))
			if onde == Vector2.INF:
				return {"ok": false, "msg": "Ali ninguém pisa."}
			d["x"] = snappedf(onde.x, 0.1)
			d["y"] = snappedf(onde.y, 0.1)
			feito = "%s levado até (%d, %d)." % [nome, int(onde.x), int(onde.y)]
		_:
			return {"ok": false, "msg": "Não sei dar \"%s\"." % tipo}
	if tipo in ["nivel", "xp"]:
		_presente[u] = Time.get_ticks_msec() + 30000
	_avisar(u, d)
	return {"ok": true, "msg": feito}


## O item com este código ou este nome.
func _item(q: String) -> String:
	q = q.strip_edges()
	if ItemDB.get_item(q) != null or Loot.DATA.has(q):
		return q
	var baixo := q.to_lower()
	for id in Loot.DATA:
		if Loot.nome(id).to_lower() == baixo:
			return id
	for id in ItemDB.items:
		if str(ItemDB.items[id].display_name).to_lower() == baixo:
			return id
	return ""


## O quadrado em que dá para pisar mais perto deste (INF = nenhum por perto).
func _chao(g: Vector2) -> Vector2:
	if not Actor.walkable.is_valid() or Actor.walkable.call(Iso.to_screen(g)):
		return g
	for r in range(1, 9):
		for a in 12:
			var q := g + Vector2.from_angle(TAU * a / 12.0) * r
			if Actor.walkable.call(Iso.to_screen(q)):
				return q
	return Vector2.INF


func _xp(vezes: float, minutos: int) -> void:
	rede.xp_vezes = vezes
	_xp_ate = Time.get_unix_time_from_system() + minutos * 60.0 if vezes != 1.0 else 0.0
	_avisar("", {"tipo": "evento_xp", "vezes": vezes, "min": minutos})
	registrar("EVENTO experiência ×%s%s" % [str(vezes), " por %s" % _tempo(minutos) if vezes != 1.0 else " (fim)"])


## Faz aparecer uma criatura para todos. `tipo` é o código dela ou o nome.
func _criar(o: Dictionary, de_uid: String) -> Dictionary:
	var tipo := Guarda.texto(o.get("tipo", ""), 40)
	if not Monster.TYPES.has(tipo):
		var achado := ""
		for k in Monster.TYPES:
			if str(Monster.TYPES[k].get("name", "")).to_lower() == tipo.to_lower():
				achado = k
				break
		if achado == "":
			return {"ok": false, "msg": "Não conheço a criatura \"%s\"." % tipo}
		tipo = achado
	var g := Vector2(Guarda.num(o.get("x")), Guarda.num(o.get("y")))
	if not o.has("x"):
		var r = rede.quem(de_uid)
		if r == null:
			return {"ok": false, "msg": "Diga o lugar (X e Y)."}
		g = Iso.to_grid(r.global_position)
	_criaturas = _criaturas.filter(func(m): return is_instance_valid(m))
	var quantos := clampi(int(Guarda.num(o.get("n"), 1, 50, 1)), 1, 50)
	var nivel := int(Guarda.num(o.get("nivel"), 0, 9999))
	var vida := Guarda.num(o.get("vida"), 0, 1.0e15)
	var n := 0
	for i in quantos:
		if _criaturas.size() >= CRIATURAS_MAX:
			break
		var onde := _chao(g + (Vector2.from_angle(TAU * i / quantos) * maxf(1.5, Guarda.num(o.get("dist"), 0, 20)) if quantos > 1 or o.has("dist") else Vector2.ZERO))
		if onde == Vector2.INF:
			continue
		var m := Monster.new().configure(tipo, Iso.to_screen(onde), false, 999, nivel)
		m.info = m.info.duplicate(true)
		if vida > 0.0:
			m.max_hp = vida
			m.vida_mult = 1.0
			m.hp = vida
		m.info["atk"] = float(m.info.atk) * Guarda.num(o.get("dano"), 0, 1000, 1)
		var comp := str(o.get("comp", ""))
		if comp == "passiva" or comp == "neutra":
			m.info["aggro"] = 0.0
			if comp == "passiva":
				m.info["atk"] = 0.0
		m.gm_unico = true
		_seq += 1
		m.idx = 100000 + _seq
		m.name = "Evento_%d" % _seq
		rede.world.add_child(m)
		m.set_physics_process(not _parados)
		_criaturas.append(m)
		n += 1
	if n == 0:
		return {"ok": false, "msg": "Não coube nenhuma ali (limite de %d ao mesmo tempo)." % CRIATURAS_MAX}
	return {"ok": true, "msg": "%d × %s em (%d, %d)." % [n, Monster.TYPES[tipo].name, int(g.x), int(g.y)]}


func _paralisar(v: bool) -> void:
	_parados = v
	Perf.parados = v                 # quem acorda e adormece os monstros não mexe neles enquanto isso
	for m in rede._monsters():
		m.remove_meta("dormindo")
		m.set_physics_process(not v)


func _revogar(nome: String) -> Dictionary:
	nome = Guarda.codigo(nome, 16)
	var arq := PASTA + "gm/%s.json" % nome
	if nome == "" or "." in nome or not FileAccess.file_exists(arq):
		return {"ok": false, "msg": "Não achei a chave \"%s\"." % nome}
	DirAccess.remove_absolute(arq)
	for c in rede._net._conns.values():
		if str(c.get("chave", "")) == nome:
			c["papel"] = ""
			c["chave"] = ""
			_gm(c.uid, {"k": "fim"})
	return {"ok": true, "msg": "A chave %s não vale mais." % nome}


## Fim da contagem: todos saem avisados e a porta fecha até o jogo ser reiniciado (se ninguém reiniciar, abre de novo).
func _fechar() -> void:
	_fechado = true
	registrar("REINÍCIO: %s" % _motivo)
	for cid in rede._net._conns.keys():
		rede._net.expulsar(cid, _motivo, "reinicio")
	if _sair:
		get_tree().create_timer(1.5).timeout.connect(func(): get_tree().quit())
	get_tree().create_timer(60.0).timeout.connect(func(): _fechado = false)
