extends RefCounted
## Couro: os bichos de pele deixam pele crua da faixa do nível em que caíram; no curtume, 2 peles viram 1 couro curtido.
## O couro serve para as capas dos livros, para os kits de criadouro e plantação e para as armaduras de couro.
## Sem class_name: quem usa faz preload.

const FAIXAS := [1, 30, 70, 120, 150, 180, 250, 350, 400, 450]
const PELES_POR_COURO := 2
const CHANCE := 0.5
## família do desenho -> peles que um bicho comum deixa
const BICHOS := {"rato": 1, "lobo": 1, "cobra": 1, "felino": 1, "lobo_chifre": 1, "cao_infernal": 1, "troll": 1, "troll_caverna": 1, "troll_pedras": 1,
	"urso": 2, "yeti": 2, "minotauro": 2, "dragao": 3}
## peles antigas que o curtume também aceita: id -> faixa
const ANTIGAS := {"pele_lobo": 1, "pele_cobra": 1, "couro_troll": 1, "pele_urso": 30, "pele_pantera": 30, "pele_onca": 30}


static func crua(faixa: int) -> String:
	return "pelecrua_%d" % faixa


static func curtido(faixa: int) -> String:
	return "curtido_%d" % faixa


static func faixa_do_nivel(nivel: int) -> int:
	var f := 1
	for x: int in FAIXAS:
		if nivel >= x:
			f = x
	return f


## Quantas peles este tipo de monstro deixa (0 = não é bicho de pele).
static func peles_do_bicho(mt: Dictionary) -> int:
	return int(BICHOS.get(str(mt.get("sprite", "")).get_base_dir().get_file(), 0))


static func queda(pl, mt: Dictionary, nivel: int, elite: bool) -> void:
	var n := peles_do_bicho(mt)
	var chefe := bool(mt.get("chefe", false))
	if n == 0 or (not chefe and not elite and randf() >= CHANCE):
		return
	pl.add_loot(crua(faixa_do_nivel(nivel)), n * (4 if chefe else (2 if elite else 1)))


## Peles que servem para a faixa: as cruas dela e as antigas equivalentes.
static func peles(pl, faixa: int) -> int:
	var n := int(pl.loot.get(crua(faixa), 0))
	for id: String in ANTIGAS:
		if int(ANTIGAS[id]) == faixa:
			n += int(pl.loot.get(id, 0))
	return n


static func falta(pl, faixa: int) -> String:
	if pl.nivel_de("curtume") < faixa:
		return "curtume nível %d" % faixa
	if peles(pl, faixa) < PELES_POR_COURO:
		return "%d × %s" % [PELES_POR_COURO, Loot.nome(crua(faixa))]
	return ""


static func curtir(pl, faixa: int, quantos: int) -> String:
	var por_que := falta(pl, faixa)
	if por_que != "":
		return "Falta: %s." % por_que
	var n := mini(quantos, peles(pl, faixa) / PELES_POR_COURO)
	if not pl.add_loot(curtido(faixa), n):
		return "Sem espaço na mochila."
	var resta := n * PELES_POR_COURO
	for id: String in [crua(faixa)] + ANTIGAS.keys().filter(func(k): return int(ANTIGAS[k]) == faixa):
		var q := mini(resta, int(pl.loot.get(id, 0)))
		if q > 0:
			pl._tirar_loot(id, q)
			resta -= q
	pl.ganhar_profissao("curtume", "Curtume", (8 + faixa) * n)
	pl.save()
	return "Você curtiu: %d × %s." % [n, Loot.nome(curtido(faixa))]


## Couros de qualquer faixa (os kits aceitam todos; gasta primeiro o mais simples).
static func total(pl) -> int:
	var n := 0
	for f: int in FAIXAS:
		n += int(pl.loot.get(curtido(f), 0))
	return n


static func gastar(pl, quantos: int) -> void:
	for f: int in FAIXAS:
		var q := mini(quantos, int(pl.loot.get(curtido(f), 0)))
		if q > 0:
			pl._tirar_loot(curtido(f), q)
			quantos -= q
