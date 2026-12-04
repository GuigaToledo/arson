class_name Rules
extends RefCounted

## MODO TESTE: todos os personagens e magias no nível 100 (não salva no progresso).
## Desligar (false) devolve cada personagem ao nível real.
const TESTE_NIVEL_100 := false
const Balanceamento = preload("res://scripts/game/balanceamento.gd")
## Regras do jogo: níveis, experiência, dano. Distâncias de jogo em tiles (grade).


## Curva de experiência (v2): mantida até nível 250 para compatibilidade com saves.
static func xp_to_reach(lvl: int) -> int:
	return 0 if lvl <= 1 else int(round(120.0 * pow(lvl - 1, 2.5)))

## Curva de experiência estendida (até nível 500). Usa balanceamento centralizado.
## Para níveis 251-500: XP_250 + 1000 * pow(L-250, 1.3) acumulado
static func xp_to_reach_extended(lvl: int) -> int:
	return Balanceamento.xp_para_level(lvl)


## Curva antiga (saves de antes da v2 são convertidos mantendo o nível).
static func xp_to_reach_v1(lvl: int) -> int:
	return 0 if lvl <= 1 else int(round(60.0 * pow(lvl - 1, 2.2)))


static func convert_xp_v1(xp: int) -> int:
	var l := 1
	while xp_to_reach_v1(l + 1) <= xp:
		l += 1
	var a := xp_to_reach_v1(l)
	var b := xp_to_reach_v1(l + 1)
	var f := float(xp - a) / maxf(1.0, float(b - a))
	return xp_to_reach(l) + int(f * float(xp_to_reach(l + 1) - xp_to_reach(l)))


## Faixa de cor do nome: 0 cinza (sem xp), 1 verde claro, 2 verde, 3 amarelo, 4 laranja, 5 vermelho.
## O dano e a experiência usam a curva contínua (nivel_*), não esta faixa.
static func danger(mlvl: int, plvl: int) -> int:
	var d := mlvl - plvl
	if d <= -30:
		return 0
	if d < -10:
		return 1
	if d < 5:
		return 2
	if d < 10:
		return 3
	if d < 20:
		return 4
	return 5


static func danger_color(g: int) -> Color:
	var cores: Array[Color] = [
		Color(0.55, 0.55, 0.58),
		Color(0.72, 0.95, 0.55),
		Color(0.45, 1.0, 0.45),
		Color(1.0, 0.92, 0.35),
		Color(1.0, 0.6, 0.15),
		Color(1.0, 0.22, 0.18),
	]
	return cores[clampi(g, 0, cores.size() - 1)]


## Dano que o monstro causa, já com a curva (d = nível do monstro − nível de quem apanha).
static func nivel_dano_recebido(mlvl: int, plvl: int) -> float:
	return Balanceamento.multi_dano_monstro(mlvl - plvl)


## Dano que o jogador causa no monstro (d = nível do monstro − nível de quem bate).
static func nivel_dano_causado(mlvl: int, plvl: int) -> float:
	return Balanceamento.multi_bonus_nivel(mlvl - plvl)


## Experiência do monstro para quem matou. 0 = cinza, sem experiência.
static func nivel_xp(mlvl: int, plvl: int) -> float:
	return Balanceamento.multi_xp_monstro(mlvl - plvl)


## Defesa híbrida. nv_monstro é o nível de quem bateu (a mesma armadura segura menos um monstro mais forte).
static func mitigar(raw: float, nv_monstro: int, def_equip: float, def_hab: int, buff: bool, def_classe: float) -> int:
	var def_hibrida: float = Balanceamento.calcular_defesa_hibrida(def_equip)
	var dano_bruto: float = raw - def_hibrida
	var minimo: int = max(1, round(raw * Balanceamento.DEF_PISO))
	return max(minimo, round(randf_range(0.75, 1.0) * raw - def_hibrida))


static func level_for(xp: int) -> int:
	var l := 1
	while xp_to_reach(l + 1) <= xp:
		l += 1
	return l


## Distância em tiles entre duas posições de tela.
static func gdist(a: Vector2, b: Vector2) -> float:
	return Iso.to_grid(a).distance_to(Iso.to_grid(b))


## Dano com variação (75% a 100%) menos a defesa, mínimo 1.
## Multiplicador de dano de um monstro contra elementos mágicos (média quando a magia mistura dois):
## fraqueza = x1.4, resistência = x0.55 (campos "fraco" e "resiste" de monstros.json).
const ELEM_FRACO := 1.4
const ELEM_RESISTE := 0.55


static func elem_mult(info: Dictionary, els: Array) -> float:
	if els.is_empty():
		return 1.0
	var fr: Array = info.get("fraco", [])
	var rs: Array = info.get("resiste", [])
	var tot := 0.0
	for e in els:
		tot += ELEM_FRACO if fr.has(e) else (ELEM_RESISTE if rs.has(e) else 1.0)
	return tot / float(els.size())


static func roll(power: float, def := 0.0) -> int:
	return maxi(1, int(round(power * randf_range(0.75, 1.0) - def)))


## Habilidades: pontos para passar do nível l ao l+1 (elementos contam mana gasta; Defesa, golpes levados).
## Nome de uma habilidade: os elementos (fogo, lava, ..., luz) ou Defesa.
static func skill_name(k: String) -> String:
	if k == "defesa":
		return "Defesa"
	if k == "magia":
		return "Nível mágico"
	return str(Spellbook.ELEMENTS[k].nome) if Spellbook.ELEMENTS.has(k) else k.capitalize()


static func skill_need(k: String, l: int) -> int:
	return int(round((10.0 if k == "defesa" else 30.0) * pow(l, 1.5)))


## Zona segura: o calçamento da vila (ninguém ataca nem é atacado ali).
static var safe_check: Callable = Callable()
## Linha de visão (magias não atravessam paredes): definida pelo mapa.
static var sight_check: Callable = Callable()


static func has_sight(a: Vector2, b: Vector2) -> bool:
	return not sight_check.is_valid() or sight_check.call(a, b)


static func is_safe(pos: Vector2) -> bool:
	return safe_check.is_valid() and safe_check.call(pos)


## Nível máximo dos monstros pela distância da vila (em tiles do ponto inicial):
## até 14 tiles só nível 5; depois sobe 1 nível a cada 3,5 tiles.
static var town := Vector2(27, 26)


static func level_cap(grid_pos: Vector2) -> int:
	var d := grid_pos.distance_to(town)
	return 5 if d <= 14.0 else 5 + int((d - 14.0) / 3.5)


## Curvas de vida, ataque e experiência por nível (as mesmas usadas em data/monstros.json).
static func mon_hp(l: float) -> float:
	return 30.0 + 22.0 * l + 1.1 * l * l


static func mon_atk(l: float) -> float:
	return 7.0 + 1.1 * l


static func mon_xp(l: float) -> float:
	return 10.0 + 4.0 * l + 0.6 * l * l


## Continente (até o nível 250): os golpes crescem mais que na ilha, para acompanhar a defesa
## do equipamento, e a experiência dos níveis altos sobe um pouco mais devagar.
static func zona_atk(l: float) -> float:
	return mon_atk(l) * (1.0 + maxf(0.0, l - 10.0) / 110.0)


static func zona_xp(l: float) -> float:
	return mon_xp(l) / (1.0 + maxf(0.0, l - 90.0) / 320.0)


## Nível da área onde um ponto fica (definido pelo mapa; 0 fora do continente).
static var nivel_local: Callable = Callable()
