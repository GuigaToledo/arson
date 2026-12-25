"""Projeção do farm contra a subida de nível (docs/projecao-farm.md).
Simula um jogador de cada classe que faz cada conjunto na ordem, com as regras do jogo: tentativa de 2,7 s com chance por nível
(game/coleta.gd), curva de profissão (game/profissoes.gd), receitas (ferraria, aranhas, couro, livros, marcenaria, joalheria).
Uso: python ferramentas/projecao_farm.py [saida.md]"""
import bisect, json, os, sys
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot")
J = lambda f: json.load(open(os.path.join(R, "data", f + ".json"), encoding="utf-8"))
metais = {m["id"]: m for m in J("metais")}; madeiras = {m["id"]: m for m in J("madeiras")}
FER = {"cobre": (1, 2), "ferro": (3, 6), "prata": (7, 8), "mithril": (9, 11), "adamante": (12, 14), "obsidiana": (15, 17), "draconio": (18, 22), "aco_ancestral": (23, 24), "ecoita": (25, 29),
       "cronita": (30, 34), "umbrita": (35, 39), "glacita": (40, 44), "caosita": (45, 49), "ferro_fim": (50, 50)}
MAD = {"salgueiro": (1, 2), "teca": (3, 6), "ebano": (7, 8), "cinzaviva": (9, 11), "pinho_gelo": (12, 14), "sangueira": (15, 17), "assombro": (18, 22), "anciao": (23, 24), "raiz_eco": (25, 29),
       "cronomadeira": (30, 34), "umbral": (35, 39), "cristalina": (40, 44), "caotica": (45, 49), "fim": (50, 50)}
FAIXAS = [1, 30, 70, 120, 150, 180, 250, 350, 400, 450]
GRAUS = [30, 90, 120, 180, 250, 300, 400, 500]
BASE, ALCANCA, TETO = 0.006, 0.03, 2.0      # iguais a Profissoes.ritmo
da = lambda t, o: next(k for k, (a, b) in t.items() if a <= o <= b)
faixa = lambda o: max(f for f in FAIXAS if o * 10 >= f)
sobe = lambda n: round((8 + n) * (7.2 + .144 * n))
item = lambda b, n: round(b * (1 + n / 50))
ACUM = [0]
for _n in range(1, 500): ACUM.append(ACUM[-1] + sobe(_n))
class P:
    def __init__(s): s.nivel = 1; s.xp = {}; s.t = 0.0; s.por = {}
    def nv(s, p): return bisect.bisect_right(ACUM, s.xp.get(p, 0))
    def ganha(s, p, x):
        n = s.nv(p); s.xp[p] = s.xp.get(p, 0) + round(x * (1 + n * BASE) * (1 + min(TETO, max(0, s.nivel - n) * ALCANCA)))
    def gasta(s, q, t): s.t += t; s.por[q] = s.por.get(q, 0) + t
def coleta(p, prof, rec, q):
    """tira q unidades do recurso, subindo antes o ofício no melhor recurso que já alcança"""
    lista = sorted((metais if prof == "mineracao" else madeiras).values(), key=lambda m: m["nivel"]); feito = 0; treino = 0
    lista = [m for m in lista if m["id"] not in ("ouro", "platina")]
    while feito < q:
        n = p.nv(prof); alvo = rec if n >= rec["nivel"] else [m for m in lista if m["nivel"] <= n][-1]
        g = sum(n >= x for x in GRAUS)
        ch = min(1, .5 + .5 * (n - alvo["nivel"]) / (40 + alvo["nivel"] * .2)); seg = 2.7 * (1 - .055 * g) / ch
        p.gasta("coletar" if alvo is rec else "treinar coleta", seg + .9)      # 0,9 s por unidade andando de uma para outra
        p.ganha(prof, alvo["xp"])
        if prof == "corte": p.ganha("marcenaria", max(1, alvo["xp"] // 3))
        if alvo is rec: feito += 1
        else: treino += 1
    return treino
def ate(p, prof, nivel, passo):
    """repete a receita (que ensina o ofício) até o nível pedido; devolve quantas a mais"""
    k = 0
    while p.nv(prof) < nivel and k < 20000: passo(); k += 1
    return k
def lingotes(p, id, q):
    m = metais[id]; coleta(p, "mineracao", m, q * (4 if m["nivel"] >= 180 else 3))
    p.gasta("oficina", 5.0 * q); p.ganha("ferraria", m["xp"] * q)
def faz(p, classe, o):
    extra = {}; nv = o * 10; f = faixa(o); met = da(FER, o); mad = da(MAD, o)
    if classe == "necromancer":
        lingotes(p, met, 20)
        ant = da(FER, max(1, o - 1)); extra["lingotes a mais"] = ate(p, "ferraria", nv - 2, lambda: lingotes(p, met if p.nv("ferraria") >= metais[met]["nivel"] else ant, 1))
        for k in (3, 6, 3, 2, 4, 2): p.ganha("ferraria", item(metais[met]["xp"] * 4, nv - 4)); p.gasta("oficina", 12)
    else:
        q = 15; prof, mat = ("alfaiataria", "tecido") if classe == "arcanista" else ("curtume", "couro")
        def pano():      # 2 teias (passivas) ou 2 peles (1 bicho de pele a cada 2 abates, contados na caça)
            p.gasta("oficina", 4); p.ganha(prof, 8 + f)
        for _ in range(q): pano()
        extra[mat + " a mais"] = ate(p, "alfaiataria", nv - 2, (pano if classe == "arcanista" else lambda: (p.gasta("oficina", 10), p.ganha("alfaiataria", item((8 + f) * 2, nv)))))
        for k in (2, 4, 1, 3, 1, 2, 2): p.ganha("alfaiataria", item((8 + f) * k * 2, nv - 4)); p.gasta("oficina", 12)
    # varinha: 3 toras, joia de foco (1 lingote), junção; anel e colar do nível (2 lingotes cada)
    m = madeiras[mad]
    def serra():
        coleta(p, "corte", m, 3)
        p.ganha("marcenaria", item(m["xp"] * 2, max(1, nv - 10))); p.gasta("oficina", 12)
    serra(); extra["corpos de varinha a mais"] = ate(p, "marcenaria", nv - 10, serra)
    lingotes(p, met, 1); p.ganha("joalheria", item(metais[met]["xp"] * 2, max(1, nv - 10)))
    p.gasta("oficina", 20)
    return extra


def horas_cacando(nivel, seg):
    """tempo de caça até o nível, matando monstros do próprio nível, um a cada `seg` segundos"""
    alvo = 120 * (nivel - 1) ** 2.5; x = t = 0.0
    while x < alvo:
        n = int((x / 120) ** .4) + 1; ganho = (10 + 4 * n + .6 * n * n) / (1 + max(0, n - 90) / 320); x += ganho; t += seg
    return t / 3600


if __name__ == "__main__":
    niveis = [10, 25] + list(range(50, 501, 25)); out = ["# Projeção do farm contra a subida de nível", "", "Gerado por `ferramentas/projecao_farm.py`. Tempo de trabalho com o jogador na frente (as teias, o papiro e as peles crescem ou caem enquanto ele caça).", "Caça: monstro do próprio nível, um a cada 6 segundos.", ""]
    caca = {n: horas_cacando(n, 6) for n in niveis}
    for c in ("necromancer", "arcanista", "druida"):
        p = P(); out += [f"## {c.capitalize()}", "", "| Conjunto | Horas de farm até ele | Horas de caça até o nível | Farm / caça | Trabalho extra para o nível do ofício |", "|---|---|---|---|---|"]
        for n in niveis:
            p.nivel = n; e = faz(p, c, max(1, -(-n // 10))); h = p.t / 3600
            out.append(f"| {n} | {h:.1f} | {caca[n]:.1f} | {h / max(.01, caca[n]):.0%} | " + ", ".join(f"{v} {k}" for k, v in e.items() if v) + " |")
        out += ["", "Onde o tempo foi: " + ", ".join(f"{k} {v / 3600:.1f} h" for k, v in p.por.items()) + ".", ""]
    t = "\n".join(out); print(t)
    if len(sys.argv) > 1: open(sys.argv[1], "w", encoding="utf-8", newline="\n").write(t + "\n")
