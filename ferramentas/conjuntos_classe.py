#!/usr/bin/env python3
"""Lista de todos os equipamentos por classe, um conjunto a cada 25 níveis (1, 10, 25, 50 ... 500).
Escreve godot/data/conjuntos_classe.json, lido pelo jogo (equipment/item_classe.gd), pela wiki (gerar_wiki.py) e pelo
modelador (sprites3d/conjunto_classe.py). Para mudar um nome, uma cor ou um enfeite, mude aqui e rode de novo.

Cada linha: nome do conjunto | descrição | cor principal | cor do detalhe | brilho | enfeites | arma | mão secundária | anel | amuleto | mochila
Enfeites: o que o modelador põe por cima da forma da classe; quanto maior o nível, mais enfeites."""
import json, os

NIVEIS = [1, 10] + list(range(25, 501, 25))
PECAS = {
    # peça: (nome por classe)
    'necromancer': {'cabeca': 'Elmo', 'peito': 'Couraça', 'ombros': 'Espaldeiras', 'maos': 'Manoplas', 'pernas': 'Grevas', 'pes': 'Escarpes', 'capa': 'Mortalha'},
    'arcanista': {'cabeca': 'Capuz', 'peito': 'Toga', 'ombros': 'Mantelete', 'maos': 'Luvas', 'pernas': 'Calças', 'pes': 'Sapatos', 'capa': 'Capa'},
    'druida': {'cabeca': 'Máscara', 'peito': 'Gibão', 'ombros': 'Ombreiras', 'maos': 'Braçadeiras', 'pernas': 'Perneiras', 'pes': 'Botas', 'capa': 'Pelego'},
}
TIPO = {'necromancer': ('metal', 'Armaduras de metal, foices e cajados de osso, escudos e pastas de couro humano.'),
        'arcanista': ('tecido', 'Togas de tecido bordado, cajados e varinhas, grimórios e bolsas de livro.'),
        'druida': ('couro', 'Couro, pele e casca viva, cajados de raiz, escudos de madeira e alforjes.')}

L = {}
L['necromancer'] = """
do Coveiro|Placas de ferro enferrujado amarradas com corda de enterro. Ainda têm terra nas dobras.|#4a4038|#7d5a3a|#000000|rebites corda|Pá do Coveiro|Tampa de Caixão|Anel de Arame|Prego de Caixão|Saco de Ossos
do Açougueiro de Almas|Avental de couro manchado sobre ferro cru, com ganchos que ainda balançam sozinhos.|#3a2220|#8a8078|#000000|rebites corrente|Cutelo do Açougueiro|Tábua de Corte|Anel de Gancho|Etiqueta de Carne|Saco do Açougue
do Profanador|Ferro negro martelado às pressas, com pregos de túmulo no lugar dos rebites.|#2b2a2e|#6e6a66|#5a3a8a|rebites pregos|Cajado de Vértebras|Escudo de Grade|Anel do Profanador|Medalhão Roubado|Mochila do Profanador
da Cripta|Placas talhadas como portas de jazigo, frias mesmo ao sol.|#3b3d44|#8c8a80|#6a4ac0|rebites gravura corrente|Cetro da Cripta|Porta de Jazigo|Selo da Cripta|Chave do Jazigo|Baú de Costas da Cripta
Ossífero|Costelas de gigante fechadas sobre o aço. Elas apertam quando o dono sente medo.|#2e2c30|#c9bd9c|#7a4ae0|costelas rebites|Foice de Costela|Escudo de Costelas|Anel de Falange|Colar de Dentes|Caixa Torácica
da Peste|Bronze comido pelo verdete, com respiradouros que soltam vapor de doença.|#362a34|#b8a888|#a03ad0|mascara respiros corrente|Turíbulo da Peste|Escudo Verdete|Anel Purulento|Frasco da Peste|Mochila de Frascos
do Carrasco Rubro|Aço escuro que nunca foi limpo. O vermelho não é tinta.|#2a1a1c|#8a1f1f|#ff2a2a|espinhos corrente capuz_ferro|Machado-Foice do Carrasco|Escudo do Cadafalso|Anel da Sentença|Corda do Enforcado|Mochila do Carrasco
das Mil Caveiras|Cada caveira pequena soldada no metal é de alguém que duvidou.|#26242a|#d8cdb0|#8a5aff|caveiras espinhos rebites|Cajado das Mil Caveiras|Parede de Caveiras|Anel de Mandíbula|Caveira Sussurrante|Ossuário de Costas
do Cavaleiro Maldito|Armadura de um cavaleiro que continuou lutando depois do enterro.|#1e1a24|#6a6078|#9a4aff|chifres espinhos gravura|Montante Amaldiçoado|Escudo do Cavaleiro Maldito|Anel do Juramento Quebrado|Estandarte Partido|Mochila de Campanha Maldita
do Lorde dos Vermes|O metal é furado por túneis, e alguma coisa ainda anda por eles.|#2c2022|#c0a088|#e03030|vermes espinhos respiros|Cajado do Verme|Carapaça de Larva|Anel do Verme|Casulo Seco|Mochila Rastejante
da Lua de Sangue|Forjada numa noite só, enquanto a lua sangrava sobre a bigorna.|#30101a|#c02a3a|#ff3a50|luas espinhos gravura|Foice da Lua de Sangue|Escudo do Eclipse Rubro|Anel da Lua de Sangue|Lua Partida|Mochila da Lua
do Devorador|O peitoral é uma boca. Não convém pôr a mão perto dele.|#2a1c22|#c8a890|#ff5a3a|bocas chifres espinhos|Mandíbula Afiada|Escudo Faminto|Anel que Morde|Língua Cortada|Mochila com Dentes
do Trono Vazio|Placas de um rei sem nome, com a coroa fundida ao crânio dele.|#20202a|#b08a3a|#a05aff|coroa caveiras gravura espinhos|Cetro do Trono Vazio|Escudo do Rei sem Nome|Sinete do Rei sem Nome|Coração Embalsamado|Relicário Real
da Legião Morta|Aço de mil soldados derretido numa armadura só. À noite dá para ouvir a marcha.|#1a1a20|#a8a090|#a050ff|caveiras asas_osso espinhos corrente|Lança da Legião|Muralha da Legião|Anel da Legião|Plaqueta dos Mortos|Mochila da Legião
do Abismo Faminto|O metal bebe a luz em volta. As bordas parecem sempre fora de foco.|#0c0a12|#4a2a7a|#a04aff|tentaculos espinhos olhos|Garra do Abismo|Olho do Abismo|Anel do Vazio|Pupila do Abismo|Mochila sem Fundo
do Inquisidor Condenado|As correntes que o prendiam agora puxam quem ele aponta.|#241614|#a83a2a|#ff2a1a|correntes_brasa espinhos mascara chifres|Marca em Brasa|Escudo da Confissão|Anel do Condenado|Grilhão Partido|Mochila Acorrentada
do Arauto da Praga|Asas de osso presas às costas e um elmo sem olhos. A doença chega antes dele.|#281c26|#d0c0a0|#c03ae8|asas_osso caveiras respiros chifres|Foice da Praga|Escudo Pestilento|Anel da Última Febre|Sino da Praga|Mochila de Crisálidas
do Senhor da Cova|A terra se abre um pouco a cada passo destas botas.|#1c1614|#d8c8a0|#ff4a2a|coroa costelas asas_osso espinhos caveiras|Ceifa da Cova|Lápide Viva|Anel da Sétima Pá|Terra do Primeiro Túmulo|Sarcófago de Costas
da Hoste Infernal|Placas tiradas de sete demônios. Os chifres ainda crescem.|#2a0a0a|#a8281a|#ff2410|chifres_grandes chamas espinhos caveiras correntes_brasa|Tridente da Hoste|Portão do Inferno|Anel de Enxofre|Pacto Assinado|Mochila de Brasas
do Rei Cadáver|Coroa, costelas e manto de um rei que comandou o próprio funeral.|#14121a|#e0d0a0|#b06aff|coroa_grande costelas asas_osso caveiras gravura|Cetro do Rei Cadáver|Escudo do Cortejo|Anel do Cortejo Eterno|Coroa em Miniatura|Trono Dobrado
do Ceifador de Mundos|Forjada com a lâmina que apagou a última estrela de um céu inteiro.|#0a0a10|#8a1a3a|#ff1a4a|chifres_grandes asas_osso chamas caveiras olhos espinhos|Foice do Fim|Mundo Partido|Anel do Último Sopro|Estrela Morta|Mochila do Crepúsculo
do Deus Morto|Um deus morreu dentro dela. Ele ainda não aceitou isso.|#060408|#f0dca0|#a828ff|coroa_grande chifres_grandes asas_osso chamas caveiras tentaculos olhos|Espinha do Deus Morto|Rosto do Deus Morto|Anel do Deus Morto|Coração do Deus Morto|Altar de Costas
"""
L['arcanista'] = """
do Aprendiz|Lã crua, remendada nos cotovelos e com cheiro de vela.|#6a4434|#c0ae88|#000000|cinto|Varinha de Aveleira|Caderno de Rascunhos|Anel de Cobre|Pingente de Vidro|Sacola de Aprendiz
do Vidente do Deserto|Turbante azul da cor da noite, com véu no rosto e um mapa de estrelas bordado.|#1c2a5a|#d8b060|#000000|cinto|Globo do Vidente|Mapa de Estrelas|Anel de Moeda|Olho de Vidro|Bolsa de Caravana
do Estudioso|Linho azul com bolsos demais e manchas de tinta em todos eles.|#2c4266|#c8b070|#4a8aff|cinto bolsos|Cajado do Estudioso|Manual de Runas|Anel da Biblioteca|Lente de Leitura|Bolsa de Pergaminhos
do Círculo Menor|Uniforme de quem passou no primeiro exame e sobreviveu à prática.|#6a2418|#e0b050|#ffa030|cinto barrado|Cajado do Círculo|Códice Menor|Anel do Círculo|Selo do Círculo|Mochila do Círculo
da Brasa Viva|A barra da toga fica acesa, mas não queima quem a veste.|#5a1c14|#f0a040|#ff7a1a|barrado chamas cinto|Vara da Brasa|Grimório Aceso|Anel de Brasa|Carvão Eterno|Bolsa de Cinzas
do Vento Alto|Seda leve que se mexe mesmo num quarto fechado.|#4a6a86|#e0ecf4|#b0e8ff|fitas barrado cinto|Cajado do Vento Alto|Livro das Correntes de Ar|Anel da Brisa|Pena Suspensa|Mochila de Seda
do Tecelão de Raios|Fios de cobre costurados no pano. O cabelo de quem está perto fica em pé.|#1e2c5a|#e8d060|#70b0ff|fios_raio barrado fitas|Condutor de Raios|Tomo Carregado|Anel de Bobina|Garrafa de Trovão|Mochila Isolada
do Astrônomo|O mapa do céu bordado nas costas muda de acordo com a noite.|#14244a|#d8c880|#ffe9a0|estrelas barrado gola|Luneta de Batalha|Atlas do Céu|Anel de Saturno|Astrolábio de Bolso|Mochila do Observatório
do Vulcão Adormecido|Tecido tingido na borda de uma cratera, com fissuras que ainda brilham.|#2a1412|#ff8a30|#ff5a10|chamas fissuras gola|Cajado de Obsidiana|Livro de Basalto|Anel de Magma|Lágrima de Vulcão|Mochila de Pedra-Pomes
do Conselho Arcano|Só doze destas togas foram feitas. Duas nunca voltaram.|#d8ccb0|#e0b040|#fff0a0|gola barrado estrelas runas|Cajado do Conselho|Atas do Conselho|Anel do Conselheiro|Martelo do Silêncio|Mochila do Conselho
do Espelho Partido|Cada dobra do tecido reflete um lugar diferente.|#3a4a5c|#d8f0ff|#c0f0ff|cristais barrado runas|Cajado de Espelhos|Livro Invertido|Anel do Reflexo|Caco do Espelho|Mochila Dobrada
do Relojoeiro do Tempo|Engrenagens minúsculas correm pela barra e nunca marcam a mesma hora.|#3c2c1a|#e8b850|#ffe080|engrenagens gola runas barrado|Ponteiro do Tempo|Diário do Amanhã|Anel dos Segundos|Relógio sem Ponteiros|Mochila de Corda
da Tempestade Viva|A toga é uma nuvem que aceitou ser costurada.|#1a2440|#a8c8f0|#60c0ff|fios_raio fitas gola runas|Olho da Tempestade|Livro dos Trovões|Anel do Raio Preso|Gota de Tempestade|Mochila de Nuvem
do Sol Interior|O forro dourado ilumina o caminho e a consciência de quem se aproxima.|#6a3a10|#ffe080|#ffc030|sol gola barrado runas chamas|Cajado do Sol|Evangelho do Sol|Anel Solar|Disco do Meio-Dia|Mochila Dourada
do Sonhador Lúcido|Feita dormindo. As costuras seguem uma lógica que só faz sentido de olhos fechados.|#2c4a68|#e4f0ff|#90d0ff|cristais fitas estrelas runas|Vara dos Sonhos|Livro dos Sonhos|Anel do Sono Leve|Olho Fechado|Mochila de Neblina
do Guardião das Runas|Runas soltas orbitam os ombros e se encaixam quando há perigo.|#34181a|#ffc070|#ff8a2a|runas_orbita gola barrado cristais|Cajado Rúnico|Tábua das Runas|Anel Rúnico|Runa Original|Mochila Selada
do Eclipse|Metade da toga é noite e metade é dia. Elas não se dão bem.|#0e0e1a|#f0c060|#ff9a30|sol estrelas gola runas_orbita|Cajado do Eclipse|Livro do Eclipse|Anel do Eclipse|Coroa Solar|Mochila da Penumbra
do Arquimago Imortal|O dono original ainda manda cartas pedindo a toga de volta.|#4a0e10|#ffd860|#ff9a30|gola_grande runas_orbita cristais barrado chamas|Cajado do Arquimago|Obra Completa|Anel da Imortalidade|Ampulheta Deitada|Biblioteca de Costas
do Mar de Estrelas|O tecido é fundo. Dá para ver galáxias girando se você olhar demais.|#0a1a3c|#c0e0ff|#60b0ff|galaxia estrelas gola_grande fitas runas_orbita|Cetro Estelar|Mapa das Galáxias|Anel de Cometa|Nebulosa Engarrafada|Mochila Celeste
do Verbo Primordial|Tecida com a primeira palavra dita no mundo. Ela ainda ecoa.|#3a2408|#fff0b0|#ffe890|runas_orbita sol gola_grande cristais barrado|Cajado do Verbo|Primeira Página|Anel da Primeira Sílaba|Eco Preso|Mochila do Eco
do Fim do Tempo|Costurada no último segundo e entregue antes do primeiro.|#101018|#ff6060|#ff4040|engrenagens galaxia gola_grande runas_orbita chamas|Ponteiro Final|Último Capítulo|Anel da Hora Zero|Relógio Parado|Mochila do Depois
da Criação|Não é uma roupa. É o rascunho de um universo que resolveu ficar.|#1c1430|#ffffff|#fff0b0|galaxia sol gola_grande runas_orbita cristais fitas chamas|Pena da Criação|Livro que se Escreve|Anel da Criação|Semente de Universo|Mochila do Infinito
"""
L['druida'] = """
do Andarilho|Couro cru costurado com tendão, gasto de tanto caminho.|#5c4228|#8a7048|#000000|cinto corda|Galho Torto|Tábua de Carvalho|Anel de Cipó|Semente Furada|Alforje do Andarilho
do Caçador do Pântano|Couro fervido, casca e musgo. Quem fica parado some no brejo.|#38402a|#8a7a54|#000000|cinto musgo|Raiz Torcida|Casco do Brejo|Anel de Junco|Dente de Cervo|Cesto do Brejo
do Coletor|Bolsas de ervas por todo lado e um cheiro bom de hortelã.|#4a4a28|#a08a50|#8ad04a|cinto bolsos folhas|Cajado de Freixo|Escudo de Vime|Anel de Raiz|Maço de Ervas|Cesto de Costas
do Lobo Cinzento|Pele de um lobo velho que escolheu quem ia usá-la.|#4c4a48|#8c8880|#a0c0d0|pele presas cinto|Cajado do Lobo|Escudo de Pele|Anel de Presa|Uivo Entalhado|Mochila de Pele de Lobo
do Bosque Antigo|O couro criou musgo e o musgo criou flores.|#34401e|#8aa050|#90e050|folhas musgo cinto|Raiz do Bosque|Escudo de Casca|Anel de Musgo|Bolota Antiga|Mochila Florida
do Cervo Branco|A galhada cresce na primavera e cai no inverno, como deve ser.|#6a5a44|#e8dcc0|#f0f0c0|galhada pele folhas|Cajado da Galhada|Escudo do Cervo|Anel de Chifre|Estrela da Testa|Mochila do Cervo
da Maré Verde|Couro de peixe do fundo, com algas que nunca secam.|#2a3a22|#9ab070|#6ad860|escamas algas conchas|Cajado de Coral|Casco de Tartaruga|Anel de Concha|Pérola Turva|Mochila Encharcada
do Urso Pardo|Pesa como um urso porque quase é um.|#4a2e1a|#a07040|#ffb050|pele_grande garras presas|Tronco do Urso|Escudo da Toca|Anel da Garra|Pata Seca|Mochila do Urso
da Colmeia|As abelhas moram no ombro esquerdo. O direito é das vespas.|#5a4010|#f0b830|#ffd040|favos folhas pele|Cajado da Colmeia|Escudo de Favos|Anel de Âmbar|Abelha Rainha|Mochila Zumbidora
da Gruta de Cristal|Peles cor de barro com cristais verdes crescendo entre os fios, como nas paredes de uma gruta.|#4a3a28|#c8d8a0|#8ae06a|pele_grande cristais_gelo presas|Cajado de Cristal Vivo|Escudo do Geodo|Anel de Quartzo|Cristal Eterno|Mochila da Gruta
da Serpente|Escamas que trocam de cor e de humor.|#1e3a1c|#c0c040|#a0ff40|escamas presas serpente|Cajado da Serpente|Escudo Escamado|Anel Ouroboros|Dente de Veneno|Mochila de Pele Trocada
do Corvo Velho|Penas pretas coladas com resina. Os corvos obedecem, com atraso.|#2a2018|#7a6040|#e0a030|penas garras mascara_bico|Cajado do Corvo|Asa Fechada|Anel do Presságio|Olho de Corvo|Mochila de Penas
do Coração da Selva|Cipós vivos apertam o couro no corpo e afrouxam na hora de dormir.|#1c4420|#c8553a|#ff8a4a|cipos flores folhas galhada|Cajado da Selva|Escudo Carnívoro|Anel de Orquídea|Coração Verde|Mochila Trepadeira
da Tempestade de Areia|Couro de deserto, marcado pelo vento em desenhos que lembram um mapa.|#7a5a34|#e8c888|#ffd890|fitas_couro escamas presas ossos|Cajado das Dunas|Escudo de Escorpião|Anel de Areia|Vidro de Raio|Mochila do Deserto
da Mata Queimada|Casca carbonizada por fora, seiva viva por dentro. Já está brotando.|#2a1e14|#8a6a40|#8ae03a|casca folhas musgo galhada|Tronco em Brasa|Escudo de Carvão|Anel de Cinza Viva|Broto Teimoso|Mochila Chamuscada
do Espírito da Montanha|Pedras pequenas crescem no couro como cogumelos.|#4a4438|#a8a890|#90e060|pedras musgo pele_grande chifres|Coluna da Montanha|Escudo do Paredão|Anel de Granito|Pedra que Respira|Mochila de Rocha
da Lua Selvagem|Quem a veste na lua cheia acorda longe de casa e muito feliz.|#2a3420|#d8d8b0|#b8f080|pele_grande luas penas garras|Cajado da Lua Selvagem|Escudo da Lua Cheia|Anel do Uivo|Lua Entalhada|Mochila da Alcateia
da Árvore-Mãe|Cortada de um galho que a Árvore-Mãe deu de presente. Ela sabe onde você está.|#3a2c16|#80e060|#80ff60|casca galhada_grande folhas flores cipos|Galho da Árvore-Mãe|Escudo da Seiva|Anel da Seiva|Fruto Proibido|Mochila do Jardim
do Dragão Verde|Couro de dragão, curtido no próprio fogo.|#143c1c|#d0e060|#80ff30|escamas_dragao chifres garras asas_folha|Espinha do Dragão Verde|Escama-Mãe|Anel de Escama|Olho do Dragão Verde|Mochila Dracônica
do Titã da Natureza|Metade armadura, metade paisagem.|#2c3818|#b0c880|#a0ff70|pedras casca galhada_grande flores musgo|Punho do Titã|Colina Portátil|Anel do Continente|Fóssil Vivo|Mochila do Vale
do Mundo Selvagem|Todos os bichos que já existiram deixaram uma marca neste couro.|#30201a|#f0c070|#ffd060|pele_grande penas presas galhada_grande espiritos|Cajado dos Mil Bichos|Escudo do Bando|Anel da Cadeia|Totem Vivo|Arca de Costas
de Gaia|O planeta emprestou a própria pele. Pediu para devolver sem arranhões.|#0e2c14|#ffe890|#80ff70|casca galhada_grande flores asas_folha espiritos cristais_gelo brasas|Eixo do Mundo|Horizonte|Anel de Gaia|Núcleo de Gaia|Jardim Suspenso
"""

# quanto cada tipo multiplica dos atributos da curva por espaço (equipment/item_curva.gd)
AJUSTE = {'necromancer': {'defesa': 1.35, 'vida': 1.25, 'mana': 0.7, 'magia': 1.0},
          'arcanista': {'defesa': 0.6, 'vida': 0.7, 'mana': 1.6, 'magia': 1.25},
          'druida': {'defesa': 1.0, 'vida': 1.1, 'mana': 1.1, 'magia': 1.05, 'velocidade': 1.3}}
ELEMENTOS = {'necromancer': [], 'arcanista': ['fogo', 'vento'], 'druida': ['natureza', 'terra', 'agua']}

S = {}
for classe, texto in L.items():
    linhas = [l for l in texto.strip().split('\n')]
    assert len(linhas) == len(NIVEIS), (classe, len(linhas))
    S[classe] = []
    for nv, l in zip(NIVEIS, linhas):
        c = l.split('|')
        assert len(c) == 11, l
        nome, desc, cor, det, luz, enf, arma, sec, anel, amu, moch = c
        P = PECAS[classe]
        pecas = {k: '%s %s' % (P[k], nome) for k in P}
        pecas.update(arma=arma, secundaria=sec, anel=anel, amuleto=amu, mochila=moch)
        S[classe].append({'nivel': nv, 'nome': nome, 'desc': desc, 'cor': cor, 'detalhe': det, 'brilho': luz, 'enfeites': enf.split(), 'pecas': pecas})
if __name__ == '__main__':
    saida = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'data', 'conjuntos_classe.json')
    json.dump({'tipo': {k: list(v) for k, v in TIPO.items()}, 'ajuste': AJUSTE, 'elementos': ELEMENTOS, 'conjuntos': S}, open(saida, 'w', encoding='utf8', newline='\n'), ensure_ascii=False, indent=1)
    nomes = [p for v in S.values() for s in v for p in s['pecas'].values()]
    print(sum(len(v) for v in S.values()), 'conjuntos,', len(nomes), 'itens, repetidos:', {n for n in nomes if nomes.count(n) > 1})
