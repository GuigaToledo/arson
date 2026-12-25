extends RefCounted
## Runas e elementos (docs/producao.md, seção 12). Monstros soltam fragmentos do próprio elemento;
## 4 fragmentos fundem uma runa pequena e 4 runas iguais fundem a do tamanho seguinte. Há 10 graus
## (um a cada 50 níveis). A runa gravada fica escrita no id do item
## ("serie.3.fogo.cajado~fogo-1-0.agua-1-0.123456"), então bolsa, save e troca já servem.
## Sem class_name: quem usa faz preload.

const Series := preload("res://scripts/equipment/item_series.gd")
const Posses := preload("res://scripts/game/posses.gd")
const ELEMENTOS := ["fogo", "lava", "agua", "gelo", "vento", "raio", "terra", "natureza"]
## Só do Necromancer (25/12/2026): sangue (dano de sangue e vida roubada), osso (dano de morte, vida e defesa das invocações) e
## sombra (dano das invocações e um pouco em toda magia dele). Ver SOMBRIO em player_p2.gd.
const SOMBRIOS := ["sangue", "osso", "sombra"]
const NOMES_S := {"sangue": "Sangue", "osso": "Osso", "sombra": "Sombra"}
const CORES_S := {"sangue": Color(0.82, 0.09, 0.17), "osso": Color(0.85, 0.79, 0.64), "sombra": Color(0.54, 0.30, 1.0)}
const FAZ_S := {"sangue": "mais dano e cura das magias de sangue, e cada golpe seu rouba vida", "osso": "mais dano das magias de morte, e invocações com mais vida e defesa",
	"sombra": "mais dano das invocações e um pouco em todas as suas magias"}
const ALMAS := "res://scripts/game/almas.gd"
const GRAUS := 10
const TAMANHOS := ["pequena", "média", "grande", "gigante"]
const ROMANOS := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
const BONUS := [5, 10, 16, 24]     # % de dano do elemento, por tamanho (+3 por grau acima do I)
const RESISTE := [1, 1, 2, 3]      # % de resistência por peça, por tamanho
const TETO_RESISTE := 60
const PARA_FUNDIR := 4
const PECAS_METAL := ["cabeca", "peito", "ombros", "maos", "pernas", "pes"]
const PECAS_PANO := ["capuz", "manto", "luvas", "calca", "sandalias", "capa"]

static var _el_monstro := {}       # nome do monstro -> elemento dele


static func nome_el(el: String) -> String:
	return str(NOMES_S[el]) if NOMES_S.has(el) else str(Spellbook.ELEMENTS[el].nome)


static func cor_el(el: String) -> Color:
	return CORES_S[el] if CORES_S.has(el) else Spellbook.ELEMENTS[el].cor


## Elementos que este personagem usa em runas: os três sombrios são só do Necromancer.
static func elementos_para(pl) -> Array:
	return SOMBRIOS + ELEMENTOS if pl != null and str(pl.get("vocacao")) == "necromancer" else ELEMENTOS


## Elemento de um fragmento ao acaso: para o Necromancer, 6 em 10 são dos dele.
static func sortear(pl) -> String:
	if elementos_para(pl).size() > ELEMENTOS.size() and randf() < 0.6:
		return SOMBRIOS.pick_random()
	return ELEMENTOS.pick_random()


static func frag(el: String, grau: int) -> String:
	return "frag_%s_%d" % [el, grau]


static func runa(el: String, grau: int, tam: int) -> String:
	return "runa_%s_%d_%d" % [el, grau, tam]


static func bonus_pct(grau: int, tam: int) -> int:
	return int(BONUS[tam]) + 3 * (grau - 1)


static func grau_do_nivel(nivel: int) -> int:
	return clampi((nivel - 1) / 50 + 1, 1, 10)


## Cada item fabricado é único (id com número depois do "~"), então dá para ter quantos iguais
## quiser na mochila, para vender, trocar ou só subir o nível da profissão.
static func unico(id: String) -> String:
	return montar_id(id, [], [])


static func base_de(id: String) -> String:
	return id.get_slice("~", 0)


## O que vem depois do "~": runas | páginas escritas | número. (Antes das páginas existirem
## era só "runas.número"; ainda é lido.)
static func escritas_de(id: String) -> Array:
	if not id.contains("~"):
		return []
	return Array(id.get_slice("~", 1).get_slice("|", 1).split(".", false))


static func montar_id(base: String, runas: Array, escritas: Array) -> String:
	var partes := PackedStringArray()
	for r: Array in runas:
		partes.append("%s-%d-%d" % r)
	return "%s~%s|%s|%d" % [base, ".".join(partes), ".".join(PackedStringArray(escritas)), randi() % 1000000]


## Runas gravadas num item: [[elemento, grau, tamanho], ...].
static func runas_de(id: String) -> Array:
	var res := []
	if not id.contains("~"):
		return res
	for parte: String in id.get_slice("~", 1).get_slice("|", 0).split("."):
		var p := parte.split("-")
		if p.size() == 3 and (ELEMENTOS.has(p[0]) or SOMBRIOS.has(p[0])):
			res.append([p[0], clampi(int(p[1]), 1, 10), clampi(int(p[2]), 0, 3)])
	return res


## Conjunto (1 a 50) do item que aceita runas; 0 se não aceita.
## [ordem, elemento ou classe, peça] de uma peça das oficinas: por nível (antiga) ou do conjunto da classe.
static func partes_de(b: String) -> Array:
	var p: Array = Series.partes(b)
	return p if not p.is_empty() else ItemDB.Classe.partes_oficina(b)


static func ordem_do_item(id: String) -> int:
	var b := base_de(id)
	var p := partes_de(b)
	if not p.is_empty():
		return int(p[0]) if p[2] == "cajado" or p[2] == "livro" or PECAS_METAL.has(p[2]) or PECAS_PANO.has(p[2]) or p[2] == "anel" or p[2] == "amuleto" else 0
	if b.begins_with("anel.") or b.begins_with("amu."):
		return int(b.get_slice("#", 0).get_slice(".", 1))
	return 0


## Profissão que fabrica o item: é o nível dela que diz quantos elementos cabem.
static func profissao_de(id: String) -> String:
	if ordem_do_item(id) == 0:
		return ""
	var p := partes_de(base_de(id))
	if p.is_empty() or p[2] == "anel" or p[2] == "amuleto":
		return "joalheria"
	if p[2] == "ombros" and (p[1] == "arcanista" or p[1] == "druida"):
		return "alfaiataria"
	if PECAS_PANO.has(p[2]):
		return "alfaiataria"
	if p[2] == "livro":
		return "encadernacao"
	return "marcenaria" if p[2] == "cajado" else "ferraria"


## Elementos que cabem: 1, mais um a cada 50 níveis da profissão, até os 8.
static func vagas(pl, id: String) -> int:
	return mini(ELEMENTOS.size(), 1 + pl.nivel_de(profissao_de(id)) / 50)


static func grau_maximo(id: String) -> int:
	return grau_do_nivel(ordem_do_item(id) * 10)


## Soma as runas aos atributos do item. No cajado, dão dano (elemento de fora da classe vale um
## pouco em todo o dano e ainda protege); nas armaduras e joias, resistência.
static func aplicar(it: EquipmentItem, id: String) -> void:
	var lista := runas_de(id)
	var escritas := escritas_de(id)
	var p := partes_de(base_de(id))
	if not escritas.is_empty():
		var nomes_p := PackedStringArray()
		for e: String in escritas:
			nomes_p.append(str(load("res://scripts/game/livros.gd").TIPOS.get(e, e)))
		it.detalhes = "%s Páginas: %s (+6%% cada)." % [it.detalhes, ", ".join(nomes_p)]
		it.display_name = "%s ✎%d" % [it.display_name, escritas.size()]
	if lista.is_empty():
		return
	var cajado: bool = not p.is_empty() and (p[2] == "cajado" or p[2] == "livro")
	var meus: Array = (ItemDB.Classe.dados().elementos[p[1]] if ItemDB.Classe.ESTILOS.has(p[1]) else Spellbook.elements_of(str(p[1]))) if cajado else []
	var st: Dictionary = it.stats.duplicate()
	var nomes := PackedStringArray()
	if cajado and p[1] == "necromancer":
		meus = SOMBRIOS
	for r: Array in lista:
		var el: String = r[0]
		var protege := not cajado
		if SOMBRIOS.has(el) and not cajado:      # nas armaduras e joias os sombrios também somam no poder dele
			st[el] = int(st.get(el, 0)) + int(RESISTE[r[2]])
			protege = false
		if cajado:
			var pct := bonus_pct(r[1], r[2])
			if meus.has(el):
				st[el] = int(st.get(el, 0)) + pct
			else:
				st["magia"] = int(st.get("magia", 0)) + int(ceil(pct / 6.0))
				protege = true
		if protege:
			st["res_" + el] = int(st.get("res_" + el, 0)) + int(RESISTE[r[2]])
		nomes.append("%s %s %s" % [nome_el(el), TAMANHOS[r[2]], ROMANOS[r[1]]])
	it.stats = st
	it.display_name = "%s ✦%d" % [it.display_name, lista.size()]
	it.detalhes = "%s Runas: %s." % [it.detalhes, ", ".join(nomes)]


## Fragmentos soltos por um monstro (chamado junto com o resto do saque).
static func queda(pl, mt: Dictionary, nivel: int, elite: bool) -> void:
	var chefe: bool = mt.get("chefe", false)
	if randf() >= (1.0 if chefe else (0.25 if elite else 0.04)):
		return
	var el := str(mt.get("el", ""))
	if not ELEMENTOS.has(el):
		el = sortear(pl)
	var q := 5 + nivel / 55 + randi_range(0, 1) if chefe else (randi_range(1, 3) if elite else 1)
	pl.add_loot(frag(el, grau_do_nivel(nivel)), mini(q, 15))


## Funde fragmentos em runa pequena (tam -1) ou quatro runas no tamanho seguinte.
static func fundir(pl, el: String, grau: int, tam: int) -> String:
	var de := frag(el, grau) if tam < 0 else runa(el, grau, tam)
	var para := runa(el, grau, tam + 1)
	if tam >= TAMANHOS.size() - 1 or Posses.quantos(pl, de) < PARA_FUNDIR:
		return "Faltam: são %d × %s." % [PARA_FUNDIR, Loot.nome(de)]
	var gasta := {de: PARA_FUNDIR}
	if pede_osso(el, tam):
		var osso: String = load(ALMAS).osso_para(pl, grau)
		if osso == "":
			return "Falta: um osso de chefe de nível %d ou mais." % load(ALMAS).NIVEL_OSSO[grau]
		gasta[osso] = 1
	if not Posses.trocar(pl, 0, gasta, func(): return pl.add_loot(para)):
		return "Sem espaço na mochila."
	return "Você fundiu: %s." % Loot.nome(para)


## A runa gigante dos sombrios leva também um osso de chefe (cada chefe deixa o seu).
static func pede_osso(el: String, tam: int) -> bool:
	return SOMBRIOS.has(el) and tam + 1 == TAMANHOS.size() - 1


## Por que esta runa não entra neste item ("" = entra).
static func falta(pl, id: String, el: String, grau: int, tam: int) -> String:
	if profissao_de(id) == "":
		return "este item não aceita runas"
	if SOMBRIOS.has(el):
		var de := partes_de(base_de(id))
		if str(pl.get("vocacao")) != "necromancer" or (not de.is_empty() and de[1] != "necromancer"):
			return "runas de %s só entram nas peças e joias do Necromancer" % nome_el(el).to_lower()
	if Posses.quantos(pl, runa(el, grau, tam)) < 1:
		return "você não tem essa runa"
	if grau > grau_maximo(id):
		return "o item só aceita runas até o grau %s" % ROMANOS[grau_maximo(id)]
	var lista := runas_de(id)
	for r: Array in lista:
		if r[0] == el:
			return "" if bonus_pct(grau, tam) > bonus_pct(r[1], r[2]) else "já tem runa igual ou melhor"
	if lista.size() >= vagas(pl, id):
		return "sem vaga: %s nível %d abre outro elemento" % [profissao_de(id), vagas(pl, id) * 50]
	return ""


## Grava a runa: o item da mochila (vestido ou não) ou do baú troca de id. Devolve a mensagem.
static func gravar(pl, id: String, el: String, grau: int, tam: int) -> String:
	var por_que := falta(pl, id, el, grau, tam)
	if por_que != "" or not Posses.tem_item(pl, id):
		return "Não deu: %s." % (por_que if por_que != "" else "o item não está mais com você")
	var lista := runas_de(id).filter(func(r): return r[0] != el)
	lista.append([el, grau, tam])
	var novo := montar_id(base_de(id), lista, escritas_de(id))
	var it := ItemDB.get_item(novo)
	if it == null:
		return "Não deu para gravar este item."
	if not Posses.trocar(pl, 0, {runa(el, grau, tam): 1}, func(): return Posses.trocar_item(pl, id, novo)):
		return "Não deu para gravar este item."
	var prof := profissao_de(novo)
	pl.ganhar_profissao(prof, prof.capitalize(), 10 * grau * (tam + 1))
	pl.save()
	return "Gravado: %s." % it.display_name


## Quanto do golpe o personagem resiste (0 a 0.6), pelo elemento do monstro que bateu.
static func resistencia(pl, de_quem: String) -> float:
	if _el_monstro.is_empty():
		for k in Monster.TYPES:
			var m: Dictionary = Monster.TYPES[k]
			if ELEMENTOS.has(str(m.get("el", ""))):
				_el_monstro[str(m.name)] = str(m.el)
		_el_monstro[""] = ""
	var el := str(_el_monstro.get(de_quem, ""))
	if el == "":
		return 0.0
	return float(mini(int(pl.gear().get("res_" + el, 0)), TETO_RESISTE)) / 100.0
