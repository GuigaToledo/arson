# Golpes marciais dos summons (kung fu do norte), escritos como poses-chave sobre o mesmo
# esqueleto de animacoes.py. Cada golpe tem preparação, execução, impacto e recuperação.
# Além dos membros (frente, cima, fora), cada pose aceita:
#   inclina, torce, cabeca (graus, como antes), giro (volta do corpo inteiro, graus),
#   altura (metros acima do chão, nos saltos) e rola (tombo para o lado, graus).
# O momento do impacto de cada golpe está em godot/data/golpes_summon.json.

QUADROS = {"soco": 8, "gancho": 8, "cotovelada": 8, "joelhada": 8, "circular": 9, "rasteira": 9,
           "giro": 10, "voadora": 10, "borboleta": 10, "esquiva": 7,
           # golpes de assinatura
           "chute_duplo": 10, "machado": 9, "palmas": 8, "redemoinho": 10, "chicote": 9,
           "marretada": 9, "pisao": 9, "ombrada": 8, "cabecada": 8}


def _guarda(c):
    """postura de combate: base baixa, um pé à frente, mãos em guarda"""
    g = c.guarda_alta()
    g.update(L_coxa=(0.38, -0.92, 0.2), L_canela=(0.02, -1.0, 0.05), R_coxa=(-0.28, -0.95, 0.22), R_canela=(-0.42, -0.9, 0.08),
             inclina=6.0)
    return g


def _m(base, **mudancas):
    r = dict(base)
    r.update(mudancas)
    return r


def poses(c, nome):
    g = _guarda(c)
    if nome == "soco":  # direto de direita saindo do quadril
        arma = _m(g, R_braco=(-0.6, -0.55, 0.3), R_ante=(0.55, -0.15, 0.0), torce=-38.0, inclina=0.0)
        bate = _m(g, R_braco=(1.0, 0.02, 0.04), R_ante=(1.0, 0.02, -0.06), L_braco=(-0.2, -0.8, 0.35), L_ante=(0.5, 0.5, 0.0), torce=38.0, inclina=16.0,
                  L_coxa=(0.62, -0.78, 0.14), L_canela=(0.04, -1.0, 0.03), R_coxa=(-0.55, -0.82, 0.14), R_canela=(-0.66, -0.75, 0.04))
        return [(0.0, g), (0.28, arma), (0.5, bate), (0.68, bate), (1.0, g)]
    if nome == "gancho":  # soco circular de esquerda
        arma = _m(g, L_braco=(-0.35, -0.25, 0.95), L_ante=(0.3, 0.1, 0.9), torce=42.0)
        meio = _m(g, L_braco=(0.4, 0.0, 0.92), L_ante=(1.0, 0.05, 0.0), torce=0.0, inclina=10.0)
        bate = _m(g, L_braco=(0.85, 0.02, -0.15), L_ante=(0.25, 0.05, -1.0), torce=-42.0, inclina=12.0)
        return [(0.0, g), (0.28, arma), (0.42, meio), (0.55, bate), (0.7, bate), (1.0, g)]
    if nome == "cotovelada":  # cotovelo horizontal entrando junto
        arma = _m(g, R_braco=(-0.4, -0.2, 0.9), R_ante=(0.2, 0.35, -0.9), torce=-36.0)
        bate = _m(g, R_braco=(0.95, 0.05, -0.1), R_ante=(-0.45, 0.3, -0.8), torce=42.0, inclina=20.0,
                  L_coxa=(0.7, -0.72, 0.14), L_canela=(0.08, -1.0, 0.03), R_coxa=(-0.5, -0.86, 0.14))
        return [(0.0, g), (0.3, arma), (0.52, bate), (0.7, bate), (1.0, g)]
    if nome == "joelhada":
        puxa = _m(g, L_braco=(0.75, 0.15, 0.25), L_ante=(0.7, 0.3, -0.2), R_braco=(0.75, 0.15, 0.25), R_ante=(0.7, 0.3, -0.2), inclina=8.0)
        bate = _m(g, L_braco=(0.2, -0.75, 0.35), L_ante=(0.5, -0.5, 0.0), R_braco=(0.2, -0.75, 0.35), R_ante=(0.5, -0.5, 0.0),
                  R_coxa=(0.92, 0.38, 0.06), R_canela=(-0.35, -0.94, 0.0), L_coxa=(0.05, -1.0, 0.12), L_canela=(0.0, -1.0, 0.03),
                  inclina=-16.0, altura=0.12)
        return [(0.0, g), (0.3, puxa), (0.52, bate), (0.68, bate), (1.0, g)]
    if nome == "circular":  # chute circular de direita, na altura do peito
        sobe = _m(g, R_coxa=(0.15, -0.1, 1.0), R_canela=(-0.8, -0.35, 0.45), torce=-10.0, rola=-8.0, inclina=-4.0,
                  L_coxa=(0.0, -1.0, 0.12), L_canela=(0.0, -1.0, 0.03))
        bate = _m(sobe, R_coxa=(0.85, 0.15, 0.5), R_canela=(0.98, 0.15, -0.1), giro=62.0, rola=-20.0, inclina=-12.0,
                  L_braco=(0.4, -0.2, 0.9), L_ante=(0.5, 0.3, 0.4), R_braco=(-0.5, -0.6, 0.5), R_ante=(-0.3, -0.6, 0.4))
        return [(0.0, g), (0.3, sobe), (0.52, bate), (0.66, bate), (0.82, _m(sobe, giro=30.0)), (1.0, g)]
    if nome == "rasteira":  # agacha e varre o chão girando
        baixo = _m(g, L_coxa=(0.75, -0.25, 0.2), L_canela=(-0.65, -0.76, 0.0), R_coxa=(-0.1, -0.25, 1.0), R_canela=(-0.1, -0.35, 0.95),
                   inclina=30.0, L_braco=(0.5, -0.85, 0.35), L_ante=(0.35, -0.95, 0.1), R_braco=(-0.2, -0.3, 0.9), R_ante=(0.0, 0.0, 1.0))
        return [(0.0, g), (0.25, _m(baixo, giro=-60.0)), (0.5, _m(baixo, giro=110.0)), (0.7, _m(baixo, giro=250.0)),
                (0.85, _m(baixo, giro=320.0)), (1.0, _m(g, giro=360.0))]
    if nome == "giro":  # chute giratório de 360 graus
        arma = _m(g, giro=-30.0, torce=-30.0)
        vira = _m(g, giro=170.0, R_coxa=(0.1, -0.5, 0.85), R_canela=(-0.4, -0.8, 0.4), altura=0.1, inclina=0.0,
                  L_braco=(0.1, -0.3, 0.95), L_ante=(0.2, 0.0, 1.0), R_braco=(-0.1, -0.3, 0.95), R_ante=(0.0, 0.0, 1.0))
        bate = _m(vira, giro=400.0, R_coxa=(0.9, 0.3, 0.3), R_canela=(0.95, 0.3, 0.1), rola=-22.0, inclina=-20.0, altura=0.22)
        return [(0.0, g), (0.2, arma), (0.4, vira), (0.56, bate), (0.66, _m(bate, giro=425.0)), (0.84, _m(vira, giro=395.0, altura=0.0)), (1.0, _m(g, giro=360.0))]
    if nome == "voadora":  # salta e estende a perna no ar
        agacha = _m(g, L_coxa=(0.65, -0.75, 0.15), L_canela=(-0.4, -0.9, 0.03), R_coxa=(0.5, -0.85, 0.15), R_canela=(-0.55, -0.82, 0.03), inclina=24.0,
                    L_braco=(-0.5, -0.8, 0.3), R_braco=(-0.5, -0.8, 0.3))
        sobe = _m(g, altura=0.65, L_coxa=(0.55, -0.55, 0.15), L_canela=(-0.75, -0.65, 0.0), R_coxa=(0.75, -0.25, 0.1), R_canela=(-0.4, -0.9, 0.0), inclina=-8.0)
        bate = _m(g, altura=0.8, R_coxa=(1.0, -0.02, 0.05), R_canela=(1.0, 0.0, 0.0), L_coxa=(0.2, -0.65, 0.3), L_canela=(-0.9, -0.35, 0.0),
                  inclina=-26.0, cabeca=14.0, L_braco=(0.75, -0.1, 0.4), L_ante=(0.7, 0.4, 0.0), R_braco=(-0.7, -0.3, 0.55), R_ante=(-0.6, -0.1, 0.5))
        return [(0.0, g), (0.2, agacha), (0.38, sobe), (0.55, bate), (0.7, bate), (0.86, agacha), (1.0, g)]
    if nome == "borboleta":  # butterfly kick: corpo deitado girando no ar, pernas abertas
        arma = _m(g, giro=-50.0, inclina=26.0, torce=-35.0, L_coxa=(0.55, -0.8, 0.3), L_canela=(-0.2, -1.0, 0.05))
        ar1 = _m(g, giro=110.0, altura=0.7, inclina=62.0, L_coxa=(-0.65, -0.2, 0.75), L_canela=(-0.8, 0.0, 0.6), R_coxa=(-0.35, -0.8, 0.45), R_canela=(-0.7, -0.6, 0.3),
                 L_braco=(0.2, -0.2, 1.0), L_ante=(0.2, 0.0, 1.0), R_braco=(0.1, -0.4, 0.95), R_ante=(0.1, -0.2, 1.0))
        ar2 = _m(ar1, giro=250.0, altura=0.85, rola=14.0, L_coxa=(-0.45, -0.5, 0.75), L_canela=(-0.55, -0.4, 0.7), R_coxa=(-0.6, 0.1, 0.8), R_canela=(-0.65, 0.25, 0.7))
        cai = _m(g, giro=340.0, altura=0.15, inclina=28.0, L_coxa=(0.45, -0.85, 0.3), L_canela=(-0.2, -1.0, 0.05))
        return [(0.0, g), (0.22, arma), (0.42, ar1), (0.6, ar2), (0.8, cai), (1.0, _m(g, giro=360.0))]
    if nome == "esquiva":  # abaixa e sai de lado
        sai = _m(g, inclina=34.0, rola=24.0, torce=22.0, cabeca=10.0, L_coxa=(0.2, -0.7, 0.7), L_canela=(0.1, -1.0, 0.25), R_coxa=(0.3, -0.85, 0.2), R_canela=(-0.55, -0.82, 0.1))
        return [(0.0, g), (0.35, sai), (0.62, sai), (1.0, g)]
    if nome == "chute_duplo":  # salta e chuta duas vezes no ar, uma perna depois da outra
        agacha = _m(g, L_coxa=(0.65, -0.75, 0.15), L_canela=(-0.4, -0.9, 0.03), R_coxa=(0.5, -0.85, 0.15), R_canela=(-0.55, -0.82, 0.03), inclina=22.0)
        um = _m(g, altura=0.5, L_coxa=(0.92, 0.1, 0.08), L_canela=(0.95, 0.18, 0.0), R_coxa=(0.35, -0.75, 0.15), R_canela=(-0.8, -0.55, 0.0), inclina=-14.0)
        dois = _m(g, altura=0.75, R_coxa=(0.85, 0.5, 0.08), R_canela=(0.8, 0.6, 0.0), L_coxa=(0.2, -0.8, 0.25), L_canela=(-0.8, -0.55, 0.0), inclina=-28.0, cabeca=16.0,
                  L_braco=(0.6, 0.2, 0.55), L_ante=(0.7, 0.5, 0.1), R_braco=(-0.6, -0.2, 0.6), R_ante=(-0.5, 0.0, 0.6))
        return [(0.0, g), (0.16, agacha), (0.36, um), (0.46, um), (0.6, dois), (0.72, dois), (0.87, agacha), (1.0, g)]
    if nome == "machado":  # ergue a perna estendida acima da cabeça e desce como um machado
        sobe = _m(g, R_coxa=(0.5, 0.86, 0.12), R_canela=(0.45, 0.9, 0.05), L_coxa=(0.0, -1.0, 0.12), L_canela=(0.0, -1.0, 0.03), inclina=-20.0, cabeca=12.0, altura=0.08,
                  L_braco=(0.2, -0.4, 0.9), R_braco=(-0.3, -0.5, 0.8))
        desce = _m(g, R_coxa=(0.75, -0.62, 0.1), R_canela=(0.7, -0.7, 0.03), inclina=28.0, L_braco=(-0.4, -0.7, 0.5), R_braco=(-0.5, -0.6, 0.5))
        return [(0.0, g), (0.34, sobe), (0.48, sobe), (0.62, desce), (0.76, desce), (1.0, g)]
    if nome == "palmas":  # as duas palmas empurram juntas, do quadril para a frente
        junta = {}
        solta = {}
        for s in ("L_", "R_"):
            junta[s + "braco"] = (-0.45, -0.75, 0.4)
            junta[s + "ante"] = (0.7, -0.1, -0.35)
            solta[s + "braco"] = (1.0, -0.08, 0.16)
            solta[s + "ante"] = (1.0, 0.06, -0.12)
        a = _m(g, inclina=-8.0, torce=-18.0, L_coxa=(0.2, -0.95, 0.2), R_coxa=(-0.4, -0.9, 0.2), **junta)
        b = _m(g, inclina=20.0, torce=6.0, L_coxa=(0.7, -0.72, 0.14), L_canela=(0.05, -1.0, 0.03), R_coxa=(-0.58, -0.8, 0.14), R_canela=(-0.68, -0.73, 0.04), **solta)
        return [(0.0, g), (0.34, a), (0.54, b), (0.72, b), (1.0, g)]
    if nome == "redemoinho":  # gira o corpo com os dois braços abertos em ondas, baixo e contínuo
        baixo = _m(g, L_coxa=(0.4, -0.72, 0.55), L_canela=(0.0, -1.0, 0.2), R_coxa=(-0.3, -0.75, 0.55), R_canela=(-0.2, -0.95, 0.2), inclina=14.0)
        v1 = _m(baixo, giro=90.0, rola=14.0, L_braco=(0.2, 0.25, 0.95), L_ante=(0.4, 0.5, 0.75), R_braco=(0.0, -0.7, 0.7), R_ante=(0.3, -0.6, 0.7))
        v2 = _m(baixo, giro=210.0, rola=-14.0, R_braco=(0.2, 0.25, 0.95), R_ante=(0.4, 0.5, 0.75), L_braco=(0.0, -0.7, 0.7), L_ante=(0.3, -0.6, 0.7))
        v3 = _m(v1, giro=320.0)
        return [(0.0, g), (0.2, _m(baixo, giro=-40.0)), (0.38, v1), (0.58, v2), (0.78, v3), (1.0, _m(g, giro=360.0))]
    if nome == "chicote":  # o braço sai lá de trás e estala à frente, como um cipó
        arma = _m(g, R_braco=(-0.85, 0.35, 0.4), R_ante=(-0.6, 0.75, 0.15), torce=-45.0, inclina=-10.0)
        meio = _m(g, R_braco=(0.1, 0.85, 0.5), R_ante=(0.4, 0.9, 0.2), torce=0.0)
        estala = _m(g, R_braco=(0.9, -0.35, 0.1), R_ante=(0.85, -0.55, -0.05), torce=42.0, inclina=30.0,
                    L_braco=(-0.5, -0.5, 0.65), L_coxa=(0.7, -0.72, 0.14), R_coxa=(-0.5, -0.86, 0.14))
        return [(0.0, g), (0.3, arma), (0.45, meio), (0.58, estala), (0.75, estala), (1.0, g)]
    if nome == "marretada":  # os dois punhos sobem e desabam no chão
        alto = {}
        baixo = {}
        for s in ("L_", "R_"):
            alto[s + "braco"] = (-0.1, 0.98, 0.3)
            alto[s + "ante"] = (-0.45, 0.85, -0.2)
            baixo[s + "braco"] = (0.75, -0.65, 0.18)
            baixo[s + "ante"] = (0.55, -0.83, -0.1)
        a = _m(g, inclina=-20.0, cabeca=-8.0, **alto)
        b = _m(g, inclina=46.0, cabeca=14.0, L_coxa=(0.65, -0.7, 0.35), L_canela=(-0.25, -0.97, 0.05), R_coxa=(0.2, -0.85, 0.4), R_canela=(-0.7, -0.7, 0.1), **baixo)
        return [(0.0, g), (0.36, a), (0.46, a), (0.6, b), (0.78, b), (1.0, g)]
    if nome == "pisao":  # levanta o joelho bem alto e esmaga o chão
        sobe = _m(g, R_coxa=(0.65, 0.2, 0.4), R_canela=(-0.2, -1.0, 0.1), L_coxa=(0.0, -1.0, 0.18), L_canela=(0.0, -1.0, 0.05), inclina=-10.0,
                  L_braco=(0.3, -0.2, 0.95), L_ante=(0.3, 0.7, 0.5), R_braco=(0.1, -0.2, 1.0), R_ante=(0.2, 0.75, 0.45))
        bate = _m(g, R_coxa=(0.55, -0.7, 0.45), R_canela=(-0.05, -1.0, 0.05), L_coxa=(-0.2, -0.85, 0.45), L_canela=(-0.4, -0.9, 0.1), inclina=24.0,
                  L_braco=(0.0, -0.9, 0.6), R_braco=(0.1, -0.9, 0.55))
        return [(0.0, g), (0.34, sobe), (0.46, sobe), (0.58, bate), (0.78, bate), (1.0, g)]
    if nome == "ombrada":  # encolhe e investe com o ombro
        encolhe = _m(g, inclina=18.0, torce=28.0, R_braco=(0.2, -0.95, 0.1), R_ante=(0.8, 0.3, -0.5), L_braco=(0.4, -0.7, 0.3), L_ante=(0.5, 0.4, -0.6),
                     L_coxa=(0.55, -0.8, 0.2), R_coxa=(-0.1, -0.95, 0.2))
        bate = _m(encolhe, inclina=40.0, torce=46.0, cabeca=8.0, L_coxa=(0.85, -0.5, 0.15), L_canela=(0.1, -1.0, 0.03), R_coxa=(-0.65, -0.72, 0.15), R_canela=(-0.8, -0.55, 0.05))
        return [(0.0, g), (0.3, encolhe), (0.55, bate), (0.72, bate), (1.0, g)]
    if nome == "cabecada":  # joga a cabeça para trás e acerta com a testa
        arma = _m(g, inclina=-22.0, cabeca=-22.0, L_braco=(0.2, -0.7, 0.7), R_braco=(0.2, -0.7, 0.7))
        bate = _m(g, inclina=40.0, cabeca=34.0, L_braco=(-0.55, -0.6, 0.55), L_ante=(-0.3, -0.7, 0.5), R_braco=(-0.55, -0.6, 0.55), R_ante=(-0.3, -0.7, 0.5),
                  L_coxa=(0.68, -0.73, 0.15), R_coxa=(-0.5, -0.86, 0.15))
        return [(0.0, g), (0.32, arma), (0.54, bate), (0.72, bate), (1.0, g)]
    raise KeyError(nome)
