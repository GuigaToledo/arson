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
    ja = {r['nome'] for r in regioes}
    novas = []
    for z, tipos_z in por_zona.items():
        nome = cont['zonas'][z]
        if nome in ja:
            continue
        niveis = [mons_raw[t].get('nivel', 1) for t in tipos_z]
        faixa = 'nível %d' % min(niveis) if min(niveis) == max(niveis) else 'níveis %d a %d' % (min(niveis), max(niveis))
        lista = sorted(tipos_z, key=lambda t: (mons_raw[t].get('nivel', 1), mons_raw[t]['name']))
        novas.append((min(niveis), nome, {'nome': nome, 'desc': 'Continente do Sul, %s.' % faixa,
                                          'monstros': [mons_raw[t]['name'] for t in lista]}))
    if novas:
        regioes.append({'nome': 'Continente do Sul', 'monstros': [],
                        'desc': 'Terra grande ao sul: saia pela passagem sul da cidade e atravesse a ponte a partir do píer. '
                                'As regiões abaixo estão em ordem de dificuldade.'})
        regioes += [n[2] for n in sorted(novas, key=lambda n: n[:2])]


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
        'Peças: ' + ', '.join(pecas), 'Cada peça: ' + atributos(m.group(5)),
        '2 peças vestidas: ' + atributos(m.group(6)), '4 peças vestidas: ' + m.group(7)]})

casas = [[n, p + ' de ouro', e + ' espaços'] for n, p, e in re.findall(r'"casa_\d+": \["([^"]+)", (\d+), (\d+)\]', ler('scripts/game/house_store.gd'))]

iv = ler('scripts/equipment/item_variants.gd')


def sorteios(nome):
    bl = re.search(r'const %s := \[(.*?)\]\]' % nome, iv, re.S).group(1) + ']'
    return ', '.join('%s (+%s %s)' % (a, c, NOME_ATR.get(b, b)) for a, b, c in re.findall(r'\["([^"]+)", "(\w+)", (\d+)\]', bl))


a_cada = re.search(r'const A_CADA := (\d+)', ler('scripts/equipment/item_rewards.gd')).group(1)
acamps = [[a['nome'], a.get('titulo', ''), 'Vila Abandonada' if a.get('area') == 'vila' else a.get('area', '')]
          for a in ler_json('data/acampamentos.json', [])]

paginas = {
    'combate': [
        {'titulo': 'Combos entre magias', 'texto': 'Uma magia (ou a esquiva) prepara a próxima por 6 segundos. O botão que ganha o bônus pisca em dourado; o bônus é gasto na primeira magia certa.',
         'tabela': {'cab': ['Combo', 'Prepara', 'Efeito'], 'linhas': combos}},
        {'titulo': 'Variantes de magia', 'texto': 'A partir da melhoria 3, cada magia de ataque ou escudo pode ser usada de um jeito diferente: abra o grimório, toque na magia e escolha. Dá para voltar ao Normal quando quiser.',
         'tabela': {'cab': ['Tipo de magia', 'Variante', 'O que muda'], 'linhas': variantes}},
        {'titulo': 'Elementos no cenário', 'texto': 'Fogo deixa o chão em chamas, água deixa poças e gelo congela o chão. Juntando elementos vêm as reações, também entre as suas magias e as de um amigo:', 'itens': [
            'Fogo na poça ou no gelo (ou água nas chamas): VAPOR, que atordoa',
            'Raio na poça: ÁGUA ELETRIZADA, com choques e paralisia',
            'Terra ou Natureza na poça: LODAÇAL, que prende e atrasa',
            'Vento nas chamas: INCÊNDIO, chamas maiores e mais fortes',
            'Monstro molhado leva 50% a mais de dano de raio']},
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
        {'titulo': 'Conjuntos', 'texto': 'Itens de moldura verde. Caem de chefes, baús de acampamento e, raramente, de elites, e podem aparecer nas recompensas de missões. Nenhum é vendido.'},
    ] + conjuntos + [
        {'titulo': 'Cajados, varinhas e cetros únicos', 'texto': 'Cada um que cai, sai de um baú ou é comprado sorteia madeira, núcleo e temperamento. Os bônus são sempre a favor.', 'itens': [
            'Madeiras: ' + sorteios('MADEIRAS'), 'Núcleos: ' + sorteios('NUCLEOS'), 'Temperamentos: ' + sorteios('TEMPERAMENTOS')]},
        {'titulo': 'Recompensa à escolha', 'itens': [
            'A cada %s missões entregues, a Elyra oferece 3 equipamentos e você fica com um' % a_cada,
            'Raridades: Comum (verde), Raro (azul, com um bônus extra) e Épico (laranja, com dois); às vezes aparece uma peça de conjunto',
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
    'Teclas no PC: magias 1 a 8, C esquiva, Espaço escolhe o alvo, Q e E poções, T teleporta ao templo, B ou I abre o inventário, P a ficha do personagem, M o mapa, Shift liga e desliga a corrida, F reanima, R desiste, G troca. Enter abre o chat (a fala aparece sobre a cabeça por 15 segundos). Alt+Enter alterna a tela cheia.',
    'O mapa começa escuro e abre por onde você passa; só aparecem nele os monstros que estão na sua tela.',
    'Escudo mágico: o do primeiro elemento protege o equivalente a 30% da sua vida, o do segundo 60% e o escudo fundido 100%.',
    'Zoom: roda do mouse, teclas - e +, ou Menu → Gráficos.',
    'Há um só nível mágico, que sobe com o uso das magias e aumenta dano e cura; o nível do personagem aumenta a vida e a mana.',
    'No começo você tem a 1ª magia do primeiro elemento e a 1ª da Luz. As seguintes liberam nos níveis mágicos 6, 11, 16, 21 e 26, e cada magia ganha até 5 melhorias conforme o nível sobe.',
    'No nível mágico 31 desperta o segundo elemento, com a mesma escada (31 a 56) e magias mais fortes.',
    'As misturas dos dois elementos são as magias supremas: escudo fundido, invocação fundida, ataque supremo e área suprema, liberadas com o segundo elemento avançado.',
    'A Defesa sobe quando você leva golpes.',
    'Monstros dão experiência e ouro e podem deixar itens. Cada região tem os seus monstros.',
    'Cada monstro tem um nível. Nome verde: até 4 níveis acima do seu (normal). Laranja: 5 a 9 acima, bate 2x mais e dá 50% mais experiência. Vermelho: 10 ou mais acima, bate 5x mais e dá o dobro de experiência.',
    'Qualquer monstro comum pode nascer Elite (aura dourada): 2,6x vida, mais dano, 3x experiência e ouro e mais saque.',
    'Cada região tem um chefe (aura vermelha). Ele luta em três fases, demora alguns minutos para voltar, deixa um troféu valioso e pode deixar um equipamento único.',
    'O saque das criaturas (peles, ossos, gosmas...) vai para a bolsa de saque e é vendido ao Brann.',
    'Só a Cidade Murada é área segura: a antiga vila agora é terra de monstros.',
    'Morrer faz perder um pouco da experiência e voltar ao templo ou à sua casa.',
]

json.dump({'tipos': tipos, 'elementos': elementos, 'luz_desc': luz_desc, 'classes': classes, 'itens': itens,
           'monstros': monstros, 'regioes': regioes, 'npcs': npcs, 'regras': regras, 'paginas': paginas},
          open(out, 'w', encoding='utf-8'), ensure_ascii=False)
print('wiki:', len(classes), 'classes,', len(elementos), 'elementos,', len(monstros), 'monstros,', len(itens), 'itens')
