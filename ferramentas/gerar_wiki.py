#!/usr/bin/env python3
"""Gera wiki.json (lido por wiki.html) a partir dos dados do próprio jogo:
classes (mage_class.gd), magias (spellbook.gd), monstros (data/monstros.json),
regiões (data/regioes.json), itens (data/items/*.tres) e NPCs (lista abaixo).
Roda no GitHub Actions a cada publicação, então a wiki nunca fica desatualizada.

uso: python3 ferramentas/gerar_wiki.py <saida/wiki.json>
"""
import glob, json, os, re, sys

G = 'godot'
out = sys.argv[1] if len(sys.argv) > 1 else 'wiki.json'


def color_hex(txt):
    v = [float(x) for x in txt.split(',')[:3]]
    return '#%02x%02x%02x' % tuple(max(0, min(255, round(c * 255))) for c in v)


def gd_strings(txt):
    return re.findall(r'"((?:[^"\\]|\\.)*)"', txt)


sb = open(f'{G}/scripts/game/spellbook.gd', encoding='utf-8').read()
tipos = gd_strings(re.search(r'const TIER_KIND := \[(.*?)\]', sb, re.S).group(1))
elementos = {}
for m in re.finditer(r'"(\w+)": \{"nome": "([^"]+)", "cor": Color\(([^)]*)\), "efeito": "([^"]+)",\s*"magias": \[(.*?)\]\}', sb, re.S):
    elementos[m.group(1)] = {'nome': m.group(2), 'cor': color_hex(m.group(3)), 'efeito': m.group(4), 'magias': gd_strings(m.group(5))}
luz_desc = gd_strings(re.search(r'const LUZ_DESC := \[(.*?)\]', sb, re.S).group(1))
fus = {m.group(1): gd_strings(m.group(2)) for m in re.finditer(r'"(\w+)": \[([^\]]*)\]', sb[sb.find('const FUSOES'):sb.find('}', sb.find('const FUSOES'))])}

mc = open(f'{G}/scripts/game/mage_class.gd', encoding='utf-8').read()
classes = []
name_to_key = {v['nome']: k for k, v in elementos.items()}
for m in re.finditer(r'"(\w+)": \{\s*"nome": "([^"]+)", "elementos": \[([^\]]*)\].*?"desc": "([^"]+)"', mc, re.S):
    els = [name_to_key.get(e, e.lower()) for e in gd_strings(m.group(3))]
    f = fus.get(m.group(1), [])
    classes.append({'id': m.group(1), 'nome': m.group(2), 'elementos': els, 'desc': m.group(4),
                    'fusoes': f})

itens = []
for f in sorted(glob.glob(f'{G}/data/items/*.tres')):
    t = open(f, encoding='utf-8').read()
    get = lambda k, d='': (re.search(rf'^{k} = (.*)$', t, re.M) or [None, d])[1]
    stats = {}
    st = get('stats', '{}')
    for k, v in re.findall(r'"(\w+)": (-?[\d.]+)', st):
        stats[k] = float(v) if '.' in v else int(v)
    itens.append({'id': os.path.basename(f)[:-5], 'nome': get('display_name').strip('"'), 'tipo': get('item_type', '"armadura"').strip('"'),
                  'slot': int(get('slot', '1')), 'nivel': int(get('level_req', '1')), 'atributos': stats})

ajustes = json.load(open(f'{G}/data/ajustes.json', encoding='utf-8')) if os.path.exists(f'{G}/data/ajustes.json') else {}
for chave, mud in ajustes.get('itens', {}).items():
    alvo = next((i for i in itens if i['id'] == chave), None)
    if alvo is None:
        base = next((i for i in itens if i['id'] == mud.get('base')), None)
        if base is None:
            continue
        alvo = dict(base, id=chave)
        itens.append(alvo)
    alvo['nome'] = mud.get('display_name', alvo['nome'])
    alvo['nivel'] = int(mud.get('level_req', alvo['nivel']))
    alvo['atributos'] = {k: int(v) for k, v in mud.get('stats', alvo['atributos']).items()}

mons_raw = json.load(open(f'{G}/data/monstros.json', encoding='utf-8')) if os.path.exists(f'{G}/data/monstros.json') else {}
saque_db = json.load(open(f'{G}/data/saque.json', encoding='utf-8')) if os.path.exists(f'{G}/data/saque.json') else {}
monstros = []
for k, m in mons_raw.items():
    if m.get('dummy') or m.get('wiki') is False:
        continue
    cor = (m.get('colors') or {}).get('main') or (m.get('colors') or {}).get('skin') or '#888888'
    monstros.append({'id': k, 'nome': m['name'], 'regiao': m.get('regiao', 'Ilha inicial'), 'desc': m.get('desc', ''),
                     'hp': m['hp'], 'atk': m['atk'], 'def': m.get('def', 0), 'xp': m['xp'], 'gold': '%d–%d' % tuple(m['gold']),
                     'distancia': float(m.get('range', 1)) > 2.0, 'elemento': m.get('el', ''), 'cor': cor,
                     'habilidades': [{'nome': s.get('nome', s['tipo']), 'desc': s.get('desc', '')} for s in m.get('habilidades', [])],
                     'chefe': bool(m.get('chefe')), 'nivel': m.get('nivel', 1),
                     'saque': ['%s (%d ouro, %d%%)' % (saque_db[i]['nome'], saque_db[i]['preco'], round(c * 100)) for i, c in m.get('saque', []) if i in saque_db],
                     'drop': m.get('drop', ''), 'drop_chance': m.get('drop_chance', 0)})
monstros.sort(key=lambda x: (x['chefe'], x['nivel'], x['xp']))
_nomes = {i['id']: i['nome'] for i in itens}
for m in monstros:
    m['drop'] = ('%s (%d%%)' % (_nomes.get(m['drop'], m['drop']), round(m['drop_chance'] * 100))) if m['drop'] else ''

regioes = json.load(open(f'{G}/data/regioes.json', encoding='utf-8')) if os.path.exists(f'{G}/data/regioes.json') else []
regioes = [{'nome': r['nome'], 'desc': r['desc'], 'monstros': [m['nome'] for m in monstros if m['regiao'] == r['nome']]} for r in regioes]

def ler(caminho):
    return open(f'{G}/{caminho}', encoding='utf-8').read()


def ler_json(caminho, padrao):
    return json.load(open(f'{G}/{caminho}', encoding='utf-8')) if os.path.exists(f'{G}/{caminho}') else padrao


# ---- regiões do Continente do Sul: quem nasce em cada zona e os níveis, pelos pontos de nascimento
cont = ler_json('data/continente.json', {})
if cont:
    letras = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij'
    por_zona = {}
    for s in ler_json('data/spawns.json', []):
        x, y = int(s['pos'][0]), int(s['pos'][1]) - cont['y0']
        if 0 <= y < len(cont['grade']) and 0 <= x < len(cont['grade'][y]) and s['tipo'] in mons_raw:
            z = letras.find(cont['grade'][y][x])
            if 0 <= z < len(cont['zonas']):
                por_zona.setdefault(z, set()).add(s['tipo'])
    faixas = ler_json('data/niveis_zonas.json', {})
    no_continente = {}
    ja = {r['nome'] for r in regioes}
    novas = []
    for z, tipos_z in por_zona.items():
        nome = cont['zonas'][z]
        niveis = faixas.get(nome) or [mons_raw[t].get('nivel', 1) for t in tipos_z]
        for t in tipos_z:
            # chefe fica 3 níveis acima do topo da área
            chefe = mons_raw[t].get('chefe') and nome in faixas
            a, b = (min(250, max(niveis) + 3),) * 2 if chefe else (min(niveis), max(niveis))
            no_continente.setdefault(t, []).append((a, b, nome))
        if nome in ja:
            continue
        faixa = 'nível %d' % min(niveis) if min(niveis) == max(niveis) else 'níveis %d a %d' % (min(niveis), max(niveis))
        lista = sorted(tipos_z, key=lambda t: (mons_raw[t].get('nivel', 1), mons_raw[t]['name']))
        novas.append((min(niveis), nome, {'nome': nome, 'desc': 'Continente do Sul, %s.' % faixa,
                                          'monstros': [mons_raw[t]['name'] for t in lista]}))
    if novas:
        regioes.append({'nome': 'Continente do Sul', 'monstros': [],
                        'desc': 'Terra grande ao sul: saia pela passagem sul da cidade e atravesse a ponte a partir do píer. '
                                'As regiões abaixo estão em ordem de dificuldade.'})
        regioes += [n[2] for n in sorted(novas, key=lambda n: n[:2])]
    ids = {m['id']: m for m in monstros}
    for t, areas in no_continente.items():
        if t in ids:
            ids[t]['continente'] = '; '.join(
                '%s (%s)' % (n, 'nível %d' % a if a == b else 'níveis %d a %d' % (a, b)) for a, b, n in sorted(areas))


# ---- Ilhas do Fim: pelo portal do lado oeste da cidade
ilhas = ler_json('data/ilhas.json', {}).get('ilhas', [])
if ilhas:
    ja = {r['nome'] for r in regioes}
    regioes.append({'nome': 'Ilhas do Fim', 'monstros': [], 'desc': 'Níveis 250 a 500. Entre no portal do pátio oeste da cidade, ao sul da guilda.'})
    for il in ilhas:
        tipos_il = il['monstros'] + [m['tipo'] for m in il.get('menores', [])] + [il['chefe']]
        a, b = il['faixa']
        regioes = [r for r in regioes if r['nome'] != il['nome']]
        regioes.append({'nome': il['nome'], 'desc': 'Ilhas do Fim, %s.' % ('nível %d' % a if a == b else 'níveis %d a %d' % (a, b)),
                        'monstros': [mons_raw[t]['name'] for t in sorted(tipos_il, key=lambda t: mons_raw[t]['nivel'])]})


NOME_ATR = {'vida': 'vida', 'mana': 'mana', 'defesa': 'defesa', 'magia': 'magias', 'ataque': 'ataque', 'velocidade': 'velocidade'}


def atributos(txt):
    return ', '.join('+%s %s' % (v, NOME_ATR.get(k, k)) for k, v in re.findall(r'"(\w+)": (\d+)', txt))


cidade = ler_json('data/cidade.json', {})
npcs = [
    {'nome': 'Brann, o Mercador', 'local': 'Loja, na Cidade Murada', 'desc': 'Vende poções e equipamentos de mago e compra o saque das criaturas.'},
    {'nome': 'Lira, a Sacerdotisa', 'local': 'Templo', 'desc': 'Cura os feridos. É no templo que todo aventureiro começa.'},
    {'nome': 'Elyra, a Recepcionista', 'local': 'Guilda dos Aventureiros', 'desc': 'Dá as missões de caça e de coleta e entrega a recompensa à escolha.'},
    {'nome': 'Irmã Cecília', 'local': 'Templo', 'desc': 'Ajuda Lira no templo.'},
    {'nome': 'Lorde Aldric, o Regente', 'local': 'Salão do trono, no castelo', 'desc': 'Governa a Cidade Murada. O castelo fica no fundo da cidade.'},
    {'nome': 'Bento, o Bardo', 'local': 'Praça nos fundos do castelo (18h às 23h30)', 'desc': 'Toca ao lado da fogueira enquanto os moradores conversam.'},
    {'nome': 'Marlon, o Pescador', 'local': 'Píer, ao sul da cidade', 'desc': 'Passa o dia pescando na ponta do píer.'},
    {'nome': 'Guardas', 'local': 'Portão, templo, avenida, castelo e salão do trono', 'desc': 'Protegem a cidade e atacam monstros que chegam perto.'},
    {'nome': 'Viajante', 'local': 'Ruas da cidade', 'desc': 'Anda pelas ruas contando o que viu pelo caminho.'},
]
for mor in cidade.get('moradores', []):
    npcs.append({'nome': mor['nome'], 'local': 'Em casa, na cidade' if 'casa' in mor else 'Ruas da cidade',
                 'desc': 'Morador da cidade: de dia cuida dos afazeres, no fim da tarde vai à praça e de madrugada dorme.'})

# ---- combos, variantes, conjuntos, casas e acampamentos, lidos do próprio jogo
TIPO = {'single': 'Alvo único', 'cc': 'Controle', 'cone': 'Cone', 'line': 'Linha', 'area': 'Área', 'shield': 'Escudo', 'esquiva': 'Esquiva'}
combos = []
vistos = set()
for m in re.finditer(r'"(\w+)": \{"alvo": \[([^\]]*)\], "nome": "([^"]+)".*?"texto": "([^"]+)"', ler('scripts/game/combos.gd'), re.S):
    nome = m.group(3)
    if nome in vistos:
        continue
    vistos.add(nome)
    prepara = 'Cone ou linha' if m.group(1) in ('cone', 'line') else TIPO.get(m.group(1), m.group(1))
    combos.append([nome, prepara, m.group(4)[0].upper() + m.group(4)[1:]])

vg = ler('scripts/game/variantes.gd')
var_info = {m.group(1): (m.group(2), m.group(3)) for m in re.finditer(r'"(\w+)": \{"nome": "([^"]+)", "texto": "([^"]+)"', vg)}
bloco = re.search(r'const POR_TIPO := \{(.*?)\}', vg, re.S).group(1)
variantes = []
for m in re.finditer(r'"(\w+)": \[([^\]]*)\]', bloco):
    for v in gd_strings(m.group(2)):
        variantes.append([TIPO.get(m.group(1), m.group(1)), var_info[v][0], var_info[v][1]])

conjuntos = []
for m in re.finditer(r'"(\w+)": \{"nome": "([^"]+)", "nivel": (\d+),.*?"pecas": \[(.*?)\],\s*"atributos": (\{.*?\}), "dois": (\{.*?\}),\s*"quatro": "([^"]+)"', ler('scripts/equipment/item_sets.gd'), re.S):
    pecas = []
    for _, rotulo in re.findall(r'\["(\w+)", "([^"]+)"\]', m.group(4)):
        pecas.append(rotulo)
    conjuntos.append({'titulo': '%s (nível %s)' % (m.group(2), m.group(3)), 'itens': [
        'Peças: ' + ', '.join(pecas), 'Cada peça: atributos do seu espaço no nível %d' % (int(m.group(3)) + 3),
        '2 peças vestidas: ' + atributos(m.group(6)), '4 peças vestidas: ' + m.group(7)]})

casas = [[n, p + ' de ouro', e + ' espaços'] for n, p, e in re.findall(r'"casa_\d+": \["([^"]+)", (\d+), (\d+)\]', ler('scripts/game/house_store.gd'))]

iv = ler('scripts/equipment/item_variants.gd')


def sorteios(nome):
    bl = re.search(r'const %s := \[(.*?)\]\]' % nome, iv, re.S).group(1) + ']'
    return ', '.join('%s (+%s %s)' % (a, c, NOME_ATR.get(b, b)) for a, b, c in re.findall(r'\["([^"]+)", "(\w+)", (\d+)\]', bl))


a_cada = re.search(r'const A_CADA := (\d+)', ler('scripts/equipment/item_rewards.gd')).group(1)
acamps = [[a['nome'], a.get('titulo', ''), 'Vila Abandonada' if a.get('area') == 'vila' else a.get('area', '')]
          for a in ler_json('data/acampamentos.json', [])]

se = ler('scripts/equipment/item_series.gd')
materiais = gd_strings(re.search(r'const MATERIAIS := \[(.*?)\n\]', se, re.S).group(1))
serie_linhas = [[str(i * 10), 'Conjunto ' + n, '+%d vida e +%d%% magias' % (i * 10, 2 + int(i * 10 * 0.08))]
                for i, n in enumerate(materiais, 1)]

COMO_ESCAPAR = {
    'sombra': 'Some na fumaça e surge atrás do alvo, marcando o chão em volta. Saia de onde está',
    'salto': 'Pula em cima do alvo; quem for atingido fica lento. Saia do círculo antes da queda',
    'bombas': 'Lança vários projéteis em arco. Fique fora dos círculos',
    'aneis': 'Três ondas saem do chefe e atordoam. Fique entre uma e outra, ou longe',
    'ceifa': 'Fecha um anel em volta do alvo (o meio é seguro), depois estoura o meio e foge. Fique no meio até o anel estourar e saia logo em seguida',
    'investida': 'Corre em linha reta. Ande para o lado',
    'uivo': 'Onda em volta do chefe que deixa lento; fortalece o chefe e os reforços. Afaste-se',
    'raio_olho': 'O olho carrega e queima uma linha inteira. Ande para o lado',
}
bg = ler('scripts/game/boss_golpes.gd')
golpe_linhas = []
for m in re.finditer(r'"(\w+)": \{"nome": "([^"]+)", "tipo": "(\w+)"(.*?)(?=\n\t"|\n\})', bg, re.S):
    como = COMO_ESCAPAR.get(m.group(3), '')
    if m.group(1) == 'rainha_aracnidea':
        como = 'Lança casulos de teia que prendem. Fique fora dos círculos'
    vezes = re.search(r'"vezes": (\d+)', m.group(4))
    if vezes and int(vezes.group(1)) > 1:
        como = 'Corre em linha reta %s vezes seguidas. Ande para o lado a cada vez' % vezes.group(1)
    if m.group(1) in mons_raw:
        golpe_linhas.append([mons_raw[m.group(1)]['name'], m.group(2), como])

moch = ler_json('data/mochilas.json', [])
moch_linhas = [[str(m['nivel']), mons_raw[m['chefe']]['name'], m['onde'], str(25 * (i + 1))] for i, m in enumerate(moch, 1)]

paginas = {
    'combate': [
        {'titulo': 'Golpes dos chefes', 'texto': 'Cada chefe tem um golpe próprio, sempre avisado no chão. Ele fica mais frequente e mais forte conforme o chefe perde vida.',
         'tabela': {'cab': ['Chefe', 'Golpe', 'Como escapar'], 'linhas': golpe_linhas}},
        {'titulo': 'Dragões', 'itens': [
            'Dormem encolhidos enquanto ninguém está por perto e acordam quando alguém chega a cerca de 6 passos',
            'Abrem as asas ao lançar magia',
            'De tempos em tempos levantam voo e dão rasantes soltando rajadas do elemento deles. Saia do caminho']},
        {'titulo': 'Combos entre magias', 'texto': 'Uma magia (ou a esquiva) prepara a próxima por 6 segundos. O botão que ganha o bônus pisca em dourado; o bônus é gasto na primeira magia certa.',
         'tabela': {'cab': ['Combo', 'Prepara', 'Efeito'], 'linhas': combos}},
        {'titulo': 'Variantes de magia', 'texto': 'A partir do nível 3 da magia, cada magia de ataque ou escudo pode ser usada de um jeito diferente: abra o grimório, toque na magia e escolha. Dá para voltar ao Normal quando quiser.',
         'tabela': {'cab': ['Tipo de magia', 'Variante', 'O que muda'], 'linhas': variantes}},
        {'titulo': 'Elementos no cenário', 'texto': 'Fogo deixa o chão em chamas, água deixa poças e gelo congela o chão. Juntando elementos vêm as reações, também entre as suas magias e as de um amigo:', 'itens': [
            'Fogo na poça ou no gelo (ou água nas chamas): VAPOR, que atordoa',
            'Raio na poça: ÁGUA ELETRIZADA, com choques e paralisia',
            'Terra ou Natureza na poça: LODAÇAL, que prende e atrasa',
            'Vento nas chamas: INCÊNDIO, chamas maiores e mais fortes',
            'Monstro molhado leva 50% a mais de dano de raio',
            'Fogo, lava e raio põem fogo nas árvores']},
        {'titulo': 'Esquiva', 'itens': ['Tecla C ou botão Esquiva: um passo rápido, sem levar dano no começo (recarga de 1,2 segundo)', 'Depois de esquivar, o próximo alvo único causa mais dano (combo Contra-ataque)']},
        {'titulo': 'Chefes em fases', 'itens': [
            'Abaixo de 66% de vida o chefe fica furioso: mais rápido, e marca o chão em vermelho antes de um golpe em área. Saia do círculo',
            'Abaixo de 33% ele chama 2 ou 3 reforços e marca três círculos de uma vez',
            'Se o chefe recuperar toda a vida, morrer ou renascer, volta à primeira fase']},
        {'titulo': 'Cair e reanimar', 'itens': [
            'Com outros jogadores no mundo, quem cai fica 30 segundos no chão',
            'Um aliado ao lado segura F (ou o botão Reanimar) por 3 segundos e você levanta com 35% da vida',
            'Desistir (tecla R) ou o tempo acabar: morte normal. Jogando sozinho, a morte é imediata']},
    ],
    'equipamentos': [
        {'titulo': 'Mochilas', 'texto': 'Você começa com 25 espaços. A cada 10 níveis, a Elyra dá uma missão de mochila: derrote o chefe daquele nível e volte para ganhar mais 25. As missões são feitas em ordem e valem junto com a missão de caça.',
         'tabela': {'cab': ['Nível', 'Chefe', 'Onde', 'Espaços'], 'linhas': moch_linhas}},
        {'titulo': 'Equipar melhores', 'texto': 'O botão da mochila segue uma ordem de prioridade. Um item com mais do critério de cima ganha, e o de baixo só desempata.', 'itens': [
            '1º Dano: bônus de magia, dos elementos da sua classe e ataque', '2º Defesa', '3º Velocidade', '4º Mana', '5º Vida',
            'Os bônus de conjunto entram na conta', 'Os itens na mochila aparecem nessa mesma ordem, dos melhores para os piores']},
        {'titulo': 'Mochila cheia', 'itens': [
            'Saque e equipamentos de monstros comuns ficam no chão (não entram)',
            'Prêmios de chefe, baú de acampamento e missão entram mesmo assim e aparecem em vermelho']},
        {'titulo': 'Conjuntos por nível', 'texto': 'Um conjunto para cada classe a cada 10 níveis, do 10 ao 500, com 9 peças: cabeça, peito, ombros, luvas, pernas, botas, capa, cajado e livro. Vestindo 4 peças do mesmo conjunto você ganha o bônus da tabela.',
         'tabela': {'cab': ['Nível', 'Conjunto', 'Bônus com 4 peças'], 'linhas': serie_linhas}},
        {'titulo': 'Como conseguir os conjuntos por nível', 'itens': [
            'Monstros deixam peças da sua classe perto do nível deles, sem passar muito do seu: chance pequena nos comuns, maior nos elites e certa nos chefes',
            'Também saem de baús de acampamento e das recompensas de missões',
            'Brann vende as peças da sua classe do conjunto atual e do próximo',
            'A partir do conjunto de nível 50, vestir 4 peças envolve o mago numa aura',
            'A partir do nível 50 cajados e livros usam modelos mais detalhados']},
        {'titulo': 'Vender tudo', 'texto': 'O botão Vender todo o saque, na loja, também leva os equipamentos que não servem mais. Ele mostra a lista e pede confirmação.', 'itens': [
            'Nunca vende o que está vestido',
            'Equipamentos de outro elemento são vendidos em qualquer nível',
            'Os demais só quando são mais fracos que o vestido no mesmo espaço e não pedem um nível maior',
            'Se o espaço estiver vazio, o item fica com você']},
        {'titulo': 'Conjuntos', 'texto': 'Itens de moldura verde. Caem de chefes, baús de acampamento e, raramente, de elites, e podem aparecer nas recompensas de missões. Nenhum é vendido.'},
    ] + conjuntos + [
        {'titulo': 'Atributos e nível', 'itens': [
            'Os atributos saem do espaço e do nível do item: quanto maior o nível, maiores os atributos',
            'Itens especiais valem alguns níveis a mais: chefe e conjunto verde 3, únicos 1 a 3, recompensa Comum 2, Rara 4 e Épica 6',
            'Como o reforço é sempre menor que 10, um item 10 níveis acima nunca fica atrás']},
        {'titulo': 'Cajados, varinhas e cetros únicos', 'texto': 'Cada um que cai, sai de um baú ou é comprado sorteia madeira, núcleo e temperamento, e vem com atributos de 1 a 3 níveis acima.'},
        {'titulo': 'Recompensa à escolha', 'itens': [
            'A cada %s missões entregues, a Elyra oferece 3 equipamentos e você fica com um' % a_cada,
            'Raridades: Comum (verde), Raro (azul) e Épico (laranja), com atributos 2, 4 e 6 níveis acima; às vezes aparece uma peça de conjunto',
            'A oferta fica guardada até você escolher; antes disso a Elyra não dá missão nova']},
        {'titulo': 'Troca entre jogadores', 'itens': [
            'Perto de outro jogador aparece o botão Trocar (tecla G no PC)',
            'Cada um oferece itens da bolsa que não estejam vestidos, saque e ouro; qualquer mudança desfaz o Pronto dos dois',
            'A troca só acontece quando os dois marcam Pronto e Confirmar; afastar-se ou cair cancela']},
    ],
    'cidade': [
        {'titulo': 'Cidade Murada', 'itens': [
            'Entra-se por um único portão, o das casas; depois vêm a loja, a ferraria, o templo e a guilda, e por último o castelo',
            'É área segura: ninguém ataca você lá dentro, e de dentro não se atinge monstros do lado de fora',
            'Bonecos de treino ficam no cruzamento entre a guilda e o templo: dá para atacar à vontade']},
        {'titulo': 'Voltar para a cidade', 'itens': [
            'Botão Voltar: fique parado 3 segundos e vá para a sua casa (ou o templo). A tecla T leva sempre ao templo',
            'Andar, levar golpe, esquivar ou lançar magia cancela']},
        {'titulo': 'Casa própria', 'texto': 'Entre na casa à venda e toque no baú para comprar. O baú guarda itens, saque e ouro, vale para todos os personagens do mesmo aparelho e você pode escolher acordar ali.',
         'tabela': {'cab': ['Casa', 'Preço', 'Baú'], 'linhas': casas}},
        {'titulo': 'A rotina da cidade', 'itens': [
            'De dia os moradores cuidam dos afazeres', 'Das 18h às 23h30 se reúnem na praça dos fundos do castelo, com Bento, o Bardo, e conversam', 'De madrugada cada um volta para casa; quem estava sentado levanta para andar']},
        {'titulo': 'Jogando com amigos', 'itens': [
            'Todos entram no mesmo mundo, no navegador ou no app',
            'Se o dono do mundo não deixar entrar, depois de 3 tentativas o jogo usa um mundo reserva',
            'Se ficar sem conexão, o motivo aparece embaixo da barra de vida; o registro completo está em Menu → Diagnóstico']},
    ],
    'acampamentos': [
        {'titulo': 'Acampamentos de monstros', 'texto': 'Grupos fixos com um líder e um baú (quadrado no minimapa). Derrote o líder e chegue perto do baú: ouro, materiais, poções, muitas vezes um cajado único e chance de peça de conjunto. Cada jogador recebe o seu; o grupo volta em 4 minutos.',
         'tabela': {'cab': ['Acampamento', 'Líder', 'Onde'], 'linhas': acamps}},
    ],
}

regras = [
    'Toque no chão ou use o joystick para andar; no PC, WASD, setas ou clique. Shift corre.',
    'Controle (Xbox): analógico anda; A, X, Y, B, RB e RT+A, RT+X, RT+Y são as 8 magias; LB esquiva; LT escolhe o alvo; direcional para os lados usa poções, para cima abre o mapa, para baixo volta; Back abre a bolsa e Start o menu. A perto de um morador conversa. Nas telas, o analógico move o cursor, A clica e B fecha.',
    'Teclas no PC: magias 1 a 8, C esquiva, Espaço escolhe o alvo, Q e E poções, T teleporta ao templo, B ou I abre o inventário, P a ficha do personagem, M o mapa, Shift liga e desliga a corrida, F reanima, R desiste, G troca. Enter abre o chat (a fala aparece sobre a cabeça por 15 segundos). Alt+Enter alterna a tela cheia.',
    'O mapa começa escuro e abre por onde você passa; só aparecem nele os monstros que estão na sua tela.',
    'Escudo mágico: o do primeiro elemento protege o equivalente a 30% da sua vida, o do segundo 60% e o escudo fundido 100%.',
    'Zoom: roda do mouse, teclas - e +, ou Menu → Gráficos.',
    'Há um só nível mágico, que sobe com o uso das magias e aumenta dano e cura; o nível do personagem aumenta a vida e a mana.',
    'No começo você tem a 1ª magia do primeiro elemento e a 1ª da Luz. As seguintes liberam nos níveis mágicos 6, 11, 16, 21 e 26, e cada magia ganha até 5 melhorias conforme o nível sobe.',
    'No nível mágico 31 desperta o segundo elemento, com a mesma escada (31 a 56) e magias mais fortes.',
    'As misturas dos dois elementos são as magias supremas: escudo fundido, invocação fundida, ataque supremo e área suprema, liberadas com o segundo elemento avançado.',
    'A Defesa sobe quando você leva golpes.',
    'O Continente do Sul tem 25 áreas, do nível 8 ao 250. O mesmo tipo de monstro é mais forte nas áreas mais avançadas.',
    'Monstros dão experiência e ouro e podem deixar itens. Cada região tem os seus monstros.',
    'Cada monstro tem um nível. Nome verde: até 4 níveis acima do seu (normal). Laranja: 5 a 9 acima, bate 2x mais e dá 50% mais experiência. Vermelho: 10 ou mais acima, bate 5x mais e dá o dobro de experiência.',
    'Qualquer monstro comum pode nascer Elite (aura dourada): 2,6x vida, mais dano, 3x experiência e ouro e mais saque.',
    'Cada região tem um chefe (aura vermelha). Ele luta em três fases, demora alguns minutos para voltar, deixa um troféu valioso e pode deixar um equipamento único.',
    'O saque das criaturas (peles, ossos, gosmas...) vai para a bolsa de saque e é vendido ao Brann.',
    'Só a Cidade Murada é área segura: a antiga vila agora é terra de monstros.',
    'Morrer faz perder um pouco da experiência e voltar ao templo ou à sua casa.',
]

# ---- conjuntos por classe, um a cada 25 níveis (data/conjuntos_classe.json); a conta dos atributos é a de equipment/item_curva.gd
_curva = ler('scripts/equipment/item_curva.gd')
_fr = {k.lower(): json.loads(re.search(r'const %s := (\[[^\]]*\])' % k, _curva).group(1)) for k in ('DEFESA', 'VIDA', 'MANA', 'MAGIA')}
_esp = {'cabeca': 0, 'peito': 1, 'ombros': 2, 'maos': 3, 'pernas': 4, 'pes': 5, 'capa': 6, 'arma': 7, 'secundaria': 8, 'amuleto': 9, 'anel': 10}


def atributos(peca, l, aj, els):
    if peca not in _esp:
        return {'espaços': 10 + l // 5}
    e = _esp[peca]
    tot = {'defesa': 14 + 0.8 * l, 'vida': 30 + 6 * l + 0.002 * l * l, 'mana': 30 + 4 * l, 'magia': 12 + 0.5 * l}
    el = (4 + 0.2 * l) * {7: 0.55, 8: 0.45}.get(e, 0)
    st = {k: tot[k] * _fr[k][e] for k in tot if _fr[k][e] > 0}
    if el and not els:
        st['magia'] += el * 1.2
    if e == 7:
        st['ataque'] = 10 + 1.2 * l
    for x in els if el else []:
        st[x] = el * 2 / len(els)
    if e == 5:
        st['velocidade'] = min(18, 4 + l // 15)
    return {k: max(1, int(max(1, int(v + 0.5)) * aj.get(k, 1) + 0.5)) for k, v in st.items()}


por_classe = ler_json('data/conjuntos_classe.json', {})
_prontos = ler_json('data/conjuntos_pacotes.json', {})      # só conjunto com desenho pronto está no jogo
for _c, _lista in por_classe.get('conjuntos', {}).items():
    for _s in _lista:
        _s['pronto'] = '%s_%d' % (_c, _s['nivel']) in _prontos
        _s['bonus'] = ['%d peças: +%d vida e +%d%% magias' % (n, int((10 + _s['nivel']) * n / 4 + 0.5), int((2 + 0.08 * _s['nivel']) * n / 4 + 0.5)) for n in (4, 8, 12)]
        _s['atributos'] = {p: atributos(p, _s['nivel'], por_classe['ajuste'][_c], por_classe['elementos'][_c]) for p in _s['pecas']}

json.dump({'por_classe': por_classe, 'tipos': tipos, 'elementos': elementos, 'luz_desc': luz_desc, 'classes': classes, 'itens': itens,
           'monstros': monstros, 'regioes': regioes, 'npcs': npcs, 'regras': regras, 'paginas': paginas},
          open(out, 'w', encoding='utf-8'), ensure_ascii=False)
print('wiki:', len(classes), 'classes,', len(elementos), 'elementos,', len(monstros), 'monstros,', len(itens), 'itens')
