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

# --- Defesa Híbrida ---
# kA = 1.5 (ataque), kK = 3.5 (defesa), m_max = 0.7 (teto proporcional)
# kFlat = 0.1 (parte fixa), piso = 0.1 (teto final)
const DEF_K_ATAQUE := 1.5
const DEF_K_DEFESA := 3.5
const DEF_M_MAX := 0.7
const DEF_K_FLAT := 0.1
const DEF_PISO := 0.1

# Defesa híbrida: parte_fixa + min(m_max, def_total / kK)
# Dano recebido = max(1, round(poder * random(0.75, 1.0) - defesa))
# Teto final: dano >= poder * piso
static func calcular_defesa_hibrida(def_total: float) -> float:
	var parte_fixa: float = def_total * DEF_K_FLAT
	var parte_proporcional: float = min(DEF_M_MAX, def_total / DEF_K_DEFESA)
	return parte_fixa + parte_proporcional

# Dano recebido após defesa híbrida
static func calcular_dano_recebido(poder_bruto: float, defesa: float) -> int:
	var def_hibrida: float = calcular_defesa_hibrida(defesa)
	var dano_bruto: float = poder_bruto - def_hibrida
	var minimo: int = max(1, round(poder_bruto * DEF_PISO))
	return max(minimo, round(randf_range(0.75, 1.0) * poder_bruto - def_hibrida))

# --- Diferença de Nível (Contínua) ---
# d <= 0: max(0.5, 1 + 0.02 × d) - dano recebido, XP ganho quando monstro abaixo
# d > 0: 1 / (1 + 0.035 × d) - dano recebido quando monstro acima
# XP para monstro acima: multiplo_recebido * 1.2 (incentivo, mas limitado)

static func multi_bonus_nivel(diferenca: int) -> float:
	"""Multiplicador para dano recebido pelo jogador ou XP ganho.
	d = nível_monstro - nível_jogador (pode ser negativo)"""
	if diferenca <= 0:
		return max(0.5, 1 + 0.02 * diferenca)
	else:
		return max(0.25, 1.0 / (1.0 + 0.035 * diferenca))

static func multi_dano_monstro(diferenca: int) -> float:
	"""Multiplicador para dano que o monstro causa ao jogador.
	d = nível_monstro - nível_jogador"""
	if diferenca <= 0:
		return max(0.5, 1 + 0.02 * diferenca)
	else:
		return min(4.0, 1 + 0.07 * pow(diferenca, 1.1))

static func multi_xp_monstro(diferenca: int) -> float:
	"""Multiplicador para XP ganho ao matar um monstro."""
	var base := multi_bonus_nivel(diferenca)
	if diferenca > 0:
		return base
	return base

# --- Elementos ---
const ELEMENTOS := ["fogo", "lava", "vento", "raio", "agua", "gelo", "terra", "natureza", "luz"]
const ELEMENTO_FRACO := 1.4
const ELEMENTO_RESISTE := 0.55

static func elem_mult(info: Dictionary, els: Array) -> float:
	if els.is_empty():
		return 1.0
	var fr: Array = info.get("fraco", [])
	var rs: Array = info.get("resiste", [])
	var tot := 0.0
	for e in els:
		tot += ELEMENTO_FRACO if fr.has(e) else (ELEMENTO_RESISTE if rs.has(e) else 1.0)
	return tot / float(els.size())

# --- Classe Elementos ---
const CLASSES_ELEMENTOS := {
	"fogo": ["fogo", "lava"],
	"agua": ["agua", "gelo"],
	"vento": ["vento", "raio"],
	"terra": ["natureza", "terra"]
}