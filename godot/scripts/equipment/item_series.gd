extends RefCounted
## Conjuntos por nível: um a cada 10 níveis, do 10 ao 500, para cada classe. São 50 materiais,
## cada um com cores, formas e brilho próprios; a cor do elemento diferencia as classes.
## Nada disso fica em arquivo: o item é montado pelo id na primeira vez que aparece
## ("serie.<ordem>.<classe>.<peça>"), então bolsa, save, troca e multiplayer funcionam iguais.
## Sem class_name: quem usa faz preload.

const Curva := preload("res://scripts/equipment/item_curva.gd")
const Pilares := preload("res://scripts/game/pilares.gd")
const QUANTOS := 50
const PECAS := ["cabeca", "peito", "ombros", "maos", "pernas", "pes", "capa", "cajado", "livro"]
const CLASSES := ["fogo", "agua", "vento", "terra"]
const COMPLETO := 4
## [nome do material, cor principal, cor do detalhe]
const MATERIAIS := [
	["do Iniciado", Color(0.42, 0.36, 0.27), Color(0.75, 0.66, 0.48)],
	["de Couro Curtido", Color(0.36, 0.2, 0.1), Color(0.72, 0.5, 0.28)],
	["de Bronze", Color(0.5, 0.31, 0.14), Color(0.95, 0.66, 0.3)],
	["do Caçador", Color(0.18, 0.26, 0.13), Color(0.62, 0.5, 0.25)],
	["de Ferro Negro", Color(0.14, 0.14, 0.17), Color(0.5, 0.52, 0.58)],
	["do Peregrino", Color(0.56, 0.48, 0.33), Color(0.35, 0.2, 0.12)],
	["de Aço", Color(0.45, 0.48, 0.55), Color(0.85, 0.88, 0.95)],
	["de Prata Lunar", Color(0.62, 0.66, 0.78), Color(0.85, 0.93, 1.0)],
	["de Osso Antigo", Color(0.72, 0.66, 0.5), Color(0.3, 0.12, 0.08)],
	["de Obsidiana", Color(0.07, 0.05, 0.09), Color(0.65, 0.2, 0.75)],
	["de Jade", Color(0.1, 0.45, 0.3), Color(0.75, 0.95, 0.6)],
	["de Safira", Color(0.07, 0.16, 0.55), Color(0.4, 0.75, 1.0)],
	["de Rubi", Color(0.5, 0.03, 0.08), Color(1.0, 0.45, 0.35)],
	["Sombrio", Color(0.12, 0.07, 0.16), Color(0.45, 0.85, 0.55)],
	["de Mithril", Color(0.5, 0.78, 0.82), Color(0.95, 1.0, 1.0)],
	["do Arquimago", Color(0.2, 0.08, 0.42), Color(1.0, 0.82, 0.35)],
	["de Escama Dracônica", Color(0.34, 0.09, 0.05), Color(0.95, 0.7, 0.3)],
	["Real Dourado", Color(0.82, 0.6, 0.14), Color(1.0, 0.95, 0.65)],
	["do Abismo", Color(0.03, 0.06, 0.12), Color(0.1, 0.85, 0.9)],
	["Estelar", Color(0.1, 0.1, 0.32), Color(0.9, 0.9, 1.0)],
	["de Adamante", Color(0.22, 0.34, 0.3), Color(0.55, 1.0, 0.75)],
	["Ancestral", Color(0.3, 0.22, 0.1), Color(1.0, 0.78, 0.2)],
	["Celestial", Color(0.88, 0.9, 1.0), Color(1.0, 0.85, 0.45)],
	["do Fim dos Tempos", Color(0.08, 0.02, 0.03), Color(1.0, 0.2, 0.12)],
	["da Divindade Elemental", Color(0.96, 0.92, 0.8), Color(1.0, 0.98, 0.85)],
	["dos Ecos", Color(0.30, 0.24, 0.16), Color(1.0, 0.82, 0.50)],
	["das Ruínas", Color(0.40, 0.38, 0.32), Color(0.70, 0.95, 0.75)],
	["do Eco Primordial", Color(0.24, 0.16, 0.10), Color(1.0, 0.66, 0.25)],
	["Ressonante", Color(0.34, 0.20, 0.40), Color(1.0, 0.80, 1.0)],
	["do Vórtice", Color(0.30, 0.04, 0.12), Color(1.0, 0.35, 0.50)],
	["de Cristal", Color(0.45, 0.70, 0.85), Color(0.85, 1.0, 1.0)],
	["Temporal", Color(0.16, 0.22, 0.46), Color(1.0, 0.90, 0.45)],
	["do Cronista", Color(0.52, 0.44, 0.20), Color(0.55, 0.90, 1.0)],
	["Prismático", Color(0.62, 0.42, 0.70), Color(0.60, 1.0, 0.90)],
	["da Eternidade", Color(0.80, 0.78, 0.90), Color(0.60, 0.55, 1.0)],
	["Etéreo", Color(0.30, 0.40, 0.46), Color(0.70, 1.0, 0.95)],
	["das Sombras", Color(0.06, 0.05, 0.10), Color(0.60, 0.35, 0.95)],
	["do Ceifador", Color(0.10, 0.12, 0.10), Color(0.55, 1.0, 0.50)],
	["Espectral", Color(0.40, 0.55, 0.60), Color(0.90, 1.0, 1.0)],
	["do Crepúsculo", Color(0.28, 0.10, 0.24), Color(1.0, 0.55, 0.35)],
	["Pétreo", Color(0.34, 0.36, 0.40), Color(0.75, 0.85, 0.95)],
	["do Gelo Eterno", Color(0.55, 0.78, 0.92), Color(0.95, 1.0, 1.0)],
	["do Titã", Color(0.20, 0.28, 0.40), Color(0.50, 0.85, 1.0)],
	["das Erupções", Color(0.22, 0.08, 0.04), Color(1.0, 0.50, 0.10)],
	["de Basalto Vivo", Color(0.12, 0.10, 0.10), Color(1.0, 0.25, 0.08)],
	["do Caos", Color(0.20, 0.02, 0.22), Color(0.30, 1.0, 0.60)],
	["da Entropia", Color(0.14, 0.18, 0.04), Color(0.90, 1.0, 0.20)],
	["do Avatar", Color(0.46, 0.06, 0.30), Color(1.0, 0.70, 0.20)],
	["do Arauto", Color(0.08, 0.08, 0.12), Color(1.0, 0.30, 0.20)],
	["do Ômega", Color(0.04, 0.02, 0.04), Color(1.0, 0.92, 0.60)],
]
const CLASSE := {
	"fogo": {"sufixo": "das Chamas", "cor": Color(1.0, 0.42, 0.08)},
	"agua": {"sufixo": "das Marés", "cor": Color(0.25, 0.68, 1.0)},
	"vento": {"sufixo": "da Tempestade", "cor": Color(0.68, 0.85, 1.0)},
	"terra": {"sufixo": "das Raízes", "cor": Color(0.45, 0.82, 0.25)},
}
const SLOTS := {"cabeca": EquipSlot.Slot.HEAD, "peito": EquipSlot.Slot.CHEST, "ombros": EquipSlot.Slot.SHOULDERS,
	"maos": EquipSlot.Slot.HANDS, "pernas": EquipSlot.Slot.LEGS, "pes": EquipSlot.Slot.FEET, "capa": EquipSlot.Slot.CAPE,
	"cajado": EquipSlot.Slot.MAIN_HAND, "livro": EquipSlot.Slot.OFF_HAND,
	"capuz": EquipSlot.Slot.HEAD, "manto": EquipSlot.Slot.CHEST, "luvas": EquipSlot.Slot.HANDS,
	"calca": EquipSlot.Slot.LEGS, "sandalias": EquipSlot.Slot.FEET}
## Peças de pano (alfaiataria): contam para o mesmo conjunto, com mais magia e menos resistência.
const PANO := {"capuz": "hood", "manto": "robe", "luvas": "gloves", "calca": "pants", "sandalias": "sandals"}
## estilo desenhado -> [nome da peça, item que empresta o ícone]
const ESTILOS := {
	"hood": ["Capuz", "capuz_aprendiz"], "helm": ["Elmo", "elmo_ferro"], "circlet": ["Diadema", "diadema_arcano"],
	"wizardhat": ["Chapéu", "chapeu_feiticeiro"], "turban": ["Turbante", "turbante_mistico"],
	"robe": ["Manto", "manto_mistico"], "vest": ["Peitoral", "peitoral_couro"], "pauldron": ["Ombreiras", "ombreiras_ferro"],
	"gloves": ["Luvas", "luvas_couro"], "pants": ["Calças", "calca_tecido"], "kilt": ["Saiote", "saia_lobo_infernal"],
	"wolfskirt": ["Saia de Peles", "saia_lobo_infernal"], "boots": ["Botas", "botas_couro"], "sandals": ["Sandálias", "sandalias"],
	"cape": ["Capa", "capa_viagem"], "wolfcape": ["Manto de Peles", "capa_lobo_infernal"],
	"staff": ["Cajado", "cajado_brasa"], "rod": ["Cetro", "cajado_mare"], "wand": ["Varinha", "varinha_aprendiz"],
	"book": ["Grimório", "grimorio_chamas"], "mimic": ["Tomo Vivo", "tomo_ancestral"],
	"plate": ["Peitoral de Guerra", "chefe_peitoral_orc"], "greaves": ["Grevas", "calca_tecido"],
	"gauntlets": ["Manoplas", "luvas_couro"], "sabatons": ["Botas de Ferro", "botas_couro"],
}


## A partir deste conjunto (nível 50) cajados e livros usam os modelos 3D realistas.
const COM_MODELO := 5
const MODELOS := {
	"fogo": ["cajado_brasa", "grimorio_chamas"], "agua": ["cajado_mare", "grimorio_mares"],
	"vento": ["cajado_tempestade", "grimorio_tempestade"], "terra": ["cajado_raiz", "grimorio_raizes"],
}


## Modelo 3D próprio de um cajado ou livro de nível alto ("" = desenho da forma, tingido).
## Os últimos conjuntos usam o Cajado do Lich e o Tomo Ancestral.
static func modelo(ordem: int, classe: String, peca: String) -> String:
	if ordem < COM_MODELO or (peca != "cajado" and peca != "livro"):
		return ""
	if peca == "cajado":
		return "chefe_cajado_lich" if ordem >= 22 else str(MODELOS[classe][0])
	return "tomo_ancestral" if ordem >= 18 else str(MODELOS[classe][1])


## Nível de confecção: dentro de cada conjunto sobe de 1 a 10 (o conjunto seguinte começa no 11):
## joias no começo, armaduras no meio, livro e cajado por último.
const NIVEL_PECA := {"anel": 1, "amuleto": 2, "pes": 3, "sandalias": 3, "maos": 4, "luvas": 4, "cabeca": 5, "capuz": 5,
	"ombros": 6, "capa": 6, "pernas": 7, "calca": 7, "peito": 8, "manto": 8, "livro": 9, "cajado": 10, "foco": 10}


static func nivel_confeccao(ordem: int, peca: String) -> int:
	if ordem <= 1:      # o primeiro conjunto se faz inteiro desde o nível 1 do ofício (é o do treinamento)
		return 1
	# a varinha (e a pedra dela) abre cada conjunto: a primeira se faz no nível 1, a segunda no 10, e assim por diante
	if peca == "cajado" or peca == "foco":
		return maxi(1, (ordem - 1) * 10)
	return (ordem - 1) * 10 + int(NIVEL_PECA.get(peca, 10))


static func nivel(ordem: int) -> int:
	return ordem * 10


static func id_de(ordem: int, classe: String, peca: String) -> String:
	return "serie.%d.%s.%s" % [ordem, classe, peca]


## [ordem, classe, peça] de um id de conjunto por nível, ou vazio.
static func partes(id: String) -> Array:
	if not id.begins_with("serie."):
		return []
	var p := id.get_slice("~", 0).get_slice("#", 0).split(".")
	if p.size() != 4:
		return []
	var t := int(p[1])
	# Etapa 8: `fogo+agua` no lugar da classe pede uma peça com os elementos dos dois pilares.
	# A classe antiga continua igual; extras vão no 4º item do retorno (consumidores antigos ignoram).
	var classes := String(p[2]).split("+")
	for c in classes:
		if not CLASSE.has(c):
			return []
	if t < 1 or t > QUANTOS or not SLOTS.has(p[3]):
		return []
	return [t, classes[0], p[3], classes.slice(1)]


## Forma da peça: muda de um nível para o outro (e entre as classes no mesmo nível).
## Materiais de metal: o conjunto inteiro usa a armadura de guerra sombria (elmo com espetos, peitoral,
## ombreiras com pontas, manoplas, grevas e botas de ferro). Índices em MATERIAIS.
const METAL := [2, 4, 6, 7, 9, 14, 16, 17, 20, 23]


static func estilo(ordem: int, classe: String, peca: String) -> String:
	if PANO.has(peca):
		return PANO[peca]
	if true:  # todos os conjuntos usam a armadura de guerra; a cor vem do material
		match peca:
			"cabeca": return "helm"
			"peito": return "plate"
			"maos": return "gauntlets"
			"pernas": return "greaves"
			"pes": return "sabatons"
	var i := ordem - 1 + CLASSES.find(classe)
	match peca:
		"cabeca": return ["hood", "circlet", "helm", "wizardhat", "turban"][i % 5]
		"peito": return ["robe", "vest", "robe"][i % 3]
		"ombros": return "pauldron"
		"maos": return "gloves"
		"pernas": return ["pants", "kilt", "wolfskirt", "pants"][i % 4]
		"pes": return "sandals" if i % 6 == 4 else "boots"
		"capa": return "wolfcape" if (i / 2) % 3 == 2 else "cape"
		"cajado": return ["staff", "rod", "wand", "staff"][i % 4]
	return "mimic" if i % 5 == 3 else "book"


## Atributos de uma peça no nível do conjunto (a curva de item_curva.gd). `extras` são pilares
## misturados: entram como elementos da peça sem mudar os ids nem os itens de um pilar só.
static func atributos(ordem: int, classe: String, peca: String, extras: Array = []) -> Dictionary:
	var els: Array = []
	if peca == "cajado" or peca == "livro":
		els.append_array(Spellbook.CLASS_ELEMENTS[classe])
	for c in extras:
		for e in Pilares.elementos(str(c)):
			if not els.has(e):
				els.append(e)
	var st: Dictionary = Curva.atributos(SLOTS[peca], nivel(ordem), els, not extras.is_empty())
	if PANO.has(peca):
		# o pano troca metade da defesa e da vida por mana e magia
		var tirado := 0
		for k in ["defesa", "vida"]:
			if st.has(k):
				var fica := maxi(1, int(round(int(st[k]) * 0.5)))
				tirado += int(st[k]) - fica
				st[k] = fica
		st["mana"] = int(st.get("mana", 0)) + tirado
		st["magia"] = int(round(int(st.get("magia", 1)) * 1.5))
	return st


static func montar(id: String) -> EquipmentItem:
	var p := partes(id)
	if p.is_empty():
		return null
	var ordem: int = p[0]
	var classe: String = p[1]
	var peca: String = p[2]
	var extras: Array = p[3] if p.size() > 3 else []
	var mat: Array = MATERIAIS[ordem - 1]
	var cl: Dictionary = CLASSE[classe]
	var est := estilo(ordem, classe, peca)
	var it := EquipmentItem.new()
	it.id = StringName(id)
	it.display_name = "%s %s %s" % [ESTILOS[est][0], mat[0], cl.sufixo]
	it.item_type = "arma" if peca == "cajado" else ("livro" if peca == "livro" else ("roupa" if PANO.has(peca) else "armadura"))
	it.slot = SLOTS[peca]
	it.level_req = nivel(ordem)
	it.stats = atributos(ordem, classe, peca, extras)
	it.placeholder_style = StringName(est)
	var forca := float(ordem - 1) / float(QUANTOS - 1)
	# o material manda na cor; o elemento tinge um pouco o corpo e domina o detalhe
	var corpo: Color = (mat[1] as Color).lerp(cl.cor, 0.16)
	# duas cores por conjunto: capa na cor do elemento, ombros no metal do detalhe, botas e
	# luvas mais escuras, pernas num meio-tom
	match peca:
		"capa": corpo = (cl.cor as Color).darkened(0.45).lerp(mat[1], 0.2)
		"ombros": corpo = (mat[2] as Color).lerp(mat[1], 0.25)
		"maos", "pes": corpo = corpo.darkened(0.5)
		"pernas": corpo = corpo.darkened(0.3).lerp(cl.cor, 0.12)
		"cabeca":
			if ordem % 2 == 0:
				corpo = corpo.lerp(mat[2], 0.45)
	it.placeholder_color = corpo
	var brilho := 0.9 + 0.45 * forca  # acima de 1 o detalhe "acende"
	var ac: Color = (mat[2] as Color).lerp(cl.cor, 0.55)
	it.placeholder_accent = Color(ac.r * brilho, ac.g * brilho, ac.b * brilho, 1.0)
	if ordem >= 8 and (peca == "cajado" or peca == "cabeca"):
		it.glow = 0.15 + 0.55 * forca
	elif peca == "cajado":
		it.glow = 0.3
	it.detalhes = "Conjunto %s %s (nível %d)\n4 peças vestidas: +%d vida e +%d%% magias" % [mat[0], cl.sufixo,
		nivel(ordem), bonus_vida(ordem), bonus_magia(ordem)]
	if not extras.is_empty():
		var mist := ""
		for c in [classe] + extras:
			for e in Pilares.elementos(str(c)):
				var nm: String = str(Spellbook.ELEMENTS[e].nome) if Spellbook.ELEMENTS.has(e) else str(e)
				if not mist.contains(nm):
					mist += (", " if mist != "" else "") + nm
		it.detalhes += "\nMistura: " + mist
	it.set_meta("icone", str(ESTILOS[est][1]))
	it.set_meta("tinta", (mat[1] as Color).lerp(cl.cor, 0.35))
	it.set_meta("cor_serie", ac)
	var m3d := modelo(ordem, classe, peca)
	if m3d != "":
		# o modelo tem as cores dele; o material só dá um tom, para um nível não parecer o outro
		var c: Color = (mat[2] as Color).lerp(cl.cor, 0.3)
		var maior := maxf(0.05, maxf(c.r, maxf(c.g, c.b)))
		var tom := Color.WHITE.lerp(Color(c.r / maior, c.g / maior, c.b / maior), 0.45)
		it.display_name = "%s %s %s" % ["Cajado" if peca == "cajado" else ("Tomo" if m3d == "tomo_ancestral" else "Grimório"), mat[0], cl.sufixo]
		it.set_meta("modelo", m3d)
		it.set_meta("tom", tom)
		it.set_meta("icone", m3d)
		it.set_meta("tinta", tom)
	return it


static func bonus_vida(ordem: int) -> int:
	return nivel(ordem)


static func bonus_magia(ordem: int) -> int:
	return 2 + int(nivel(ordem) * 0.08)


## Conjuntos vestidos com 4 peças ou mais: [[ordem, classe, quantas peças], ...]
static func completos(eq: EquipmentComponent) -> Array:
	if eq == null:
		return []
	var n := {}
	for it: EquipmentItem in eq.all().values():
		var p := partes(String(it.id))
		if not p.is_empty():
			var k := "%d.%s" % [p[0], p[1]]
			n[k] = int(n.get(k, 0)) + 1
	var res := []
	for k: String in n:
		if int(n[k]) >= COMPLETO:
			res.append([int(k.get_slice(".", 0)), k.get_slice(".", 1), int(n[k])])
	return res


static func bonus(eq: EquipmentComponent) -> Dictionary:
	var out := {}
	for c in completos(eq):
		out["vida"] = int(out.get("vida", 0)) + bonus_vida(c[0])
		out["magia"] = int(out.get("magia", 0)) + bonus_magia(c[0])
	return out


## Ordem do conjunto que combina com um nível de monstro, sem passar do que o jogador alcança.
static func ordem_para(nivel_monstro: int, nivel_jogador: int) -> int:
	return clampi(mini(nivel_monstro + 4, nivel_jogador + 5) / 10, 0, QUANTOS)


## Uma peça da classe do jogador que ele ainda não tem, no conjunto indicado ("" = nenhuma).
static func sortear(bolsa: Array, ordem: int, classe: String) -> String:
	if ordem < 1 or not CLASSE.has(classe):
		return ""
	var livres := []
	for peca in PECAS + PANO.keys():
		var id := id_de(ordem, classe, peca)
		if not bolsa.any(func(b): return String(b).get_slice("~", 0).get_slice("#", 0) == id):
			livres.append(id)
	return "" if livres.is_empty() else str(livres[randi() % livres.size()])
