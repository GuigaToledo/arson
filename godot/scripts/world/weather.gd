class_name Weather
extends Node
## Meteorologia de Arson: máquina de estados com transições coerentes (céu limpo -> nublado -> chuva ->
## tempestade...), temperatura, umidade, vento e visibilidade. É DETERMINÍSTICA: o estado de cada região
## sai só do relógio mundial (WorldTime), do bioma e da estação, então todos os jogadores veem o mesmo
## clima sem trocar nenhuma mensagem pela rede. A parte gráfica fica em WeatherFx (separada).
## Os números (probabilidades, temperaturas por bioma e por estação) estão nas constantes abaixo.

enum E { CEU_LIMPO, PARC_NUBLADO, NUBLADO, ENCOBERTO, NEBLINA, NEVOA_BAIXA, GAROA, CHUVA_LEVE, CHUVA, CHUVA_FORTE,
	TEMPESTADE, VENTANIA, NEVE_LEVE, NEVE_FORTE, GEADA }
const NOMES := ["Céu limpo", "Parcialmente nublado", "Nublado", "Encoberto", "Neblina", "Névoa baixa", "Garoa", "Chuva leve",
	"Chuva moderada", "Chuva intensa", "Tempestade", "Ventania", "Neve leve", "Neve intensa", "Geada"]
enum B { PLANICIE, FLORESTA, MONTANHA, NEVADA, COSTEIRA, PANTANO, DESERTO, VULCANICO, INTERIOR }
const BIOMAS := ["Planície", "Floresta", "Montanha", "Região nevada", "Costa", "Pântano", "Deserto", "Vulcânico", "Interior"]

## Valores alvo de cada estado: [nuvem, chuva, neve, neblina, vento, luz]  (todos de 0 a 1; luz = quanto do sol passa)
const PARAMS := {
	E.CEU_LIMPO: [0.05, 0.0, 0.0, 0.0, 0.15, 1.0],
	E.PARC_NUBLADO: [0.35, 0.0, 0.0, 0.0, 0.25, 0.92],
	E.NUBLADO: [0.65, 0.0, 0.0, 0.05, 0.3, 0.8],
	E.ENCOBERTO: [0.95, 0.0, 0.0, 0.1, 0.3, 0.68],
	E.NEBLINA: [0.5, 0.0, 0.0, 0.7, 0.1, 0.78],
	E.NEVOA_BAIXA: [0.3, 0.0, 0.0, 0.45, 0.08, 0.88],
	E.GAROA: [0.8, 0.22, 0.0, 0.22, 0.2, 0.82],
	E.CHUVA_LEVE: [0.85, 0.42, 0.0, 0.15, 0.3, 0.8],
	E.CHUVA: [0.92, 0.7, 0.0, 0.18, 0.4, 0.76],
	E.CHUVA_FORTE: [1.0, 1.0, 0.0, 0.25, 0.55, 0.7],
	E.TEMPESTADE: [1.0, 1.0, 0.0, 0.3, 0.9, 0.58],
	E.VENTANIA: [0.55, 0.0, 0.0, 0.0, 1.0, 0.85],
	E.NEVE_LEVE: [0.85, 0.0, 0.5, 0.2, 0.2, 0.9],
	E.NEVE_FORTE: [1.0, 0.0, 1.0, 0.4, 0.5, 0.86],
	E.GEADA: [0.2, 0.0, 0.0, 0.3, 0.05, 0.95],
}
## Vizinhos de cada estado: [próximo, peso]. Só há mudanças coerentes; o peso de ficar no mesmo estado é alto,
## então há períodos longos de estabilidade.
const VIZ := {
	E.CEU_LIMPO: [[E.CEU_LIMPO, 6], [E.PARC_NUBLADO, 3], [E.NEBLINA, 0.5], [E.VENTANIA, 0.4], [E.GEADA, 0.3]],
	E.PARC_NUBLADO: [[E.CEU_LIMPO, 2], [E.PARC_NUBLADO, 5], [E.NUBLADO, 3], [E.VENTANIA, 0.5], [E.NEVOA_BAIXA, 0.4]],
	E.NUBLADO: [[E.PARC_NUBLADO, 2], [E.NUBLADO, 5], [E.ENCOBERTO, 2.5], [E.GAROA, 1.2], [E.CHUVA_LEVE, 1.0], [E.NEBLINA, 0.6], [E.VENTANIA, 0.7], [E.NEVE_LEVE, 0.6]],
	E.ENCOBERTO: [[E.NUBLADO, 2], [E.ENCOBERTO, 5], [E.GAROA, 2], [E.CHUVA_LEVE, 2], [E.CHUVA, 1], [E.NEVE_LEVE, 1.0]],
	E.NEBLINA: [[E.NEBLINA, 5], [E.NEVOA_BAIXA, 1.5], [E.PARC_NUBLADO, 2], [E.NUBLADO, 1.5], [E.CEU_LIMPO, 1]],
	E.NEVOA_BAIXA: [[E.NEVOA_BAIXA, 4], [E.NEBLINA, 1.5], [E.PARC_NUBLADO, 2], [E.CEU_LIMPO, 1.5]],
	E.GAROA: [[E.GAROA, 4], [E.CHUVA_LEVE, 2.5], [E.NUBLADO, 2], [E.ENCOBERTO, 1]],
	E.CHUVA_LEVE: [[E.CHUVA_LEVE, 4], [E.CHUVA, 2], [E.GAROA, 2], [E.NUBLADO, 2]],
	E.CHUVA: [[E.CHUVA, 4], [E.CHUVA_FORTE, 1.5], [E.CHUVA_LEVE, 2.5], [E.TEMPESTADE, 0.5]],
	E.CHUVA_FORTE: [[E.CHUVA_FORTE, 3.5], [E.TEMPESTADE, 1.5], [E.CHUVA, 3]],
	E.TEMPESTADE: [[E.TEMPESTADE, 3.5], [E.CHUVA_FORTE, 2.5], [E.CHUVA, 1.5]],
	E.VENTANIA: [[E.VENTANIA, 3], [E.NUBLADO, 2], [E.TEMPESTADE, 0.8], [E.PARC_NUBLADO, 2], [E.CEU_LIMPO, 1]],
	E.NEVE_LEVE: [[E.NEVE_LEVE, 4], [E.NEVE_FORTE, 1.5], [E.ENCOBERTO, 2], [E.NUBLADO, 1.5]],
	E.NEVE_FORTE: [[E.NEVE_FORTE, 3.5], [E.NEVE_LEVE, 3], [E.ENCOBERTO, 1]],
	E.GEADA: [[E.GEADA, 4], [E.CEU_LIMPO, 2], [E.NEBLINA, 1.5], [E.PARC_NUBLADO, 1.5]],
}
## Por bioma: temperatura média (°C), umidade base, e multiplicadores de chuva, neblina, vento e tempestade.
const PERFIL := {
	B.PLANICIE: {"t": 18.0, "u": 0.5, "chuva": 1.0, "nev": 1.0, "vento": 1.0, "temp": 1.0},
	B.FLORESTA: {"t": 15.0, "u": 0.7, "chuva": 1.3, "nev": 1.6, "vento": 0.6, "temp": 1.0},
	B.MONTANHA: {"t": 6.0, "u": 0.55, "chuva": 1.0, "nev": 1.0, "vento": 1.7, "temp": 1.3},
	B.NEVADA: {"t": -6.0, "u": 0.6, "chuva": 0.6, "nev": 1.0, "vento": 1.3, "temp": 0.6},
	B.COSTEIRA: {"t": 19.0, "u": 0.75, "chuva": 1.2, "nev": 1.3, "vento": 1.5, "temp": 1.2},
	B.PANTANO: {"t": 21.0, "u": 0.9, "chuva": 1.4, "nev": 2.2, "vento": 0.4, "temp": 0.8},
	B.DESERTO: {"t": 30.0, "u": 0.15, "chuva": 0.12, "nev": 0.3, "vento": 1.3, "temp": 0.2},
	B.VULCANICO: {"t": 27.0, "u": 0.3, "chuva": 0.3, "nev": 0.6, "vento": 1.1, "temp": 0.5},
	B.INTERIOR: {"t": 16.0, "u": 0.5, "chuva": 0.0, "nev": 0.0, "vento": 0.0, "temp": 0.0},
}
## Por estação (0 primavera, 1 verão, 2 outono, 3 inverno): deslocamento da temperatura e multiplicadores
## de chuva, nuvens, neblina e vento.
const ESTACAO := [
	{"dt": 0.0, "chuva": 1.2, "nuvem": 1.0, "nev": 1.3, "vento": 0.9, "tem": 0.8},
	{"dt": 9.0, "chuva": 0.6, "nuvem": 0.55, "nev": 0.3, "vento": 0.8, "tem": 1.5},
	{"dt": -3.0, "chuva": 1.0, "nuvem": 1.4, "nev": 1.6, "vento": 1.5, "tem": 0.9},
	{"dt": -14.0, "chuva": 0.8, "nuvem": 1.5, "nev": 1.6, "vento": 1.0, "tem": 0.4},
]
const SLOT := 150.0  # segundos de cada passo da máquina (um estado dura pelo menos um passo)
const BLOCO := 24    # passos por bloco: dentro do bloco o clima é encadeado; cada bloco começa de um sorteio fixo

static var inst: Weather
## Painel e comandos de diagnóstico: só no editor, com --meteo ou quando o Game Master está ativo.
static var admin := false
static func dev() -> bool:
	return admin or OS.has_feature("editor") or OS.get_cmdline_user_args().has("--meteo")

## Regiões -> bioma: o jogo consulta o nome da região onde o jogador está.
var regiao_de: Callable
var jogador: Node2D
## Estado atual do jogador (já com a neve no lugar da chuva quando está frio).
var estado := E.CEU_LIMPO
var bioma := B.PLANICIE
## Valores suavizados (mudam aos poucos, nunca de uma vez).
var nuvem := 0.05
var chuva := 0.0
var neve := 0.0
var neblina := 0.0
var vento := 0.15
var luz := 1.0
var temperatura := 18.0
var umidade := 0.5
var visibilidade := 1.0
var vento_dir := Vector2(1, 0)
## Efeito sobre a iluminação do mundo (lido pelo DayNight).
static var tint_luz := Color.WHITE
static var fator_sol := 1.0
## Administrador: estado forçado (-1 = natural) e fim do forçamento (em segundos do relógio, 0 = para sempre).
var forcado := -1
var forcado_ate := 0.0
signal relampago(forca: float)
signal mudou(estado: int)

var _t := 0.0
var _slot_ant := -999999
var _bioma_t := 0.0
var _alvo := [0.05, 0.0, 0.0, 0.0, 0.15, 1.0]
var _lamp_t := 6.0
var _reg_nome := ""


func _ready() -> void:
	inst = self
	_atualizar(true)
	for i in 60:
		_suavizar(1.0)


func _exit_tree() -> void:
	if inst == self:
		inst = null
		tint_luz = Color.WHITE
		fator_sol = 1.0


# ------------------------------------------------------------ simulação
static func _h(a: int, b: int, c: int) -> int:
	var x := (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	x = (x ^ (x >> 13)) * 1274126177
	x = x ^ (x >> 16)
	return x & 0x7fffffff


static func _u(a: int, b: int, c: int) -> float:
	return float(_h(a, b, c) % 100000) / 100000.0


## Bioma a partir do nome da região do mapa.
static func bioma_de(nome: String) -> int:
	var n := nome.to_lower()
	for p in ["caverna", "dentro", "interior", "toca", "covil"]:
		if n.contains(p):
			return B.INTERIOR
	for p in ["tundra", "geleira", "gelad", "glacial", "inverno", "nevad"]:
		if n.contains(p):
			return B.NEVADA
	for p in ["vulc", "caldeira", "lava", "magma", "obsidiana"]:
		if n.contains(p):
			return B.VULCANICO
	for p in ["pântano", "pantano", "brejo", "lodo"]:
		if n.contains(p):
			return B.PANTANO
	for p in ["montanha", "morro", "colina", "penhasc", "pico", "serra", "rocha", "pedra", "trov"]:
		if n.contains(p):
			return B.MONTANHA
	for p in ["floresta", "selva", "bosque", "mata", "assombrada", "carmesim"]:
		if n.contains(p):
			return B.FLORESTA
	for p in ["praia", "costa", "mar", "lago", "vendaval", "porto", "ilha"]:
		if n.contains(p):
			return B.COSTEIRA
	for p in ["deserto", "savana", "areia", "duna"]:
		if n.contains(p):
			return B.DESERTO
	return B.PLANICIE


## Temperatura (°C) de um bioma agora: média + estação + hora do dia (+ efeitos do clima são somados depois).
static func temperatura_base(b: int, estacao: int, hora: float) -> float:
	var t: float = PERFIL[b].t + ESTACAO[estacao].dt
	t += 4.0 * cos((hora - 15.0) / 24.0 * TAU) * (1.6 if b == B.DESERTO else 1.0)
	return t


## Um passo da máquina: do estado anterior, com sorteio fixo do passo, bioma e estação.
static func passo(anterior: int, k: int, b: int, estacao: int, frio: bool) -> int:
	var p: Dictionary = PERFIL[b]
	var s: Dictionary = ESTACAO[estacao]
	var lista: Array = VIZ[anterior]
	var pesos := []
	var soma := 0.0
	for par in lista:
		var e: int = par[0]
		var w := float(par[1])
		if e == anterior:
			w *= 1.0
		elif e in [E.GAROA, E.CHUVA_LEVE, E.CHUVA, E.CHUVA_FORTE]:
			w *= float(p.chuva) * float(s.chuva)
		elif e == E.TEMPESTADE:
			w *= float(p.chuva) * float(s.chuva) * float(p.temp) * float(s.tem)
		elif e in [E.NEBLINA, E.NEVOA_BAIXA]:
			w *= float(p.u) * 1.6 * float(s.nev)
		elif e == E.VENTANIA:
			w *= float(p.vento) * float(s.vento)
		elif e in [E.NEVE_LEVE, E.NEVE_FORTE]:
			w *= (1.6 if frio else 0.0) * float(p.nev) * 0.8
		elif e == E.GEADA:
			w *= 1.0 if frio else 0.0
		elif e in [E.NUBLADO, E.ENCOBERTO, E.PARC_NUBLADO]:
			w *= float(s.nuvem)
		elif e == E.CEU_LIMPO:
			w *= 1.0 / maxf(0.4, float(s.nuvem))
		if p.chuva <= 0.0 and e in [E.GAROA, E.CHUVA_LEVE, E.CHUVA, E.CHUVA_FORTE, E.TEMPESTADE]:
			w = 0.0
		pesos.append(w)
		soma += w
	if soma <= 0.0:
		return anterior
	var r := _u(k, b * 7 + 3, estacao + 11) * soma
	for i in lista.size():
		r -= float(pesos[i])
		if r <= 0.0:
			return int(lista[i][0])
	return anterior


## Estado de um passo do relógio, num bioma: encadeia desde o começo do bloco (sempre o mesmo resultado).
static func estado_no_passo(slot: int, b: int, estacao: int) -> int:
	if b == B.INTERIOR:
		return E.CEU_LIMPO
	var bloco := slot / BLOCO
	var primeiro := bloco * BLOCO
	var frio: bool = PERFIL[b].t + ESTACAO[estacao].dt < 4.0
	var s: int = [E.CEU_LIMPO, E.PARC_NUBLADO, E.NUBLADO, E.PARC_NUBLADO][_h(bloco, b, 5) % 4]
	for k in range(primeiro + 1, slot + 1):
		s = passo(s, k, b, estacao, frio)
	return s


# ------------------------------------------------------------ jogo
func _process(delta: float) -> void:
	_t += delta
	_bioma_t -= delta
	if _bioma_t <= 0.0:
		_bioma_t = 1.5
		_atualizar(false)
	_suavizar(delta)
	if estado == E.TEMPESTADE and chuva > 0.6 and bioma != B.INTERIOR:
		_lamp_t -= delta
		if _lamp_t <= 0.0:
			_lamp_t = randf_range(5.0, 16.0)
			relampago.emit(randf_range(0.5, 1.0))
	else:
		_lamp_t = maxf(_lamp_t, 4.0)


## A precipitação vira neve quando está frio, e a neve vira chuva quando esquenta.
static func pela_temperatura(param: Array, temp: float) -> void:
	if temp <= 0.5 and float(param[1]) > 0.0:
		param[2] = float(param[1]) * 0.9
		param[1] = 0.0
	elif temp > 3.0 and float(param[2]) > 0.0:
		param[1] = float(param[2]) * 0.8
		param[2] = 0.0


func _atualizar(tudo: bool) -> void:
	if regiao_de.is_valid() and jogador != null and is_instance_valid(jogador):
		var nome: String = str(regiao_de.call(jogador.global_position))
		if nome != _reg_nome or tudo:
			_reg_nome = nome
			bioma = bioma_de(nome)
	var est := WorldTime.estacao()
	var agora := WorldTime.agora()
	var slot := int(floor(agora / SLOT))
	var natural := estado_no_passo(slot, bioma, est)
	var e := natural
	if forcado >= 0 and (forcado_ate <= 0.0 or agora < forcado_ate):
		e = forcado
	else:
		forcado = -1
	var param: Array = PARAMS[e].duplicate()
	if bioma == B.INTERIOR:
		param = [0.0, 0.0, 0.0, 0.0, 0.0, 1.0]
	else:
		# clima forçado (GM) vale como foi pedido: neve é neve mesmo no calor
		if forcado < 0:
			pela_temperatura(param, temperatura)
		param[4] = clampf(float(param[4]) * float(PERFIL[bioma].vento), 0.0, 1.0)
		param[3] = clampf(float(param[3]) * (0.7 + float(PERFIL[bioma].u)) * (1.2 if est == 3 or est == 2 else 1.0), 0.0, 1.0)
	_alvo = param
	if e != estado:
		estado = e
		mudou.emit(e)
	# vento: a direção gira devagar, sempre a mesma para todos
	var ang := _u(slot, 91, 17) * TAU
	vento_dir = vento_dir.lerp(Vector2.from_angle(ang), 0.05).normalized()


func _suavizar(delta: float) -> void:
	var k := minf(1.0, delta * 0.18)  # transições lentas (alguns segundos): nada de mudança brusca
	nuvem = lerpf(nuvem, float(_alvo[0]), k)
	chuva = lerpf(chuva, float(_alvo[1]), k)
	neve = lerpf(neve, float(_alvo[2]), k)
	neblina = lerpf(neblina, float(_alvo[3]), k)
	vento = lerpf(vento, float(_alvo[4]), k)
	luz = lerpf(luz, float(_alvo[5]), k)
	var est := WorldTime.estacao()
	var t := temperatura_base(bioma, est, WorldTime.hora())
	t += -2.0 * nuvem - 3.0 * chuva - 4.0 * neve - 1.0 * vento
	temperatura = lerpf(temperatura, t, minf(1.0, delta * 0.3))
	umidade = clampf(float(PERFIL[bioma].u) + 0.4 * chuva + 0.2 * nuvem + 0.2 * neblina, 0.0, 1.0)
	visibilidade = clampf(1.0 - 0.55 * neblina - 0.25 * chuva - 0.3 * neve, 0.2, 1.0)
	# iluminação: nuvens e chuva tiram luz e esfriam um pouco a cor
	var m := luz
	tint_luz = Color(m * (1.0 - 0.05 * nuvem), m, minf(1.0, m * (1.0 + 0.06 * nuvem)))
	fator_sol = clampf(luz * (1.0 - 0.3 * chuva), 0.2, 1.0)


# ------------------------------------------------------------ administração e diagnóstico
## Força um clima por `segundos` (0 = até mudar de novo). Só deve ser chamado por administradores/testes.
func forcar(e: int, segundos := 0.0) -> void:
	forcado = e
	forcado_ate = WorldTime.agora() + segundos if segundos > 0.0 else 0.0
	_atualizar(false)


func natural() -> void:
	forcado = -1
	_atualizar(false)


func descricao() -> String:
	return "%s · %s · %.0f°C · umid %d%% · vento %d%% · vis %d%% · nuvem %d%% chuva %d%% neve %d%% neblina %d%%\n%s %s · %s" % [
		NOMES[estado], BIOMAS[bioma], temperatura, int(umidade * 100), int(vento * 100), int(visibilidade * 100), int(nuvem * 100),
		int(chuva * 100), int(neve * 100), int(neblina * 100), WorldTime.relogio(), WorldTime.nome_estacao(), WorldTime.data_texto()]
