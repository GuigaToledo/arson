"""Leva para o jogo o que o Blender fotografou.
python exporta.py <pasta das casas> <pasta das peças>   (rodar em arson-servidor)
Casas: godot/assets/predios/<nome>.webp + godot/data/peles_predio.json. Peças: godot/assets/objetos/<nome>.png + ancoras.json."""
import sys, os, json, glob
import numpy as np
from PIL import Image

PRED, PEC = sys.argv[1], sys.argv[2]
T = .643
TIPOS = json.load(open("godot/data/tipos_predio.json", encoding="utf8"))["tipos"]
PORTA = {"alfaiate": "azul", "padaria": "carvalho", "mercador": "verde", "ferraria": "escura", "livraria": "azul", "druida": "verde", "escriba": "roxa", "taverna": "carvalho", "olaria": "azul", "serraria": "clara", "correio": "azul",
    "joalheiro": "vinho", "botica": "verde", "peixaria": "azul", "quartel": "escura", "estabulo": "clara", "moleiro": "clara", "oficios": "verde", "guilda": "carvalho", "casa_de_guilda": "vinho", "catedral": "carvalho", "castelo": "escura", "mansao": "vinho", "cabana": "clara", "chale": "azul",
    "sobrado": "verde", "torre_casa": "escura", "casa_azul": "azul", "casa_musgo": "clara", "casa_vinho": "vinho", "casebre": "clara"}
# o que sai para fora da parede e barra a passagem: (x, y, largura, fundo) em metros; L e D são os lados da casa
FORA = {"padaria": lambda L, D: [(L, 1.9, .95, 2.6)], "ferraria": lambda L, D: [(L, 1.2, 1.25, 2.2), (L + .72, 4.55, .5, .7)], "escriba": lambda L, D: [(L - 2.4, D, 2.9, .8), (L, D - 2.4, .8, 2.7)], "olaria": lambda L, D: [(L, 2.9, 1.3, 2.6)],
    "serraria": lambda L, D: [(L + .15, 4.4, 1.4, 3.1)], "quartel": lambda L, D: [(L, -.6, 1.1, 3.)], "guilda": lambda L, D: [(L, -.5, 1.6, 3.3)], "casa_de_guilda": lambda L, D: [(-.8, D, 2.8, 1.25), (L - 1.7, D, 2.9, 1.25), (L, D - 1.6, 1.2, 1.7)],
    "castelo": lambda L, D: [(-1.7, D - 2.4, 1.7, 2.5), (-1.6, D, 4.2, 1.9), (L - 2.4, D, 4.3, 1.9), (L, D - 2.4, 1.9, 2.6), (L, -.9, 1.6, 3.4)], "estabulo": lambda L, D: [(.3, D + .1, 2.3, .8)], "oficios": lambda L, D: [(.8, D + .05, 2.6, .8), (7.8, D + .3, 2., .35), (10.3, D + .1, 1.5, .8)], "moleiro": lambda L, D: [(.35, D + .1, 1.7, .9), (2.6, D, 2.6, .6), (11.2, D + .1, 2.3, .8)]}


def limpa_sombra(im):
    """O chão que recebe a sombra deixa um véu escuro em volta: tira o véu e fica só a sombra."""
    a = np.array(im.convert("RGBA")).astype(np.float32); al = a[..., 3]; esc = (a[..., :3].max(-1) < 8) & (al < 235); novo = np.clip((al - 30) * 1.7, 0, 130); al[esc] = np.where(novo > 3, novo, 0)[esc]; a[..., 3] = al; return a.astype(np.uint8)


def recorta(a, ancora, multiplo=4):
    ys, xs = np.where(a[..., 3] > 3); x0, x1, y0, y1 = max(0, xs.min() - 2), min(a.shape[1], xs.max() + 3), max(0, ys.min() - 2), min(a.shape[0], ys.max() + 3); return a[y0:y1, x0:x1], [round(ancora[0] - x0, 1), round(ancora[1] - y0, 1)]


def luz(a, rel):
    """Só o que tem luz própria (vidro aceso, lampião, chama), na metade do tamanho: o jogo desenha por cima à noite, sem escurecer."""
    c = a[..., :3].astype(np.float32); mx, mn = c.max(-1), c.min(-1); quente = np.clip((mx - 188) / 30, 0, 1) * np.clip((mx - mn - 62) / 40, 0, 1); branco = np.clip((mx - 232) / 12, 0, 1) * np.clip((c[..., 0] - c[..., 2] - 6) / 14, 0, 1)
    m = np.maximum(quente, branco) * (a[..., 3] / 255.); im = Image.fromarray((np.dstack([c, m * 255])).astype(np.uint8)); h, w = m.shape
    cheia = Image.new("RGBA", (w + w % 2, h + h % 2)); cheia.paste(im); p = np.array(cheia).astype(np.float32); al = p[..., 3:]; b = lambda q: q.reshape(q.shape[0] // 2, 2, q.shape[1] // 2, 2, -1).mean((1, 3))
    sa = b(al); sc = b(p[..., :3] * al) / np.maximum(sa, 1e-3); grava(Image.fromarray(np.dstack([sc, sa]).clip(0, 255).astype(np.uint8)), rel, **({"quality": 90, "method": 6} if rel.endswith("webp") else {"optimize": True})); return float((m > .5).mean())


BRILHA = ["lampiao", "placa_rua", "arena_x", "arena_y", "portao_arco_x", "portao_arco_y", "torre_cidade", "torre_castelo", "moinho", "fonte", "mural"]
IMP = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://%s"

[params]

compress/mode=1
compress/high_quality=false
compress/lossy_quality=0.9
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
process/fix_alpha_border=true
process/premult_alpha=false
detect_3d/compress_to=0
"""
def grava(im, rel, **k):
    im.save("godot/" + rel, **k)
    if not os.path.exists("godot/" + rel + ".import"): open("godot/" + rel + ".import", "w", newline="\n").write(IMP % rel)
    else:
        t = open("godot/" + rel + ".import", encoding="utf8").read()
        if "mipmaps/generate=false" in t: open("godot/" + rel + ".import", "w", encoding="utf8", newline="\n").write(t.replace("mipmaps/generate=false", "mipmaps/generate=true"))


os.makedirs("godot/assets/predios", exist_ok=True); peles = json.load(open("godot/data/peles_predio.json", encoding="utf8"))      # dá para levar uma casa só
for f in sorted(glob.glob(os.path.join(PRED, "*.json"))):
    n = os.path.basename(f)[:-5]; d = json.load(open(f)); a, an = recorta(limpa_sombra(Image.open(f[:-5] + ".png")), d["ancora"]); t = TIPOS[d["tipo"]]; L, D = t["w"] / T, t["h"] / T
    grava(Image.fromarray(a), "assets/predios/%s.webp" % n, quality=92, method=6, alpha_quality=95); luz(a, "assets/predios/%s_luz.webp" % n); d["ancora"] = an + [d["ancora"][2]]; d["porta"] = "porta_" + PORTA[n]
    if n in FORA: d["solidos"] = [[round(v * T, 2) for v in r] for r in FORA[n](L, D)]
    peles[n] = d
json.dump(peles, open("godot/data/peles_predio.json", "w", encoding="utf8", newline="\n"), ensure_ascii=False, indent=1)

anc = json.load(open("godot/assets/objetos/ancoras.json", encoding="utf8")); ocupa = {}
for f in sorted(glob.glob(os.path.join(PEC, "*.png"))):
    n = os.path.basename(f)[:-4]
    if n.startswith("porta_"): grava(Image.open(f).convert("RGB"), "assets/predios/%s.webp" % n, quality=93, method=6); continue
    if n == "portao_folha": Image.open(f).convert("RGBA").save("godot/assets/objetos/portao_folha.png"); continue
    d = json.load(open(f[:-4] + ".json"))
    if n.startswith("moinho_pas_"): continue
    a, an = recorta(limpa_sombra(Image.open(f)), d["ancora"]); an[1] = round(an[1] + 25.6 * (n == "lampiao"), 1); grava(Image.fromarray(a), "assets/objetos/%s.png" % n, optimize=True); (luz(a, "assets/objetos/%s_luz.png" % n) if n in BRILHA else None); anc[n] = an; ocupa.update({n: d["ocupa"]} if "ocupa" in d else {})
pas = [os.path.join(PEC, "moinho_pas_%d.png" % q) for q in range(12)]
if all(os.path.exists(p) for p in pas):                          # as 12 posições das pás numa folha só (4 x 3)
    ims = [np.array(Image.open(p).convert("RGBA")) for p in pas]; al = np.max([i[..., 3] for i in ims], 0); ys, xs = np.where(al > 3); x0, x1, y0, y1 = xs.min() - 2, xs.max() + 3, ys.min() - 2, ys.max() + 3; w, h = x1 - x0, y1 - y0; F = Image.new("RGBA", (w * 4, h * 3))
    for i, im in enumerate(ims): F.paste(Image.fromarray(im[y0:y1, x0:x1]), ((i % 4) * w, (i // 4) * h))
    d = json.load(open(pas[0][:-4] + ".json")); grava(F, "assets/predios/moinho_pas.webp", quality=92, method=6, alpha_quality=95); anc["moinho_pas"] = [round(d["ancora"][0] - x0, 1), round(d["ancora"][1] - y0, 1)]
json.dump(anc, open("godot/assets/objetos/ancoras.json", "w", encoding="utf8", newline="\n"), ensure_ascii=False, indent=1)
json.dump(ocupa, open("ferramentas/predios3d/ocupa.json", "w", newline="\n"), indent=1)
print(len(peles), "casas", len(ocupa), "peças", sum(os.path.getsize(f) for f in glob.glob("godot/assets/predios/*.webp")) // 1024, "KB")
