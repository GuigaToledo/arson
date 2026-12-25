extends RefCounted
## Criação de aranhas e alfaiataria (docs/producao.md, seções 6 a 8): captura, fazenda, teias,
## tear e mesa de corte. A fazenda fica no save do jogador:
##   {"aranhas": [[faixa, segundos da teia em curso]], "colmeias": [faixa], "teias": {"faixa": q}, "visto": s}
## Sem class_name: quem usa faz preload.

const Profissoes := preload("res://scripts/game/profissoes.gd")
const Relogio := preload("res://scripts/game/relogio.gd")
const Posses := preload("res://scripts/game/posses.gd")

const LACO := "laco"
const NIVEL_LACO := 20
const MANA_LACO := 40
const ALCANCE_LACO := 6.0  # tiles
const TESOURA := "tesoura"
static var _vila: GDScript = load("res://scripts/game/vila.gd")
const PRECO_TESOURA := 120
const MAX_AUSENTE := 8 * 3600  # com o jogo fechado conta até 8 horas
const TEIAS_POR_TECIDO := 2
const FAIXAS := [1, 30, 70, 120, 150, 180, 250, 350, 400, 450]
const TIPOS := {"aranha_jovem": 1, "aranha_gigante": 30, "aranha_cavernosa": 70, "tecela_rochosa": 120,
	"aranha_rubra": 150, "aranha_espectral": 180, "aranha_eco": 250, "aranha_sombria": 350,
	"aranha_gelida": 400, "aranha_caos": 450}
const PECAS := [["capuz", "Capuz", 2], ["manto", "Manto", 4], ["luvas", "Luvas", 1],
	["calca", "Calça", 3], ["sandalias", "Sandálias", 1], ["capa", "Capa", 2]]


## O que este personagem faz no corte: o Necromancer só a capa; o Arcanista em tecido e o Druida em couro curtido, com ombreiras.
static func pecas(pl) -> Array:
	match str(pl.vocacao):
		"necromancer": return PECAS.filter(func(p): return p[0] == "capa")
		"": return PECAS
	return PECAS + [["ombros", "Ombreiras", 2]]


static func material_do_corte(pl, ordem: int) -> String:
	return ("curtido_%d" if pl.vocacao == "druida" else "tecido_%d") % faixa_do_conjunto(ordem)


static func nome_tecido(faixa: int) -> String:
	return Loot.nome("tecido_%d" % faixa)


## Faixa de tecido de um conjunto (1 a 50).
static func faixa_do_conjunto(ordem: int) -> int:
	var f := 1
	for x: int in FAIXAS:
		if ordem * 10 >= x:
			f = x
	return f


static func criacao(pl) -> int:
	return pl.nivel_de("criacao")


## Vagas de cada criadouro: 6, mais uma a cada 20 níveis de Criação, até 24.
static func vagas(pl) -> int:
	return mini(24, 6 + criacao(pl) / 20)


static func vagas_colmeia(pl) -> int:
	return int(ceil(vagas(pl) / 4.0))


## Segundos que uma aranha leva para fazer uma teia (20 a 60 minutos).
static func tempo_teia(faixa: int) -> float:
	var i := maxi(0, FAIXAS.find(faixa))
	return lerpf(1200.0, 3600.0, float(i) / float(FAIXAS.size() - 1))


## Quantos criadouros (e quantas plantações) a cidade tem.
const DA_CIDADE := 4
const TODOS := 99


## O criadouro `lugar`: 0 é o primeiro da cidade; -1 a -3, os outros dela (fazenda.cidade); 1 em diante, os que o jogador ergueu (construcoes.gd).
static func _fazenda(pl, lugar := 0) -> Dictionary:
	var f: Dictionary = pl.fazenda
	if lugar > 0:
		f = pl.fazenda.extras[lugar - 1]
	elif lugar < 0:
		f = da_cidade(pl.fazenda, lugar)
	for k in ["aranhas", "colmeias"]:
		if not f.has(k):
			f[k] = []
	if not f.has("teias"):
		f["teias"] = {}
	return f


## O que está guardado num dos outros lugares da cidade (lugar -1 a -3): dado.cidade = [{...}, {...}, {...}].
static func da_cidade(dado: Dictionary, lugar: int) -> Dictionary:
	if not dado.get("cidade") is Array:
		dado["cidade"] = []
	while dado.cidade.size() < DA_CIDADE - 1:
		dado.cidade.append({})
	if not dado.cidade[-lugar - 1] is Dictionary:
		dado.cidade[-lugar - 1] = {}
	return dado.cidade[-lugar - 1]


## Todos os lugares: os da cidade (0, -1, -2, -3) e os que o jogador ergueu (1, 2...).
static func lugares_de(dado: Dictionary) -> Array:
	var l = dado.get("extras", [])
	return range(0, -DA_CIDADE, -1) + range(1, 1 + (l.size() if l is Array else 0))


static func lugares(pl) -> Array:
	return lugares_de(pl.fazenda)


## Quantas aranhas têm o que comer: cada colmeia alimenta 4 aranhas da faixa dela ou abaixo.
## Devolve os índices das aranhas alimentadas.
static func alimentadas(pl, lugar := 0) -> Array:
	var f := _fazenda(pl, lugar)
	var lugares := []  # faixa de cada boca que as colmeias sustentam
	for c in f.colmeias:
		for i in 4:
			lugares.append(int(c))
	lugares.sort()
	var ordem := range(f.aranhas.size())
	ordem.sort_custom(func(a, b): return int(f.aranhas[a][0]) > int(f.aranhas[b][0]))
	var res := []
	for i: int in ordem:
		var faixa := int(f.aranhas[i][0])
		for j in lugares.size():
			if int(lugares[j]) >= faixa:
				lugares.remove_at(j)
				res.append(i)
				break
	return res


static func produzir(pl, segundos: float) -> void:
	if segundos <= 0.0:
		return
	for lugar: int in lugares(pl):
		_produzir_em(pl, lugar, segundos)


static func _produzir_em(pl, lugar: int, segundos: float) -> void:
	var f := _fazenda(pl, lugar)
	for i: int in alimentadas(pl, lugar):
		var a: Array = f.aranhas[i]
		var faixa := int(a[0])
		var t := float(a[1]) + segundos
		var cada := tempo_teia(faixa)
		if Rules.craft_instantaneo:
			t = maxf(t, cada)  # uma teia pronta por aranha a cada atualização
		var novas := int(t / cada)
		a[1] = t - novas * cada
		if novas > 0:
			var k := str(faixa)
			f.teias[k] = int(f.teias.get(k, 0)) + novas


## Conta o tempo que passou. Com a hora do site, vale o tempo fora (até 8 h); sem ela, só o
## tempo com o jogo aberto. O relógio do aparelho não entra na conta.
static func atualizar(pl) -> void:
	var f := _fazenda(pl)
	var tick := Time.get_ticks_msec()
	var aberto := 0.0 if pl.fazenda_tick == 0 else float(tick - pl.fazenda_tick) / 1000.0
	pl.fazenda_tick = tick
	var agora := Relogio.agora()
	var visto := float(f.get("visto", 0.0))
	if agora > 0.0:
		if visto > 0.0:
			# o que já passou com o jogo aberto conta inteiro; o resto (fechado) até o limite
			produzir(pl, clampf(agora - visto, 0.0, maxf(MAX_AUSENTE, aberto)) * float(pl.CidadeViva.pressa_fazenda()))
		else:
			produzir(pl, aberto * float(pl.CidadeViva.pressa_fazenda()))
		f["visto"] = maxf(agora, visto)
	else:
		produzir(pl, aberto * float(pl.CidadeViva.pressa_fazenda()))
		if visto > 0.0:
			f["visto"] = visto + aberto


## Teias prontas num criadouro (ou em todos).
static func teias_prontas(pl, lugar := TODOS) -> int:
	var n := 0
	for i: int in lugares(pl) if lugar == TODOS else [lugar]:
		var t: Dictionary = _fazenda(pl, i).teias
		for k in t:
			n += int(t[k])
	return n


static func colher(pl, lugar := 0) -> String:
	atualizar(pl)
	var f := _fazenda(pl, lugar)
	var total := 0
	var xp := 0
	for k: String in f.teias.keys():
		var q := int(f.teias[k])
		while q > 0 and not pl.add_loot("teia_" + k, q):
			q -= 1
		if q <= 0:
			continue
		total += q
		xp += (8 + int(k)) * q
		f.teias[k] = int(f.teias[k]) - q
		if int(f.teias[k]) <= 0:
			f.teias.erase(k)
	if total == 0:
		return "Não há teias para colher." if teias_prontas(pl, lugar) == 0 else "Sem espaço na mochila."
	pl.ganhar_profissao("criacao", "Criação", xp)
	pl.save()
	return "Você colheu %d teias." % total


static func soltar(pl, faixa: int, lugar := 0) -> String:
	atualizar(pl)
	var f := _fazenda(pl, lugar)
	for i in f.aranhas.size():
		if int(f.aranhas[i][0]) == faixa:
			f.aranhas.remove_at(i)
			pl.save()
			return "Você soltou uma aranha."
	return "Não há essa aranha no criadouro."


static func por_colmeia(pl, faixa: int, lugar := 0) -> String:
	atualizar(pl)
	var f := _fazenda(pl, lugar)
	var id := "colmeia_%d" % faixa
	if Posses.quantos(pl, id) < 1:
		return "Você não tem essa colmeia."
	if f.colmeias.size() >= vagas_colmeia(pl):
		# troca a colmeia mais fraca pela nova
		f.colmeias.sort()
		if int(f.colmeias[0]) >= faixa:
			return "Sem vaga para outra colmeia."
	if not Posses.trocar(pl, 0, {id: 1}, func():
		if f.colmeias.size() >= vagas_colmeia(pl):
			f.colmeias.remove_at(0)
		f.colmeias.append(faixa)
		return true):
		return "Você não tem essa colmeia."
	return "A colmeia já está no criadouro: as abelhas saíram."


# ------------------------------------------------------------ captura
## Mana da rede: no treinamento da vila o personagem ainda tem pouca.
static func mana_laco(pl) -> int:
	return 8 if _vila.ativa(pl) else MANA_LACO


## Por que não dá para capturar este monstro ("" = dá).
static func falta_capturar(pl, m) -> String:
	var nocauteada: bool = m.dead and float(m.nocaute_t) > 0.0
	if m.dead and not nocauteada:
		return "essa já caiu"
	if not TIPOS.has(m.mtype):
		return "só aranhas de criação podem ser capturadas"
	var faixa: int = TIPOS[m.mtype]
	if not pl.ferramentas.has(LACO):
		return "aprenda a Rede de Captura com Corvin, na biblioteca (nível %d)" % NIVEL_LACO
	if criacao(pl) < faixa:
		return "criação nível %d" % faixa
	if com_vaga(pl) == TODOS:
		return "criadouro cheio"
	if not nocauteada and m._stun_t <= 0.0 and m._root_t <= 0.0:
		return "atordoe, congele ou prenda a aranha antes (ou capture uma nocauteada)"
	if m.rede_t > 0.0:
		return "ela já está numa rede"
	if pl.mp < mana_laco(pl):
		return "mana insuficiente"
	return ""


## Primeiro criadouro com vaga (TODOS = estão todos cheios).
static func com_vaga(pl) -> int:
	for i: int in lugares(pl):
		if _fazenda(pl, i).aranhas.size() < vagas(pl):
			return i
	return TODOS


static func chance(pl, m) -> float:
	if _vila.ativa(pl):
		return 1.0
	var faixa: int = TIPOS.get(m.mtype, 1)
	return minf(0.9, 0.35 + 0.01 * maxi(0, criacao(pl) - faixa) + 0.2 * clampf(1.0 - m.hp / m.max_hp, 0.0, 1.0))


## Entra para o criadouro (a criatura em si some por conta de monster.capturado).
static func guardar(pl, faixa: int) -> void:
	atualizar(pl)
	var onde := com_vaga(pl)
	_fazenda(pl, 0 if onde == TODOS else onde).aranhas.append([faixa, 0.0])
	_vila.evento(pl, "rede")
	pl.ganhar_profissao("criacao", "Criação", 8 + faixa)
	pl.save()


static func capturar(pl, m) -> String:
	var por_que := falta_capturar(pl, m)
	if por_que != "":
		return "Não deu: %s." % por_que
	pl.mp -= mana_laco(pl)
	if randf() >= chance(pl, m):
		m.escapou()
		return "A aranha se soltou da rede!"
	var faixa: int = TIPOS[m.mtype]
	m.capturado()
	guardar(pl, faixa)
	return "Capturada! Ela já está no seu criadouro."


# ------------------------------------------------------------ tear e mesa de corte
static func tecer(pl, faixa: int, quantos: int) -> String:
	var teia := "teia_%d" % faixa
	var n := mini(quantos, Posses.quantos(pl, teia) / TEIAS_POR_TECIDO)
	if pl.nivel_de("alfaiataria") < faixa:
		return "Falta: alfaiataria nível %d." % faixa
	if n <= 0:
		return "Falta: %d teias." % TEIAS_POR_TECIDO
	if not Posses.trocar(pl, 0, {teia: n * TEIAS_POR_TECIDO}, func(): return pl.add_loot("tecido_%d" % faixa, n)):
		return "Sem espaço na mochila."
	pl.ganhar_profissao("alfaiataria", "Alfaiataria", (8 + faixa) * n)
	pl.save()
	return "Você teceu: %d × %s." % [n, nome_tecido(faixa)]


static func falta_peca(pl, ordem: int, peca: Array) -> String:
	if not pl.ferramentas.has(TESOURA):
		return "precisa da tesoura de corte (Borin vende)"
	var nv: int = pl.Series.nivel_confeccao(ordem, str(peca[0]))
	if pl.nivel_de("alfaiataria") < nv:
		return "alfaiataria nível %d" % nv
	var id := material_do_corte(pl, ordem)
	if Posses.quantos(pl, id) < int(peca[2]):
		return "%d × %s" % [int(peca[2]), Loot.nome(id)]
	return ""


static func cortar(pl, ordem: int, peca: Array) -> String:
	var por_que := falta_peca(pl, ordem, peca)
	if por_que != "":
		return "Falta: %s." % por_que
	var id: String = pl.peca_da_oficina(ordem, str(peca[0]))
	var faixa := faixa_do_conjunto(ordem)
	if not Posses.trocar(pl, 0, {material_do_corte(pl, ordem): int(peca[2])}, func(): return pl.give_item(load("res://scripts/game/runas.gd").unico(id))):
		return "Sem espaço na mochila."
	pl.ganhar_profissao("alfaiataria", "Alfaiataria", load("res://scripts/game/profissoes.gd").xp_item((8 + faixa) * int(peca[2]) * 2, pl.Series.nivel_confeccao(ordem, str(peca[0]))))
	pl.save()
	return "Você fez: %s." % ItemDB.get_item(id).display_name
