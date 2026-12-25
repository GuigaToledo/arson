extends RefCounted
## Magias Primordiais do Mago Primordial. Quem vira Mago Primordial (promoção com o rei, nível 60) ganha uma
## magia nova a cada 5 NÍVEIS MÁGICOS, a partir do 61 (cada uma recebe as melhorias 1 a 5 nesses 5
## níveis, como as outras magias): 3 de todos, 3 de Luz e 3 da classe.
## Id: "prim:<nome>". Sem class_name: quem usa faz preload.

## Nível mágico em que cada posição da lista abre (61, 66, ... 101).
const NIVEIS := [61, 66, 71, 76, 81, 86, 91, 96, 101, 106]
## Ordem de liberação: c = magias da classe, l = de Luz.
const ORDEM := ["fenda", "escudo", "c1", "l1", "c2", "l2", "c3", "l3", "voar", "cata"]
const LUZ := ["refracao", "morte", "silencio"]
const CLASSE := {
	"fogo": ["ruina", "ruptura", "ascensao"],
	"vento": ["colapso", "caos", "aceleracao"],
	"terra": ["singularidade", "materia", "genese"],
	"agua": ["eco", "transposicao", "dizimo"],
}
## nome, tipo curto, descrição, mana, recarga, cor, base, por nível mágico
const DADOS := {
	"fenda": ["Fenda Dimensional", "Espaço", "Teletransporta você para o lado em que está andando.", 40, 6.0, Color(0.6, 0.45, 1.0), 0.0, 0.0],
	"escudo": ["Escudo Primordial", "Proteção", "Escudo mágico que protege 200% da sua vida. Ao ser destruído, solta fragmentos dos seus dois elementos nos inimigos próximos.", 90, 40.0, Color(0.85, 0.9, 1.0), 60.0, 9.0],
	"cata": ["Cataclismo Primordial", "Todos · área", "O céu racha como vidro e se abre num rasgo onde os elementos da sua classe estão em guerra. Por 6 s caem lanças de vidro e quatro ondas de choque varrem 10 quadrados em volta de onde você lançou. No fim tudo se junta num único impacto e explode.", 220, 90.0, Color(1.0, 0.65, 0.95), 70.0, 12.0],
	"voar": ["Voar", "Mobilidade", "Você passa a voar enquanto ela estiver ativa, gastando 10 de mana por segundo. Usar de novo desliga.", 0, 2.0, Color(0.75, 0.9, 1.0), 0.0, 0.0],
	"refracao": ["Refração Infinita", "Luz", "12 cristais giram em volta de você por 30 s. Cada magia que você lança, de qualquer tipo, solta junto uma leva de 12 projéteis nos inimigos próximos, com 25% do poder dela cada um.", 100, 60.0, Color(1.0, 0.95, 0.7), 40.0, 6.0],
	"morte": ["Domínio da Morte", "Morte", "Onda de energia necrótica que enfraquece os inimigos atingidos. Quem morrer durante o efeito deixa fragmentos de essência que, depois de 2 s no chão, voam até você e devolvem mana.", 110, 45.0, Color(0.55, 0.25, 0.7), 50.0, 7.0],
	"silencio": ["Silêncio Absoluto", "Anulação", "Zona de anulação mágica: interrompe as conjurações dos inimigos e neutraliza efeitos mágicos dentro da área. Magias disparadas contra quem está dentro param no ar e se apagam.", 90, 40.0, Color(0.75, 0.85, 1.0), 0.0, 0.0],
	"ruina": ["Marca da Ruína", "Entropia · alvo único", "Marca um inimigo: todos os ataques que ele recebe causam dano adicional e a marca guarda o dano. Ao terminar, libera uma explosão enorme.", 100, 30.0, Color(1.0, 0.4, 0.15), 60.0, 8.0],
	"ruptura": ["Ruptura Temporal", "Tempo · área", "Cria uma zona de lava onde os inimigos ficam extremamente lentos, enquanto você e seus aliados andam normalmente. Eles queimam (100 de dano por segundo) e o dano dobra a cada passo que dão na lava.", 120, 50.0, Color(1.0, 0.3, 0.1), 0.0, 0.0],
	"ascensao": ["Ascensão Primordial", "Invocação", "Desperta o potencial do seu summon ativo por 20 s: ele cresce, bate muito mais forte nos golpes físicos e também lança magias à distância.", 130, 60.0, Color(1.0, 0.75, 0.3), 40.0, 7.0],
	"colapso": ["Colapso Primordial", "Onda de choque", "Concentra energia e libera uma onda de choque devastadora: quanto mais tempo carregada, maior o alcance e o estrago. Clique para carregar e de novo para lançar (máximo 10 s, depois lança sozinha; no modo automático carrega 5 s).", 140, 45.0, Color(0.7, 0.8, 1.0), 70.0, 10.0],
	"caos": ["Caos Original", "Caos · área", "Esfera de caos que muda ao acaso o estado de quem for atingido (movimento distorcido, direção invertida, incapacidade mágica) e causa várias explosões de energia na área.", 110, 40.0, Color(0.9, 0.4, 1.0), 35.0, 5.0],
	"aceleracao": ["Aceleração Ancestral", "Tempo · aprimoramento", "Aura que aumenta a velocidade de conjuração (x5) e reduz o tempo de recarga das magias (x5) por 20 s.", 100, 90.0, Color(1.0, 0.9, 0.4), 0.0, 0.0],
	"singularidade": ["Singularidade", "Gravidade · controle", "Pequeno núcleo gravitacional que atrai os inimigos e os mantém agrupados. No fim, o núcleo implode e causa dano colossal.", 130, 50.0, Color(0.5, 0.35, 0.8), 80.0, 11.0],
	"materia": ["Lei da Matéria", "Terreno", "Transforma o terreno em estruturas minerais: muralha de pilares e lanças que ferem os inimigos e bloqueiam o caminho por 10 s.", 110, 45.0, Color(0.7, 0.6, 0.45), 45.0, 6.0],
	"genese": ["Gênese", "Natureza · drenagem", "Raízes de energia primordial prendem os inimigos por 5 s e absorvem 10% da vida total de cada um por segundo, curando você e seus aliados. Chefes não ficam presos: andam com as raízes agarradas, perdendo vida.", 120, 45.0, Color(0.4, 0.9, 0.35), 0.0, 0.0],
	"eco": ["Eco da Eternidade", "Tempo", "Por 30 s, toda magia que você lançar é repetida pelo seu reflexo de água, que fica ao seu lado, com 50% do dano.", 120, 90.0, Color(0.55, 0.85, 1.0), 0.0, 0.0],
	"transposicao": ["Transposição", "Espaço · mobilidade", "Troca de lugar com o inimigo alvo. A chegada libera uma grande onda de impacto.", 80, 25.0, Color(0.5, 0.95, 1.0), 70.0, 9.0],
	"dizimo": ["Dízimo da Morte", "Morte · drenagem", "Cria um vínculo de drenagem com um inimigo, roubando 5% da vida total dele por segundo. O coração dele sai do peito preso por uma corrente, e ele continua andando. Depois de 10 s o coração explode: o alvo congela e fica lento (chefes só ficam lentos) e toda a vida roubada vai para você. Se ele morrer antes, explode em pedaços e a vida também é sua.", 100, 30.0, Color(0.7, 0.2, 0.45), 0.0, 0.0],
	"lua": ["Lua de Sangue", "Sangue · fortalece o grupo", "Uma lua com rosto de caveira desce sobre o mundo e sangra. A chegada dela fere tudo em volta e, por 20 s, você e todas as invocações batem duas vezes e meia mais forte.", 170, 75.0, Color(0.95, 0.10, 0.10), 220.0, 28.0],
	"exercito": ["Exército Infinito", "Invocação · fortalece o grupo", "A sombra de cada invocação se levanta do chão e luta ao lado dela por 20 s. A cópia ataca o mesmo monstro pelas costas e repete cada golpe com 30% da força.", 170, 70.0, Color(0.62, 0.35, 1.0), 0.0, 0.0],
	"avatar": ["Avatar da Morte", "Morte · transformação", "Você vira um ceifador gigante por 16 s. A foice ceifa sozinha tudo em volta e mata na hora quem estiver no fim; o grupo bate 80% mais forte, você leva metade do dano e a morte não aceita você.", 180, 80.0, Color(0.86, 0.80, 0.68), 240.0, 31.0],
	"coracao": ["Coração do Abismo", "Sangue · área", "Um coração colossal sobe de uma cratera e bate por 12 s. Cada batida fere todos num raio enorme, cura o grupo e deixa todos 10% mais fortes, somando a cada batida. No fim ele se rasga.", 180, 60.0, Color(0.80, 0.05, 0.10), 190.0, 25.0],
	"eclipse": ["Eclipse", "Escuridão · chuva de lanças", "O sol morre atrás de um disco negro e lanças de obsidiana caem sem parar, por 12 s, em cada inimigo à vista.", 190, 65.0, Color(0.50, 0.22, 0.90), 200.0, 26.0],
	"julgamento": ["Julgamento das Almas", "Morte · área", "Um juiz de chifres sobe da terra e pesa as almas arrancadas de todos em volta. No veredito cada alma volta e explode dentro do próprio corpo, e as almas dos caídos mergulham nos vivos.", 200, 45.0, Color(0.86, 0.80, 0.68), 320.0, 42.0],
	"dragao": ["Dragão da Cova", "Montaria", "Um dragão esqueleto arrebenta o chão e você voa montado nele, gastando 10 de mana por segundo. Usar de novo desmonta.", 0, 2.0, Color(0.62, 0.35, 1.0), 0.0, 0.0],
	"fusao": ["Fusão Profana", "Invocação · colosso", "Todas as invocações se fundem num colosso com a vida e a força somadas, que esmaga em área com os dois punhos por 25 s. No fim elas voltam curadas.", 220, 90.0, Color(0.70, 0.30, 1.0), 0.0, 0.0],
	"trono": ["Trono do Rei Morto", "Invocação · comando", "Um trono de ossos sobe debaixo de você. Sentado, por 15 s, você leva metade do dano e o grupo inteiro ataca sem descanso. Andar levanta você do trono.", 220, 95.0, Color(0.88, 0.12, 0.18), 0.0, 0.0],
	"coruja": ["Coruja das Neves", "Montaria", "Uma coruja branca gigante desce do alto, recolhe você e voa com você na sela, gastando 10 de mana por segundo. Usar de novo desmonta.", 0, 2.0, Color(0.80, 0.88, 1.0), 0.0, 0.0],
	# Centrais autorizadas (dados em Pilares.NOVAS; números a validar no balanceamento).
	"lanca": ["Lança Solar", "Fogo · linha", "Por 5 s você canaliza um feixe solar que varre o campo à frente, atravessa os inimigos, ignora escudos e deixa o chão em chamas por mais 5 s. Dano 60 + 10 por nível.", 160, 60.0, Color(1.0, 0.753, 0.302), 60.0, 10.0],
	"renasc": ["Renascimento Primordial", "Luz · grupo", "Reanima todos os aliados caídos com 50% da vida, cura o grupo em 30% da vida máxima, remove debuffs e dá 3 s de invulnerabilidade. Cura 40 + 8 por nível.", 200, 180.0, Color(1.0, 0.969, 0.8), 40.0, 8.0],
}


## O que as primordiais do Necromancer têm a mais: elemento, duração, raio e alcance.
const DO_NECRO := {
	"lua": {"els": ["sangue"], "dur": 20.0, "radius": 9.0, "range": 9.0},
	"exercito": {"els": ["escuridao"], "dur": 20.0, "radius": 9.0, "range": 9.0},
	"avatar": {"els": ["morte"], "dur": 16.0, "radius": 3.4, "range": 3.4},
	"coracao": {"els": ["sangue"], "dur": 12.0, "radius": 6.0, "range": 7.0},
	"julgamento": {"els": ["morte"], "dur": 4.0, "radius": 8.0, "range": 8.0},
	"dragao": {"els": ["morte"]},
	"fusao": {"els": ["escuridao"], "dur": 25.0, "radius": 3.2, "range": 9.0},
	"trono": {"els": ["sangue"], "dur": 15.0, "radius": 9.0, "range": 9.0},
	"eclipse": {"els": ["escuridao"], "dur": 12.0, "radius": 9.0, "range": 9.0},
}


## Ids ("prim:...") em ordem de liberação para uma classe. `incluir_centrais` acrescenta as duas
## centrais novas sem mudar os 10 slots do painel legado (que ainda desenha `ids(classe)`).
static func ids(classe: String, incluir_centrais := false) -> Array:
	var out := []
	var c: Array = CLASSE.get(classe, CLASSE["fogo"])
	var ci := 0
	var li := 0
	for o in ORDEM:
		if o == "c1" or o == "c2" or o == "c3":
			out.append("prim:" + str(c[ci]))
			ci += 1
		elif o == "l1" or o == "l2" or o == "l3":
			out.append("prim:" + str(LUZ[li]))
			li += 1
		else:
			out.append("prim:" + o)
	if incluir_centrais:
		out.append("prim:lanca")
		out.append("prim:renasc")
	return out


## Nível de personagem que abre a magia (0 se não for desta classe).
static func nivel(id: String, classe: String) -> int:
	var i := ids(classe).find(id)
	return NIVEIS[i] if i >= 0 else 0


## A magia no formato do catálogo de magias (ver game/spells.gd).
static func spell(id: String, classe: String) -> Dictionary:
	var nome := id.get_slice(":", 1)
	if not DADOS.has(nome):
		return {}
	var d: Array = DADOS[nome]
	# elementos visuais: usa o pilar dono da primordial (ou a classe como fallback)
	var pid := _pilar_de(nome)
	var els: Array
	if pid != "" and Pilares.PILARES.has(pid):
		var p: Dictionary = Pilares.PILARES[pid]
		els = [str(p.base), str(p.evolucao)]
		if pid == "luz":
			els = ["luz", "luz"]
	else:
		els = Spellbook.elements_of(classe)
	var s := {"id": id, "tier": 7, "nome": d[0], "type": "prim", "kind": d[1], "desc": d[2], "mana": d[3], "cd": d[4], "color": d[5],
		"els": els, "base": d[6], "perL": d[7]}
	s.merge(DO_NECRO.get(nome, {}), true)
	s.curto = Spells.short(str(d[0]))
	return s


static func _pilar_de(nome: String) -> String:
	for pid in Pilares.PILARES:
		var p: Dictionary = Pilares.PILARES[pid]
		if (p.prim as Array).has("prim:" + nome) or str(p.get("central", "")) == "prim:" + nome:
			return str(pid)
	if nome == "cata":
		return "cataclismo"
	return ""
