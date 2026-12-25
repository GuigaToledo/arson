extends RefCounted
## As teclas do jogador: uma para cada casa da barra de magias e uma para cada ação. Tudo pode ser trocado em Ajustes, Teclas (ui/menu_teclas.gd).
## Código de uma tecla = tecla física com as máscaras de Shift, Alt e Ctrl; botões do mouse levam a marca MOUSE. 0 = sem tecla.
## O resto do jogo continua perguntando pela tecla original da ação: `canon` traduz a tecla apertada para ela.
## Sem class_name: quem usa faz preload.

const PATH := "user://arson_teclas.cfg"
const MOUSE := 1 << 21
const POR_FILEIRA := 12           # casas com lugar fixo por fileira (Player.POR_FILEIRA); 48 a 55 são as duas a mais de cada uma
const CASAS := 56
const NUMEROS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]
const MODIFICADORES := [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]
## Usadas pelo jogo inteiro: não podem ser trocadas.
const RESERVADAS := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_F11, KEY_F12, KEY_META, KEY_CAPSLOCK, KEY_TAB]
## [id, nome, tecla original]
const ACOES := [
	["cima", "Andar para cima", KEY_W], ["baixo", "Andar para baixo", KEY_S], ["esquerda", "Andar para a esquerda", KEY_A], ["direita", "Andar para a direita", KEY_D],
	["alvo", "Marcar o inimigo perto", KEY_SPACE], ["esquivar", "Esquivar", KEY_SHIFT], ["rede", "Jogar a rede (ou esquivar)", KEY_C], ["corrida", "Corrida automática", KEY_R],
	["vida", "Poção de vida", KEY_Q], ["mana", "Poção de mana", KEY_E], ["perseguir", "Perseguir o alvo", KEY_X], ["pausa", "Ligar e desligar o Grande Sábio", KEY_INSERT],
	["templo", "Voltar ao templo", KEY_T], ["amigo", "Levantar um amigo (segurar)", KEY_F], ["mapa", "Mapa", KEY_M], ["bolsa", "Bolsa", KEY_I],
	["ficha", "Ficha do personagem", KEY_P], ["grupo", "Grupo", KEY_J], ["leilao", "Leilão", KEY_L], ["troca", "Trocar com um jogador", KEY_G],
]
## Jogos prontos de teclas para uma fileira inteira.
const FILEIRAS := ["1 a 0", "Alt + 1 a 0", "Ctrl + 1 a 0", "F1 a F10", "Shift + 1 a 0", "Sem teclas"]

static var casas := {}            # casa -> código, só o que foi trocado
static var acoes := {}            # ação -> código, só o que foi trocado
static var esperando := false     # a tela de teclas está ouvindo: ninguém mais usa a tecla apertada
static var _de_casa := {}         # código -> casa
static var _de_acao := {}         # código -> ação
static var _pronto := false


# ------------------------------------------------------------ guardar
static func _carregar() -> void:
	if _pronto:
		return
	_pronto = true
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		var a = c.get_value("teclas", "casas", {})
		if a is Dictionary:
			for k in a:
				if int(k) >= 0 and int(k) < CASAS:
					casas[int(k)] = int(a[k])
		a = c.get_value("teclas", "acoes", {})
		if a is Dictionary:
			for x: Array in ACOES:
				if a.has(x[0]):
					acoes[x[0]] = int(a[x[0]])
	_mapear()


static func _mapear() -> void:
	_de_casa = {}
	_de_acao = {}
	for x: Array in ACOES:
		if da_acao(x[0]) != 0:
			_de_acao[da_acao(x[0])] = x[0]
	for i in CASAS:
		if da_casa(i) != 0:
			_de_casa[da_casa(i)] = i


static func _guardar() -> void:
	_mapear()
	var c := ConfigFile.new()
	c.set_value("teclas", "casas", casas)
	c.set_value("teclas", "acoes", acoes)
	c.save(PATH)


static func restaurar() -> void:
	casas = {}
	acoes = {}
	_guardar()


# ------------------------------------------------------------ que tecla é de quem
static func pronta(jogo: int, coluna: int) -> int:
	if coluna >= 10 or jogo >= 5:
		return 0
	return KEY_F1 + coluna if jogo == 3 else int(NUMEROS[coluna]) | [0, KEY_MASK_ALT, KEY_MASK_CTRL, 0, KEY_MASK_SHIFT][jogo]


static func original(casa: int) -> int:
	return pronta(int(float(casa) / POR_FILEIRA), casa % POR_FILEIRA) if casa < 4 * POR_FILEIRA else 0


static func da_casa(casa: int) -> int:
	_carregar()
	return int(casas.get(casa, original(casa)))


static func da_acao(id: String) -> int:
	_carregar()
	if acoes.has(id):
		return int(acoes[id])
	for x: Array in ACOES:
		if x[0] == id:
			return int(x[2])
	return 0


static func codigo(kc: int, alt := false, ctrl := false, shift := false) -> int:
	if kc in MODIFICADORES:
		return kc
	# o AltGr, que é Ctrl + Alt, conta como Alt
	return kc | (KEY_MASK_ALT if alt else (KEY_MASK_CTRL if ctrl else 0)) | (KEY_MASK_SHIFT if shift else 0)


static func do_evento(ev: InputEvent) -> int:
	var k := ev as InputEventKey
	if k != null:
		return codigo(k.physical_keycode if k.physical_keycode != 0 else k.keycode, k.alt_pressed, k.ctrl_pressed, k.shift_pressed)
	var mb := ev as InputEventMouseButton
	if mb != null and mb.button_index in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
		return codigo(MOUSE | mb.button_index, mb.alt_pressed, mb.ctrl_pressed, mb.shift_pressed)
	return 0


## Casa da barra desta tecla, ou -1. Com Shift apertado (esquiva) as magias sem Shift continuam valendo, e o teclado numérico faz as vezes de 1 a 8.
static func casa(cod: int) -> int:
	_carregar()
	var kc := cod & KEY_CODE_MASK
	var opcoes := [cod]
	if kc >= KEY_KP_1 and kc <= KEY_KP_8:
		opcoes.append(cod - KEY_KP_1 + KEY_1)
	for o: int in opcoes:
		for c in [o, o & ~KEY_MASK_SHIFT]:
			if _de_casa.has(c):
				return _de_casa[c]
	return -1


static func acao(cod: int) -> String:
	_carregar()
	if _de_acao.has(cod):
		return _de_acao[cod]
	if casa(cod) >= 0:
		return ""
	return str(_de_acao.get(cod & ~(KEY_MASK_SHIFT | KEY_MASK_ALT | KEY_MASK_CTRL), ""))


## A tecla original da ação que esta tecla faz agora (KEY_NONE se ela foi dada a uma magia ou se a ação mudou de tecla).
static func canon(k: InputEventKey) -> int:
	if esperando:
		return KEY_NONE
	var kc: int = k.physical_keycode if k.physical_keycode != 0 else k.keycode
	var a := acao(do_evento(k))
	for x: Array in ACOES:
		if a == x[0]:
			return int(x[2])
		if a == "" and kc == int(x[2]):
			return KEY_NONE
	return KEY_NONE if a == "" and casa(do_evento(k)) >= 0 else kc


static func _apertada(cod: int, exato := true) -> bool:
	var kc := cod & ~(KEY_MASK_SHIFT | KEY_MASK_ALT | KEY_MASK_CTRL)
	if cod == 0:
		return false
	if kc & MOUSE:
		if not Input.is_mouse_button_pressed((kc & ~MOUSE) as MouseButton):
			return false
	elif not Input.is_physical_key_pressed(kc as Key) and not (kc >= KEY_1 and kc <= KEY_8 and Input.is_physical_key_pressed((kc - KEY_1 + KEY_KP_1) as Key)):
		return false
	if not exato:
		return true
	var alt := Input.is_physical_key_pressed(KEY_ALT)
	return alt == bool(cod & KEY_MASK_ALT) and (Input.is_physical_key_pressed(KEY_CTRL) and not alt) == bool(cod & KEY_MASK_CTRL) \
		and (not cod & KEY_MASK_SHIFT or Input.is_physical_key_pressed(KEY_SHIFT))


## A tecla desta ação está segurada agora?
static func segura(id: String) -> bool:
	var cod := da_acao(id)
	return not esperando and _apertada(cod, cod & (KEY_MASK_SHIFT | KEY_MASK_ALT | KEY_MASK_CTRL) != 0)


## Casas da barra com a tecla segurada agora.
static func casas_seguradas() -> Array:
	_carregar()
	var out := []
	if esperando:
		return out
	for cod: int in _de_casa:
		if _apertada(cod):
			# Shift + 1 com casa própria não lança junto a casa do 1 sozinho
			if not cod & KEY_MASK_SHIFT and Input.is_physical_key_pressed(KEY_SHIFT) and _de_casa.has(cod | KEY_MASK_SHIFT):
				continue
			out.append(_de_casa[cod])
	return out


# ------------------------------------------------------------ trocar
## Por que esta tecla não pode ser usada ("" = pode).
static func recusa(cod: int, para_casa: bool) -> String:
	var kc := cod & ~(KEY_MASK_SHIFT | KEY_MASK_ALT | KEY_MASK_CTRL)
	if kc in RESERVADAS or cod == (KEY_F4 | KEY_MASK_ALT) or cod == (KEY_M | KEY_MASK_ALT):
		return "%s é usada pelo jogo ou pelo Windows. Escolha outra." % nome(cod)
	if kc in [KEY_EQUAL, KEY_MINUS, KEY_KP_ADD, KEY_KP_SUBTRACT] and cod == kc:
		return "%s é do zoom. Escolha outra." % nome(cod)
	if para_casa and kc in MODIFICADORES:
		return "Segure %s junto com outra tecla." % nome(cod)
	return ""


## Dá a tecla à casa. Se outra casa a usava, as duas trocam; se era de uma ação, a ação fica sem tecla. Devolve o que mudou, para avisar.
static func por_casa(qual: int, cod: int) -> String:
	_carregar()
	var aviso := ""
	if cod != 0:
		if _de_casa.has(cod) and _de_casa[cod] != qual:
			_por(_de_casa[cod], da_casa(qual))
			aviso = "A outra casa que usava %s ficou com a tecla desta." % nome(cod)
		aviso = _tirar_acao(cod, "", aviso)
	_por(qual, cod)
	_guardar()
	return aviso


static func por_acao(id: String, cod: int) -> String:
	_carregar()
	var aviso := ""
	if cod != 0:
		if _de_casa.has(cod):
			_por(_de_casa[cod], 0)
			aviso = "Uma casa da barra ficou sem tecla: ela usava %s." % nome(cod)
		aviso = _tirar_acao(cod, id, aviso)
	acoes[id] = cod
	_guardar()
	return aviso


static func _por(qual: int, cod: int) -> void:
	if cod == original(qual):
		casas.erase(qual)
	else:
		casas[qual] = cod


static func _tirar_acao(cod: int, menos: String, aviso: String) -> String:
	var dona := str(_de_acao.get(cod, ""))
	if dona == "" or dona == menos:
		return aviso
	acoes[dona] = 0
	for x: Array in ACOES:
		if x[0] == dona:
			return "\"%s\" ficou sem tecla: usava %s." % [x[1], nome(cod)]
	return aviso


## As 14 casas de uma fileira (0 = a de baixo), da esquerda para a direita.
static func fileira(f: int) -> Array:
	return range(f * POR_FILEIRA, (f + 1) * POR_FILEIRA) + [48 + (f + 3) % 4 * 2, 49 + (f + 3) % 4 * 2]


## Que jogo pronto esta fileira usa (-1 = teclas escolhidas à mão).
static func jogo_da_fileira(f: int) -> int:
	var l := fileira(f).map(da_casa)
	for j in FILEIRAS.size():
		if l == range(14).map(func(c): return pronta(j, c)):
			return j
	return -1


## Troca as teclas da fileira inteira; a fileira que usava esse jogo fica com o desta.
static func por_fileira(f: int, jogo: int) -> String:
	var aviso := ""
	var l := fileira(f)
	for c in 14:
		var a := por_casa(l[c], pronta(jogo, c))
		aviso = a if a.begins_with("\"") else aviso
	return aviso


# ------------------------------------------------------------ nomes
static func _tecla(kc: int) -> String:
	if kc & MOUSE:
		return {MOUSE_BUTTON_MIDDLE: "Mouse meio", MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5"}.get(kc & ~MOUSE, "Mouse")
	var fixo := {KEY_SPACE: "Espaço", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_PAUSE: "Pause", KEY_UP: "Cima", KEY_DOWN: "Baixo", KEY_LEFT: "Esquerda", KEY_RIGHT: "Direita",
		KEY_PAGEUP: "PgUp", KEY_PAGEDOWN: "PgDn", KEY_INSERT: "Insert", KEY_DELETE: "Delete", KEY_HOME: "Home", KEY_END: "End", KEY_BACKSPACE: "Apagar"}
	if fixo.has(kc):
		return fixo[kc]
	if kc >= KEY_0 and kc <= KEY_9:
		return str(kc - KEY_0)
	if kc >= KEY_KP_0 and kc <= KEY_KP_9:
		return "Num %d" % (kc - KEY_KP_0)
	# o que está escrito na tecla deste teclado (ABNT, por exemplo)
	var letra: int = DisplayServer.keyboard_get_label_from_physical(kc as Key) if DisplayServer.get_name() != "headless" else kc
	return OS.get_keycode_string((letra if letra != 0 else kc) as Key)


static func nome(cod: int) -> String:
	if cod == 0:
		return "sem tecla"
	return ("Ctrl + " if cod & KEY_MASK_CTRL else "") + ("Alt + " if cod & KEY_MASK_ALT else "") + ("Shift + " if cod & KEY_MASK_SHIFT else "") + _tecla(cod & ~(KEY_MASK_SHIFT | KEY_MASK_ALT | KEY_MASK_CTRL))


## Para o canto da casa: A1, C1, S1, F1, M4.
static func curto(casa_: int) -> String:
	var cod := da_casa(casa_)
	if cod == 0:
		return ""
	var t := _tecla(cod & ~(KEY_MASK_SHIFT | KEY_MASK_ALT | KEY_MASK_CTRL)).replace("Mouse meio", "M3").replace("Mouse ", "M").replace("Num ", "N")
	return ("C" if cod & KEY_MASK_CTRL else "") + ("A" if cod & KEY_MASK_ALT else "") + ("S" if cod & KEY_MASK_SHIFT else "") + t.left(4)


static func da(id: String) -> String:
	return nome(da_acao(id))
