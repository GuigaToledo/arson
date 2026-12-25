extends RefCounted
## Joalheria (docs/producao.md, seção 11): 2 lingotes do metal de joia + gema = anel (1 encaixe)
## ou colar (até 2). O metal depende do conjunto: cobre até o 6, prata até o 8, ouro até o 24,
## platina depois.
## A gema vai escrita no id do item ("anel.3#j.safira.123"), então bolsa, save e troca já servem.
## Sem class_name: quem usa faz preload.

const Posses := preload("res://scripts/game/posses.gd")
const FERRAMENTA := "kit_joalheiro"
const PRECO_KIT := 800
const PRECO_BANCADA := 5000
const LINGOTES := 2
const CHANCE_CHEFE := 0.35
## id -> [nome, nível mínimo do monstro, cor, atributos que aumenta, fração, raridade]
const GEMAS := {
	"quartzo": ["Quartzo", 1, "#dfe8f2", ["vida"], 0.02, "comum"],
	"ametista": ["Ametista", 30, "#a960e0", ["mana"], 0.03, "comum"],
	"topazio": ["Topázio", 70, "#f0b030", ["defesa"], 0.03, "incomum"],
	"safira": ["Safira", 120, "#3a78ff", ["mana"], 0.04, "incomum"],
	"esmeralda": ["Esmeralda", 180, "#30c870", ["vida"], 0.05, "raro"],
	"rubi": ["Rubi", 250, "#e8283c", ["magia"], 0.05, "muito raro"],
	"diamante": ["Diamante", 350, "#f4feff", ["defesa", "vida"], 0.06, "épico"],
	"coracao_fim": ["Coração do Fim", 450, "#ff2a90", ["magia"], 0.08, "lendário"],
	"rubi_sangue": ["Rubi-Sangue", 1, "#d0182c", ["vida", "sangue"], 0.05, "sombria"],
	"perola_osso": ["Pérola de Osso", 1, "#e8dcc0", ["defesa", "osso"], 0.05, "sombria"],
	"onix_sombra": ["Ônix das Sombras", 1, "#8a4dff", ["magia", "sombra"], 0.04, "sombria"],
}
## As que as rochas e os chefes dão, da mais simples à melhor. As três sombrias são lapidadas pelo Necromancer (game/almas.gd).
const COMUNS := ["quartzo", "ametista", "topazio", "safira", "esmeralda", "rubi", "diamante", "coracao_fim"]
const FRACAO_SOMBRIA := 0.10
const BUFFS := {"sangue": "dano de sangue", "osso": "vida e defesa das invocações", "sombra": "dano das invocações"}


static func metal(ordem: int) -> String:
	return "cobre" if ordem <= 6 else ("prata" if ordem <= 8 else ("ouro" if ordem <= 24 else "platina"))


## Gemas escritas no id de uma joia.
static func gemas_de(id: String) -> Array:
	if not id.contains("#j."):
		return []
	return Array(id.get_slice("#j.", 1).split(".")).filter(func(g): return GEMAS.has(g))


## O que uma gema soma numa joia deste nível: {atributo: quanto}.
static func bonus(gema: String, nivel: int) -> Dictionary:
	var l := float(nivel)
	# quanto o personagem tem, mais ou menos, de cada atributo no nível: a fração é sobre isso
	var base := {"vida": 30.0 + 6.0 * l, "mana": 30.0 + 4.0 * l, "defesa": 14.0 + 0.8 * l, "magia": 100.0, "sangue": 60.0 + 0.3 * l, "osso": 60.0 + 0.3 * l, "sombra": 60.0 + 0.3 * l}
	var out := {}
	for a: String in GEMAS[gema][3]:
		out[a] = maxi(1, int(round(float(base[a]) * (FRACAO_SOMBRIA if BUFFS.has(a) else float(GEMAS[gema][4])))))
	return out


## O mesmo por extenso, somando as gemas: "+72 vida, +30 defesa".
static func bonus_texto(gemas: Array, nivel: int) -> String:
	var soma := {}
	for g: String in gemas:
		var b := bonus(g, nivel)
		for a: String in b:
			soma[a] = int(soma.get(a, 0)) + int(b[a])
	var t := PackedStringArray()
	for a: String in soma:
		t.append("+%d%s %s" % [soma[a], "%" if a == "magia" or BUFFS.has(a) else "", BUFFS.get(a, a)])
	return ", ".join(t)


## Soma o bônus das gemas aos atributos da joia (o nível é o do item).
static func aplicar(it: EquipmentItem, id: String) -> void:
	var gemas := gemas_de(id)
	if gemas.is_empty():
		return
	var st: Dictionary = it.stats.duplicate()
	var nomes := PackedStringArray()
	for g: String in gemas:
		var d: Array = GEMAS[g]
		nomes.append(str(d[0]))
		var dela := bonus(g, it.level_req)
		for a: String in dela:
			st[a] = int(st.get(a, 0)) + int(dela[a])
	it.stats = st
	it.display_name = "%s com %s" % [it.display_name, " e ".join(nomes)]
	it.placeholder_accent = Color.html(str(GEMAS[gemas[0]][2]))
	it.detalhes = "%s Engastado com %s." % [it.detalhes, " e ".join(nomes)]


## Gema solta por um monstro: a melhor que o nível dele permite (25% de chance de uma acima).
static func gema_para(nivel: int) -> String:
	var ks := COMUNS
	var i := 0
	for k in ks.size():
		if nivel >= int(GEMAS[ks[k]][1]):
			i = k
	if randf() < 0.25:
		i = mini(i + 1, ks.size() - 1)
	return str(ks[i])


## Gemas vêm das rochas (mineracao.gd) e, às vezes, dos chefes.
static func queda(pl, nivel: int, chefe: bool) -> void:
	if chefe and randf() < CHANCE_CHEFE:
		pl.add_loot("gema_" + gema_para(nivel))


## Por que ainda não dá para fazer ("" = pode). `gemas` = 1 para anel, 1 ou 2 para colar.
static func falta(pl, ordem: int, gemas: Array, colar := false) -> String:
	if not pl.ferramentas.has(FERRAMENTA):
		return "precisa do kit de joalheiro (Borin vende)"
	var nv: int = pl.Series.nivel_confeccao(ordem, "amuleto" if colar else "anel")
	if pl.nivel_de("joalheria") < nv:
		return "joalheria nível %d" % nv
	var m := metal(ordem)
	if Posses.quantos(pl, "lingote_" + m) < LINGOTES:
		return "%d lingotes de %s" % [LINGOTES, m]
	for g: String in gemas:
		if Posses.quantos(pl, "gema_" + g) < gemas.count(g):
			return "%d × %s" % [gemas.count(g), GEMAS[g][0]]
	return ""


## Joia de foco (vai no cajado, na marcenaria): 1 lingote do metal do conjunto + 1 gema.
static func falta_foco(pl, ordem: int, gema: String) -> String:
	if not pl.ferramentas.has(FERRAMENTA):
		return "precisa do kit de joalheiro (Borin vende)"
	var nv: int = pl.Series.nivel_confeccao(ordem, "foco")
	if pl.nivel_de("joalheria") < nv:
		return "joalheria nível %d" % nv
	if Posses.quantos(pl, "lingote_" + metal(ordem)) < 1:
		return "1 lingote de %s" % metal(ordem)
	if Posses.quantos(pl, "gema_" + gema) < 1:
		return "1 × %s" % GEMAS[gema][0]
	return ""


static func criar_foco(pl, ordem: int, gema: String) -> String:
	var por_que := falta_foco(pl, ordem, gema)
	if por_que != "":
		return "Falta: %s." % por_que
	var id := "foco_" + metal(ordem)
	if not Posses.trocar(pl, 0, {"lingote_" + metal(ordem): 1, "gema_" + gema: 1}, func(): return pl.add_loot(id)):
		return "Sem espaço na mochila."
	pl.ganhar_profissao("joalheria", "Joalheria", load("res://scripts/game/profissoes.gd").xp_item(int(load("res://scripts/world/rocha.gd").metais()[metal(ordem)].xp) * 2, pl.Series.nivel_confeccao(ordem, "foco")))
	pl.save()
	return "Você fez: %s." % Loot.nome(id)


static func criar(pl, ordem: int, colar: bool, gemas: Array) -> String:
	var por_que := falta(pl, ordem, gemas, colar)
	if por_que != "":
		return "Falta: %s." % por_que
	var id := "%s.%d#j.%s.%d" % ["amu" if colar else "anel", ordem, ".".join(PackedStringArray(gemas)), randi() % 1000000]
	var gasta := {"lingote_" + metal(ordem): LINGOTES}
	for g: String in gemas:
		gasta["gema_" + g] = gemas.count(g)
	if not Posses.trocar(pl, 0, gasta, func(): return pl.give_item(id)):
		return "Sem espaço na mochila para a joia."
	pl.ganhar_profissao("joalheria", "Joalheria", load("res://scripts/game/profissoes.gd").xp_item(int(load("res://scripts/world/rocha.gd").metais()[metal(ordem)].xp) * 4, pl.Series.nivel_confeccao(ordem, "amuleto" if colar else "anel")))
	pl.save()
	return "Você fez: %s." % ItemDB.get_item(id).display_name
