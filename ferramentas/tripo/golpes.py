# Golpes marciais dos summons (kung fu do norte), escritos como poses-chave sobre o mesmo
# esqueleto de animacoes.py. Cada golpe tem preparação, execução, impacto e recuperação.
# Além dos membros (frente, cima, fora), cada pose aceita:
#   inclina, torce, cabeca (graus, como antes), giro (volta do corpo inteiro, graus),
#   altura (metros acima do chão, nos saltos) e rola (tombo para o lado, graus).
# O momento do impacto de cada golpe está em godot/data/golpes_summon.json.

QUADROS = {"soco": 8, "gancho": 8, "cotovelada": 8, "joelhada": 8, "circular": 9, "rasteira": 9,
           "giro": 10, "voadora": 10, "borboleta": 10, "esquiva": 7}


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
    raise KeyError(nome)
