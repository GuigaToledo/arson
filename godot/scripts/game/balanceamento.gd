class_name Balanceamento
extends Resource

# --- Fórmula XP (v2) ---
# Mantida até nível 250 para não exigir migração
# Nível 251-500: nova curva com grind crescente

const XP_CURVA_BASE := 120.0
const XP_EXPOENTE := 2.5
const XP_LIMITE_250 := true
const XP_INCREMENTO_250 := 1000.0
const XP_EXPOENTE_250 := 1.3

# XP absoluto para atingir o nível L
# Até 250: curva original 120 * pow(L-1, 2.5)
# Depois 250: XP_250 + 1000 * pow(L-250, 1.3) acumulado
static func xp_para_level(level: int) -> int:
	if level <= 1:
		return 0
	if level <= 250:
		return int(round(XP_CURVA_BASE * pow(level - 1, XP_EXPOENTE)))
	else:
		var xp_250 := int(round(XP_CURVA_BASE * pow(249, XP_EXPOENTE)))
		var incremento := XP_INCREMENTO_250 * pow(level - 250, XP_EXPOENTE_250)
		return xp_250 + int(round(incremento))

# XP acumulada total para um nível (usado para cálculo de diferença)
static func xp_acumulado_total(level: int) -> int:
	return xp_para_level(level)

# --- Números do balanceamento (data/balanceamento.json): defesa híbrida e diferença de nível ---

static var _d: Dictionary = {}
static var _ok := false


static func _dados() -> Dictionary:
	if not _ok:
		_ok = true
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/balanceamento.json"))
		_d = j if j is Dictionary else {}
	return _d


static func _n(grupo: String, chave: String, padrao: float) -> float:
	var g = _dados().get(grupo, {})
	if not g is Dictionary:
		return padrao
	return float(g.get(chave, padrao))


## Defesa de referência de um nível (conjunto completo da curva de itens).
static func defesa_ref(nivel: int) -> float:
	var l: float = float(maxi(1, nivel))
	return _n("defesa", "ref_a", 1.17) * (_n("defesa", "ref_b", 14.0) + _n("defesa", "ref_c", 0.8) * l)


## Golpe já sorteado, depois da curva de nível. Devolve o dano que entra na vida.
## Ordem: proporção com teto, subtração pequena do equipamento, piso, buff, defesa da classe.
static func mitigar(raw: float, nv_monstro: int, def_equip: float, def_hab: int, buff: bool, def_classe: float) -> int:
	var kA := _n("defesa", "kA", 1.5)
	var kK := _n("defesa", "kK", 3.5)
	var m_max := _n("defesa", "m_max", 0.7)
	var k_flat := _n("defesa", "kFlat", 0.1)
	var piso := _n("defesa", "piso", 0.1)
	var ref := defesa_ref(nv_monstro)
	var a: float = def_equip + kA * float(def_hab)
	var k: float = kK * ref
	var m: float = minf(m_max, a / maxf(0.001, a + k))
	var depois: float = raw * (1.0 - m) - k_flat * def_equip
	var n: float = maxf(1.0, maxf(piso * raw, depois))
	if buff:
		n = maxf(1.0, n * 0.8)
	n = maxf(1.0, n / maxf(0.05, def_classe))
	return maxi(1, int(round(n)))


## d = nível do monstro − nível do jogador. Multiplica o dano que o monstro causa.
static func dano_recebido(d: int) -> float:
	var piso := _n("nivel", "piso_in", 0.5)
	var queda := _n("nivel", "queda_in", 0.02)
	if d <= 0:
		return maxf(piso, 1.0 + queda * float(d))
	var teto := _n("nivel", "teto_in", 4.0)
	var a := _n("nivel", "a_in", 0.07)
	var b := _n("nivel", "b_in", 1.1)
	return minf(teto, 1.0 + a * pow(float(d), b))


## Multiplica o dano que o jogador (e a invocação dele) causa no monstro.
static func dano_causado(d: int) -> float:
	if d <= 0:
		return 1.0
	var piso := _n("nivel", "piso_out", 0.25)
	var c := _n("nivel", "c_out", 0.035)
	return maxf(piso, 1.0 / (1.0 + c * float(d)))


## Multiplica a experiência. 0 = monstro cinza, sem experiência.
static func xp_mult(d: int) -> float:
	var cinza := _n("nivel", "xp_cinza", -30.0)
	var cheio := _n("nivel", "xp_cheio", -10.0)
	var x: float = float(d)
	if x < cinza:
		return 0.0
	if x < cheio:
		return (x - cinza) / maxf(0.001, cheio - cinza)
	var neutro := _n("nivel", "xp_neutro_ate", 4.0)
	if x <= neutro:
		return 1.0
	var pico_d := _n("nivel", "xp_pico_d", 10.0)
	var pico := _n("nivel", "xp_pico", 1.24)
	if x <= pico_d:
		return 1.0 + (pico - 1.0) * (x - neutro) / maxf(0.001, pico_d - neutro)
	var queda := _n("nivel", "xp_queda", 0.06)
	var piso := _n("nivel", "xp_piso", 0.4)
	return maxf(piso, pico - queda * (x - pico_d))
