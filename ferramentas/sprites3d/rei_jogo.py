# Folhas do Rei do Abismo para o jogo, a partir dos quadros da prévia aprovada. Cada quadro é cortado justo no corpo e
# encaixado numa folha (com as asas abertas sobrava mais da metade de espaço vazio na memória de vídeo).
# uso (raiz do repositório): python ferramentas/sprites3d/rei_jogo.py
import json, os
from PIL import Image
par = lambda v: v + v % 2; HD = float(os.environ.get("HD", "1")); E = os.environ.get("FOLHAS", "prompts/rascunho-rei-abismo/folhas/"); S = "godot/assets/summons/rei_abismo/"; K = .62 if HD == 1 else .74; PXM = .00235 * 84 / 120 * 1.25 * 234 / HD; TAM = 480 if HD == 1 else par(round((768 * HD + 40) * K)); PE = (240, 330) if HD == 1 else (TAM // 2, round((534.8 * HD + 20) * K))     # PXM = pixels do mundo por pixel da prévia
os.makedirs(S, exist_ok=True); J = json.load(open(E + "rei.json")); A = {}; tot = 0; par = lambda v: v + v % 2
for n, a in J["anims"].items():
    F = Image.open(E + n + ".webp").convert("RGBA").convert("RGBa"); w, h = a["quadro"]; Q = []
    for d in range(8):
        for q in range(a["n"]):
            c = F.crop((q * w, d * h, q * w + w, d * h + h)); W, H = round(w * K), round(h * K); c = c.resize((W, H), Image.LANCZOS); T = Image.new("RGBa", (TAM, TAM)); ox, oy = round(PE[0] - a["pe"][0] * W / w), round(PE[1] - a["pe"][1] * H / h); T.paste(c, (ox, oy))
            assert ox >= 0 and oy >= 0 and ox + W <= TAM and oy + H <= TAM, (n, ox, oy, W, H)
            b = T.convert("RGBA").getchannel("A").point(lambda v: 255 if v > 5 else 0).getbbox(); x, y = (b[0] - 2) // 2 * 2, (b[1] - 2) // 2 * 2; m = T.crop((x, y, x + par(b[2] + 2 - x), y + par(b[3] + 2 - y))); Q.append((m, x, y))
    # prateleiras: do mais alto para o mais baixo
    melhor = None
    for L in range(1024, 8193, 256):
        px = py = lin = 0; pos = {}
        for i in sorted(range(len(Q)), key=lambda i: -Q[i][0].height):
            m = Q[i][0]
            if px + m.width > L: px = 0; py += lin; lin = 0
            pos[i] = (px, py); px += m.width; lin = max(lin, m.height)
        alt = py + lin
        if alt <= 8192 and (melhor is None or L * alt < melhor[0] * melhor[1]): melhor = (L, alt, pos)
    L, alt, pos = melhor; O = Image.new("RGBa", (L, par(alt))); R = []
    for i, (m, x, y) in enumerate(Q): O.paste(m, pos[i]); R.append([pos[i][0], pos[i][1], m.width, m.height, x, y])
    O.convert("RGBA").save(S + n + ".webp", quality=90, method=5); tot += L * alt * 4 / 1e6
    A[n] = {"n": a["n"], "quadro": [round(w * K), round(h * K)], "pe": [round(a["pe"][0] * K, 1), round(a["pe"][1] * K, 1)], "recortes": R}; print(n, O.size, os.path.getsize(S + n + ".webp") // 1024, "KB")
print("memória de vídeo %.0f MB" % tot)
json.dump({"tamanho": TAM, "pe_quadro": list(PE), "anims": A, "escala": round(PXM / K, 4), "sombra": [42, 17], "nitidez": round(.7761 * K / PXM, 4)}, open(S + "sprites.json", "w"), separators=(",", ":"))
# por animação, direção e quadro, em pixels do mundo a partir do pé: ponta (x, y), base da lâmina, boca, peito, profundidade da ponta, mão esquerda
json.dump({n: [[[round(v * PXM, 1) if i != 8 else v for i, v in enumerate(q)] for q in d] for d in p] for n, p in J["pontos"].items()}, open("godot/data/rei_abismo_pontos.json", "w"), separators=(",", ":"))
