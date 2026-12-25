extends RefCounted
## Níveis de profissão (mineração e as próximas), de 1 a 500. Curva do plano (docs/producao.md):
## cerca de 24 horas de trabalho até o 500. Sem class_name: quem usa faz preload.

const MAXIMO := 500

static var _acumulado := PackedInt64Array()


## XP de fazer um item: quanto maior o nível do item, mais XP (nível 50: o dobro; 500: onze vezes),
## para subir mais rápido fazendo itens melhores.
static func xp_item(base: int, nivel_do_item: int) -> int:
	return int(round(float(base) * (1.0 + float(nivel_do_item) / 50.0)))


## XP para subir do nível n para o n + 1.
static func para_subir(n: int) -> int:
	return int(round((8.0 + n) * (7.2 + 0.144 * n)))


static func _tabela() -> PackedInt64Array:
	if _acumulado.is_empty():
		_acumulado = PackedInt64Array([0, 0])  # índice = nível; o nível 1 começa em 0
		var t := 0
		for n in range(1, MAXIMO):
			t += para_subir(n)
			_acumulado.append(t)
	return _acumulado


static func nivel(xp: int) -> int:
	var t := _tabela()
	var i := t.bsearch(xp, false) - 1
	return clampi(i, 1, MAXIMO)


## Quanto do nível atual já foi feito (0 a 1).
static func progresso(xp: int) -> float:
	var n := nivel(xp)
	if n >= MAXIMO:
		return 1.0
	var t := _tabela()
	return clampf(float(xp - t[n]) / float(t[n + 1] - t[n]), 0.0, 1.0)


## Quanto do nível atual estes pontos valem, em %, já no texto ("0,8").
static func parte(xp: int, ganhou: int) -> String:
	var v := 100.0 * ganhou / maxf(1.0, para_subir(nivel(xp)))
	return ("%.1f" % v if v < 10.0 else "%d" % int(v)).replace(".", ",")


## Quanto se aprende: cresce com o nível do ofício e até triplica para quem está com o personagem bem acima dele, para a produção
## acompanhar a caça. Números medidos em ferramentas/projecao_farm.py (docs/projecao-farm.md).
static func ritmo(nivel_oficio: int, nivel_personagem: int) -> float:
	return (1.0 + nivel_oficio * 0.006) * (1.0 + clampf((nivel_personagem - nivel_oficio) * 0.03, 0.0, 2.0))
