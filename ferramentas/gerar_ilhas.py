#!/usr/bin/env python3
"""Ilhas do Fim (níveis 250 a 500): mapa separado, alcançado pelo portal do lado oeste da cidade.

Escreve godot/data/maps/ilhas.txt (240x360, o mesmo tamanho do mapa atual), godot/data/ilhas.json
(ilhas, monstros de cada uma, portais) e completa godot/data/monstros.json e niveis_zonas.json.
O mapa antigo (ilha.txt) não é tocado: o jogo encosta o novo a leste, em x0. Pode rodar sempre.
  python3 ferramentas/gerar_ilhas.py
"""
import copy, json, math, os, random
from collections import deque

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'data')
W, H = 240, 360
X0 = 260  # coluna do mapa do jogo onde o mapa das ilhas começa (mapa atual tem 240 + faixa de mar)
BLOQUEIA = '~HRMQl'

# (nome, faixa, centro, raios, chão base, [(chão, quantas manchas, raio)], monstros comuns, chefe, densidade)
ILHAS = [
    ('Ilha dos Ecos Antigos', (250, 299), (60, 62), (46, 48), '.',
     [('f', 16, 7), ('r', 9, 6), ('R', 7, 3)], ['sentinela_ecoante', 'vortice_sanguineo'], 'eco_primordial', 0.008),
    ('Ilha dos Cristais do Tempo', (300, 349), (178, 62), (46, 48), 'k',
     [('r', 14, 7), (':', 8, 5), ('R', 12, 3)], ['cronos_eterno', 'golem_de_cristal'], 'guardiao_temporal', 0.008),
    ('Ilha Etérea das Sombras', (350, 399), (178, 180), (46, 48), 'g',
     [('f', 14, 7), (':', 7, 5), ('R', 7, 3)], ['espirito_escuro', 'ceifador_etereo'], 'senhor_das_sombras', 0.008),
    ('Ilha Pétrea do Gelo Eterno', (400, 449), (60, 180), (46, 48), 'n',
     [('r', 14, 7), ('R', 10, 3), ('~', 4, 4)], ['yeti_petreo', 'lobo_eterno'], 'tita_do_gelo_eterno', 0.008),
    ('Ilha do Caos Primordial', (450, 499), (60, 298), (46, 48), 'v',
     [('w', 14, 7), ('r', 6, 6), ('l', 11, 4)], ['guardiao_das_erupcoes', 'entropia_mutativa'], 'avatar_do_caos', 0.008),
    ('Cidadela do Fim dos Tempos', (500, 500), (180, 298), (42, 44), 'z',
     [('w', 8, 6), (':', 6, 5)], ['arauto_do_fim'], 'omega_o_fim', 0.003),
]
# chegada (portal de volta) na primeira ilha, em tiles do mapa das ilhas
CHEGADA = (24, 62)
# portal na cidade: pátio oeste, ao sul da guilda (na rua principal o telhado dela o escondia)
PORTAL_CIDADE = (10.5, 110.5)

# tipo: (nome, modelo existente, nível, ilha, tinta, escala, descrição)
COMUNS = {
    'sentinela_ecoante': ('Sentinela Ecoante', 'esqueleto_guerreiro', 260, 0, (1.35, 1.1, 0.7), 1.35, 'Guarda de uma cidade que só existe no eco.'),
    'vortice_sanguineo': ('Vórtice Sanguíneo', 'dragao_filhote', 285, 0, (1.35, 0.55, 0.65), 0.85, 'Cria dracônica que se alimenta de sangue antigo.'),
    'cronos_eterno': ('Cronos Eterno', 'cavaleiro_negro', 310, 1, (0.75, 1.05, 1.5), 1.4, 'Cavaleiro preso no mesmo instante há mil anos.'),
    'golem_de_cristal': ('Golem de Cristal', 'golem_lava', 335, 1, (0.7, 1.35, 1.6), 1.9, 'Cristal do tempo que aprendeu a andar.'),
    'espirito_escuro': ('Espírito Escuro', 'fantasma', 360, 2, (0.65, 0.5, 1.0), 1.4, 'Lamento sem dono que vaga entre as lápides.'),
    'ceifador_etereo': ('Ceifador Etéreo', 'demonio_menor', 385, 2, (0.6, 0.55, 1.25), 1.45, 'Colhe o que sobrou das almas da ilha.'),
    'yeti_petreo': ('Yeti Pétreo', 'golem_lava', 410, 3, (0.9, 1.15, 1.45), 2.0, 'Rocha e gelo com fome.'),
    'lobo_eterno': ('Lobo do Inverno Eterno', 'lobo_invernal', 435, 3, (0.8, 1.1, 1.6), 1.45, 'Caça na geleira que nunca derrete.'),
    'guardiao_das_erupcoes': ('Guardião das Erupções', 'golem_lava', 460, 4, (1.5, 0.8, 0.5), 2.1, 'Nasce de novo a cada erupção.'),
    'entropia_mutativa': ('Entropia Mutativa', 'demonio_menor', 485, 4, (0.8, 1.35, 0.55), 1.6, 'Nunca tem a mesma forma duas vezes.'),
    'arauto_do_fim': ('Arauto do Fim', 'cavaleiro_negro', 500, 5, (1.4, 0.6, 0.5), 1.6, 'Anuncia quem espera no centro da cidadela.'),
}
# tipo: (nome, modelo de chefe existente, nível, ilha, tinta, escala, vida x, dano x, xp x, descrição)
CHEFES = {
    'eco_primordial': ('Eco Primordial', 'dragao_anciao', 299, 0, (1.4, 1.1, 0.7), 1.6, 6, 1.6, 12, 'Entidade que existe entre o passado e o presente.'),
    'guardiao_temporal': ('Guardião Temporal', 'azghul_caldeira', 349, 1, (0.7, 1.1, 1.6), 2.0, 6, 1.6, 12, 'Decide que horas são na ilha.'),
    'senhor_das_sombras': ('Senhor das Sombras', 'azghul_caldeira', 399, 2, (0.55, 0.4, 0.95), 2.1, 6.5, 1.65, 13, 'Dono de tudo o que não tem luz.'),
    'tita_do_gelo_eterno': ('Titã do Gelo Eterno', 'dragao_glacial', 449, 3, (0.8, 1.2, 1.6), 1.7, 6.5, 1.7, 13, 'Dorme debaixo da geleira desde antes das ilhas.'),
    'avatar_do_caos': ('Avatar do Caos', 'dragao_anciao', 490, 4, (0.9, 0.5, 1.4), 1.8, 7, 1.75, 14, 'O caos primordial com um corpo emprestado.'),
    'omega_o_fim': ('Ômega, o Fim', 'dragao_anciao', 500, 5, (1.5, 0.45, 0.35), 2.3, 14, 2.0, 30, 'Chefe supremo de Arson.'),
}

# Chefes intermediários: um a cada 10 níveis, para as missões de mochila da Elyra.
# tipo: (nome, modelo de chefe existente, nível, ilha, tinta, escala, golpe emprestado, descrição)
MENORES = {
    'guardiao_do_eco': ('Guardião do Eco', 'lorde_orc', 260, 0, (1.3, 1.1, 0.7), 1.55, 'golem_ancestral', 'Repete o golpe de quem o desafia.'),
    'matriarca_ressonante': ('Matriarca Ressonante', 'matriarca_uivante', 270, 0, (1.3, 0.9, 1.2), 1.7, 'matriarca_uivante', 'O uivo dela volta três vezes.'),
    'colosso_da_memoria': ('Colosso da Memória', 'brontar_gigante', 280, 0, (1.2, 1.15, 0.8), 1.9, 'slime_rei', 'Feito de ruínas que lembram o que foram.'),
    'arauto_sanguineo': ('Arauto Sanguíneo', 'vorash_arauto', 290, 0, (1.4, 0.5, 0.6), 1.6, 'lich_mortecinza', 'Anuncia o Eco Primordial.'),
    'relojoeiro_partido': ('Relojoeiro Partido', 'malakar_caido', 310, 1, (0.7, 1.2, 1.5), 1.6, 'rei_goblin', 'Conserta o tempo quebrando quem passa.'),
    'colosso_prismatico': ('Colosso Prismático', 'colosso_magma', 320, 1, (0.6, 1.4, 1.6), 1.8, 'golem_ancestral', 'A luz entra nele e não acha a saída.'),
    'vigia_dos_segundos': ('Vigia dos Segundos', 'polifemo', 330, 1, (0.8, 1.2, 1.6), 1.7, 'polifemo', 'Um olho que nunca pisca.'),
    'rainha_cristalina': ('Rainha Cristalina', 'rainha_aracnidea', 340, 1, (0.7, 1.4, 1.5), 1.8, 'rainha_aracnidea', 'Tece fios de cristal.'),
    'lamento_coroado': ('Lamento Coroado', 'lich_mortecinza', 360, 2, (0.7, 0.55, 1.2), 1.7, 'lich_mortecinza', 'Rei de um povo que só sabe chorar.'),
    'carrasco_etereo': ('Carrasco Etéreo', 'capitao_grumak', 370, 2, (0.6, 0.6, 1.3), 1.75, 'lorde_orc', 'Executa sentenças que ninguém lembra.'),
    'lamina_sem_rosto': ('Lâmina sem Rosto', 'capitao_korvo', 380, 2, (0.5, 0.45, 1.0), 1.7, 'capitao_korvo', 'Você só vê quando já foi cortado.'),
    'morwen_das_trevas': ('Dama das Trevas', 'morwen_carmesim', 390, 2, (0.8, 0.4, 1.2), 1.7, 'slime_rei', 'Serve o Senhor das Sombras de má vontade.'),
    'senhor_da_nevasca': ('Senhor da Nevasca', 'skoll_inverno', 410, 3, (0.8, 1.15, 1.6), 1.7, 'matriarca_uivante', 'Corre na frente das tempestades.'),
    'gigante_da_geleira': ('Gigante da Geleira', 'jotun_picos', 420, 3, (0.85, 1.2, 1.5), 1.9, 'golem_ancestral', 'Cada passo abre uma fenda.'),
    'ogro_de_gelo_negro': ('Ogro de Gelo Negro', 'gorr_ogro', 430, 3, (0.55, 0.75, 1.2), 2.0, 'chefe_orc', 'Guarda um tesouro congelado.'),
    'serpe_do_inverno': ('Serpe do Inverno', 'hrimnir_geleira', 440, 3, (0.9, 1.3, 1.6), 1.8, 'polifemo', 'Sopra gelo mais velho que a cidade.'),
    'forjador_das_erupcoes': ('Forjador das Erupções', 'azghul_caldeira', 460, 4, (1.5, 0.9, 0.4), 1.9, 'rei_goblin', 'Martela a ilha até ela cuspir fogo.'),
    'minotauro_do_caos': ('Minotauro do Caos', 'guardiao_labirinto', 470, 4, (1.1, 0.6, 1.4), 1.9, 'lorde_orc', 'Perdeu o labirinto e ficou com a raiva.'),
    'lobo_da_entropia': ('Lobo da Entropia', 'fenrir_sombrio', 480, 4, (0.8, 1.3, 0.6), 1.9, 'capitao_korvo', 'Onde morde, nada volta ao que era.'),
}
# golpe emprestado (scripts/game/boss_golpes.gd) dos seis chefes principais
GOLPE_PRINCIPAL = {'eco_primordial': 'golem_ancestral', 'guardiao_temporal': 'lich_mortecinza', 'senhor_das_sombras': 'capitao_korvo',
                   'tita_do_gelo_eterno': 'slime_rei', 'avatar_do_caos': 'rei_goblin', 'omega_o_fim': 'lich_mortecinza'}
# mochilas 26 a 50 (nível 260 a 500, de 10 em 10), na ordem
MOCHILAS = ['guardiao_do_eco', 'matriarca_ressonante', 'colosso_da_memoria', 'arauto_sanguineo', 'eco_primordial',
            'relojoeiro_partido', 'colosso_prismatico', 'vigia_dos_segundos', 'rainha_cristalina', 'guardiao_temporal',
            'lamento_coroado', 'carrasco_etereo', 'lamina_sem_rosto', 'morwen_das_trevas', 'senhor_das_sombras',
            'senhor_da_nevasca', 'gigante_da_geleira', 'ogro_de_gelo_negro', 'serpe_do_inverno', 'tita_do_gelo_eterno',
            'forjador_das_erupcoes', 'minotauro_do_caos', 'lobo_da_entropia', 'avatar_do_caos', 'omega_o_fim']
# missões de caça das ilhas: (monstro, nível mínimo, quantos matar, quantos itens)
CACADAS = [('sentinela_ecoante', 250, 15, 8), ('vortice_sanguineo', 275, 15, 8), ('cronos_eterno', 300, 15, 8),
           ('golem_de_cristal', 325, 15, 8), ('espirito_escuro', 350, 15, 8), ('ceifador_etereo', 375, 15, 8),
           ('yeti_petreo', 400, 15, 8), ('lobo_eterno', 425, 15, 8), ('guardiao_das_erupcoes', 450, 15, 8),
           ('entropia_mutativa', 475, 15, 8), ('arauto_do_fim', 490, 12, 6), ('omega_o_fim', 500, 1, 1)]


def pos_menores():
    """Lugar de cada chefe intermediário: nas diagonais da ilha dele (longe das pontes e da chegada)."""
    saida = {}
    for i, il in enumerate(ILHAS):
        meus = [t for t, v in MENORES.items() if v[3] == i]
        for k, t in enumerate(meus):
            a = math.radians((225, 315, 45, 135)[k])
            (cx, cy), (rx, ry) = il[2], il[3]
            saida[t] = (int(cx + math.cos(a) * rx * 0.55), int(cy + math.sin(a) * ry * 0.55))
    return saida


def mon_hp(l): return 30 + 22 * l + 1.1 * l * l
def mon_atk(l): return 7 + 1.1 * l
def zona_xp(l): return (10 + 4 * l + 0.6 * l * l) / (1 + max(0, l - 90) / 320)


def monstro(base, tipo, nome, nivel, ilha, tinta, escala, vida, dano, xp, desc, chefe):
    m = copy.deepcopy(base)
    m.update(name=nome, categoria='chefe' if chefe else 'forte', nivel=nivel, regiao=ILHAS[ilha][0], desc=desc,
             hp=int(round(mon_hp(nivel) * vida)), atk=round(mon_atk(nivel) * dano, 1), xp=int(round(zona_xp(nivel) * xp)),
             scale=escala, chefe=chefe, sem_teto=True)
    m['def'] = round(nivel * (0.12 if chefe else 0.09), 1)
    m['hp_base'], m['atk_base'] = m['hp'], m['atk']
    m['gold'] = [nivel * (40 if chefe else 1), nivel * (90 if chefe else 3)]
    m.setdefault('colors', {})['tinta'] = list(tinta)
    if chefe:
        m['respawn'] = 900 if tipo == 'omega_o_fim' else 600
    else:
        m.pop('respawn', None)
        m.pop('golpe', None)
    m.pop('drop', None)  # itens únicos de nível baixo do modelo; as peças vêm da série do nível
    m.pop('drop_chance', None)
    return m


def gravar_monstros():
    """Acrescenta (ou refaz) os monstros das ilhas no fim de monstros.json sem reformatar o resto."""
    caminho = os.path.join(RAIZ, 'monstros.json')
    texto = open(caminho, 'rb').read().decode('utf-8')
    nl = '\r\n' if '\r\n' in texto else '\n'
    marca = ',' + nl + ' "sentinela_ecoante":'
    if marca in texto:
        texto = texto[:texto.index(marca)] + nl + '}' + nl
    atuais = json.loads(texto)
    novos = {}
    for t, (nome, mod, nv, il, tinta, esc, desc) in COMUNS.items():
        novos[t] = monstro(atuais[mod], t, nome, nv, il, tinta, esc, 1.15, 1.1, 1.4, desc, False)
    for t, (nome, mod, nv, il, tinta, esc, vida, dano, xp, desc) in CHEFES.items():
        novos[t] = monstro(atuais[mod], t, nome, nv, il, tinta, esc, vida, dano, xp, desc, True)
        novos[t]['golpe'] = GOLPE_PRINCIPAL[t]
    for t, (nome, mod, nv, il, tinta, esc, golpe, desc) in MENORES.items():
        novos[t] = monstro(atuais[mod], t, nome, nv, il, tinta, esc, 4.0, 1.4, 8, desc, True)
        novos[t]['golpe'] = golpe
    assert not set(novos) & set(atuais)
    corpo = (',' + nl).join(' %s: %s' % (json.dumps(k), json.dumps(v, ensure_ascii=False, separators=(',', ':')))
                           for k, v in novos.items())
    texto = texto.rstrip()
    assert texto.endswith('}')
    texto = texto[:-1].rstrip() + ',' + nl + corpo + nl + '}' + nl
    json.loads(texto)
    open(caminho, 'wb').write(texto.encode('utf-8'))
    return json.loads(texto)


def gravar_mochilas(monstros):
    """data/mochilas.json: as 25 primeiras (até o 250) ficam; as de 260 a 500 são refeitas aqui."""
    caminho = os.path.join(RAIZ, 'mochilas.json')
    texto = open(caminho, 'rb').read().decode('utf-8')
    nl = '\r\n' if '\r\n' in texto else '\n'
    lista = [m for m in json.loads(texto) if m['nivel'] <= 250]
    assert len(lista) == 25 and len(MOCHILAS) == 25
    for i, t in enumerate(MOCHILAS):
        nivel = 260 + 10 * i
        assert abs(monstros[t]['nivel'] - nivel) <= 1, t
        lista.append({'nivel': nivel, 'chefe': t, 'onde': monstros[t]['regiao']})
    texto = json.dumps(lista, ensure_ascii=False, indent=1) + '\n'
    open(caminho, 'wb').write(texto.replace('\n', nl).encode('utf-8'))


def gravar_quests(monstros):
    """Missões de caça das ilhas no fim de data/quests.json (marcadas com "ilha")."""
    caminho = os.path.join(RAIZ, 'quests.json')
    texto = open(caminho, 'rb').read().decode('utf-8')
    nl = '\r\n' if '\r\n' in texto else '\n'
    lista = [q for q in json.loads(texto) if not q.get('ilha')]
    for t, minimo, qtd, itens in CACADAS:
        m = monstros[t]
        lista.append({'tipo': 'matar', 'monstro': t, 'item': m['saque'][0][0], 'min': minimo, 'qtd': qtd, 'qtd_item': itens,
                      'titulo': 'Ilhas do Fim: %s' % m['name'], 'xp': int(m['xp'] * qtd * 1.5), 'ouro': int(qtd * m['gold'][1]), 'ilha': True})
    texto = json.dumps(lista, ensure_ascii=False, indent=1) + ('\n' if texto.endswith('\n') else '')
    open(caminho, 'wb').write(texto.replace('\n', nl).encode('utf-8'))


def desenhar():
    rnd = random.Random(500)
    g = [['~'] * W for _ in range(H)]

    def mancha(cx, cy, r, ch, so_terra=True):
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if 0 <= x < W and 0 <= y < H and math.hypot(x - cx, y - cy) <= r * rnd.uniform(0.75, 1.05):
                    if not so_terra or g[y][x] not in '~,':
                        g[y][x] = ch

    for nome, faixa, (cx, cy), (rx, ry), base, manchas, *_ in ILHAS:
        f1, f2 = rnd.uniform(0, 6.28), rnd.uniform(0, 6.28)
        for y in range(cy - ry - 8, cy + ry + 9):
            for x in range(cx - rx - 8, cx + rx + 9):
                if not (2 <= x < W - 2 and 2 <= y < H - 2):
                    continue
                a = math.atan2((y - cy) / ry, (x - cx) / rx)
                borda = 1.0 + 0.07 * math.sin(3 * a + f1) + 0.05 * math.sin(7 * a + f2)
                d = math.hypot((x - cx) / rx, (y - cy) / ry)
                if d <= borda:
                    g[y][x] = ',' if d > borda - 0.07 else base
        for ch, n, r in manchas:
            for _ in range(n):
                a, d = rnd.uniform(0, 6.28), math.sqrt(rnd.random()) * 0.72
                mancha(int(cx + math.cos(a) * d * rx), int(cy + math.sin(a) * d * ry), rnd.randint(max(1, r - 2), r), ch)

    # arena do chefe supremo: fosso de lava com quatro passagens
    cx, cy = ILHAS[5][2]
    for y in range(cy - 18, cy + 19):
        for x in range(cx - 18, cx + 19):
            d = math.hypot(x - cx, y - cy)
            if d < 13:
                g[y][x] = '#'
            elif d < 16:
                g[y][x] = 'l'

    def caminho(a, b, largura=4):
        n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) * 2 + 1
        for i in range(n + 1):
            px = a[0] + (b[0] - a[0]) * i / n
            py = a[1] + (b[1] - a[1]) * i / n
            for dy in range(-largura // 2, largura - largura // 2):
                for dx in range(-largura // 2, largura - largura // 2):
                    x, y = int(px) + dx, int(py) + dy
                    if 0 <= x < W and 0 <= y < H:
                        g[y][x] = '=' if g[y][x] in '~=' else (g[y][x] if g[y][x] == '#' else ':')

    caminho(CHEGADA, ILHAS[0][2])
    for i in range(len(ILHAS) - 1):
        caminho(ILHAS[i][2], ILHAS[i + 1][2])
    # praça da chegada e clareiras dos chefes
    mancha(CHEGADA[0], CHEGADA[1], 6, '#', False)
    for il in ILHAS[:5]:
        mancha(il[2][0], il[2][1], 7, ':', False)
    for x, y in pos_menores().values():
        mancha(x, y, 5, ':', False)
    return [''.join(l) for l in g]


def alcancaveis(rows):
    vistos = {CHEGADA}
    fila = deque([CHEGADA])
    while fila:
        x, y = fila.popleft()
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q not in vistos and 0 <= q[0] < W and 0 <= q[1] < H and rows[q[1]][q[0]] not in BLOQUEIA:
                vistos.add(q)
                fila.append(q)
    return vistos


def main():
    rows = desenhar()
    chao = alcancaveis(rows)
    for il in ILHAS:
        assert il[2] in chao, 'sem caminho até ' + il[0]
    menores = pos_menores()
    for t, p in menores.items():
        assert p in chao, 'sem caminho até ' + t
    # bolsões fechados por rocha ou lava viram parede, para nenhum monstro nascer preso
    rows = [''.join('R' if c not in BLOQUEIA and (x, y) not in chao else c for x, c in enumerate(l)) for y, l in enumerate(rows)]
    open(os.path.join(RAIZ, 'maps', 'ilhas.txt'), 'w', encoding='utf-8', newline='\n').write('\n'.join(rows) + '\n')

    monstros = gravar_monstros()
    gravar_mochilas(monstros)
    gravar_quests(monstros)

    dados = {
        'x0': X0,
        'portal_cidade': list(PORTAL_CIDADE),
        'chegada': [X0 + CHEGADA[0] + 0.5, CHEGADA[1] + 0.5],
        'nivel_recomendado': 250,
        'ilhas': [{
            'nome': nome, 'faixa': list(faixa), 'centro': [X0 + c[0] + 0.5, c[1] + 0.5], 'raios': list(r),
            'monstros': mons, 'dens': dens, 'chefe': chefe,
            'menores': [{'tipo': t, 'pos': [X0 + menores[t][0] + 0.5, menores[t][1] + 0.5]} for t, v in MENORES.items() if ILHAS[v[3]][0] == nome],
        } for nome, faixa, c, r, base, manchas, mons, chefe, dens in ILHAS],
    }
    open(os.path.join(RAIZ, 'ilhas.json'), 'w', encoding='utf-8', newline='\n').write(json.dumps(dados, ensure_ascii=False, indent=1) + '\n')

    caminho = os.path.join(RAIZ, 'niveis_zonas.json')
    texto = open(caminho, 'rb').read().decode('utf-8')
    nl = '\r\n' if '\r\n' in texto else '\n'
    faltam = [(il[0], il[1]) for il in ILHAS if json.dumps(il[0], ensure_ascii=False) not in texto]
    if faltam:
        corpo = ''.join(',%s %s: [%d, %d]' % (nl, json.dumps(n, ensure_ascii=False), a, b) for n, (a, b) in faltam)
        texto = texto.rstrip()[:-1].rstrip() + corpo + nl + '}' + nl
        json.loads(texto)
        open(caminho, 'wb').write(texto.encode('utf-8'))
    print('mapa %dx%d, %d tiles alcançáveis' % (W, H, len(chao)))


if __name__ == '__main__':
    main()
