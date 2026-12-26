# Recorta as fotos de conjunto_classe.py e monta o pacote do conjunto (godot/assets/classe/pacotes/<classe>_<nivel>.conj, lido por
# equipment/conj_arte.gd): um .webp por peça, com todas as animações em quadros justos. Também corta os ícones (a lista com o SHA-256 é de conjuntos_lista.py).
# uso: python conjunto_folhas.py <pasta das fotos> <classe> <nivel> [pasta dos ícones]
# EMENDA=1: as fotos são só de algumas animações; elas entram no lugar das antigas dentro do pacote que já existe (conjuntos_sentar.sh).
import sys, os, json, struct, hashlib, io
import numpy as np
from PIL import Image
HD = bool(os.environ.get("HD")); FOTOS, CL, NIVEL = sys.argv[1:4]; ICO = sys.argv[4] if len(sys.argv) > 4 else None
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot"); DEST = os.path.join(RAIZ, "assets", "classe"); [os.makedirs(os.path.join(DEST, d), exist_ok=True) for d in ("pacotes", "icones")]; NOME = "%s_%s%s" % (CL, NIVEL, "_hd" if HD else "")
PEX, PEY, MAXL = (384, 528, 4096) if HD else (192, 264, 4096)      # HD=1: fotos no dobro (conjunto_classe.py), guardadas a 1,5: a mesma nitidez do corpo, para os menus
# o jogo desenha o quadro a 47% (e com o zoom longe a 26%): peças soltas guardadas pela metade, conjunto inteiro e armas a 3/4
CHEIA = ("completo", "arma", "secundaria", "mochila", "cabeca", "peito", "ombros", "maos", "pernas", "pes", "capa") if HD else ("completo", "arma", "secundaria");                               # o pé no quadro virtual de 384 px (cabem foice erguida e asas)
pacote = {}; blob = []; pos_blob = 0


meta = json.load(open(os.path.join(FOTOS, "meta.json"))); anims = meta["anims"]; total = 0
for grupo, linhas in meta["linhas"].items():
    Q = {l: {} for l in linhas}                              # peça -> (anim, dir, k) -> (imagem, ox, oy)
    for an, n in anims.items():
        for k in range(n):
            b = os.path.join(FOTOS, "%s_%s_%02d" % (grupo, an, k)); im = np.asarray(Image.open(b + ".png").convert("RGBA")).copy(); im[im[..., 3] < 6] = 0
            for l, d, X, Y, x0, y0, x1, y1 in json.load(open(b + ".json")):
                c = im[Y:Y + y1 - y0, X:X + x1 - x0]; a = c[..., 3]; ys = np.flatnonzero(a.max(1)) if a.size else []; xs = np.flatnonzero(a.max(0)) if a.size else []
                if len(ys) == 0: Q[l][(an, d, k)] = None; continue
                f, ox, oy = Image.fromarray(c[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1]), PEX + x0 + int(xs[0]), PEY + y0 + int(ys[0])
                if True:                                       # encaixa numa grade de 4 px para a redução cair em pixel inteiro
                    q4 = 3 if l in CHEIA else 2
                    a_, b_ = ox // 4 * 4, oy // 4 * 4; w_, h_ = -(-(ox - a_ + f.width) // 4) * 4, -(-(oy - b_ + f.height) // 4) * 4; g = Image.new("RGBA", (w_, h_)); g.paste(f, (ox - a_, oy - b_)); f = g.convert("RGBa").resize((w_ * q4 // 4, h_ * q4 // 4), Image.LANCZOS).convert("RGBA"); ox, oy = a_ * q4 // 4, b_ * q4 // 4
                Q[l][(an, d, k)] = (f, ox, oy)
    # a placa de vídeo sem memória entrega desenho vazio ou estragado: apaga a foto para o Blender refazer e desiste do pacote
    chave = "completo" if "completo" in linhas else linhas[0]; med = {}; falha = set()
    for (an, d, k), q in Q[chave].items():
        a = np.asarray(q[0]).astype(float) if q else None; o = a[..., 3] > 200 if q else None; med[(an, d, k)] = (int(o.sum()), a[..., :3][o].mean(0)) if q and o.any() else (0, np.zeros(3))
    for an, n in anims.items():
        for d in range(8):
            v = [med[(an, d, k)] for k in range(n)]; m = np.median([x[0] for x in v]); c = np.median([x[1] for x in v if x[0]] or [np.zeros(3)], axis=0)
            if chave == "completo": falha |= {(an, k) for k in range(n) if v[k][0] < .35 * m or v[k][0] == 0 or np.abs(v[k][1] - c).max() > 45}
    if linhas == ["mochila"]:                                # bolsa sozinha: quadro quase vazio nas 8 direções
        for an, n in anims.items(): v = [sum(med[(an, d, k)][0] for d in range(8)) for k in range(n)]; falha |= {(an, k) for k in range(n) if v[k] < .35 * np.median(v) or v[k] == 0}
    if falha:
        for an, k in falha: [os.remove(os.path.join(FOTOS, "%s_%s_%02d%s" % (grupo, an, k, x))) for x in (".png", ".json")]
        sys.exit("fotos estragadas apagadas para refazer: " + ", ".join("%s_%s_%02d" % (grupo, an, k) for an, k in sorted(falha)))
    if "completo" in linhas and "idle" in anims and not HD:                                     # retrato para a wiki: de frente e de costas
        R = Image.new("RGBA", (440, 270))
        for i, (d, ordem) in enumerate(((1, ("mochila", "completo", "secundaria", "arma")), (5, ("completo", "secundaria", "arma", "mochila")))):
            for l in ordem:
                q = Q.get(l, {}).get(("idle", d, 0))
                if q:
                    f, ox, oy = q
                    if l not in CHEIA: f, ox, oy = f.resize((f.width * 3 // 2, f.height * 3 // 2), Image.LANCZOS), ox * 3 // 2, oy * 3 // 2
                    c = Image.new("RGBA", (220, 270)); c.paste(f, (ox - PEX * 3 // 4 + 110, oy - PEY * 3 // 4 + 238)); R.alpha_composite(c, (220 * i, 0))
        pasta = os.path.join(RAIZ, "..", "arte", "conjuntos"); os.makedirs(pasta, exist_ok=True); R.crop((0, max(0, R.getbbox()[1] - 8), 440, 270)).save(os.path.join(pasta, NOME + ".webp"), quality=86, method=6)
    for l, qs in Q.items():
        nome = l if grupo == "todas" else l + "_b"
        if not any(qs.values()): continue
        # prateleiras: do mais alto para o mais baixo; passou de 4096 px, começa outro arquivo
        ordem = sorted([k for k in qs if qs[k]], key=lambda k: -qs[k][0].height); area = sum((qs[k][0].width + 2) * (qs[k][0].height + 2) for k in ordem); larg = min(MAXL, max(512, int((area ** .5) * 1.04) // 64 * 64 + 64)); folhas = []
        porfolha = {}                                          # cada animação inteira num arquivo só
        grupos = [list(anims)] if area < larg * MAXL * .93 else [[a for a in anims if a in ("idle", "walk", "run", "cast", "sit", "damage")], [a for a in anims if a not in ("idle", "walk", "run", "cast", "sit", "damage")]]
        q4 = 3 if l in CHEIA else 2; saida = {"tamanho": (192 if HD else 96) * q4, "pe_quadro": [PEX * q4 // 4, PEY * q4 // 4], "reducao": q4 / (2 if HD else 4), "imagens": [], "anims": {}}
        for gi, g in enumerate(grupos):
            pos = {}; x = y = h = 0; larg_ = larg
            for k in [k for k in ordem if k[0] in g]:
                w, al = qs[k][0].width + 2, qs[k][0].height + 2
                if x + w > larg_: x, y, h = 0, y + h, 0
                pos[k] = (x + 1, y + 1); x += w; h = max(h, al)
            alt = (y + h + 3) // 4 * 4; f = Image.new("RGBA", (larg_, max(4, alt)))
            assert alt <= 8192, (nome, alt)
            for k, p in pos.items(): f.paste(qs[k][0], p)
            m = io.BytesIO(); f.save(m, "WEBP", quality=88 if HD else 74, method=6, alpha_quality=90 if HD else 70); saida["imagens"].append([pos_blob, m.tell()]); blob.append(m.getvalue()); pos_blob += m.tell(); total += m.tell()
            for an in g:
                r = []
                for d in range(8):
                    for k in range(anims[an]):
                        q = qs.get((an, d, k)); r.append([pos[(an, d, k)][0], pos[(an, d, k)][1], q[0].width, q[0].height, q[1], q[2]] if q else [0, 0, 1, 1, 0, 0])
                if any(v[2] > 1 for v in r): saida["anims"][an] = {"n": anims[an], "img": gi, "recortes": r}
        pacote[nome] = saida
if os.environ.get("EMENDA"):
    velho = open(os.path.join(DEST, "pacotes", NOME + ".conj"), "rb").read(); h = struct.unpack("<I", velho[4:8])[0]; fv = json.loads(velho[8:8 + h])["folhas"]; corpo = velho[8 + h:]
    for nome, s in pacote.items():
        v = fv[nome]; assert v["tamanho"] == s["tamanho"] and v["pe_quadro"] == s["pe_quadro"], nome
        base = len(v["imagens"]); v["imagens"] += [[len(corpo) + a, t] for a, t in s["imagens"]]
        for an, x in s["anims"].items(): x["img"] += base; v["anims"][an] = x
    tudo = corpo + b"".join(blob); pacote, blob, fim = fv, [], 0      # joga fora as imagens que ninguém usa mais
    for v in pacote.values():
        usa = sorted({(j[6] if len(j) > 6 else x["img"]) for x in v["anims"].values() for j in x["recortes"]} | {x["img"] for x in v["anims"].values()}); nova = {a: i for i, a in enumerate(usa)}; ims = []
        for a in usa: p0, t = v["imagens"][a]; blob.append(tudo[p0:p0 + t]); ims.append([fim, t]); fim += t
        v["imagens"] = ims
        for x in v["anims"].values():
            x["img"] = nova[x["img"]]
            for j in x["recortes"]:
                if len(j) > 6: j[6] = nova[j[6]]
cab = json.dumps({"folhas": pacote}, separators=(",", ":")).encode(); arq = os.path.join(DEST, "pacotes", NOME + ".conj")
with open(arq + ".tmp", "wb") as f: f.write(b"CNJ1" + struct.pack("<I", len(cab)) + cab + b"".join(blob))
os.replace(arq + ".tmp", arq)
if ICO and os.path.exists(os.path.join(ICO, "icones.png")):
    im = Image.open(os.path.join(ICO, "icones.png")).convert("RGBA"); L = im.width // 4; folha = Image.new("RGBA", (640, 480))
    for i, p in enumerate(json.load(open(os.path.join(ICO, "icones.json")))):
        folha.paste(im.crop(((i % 4) * L, (i // 4) * L, (i % 4 + 1) * L, (i // 4 + 1) * L)).resize((160, 160), Image.LANCZOS), ((i % 4) * 160, (i // 4) * 160))
    folha.save(os.path.join(DEST, "icones", NOME + ".webp"), quality=88, method=6)
print("FOLHAS", CL, NIVEL, "%.1f MB" % (total / 1e6))
