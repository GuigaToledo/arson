extends RefCounted
## Guarda da rede de quem hospeda o mundo: nada do que chega de outro jogo é aceito como veio.
## Cada ligação tem a sua conta de ritmo e tamanho; cada campo é conferido (tipo, tamanho, limites) e o que não é
## conhecido fica de fora. Quem insiste em mandar lixo ou inundar é derrubado.
## Sem class_name: quem usa faz preload.

const MSG_MAX := 16000             # bytes por mensagem
const MSGS_S := 150.0              # mensagens por segundo que uma ligação pode mandar sem parar
const MSGS_RAJADA := 500.0         # e de uma vez (o servidor pode ter ficado um instante parado)
const BYTES_S := 150000.0
const BYTES_RAJADA := 600000.0
const FALAS_S := 0.7               # falas no chat por segundo
const FALAS_RAJADA := 4.0
const INFRACOES_MAX := 60.0        # passou disto, a ligação cai

var msgs := MSGS_RAJADA
var bytes := BYTES_RAJADA
var falas := FALAS_RAJADA
var infracoes := 0.0
var motivo := ""
var _t := Time.get_ticks_msec()


func _correr() -> void:
	var agora := Time.get_ticks_msec()
	var dt := (agora - _t) / 1000.0
	_t = agora
	msgs = minf(MSGS_RAJADA, msgs + dt * MSGS_S)
	bytes = minf(BYTES_RAJADA, bytes + dt * BYTES_S)
	falas = minf(FALAS_RAJADA, falas + dt * FALAS_S)
	infracoes = maxf(0.0, infracoes - dt * 0.5)


## Uma mensagem deste tamanho pode ser lida agora?
func passa(tam: int) -> bool:
	_correr()
	msgs -= 1.0
	bytes -= tam
	if tam > MSG_MAX:
		infracao("mensagem grande demais", 10.0)
		return false
	if msgs < 0.0 or bytes < 0.0:
		msgs = maxf(msgs, -20.0)
		bytes = maxf(bytes, -20000.0)
		infracao("mensagens demais", 1.0)
		return false
	return true


func pode_falar() -> bool:
	_correr()
	if falas < 1.0:
		return false
	falas -= 1.0
	return true


func infracao(por: String, peso := 1.0) -> void:
	infracoes += peso
	motivo = por


func derrubar() -> bool:
	return infracoes >= INFRACOES_MAX


# ------------------------------------------------------------ limpeza dos valores
static func num(v, de := -1.0e12, ate := 1.0e12, senao := 0.0) -> float:
	if not (v is float or v is int):
		return senao
	var f := float(v)
	return clampf(f, de, ate) if is_finite(f) else senao


## Texto de uma linha: sem caracteres de controle ou invisíveis e sem colchetes (o chat e os painéis usam BBCode).
static func texto(v, n: int) -> String:
	if not (v is String or v is StringName):
		return ""
	var s := str(v).substr(0, n * 2)
	var out := ""
	for i in s.length():
		var u := s.unicode_at(i)
		if u < 32 or (u >= 127 and u < 160) or (u >= 0x200B and u <= 0x200F) or (u >= 0x2028 and u <= 0x202E) or (u >= 0x2060 and u <= 0x206F) or u == 0xFEFF:
			continue
		out += "(" if u == 91 else (")" if u == 93 else s[i])
	return out.strip_edges().substr(0, n)


## Só letras, números e os sinais dos nossos códigos ("necro:osso", "conj_12").
static func codigo(v, n: int) -> String:
	if not (v is String or v is StringName):
		return ""
	var s := str(v).substr(0, n)
	for i in s.length():
		var u := s.unicode_at(i)
		if not (u >= 48 and u <= 58 or u >= 65 and u <= 90 or u >= 97 and u <= 122 or u == 95 or u == 45 or u == 46):
			return ""
	return s


## Qualquer valor de JSON, podado: até 4 níveis, 64 itens por lista, 200 letras por texto.
static func limpa(v, prof := 0):
	match typeof(v):
		TYPE_BOOL:
			return v
		TYPE_INT, TYPE_FLOAT:
			return num(v)
		TYPE_STRING:
			return texto(v, 200)
		TYPE_ARRAY:
			var l := []
			if prof < 4:
				for x in (v as Array).slice(0, 64):
					l.append(limpa(x, prof + 1))
			return l
		TYPE_DICTIONARY:
			var d := {}
			if prof < 4:
				for k in v:
					if d.size() >= 64:
						break
					d[texto(k, 60)] = limpa(v[k], prof + 1)
			return d
	return null


## O que cada evento de jogador pode levar. O valor diz o tipo: 0.0 número, "" código, false sim/não, [] lista de números.
## null = passa pela poda geral (troca e leilão conferem o resto por conta própria).
const CAMPOS := {
	"dmg": {"i": 0.0, "n": 0.0},
	"cap": {"i": 0.0},
	"solta": {"i": 0.0},
	"rede": {"i": 0.0, "h": false},
	"cova": {"x": 0.0, "y": 0.0},
	"fx": {"i": 0.0, "el": "", "p": 0.0, "h": false, "k": 1.0},
	"cc": {"i": 0.0, "c": "", "d": 0.0, "v": 0.0, "x": 0.0, "y": 0.0},
	"sp": {"id": "", "c": "", "up": 0.0, "f": "", "rm": 1.0, "v": "", "ax": 0.0, "ay": 0.0, "dx": 0.0, "dy": 0.0, "gx": 0.0, "gy": 0.0,
		"ti": 0.0, "du": 0.0, "di": 0.0, "ec": 0.0, "g": 0.0, "tis": [], "cs": []},
	"ally": null,
	"pinv": null,
	"pvp": {"to": "", "f": 0.0, "k": "", "d": 0.0},
	"troca": null,
	"leilao": null,
	"comuna": null,
	"gm": null,
}


## O evento só com os campos conhecidos e no tipo certo. {} = recusado.
static func evento(e) -> Dictionary:
	if not e is Dictionary:
		return {}
	var t := codigo(e.get("t", ""), 8)
	if not CAMPOS.has(t):
		return {}
	var forma = CAMPOS[t]
	if forma == null:
		var g: Dictionary = limpa(e)
		g["t"] = t
		return g
	var out := {"t": t}
	for k in forma:
		if not e.has(k):
			continue
		var modelo = forma[k]
		var v = e[k]
		if modelo is float:
			if not (v is float or v is int):
				return {}
			out[k] = num(v)
		elif modelo is bool:
			out[k] = v if v is bool else num(v) != 0.0
		elif modelo is Array:
			var l := []
			if v is Array:
				for x in (v as Array).slice(0, 48):
					if x is Array:      # pares [x, y]
						l.append((x as Array).slice(0, 4).map(func(y): return num(y)))
					else:
						l.append(num(x))
			out[k] = l
		else:
			out[k] = codigo(v, 40)
	return out


## A conta que prova que alguém tem uma chave, sem mostrá-la.
static func prova(chave: String, nonce: String, uid: String) -> String:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, chave.to_utf8_buffer(), ("arson-gm|%s|%s" % [nonce, uid]).to_utf8_buffer()).hex_encode()


# ------------------------------------------------------------ limites do jogo
## O maior golpe aceito de um jogador deste nível. No nível 500, com o conjunto completo, o maior medido foi de 110 milhões;
## o limite ali é de 300 milhões, para nunca cortar um golpe honesto.
static func dano_max(nivel: int) -> float:
	var n := float(clampi(nivel, 1, NIVEL_DANO))      # dizer que é nível 9999 não dá golpe de nível 9999
	return maxf(20000.0, 1200.0 * n * n)


const NIVEL_DANO := 1000


## Nome de jogador limpo. Os nomes da equipe ficam reservados: quem é do servidor aparece com o selo dele.
const RESERVADOS := ["gm", "admin", "administrador", "administracao", "administração", "servidor", "arson", "moderador", "suporte", "sistema"]


static func nome(v) -> String:
	var n := texto(v, 16)
	var limpo := n.to_lower().replace(" ", "").replace("_", "").replace("-", "").replace(".", "")
	return "Viajante" if limpo == "" or RESERVADOS.has(limpo) else n
