# Folhas do Ceifador para o jogo, a partir das da prévia aprovada: três quartos do tamanho (mesma nitidez dos monstros).
# uso (raiz do repositório): python ferramentas/sprites3d/ceifador_jogo.py
import json, os
from PIL import Image
HD = float(os.environ.get("HD", "1")); E = os.environ.get("FOLHAS", "prompts/rascunho-ceifador/folhas/"); S = "godot/assets/summons/ceifador/"; K = .75 if HD == 1 else 1.; ESC = .00235 * 84 / 126 * 1.2 * 234 / HD     # ESC = pixels do mundo por pixel da prévia
os.makedirs(S, exist_ok=True); J = json.load(open(E + "ceifador.json")); A = {}
for n, a in J["anims"].items():
    F = Image.open(E + n + ".webp").convert("RGBA").convert("RGBa"); w, h = a["quadro"]; W, H = round(w * K), round(h * K); O = Image.new("RGBa", (W * a["n"], H * 8))
    for d in range(8):
        for q in range(a["n"]): O.paste(F.crop((q * w, d * h, q * w + w, d * h + h)).resize((W, H), Image.LANCZOS), (q * W, d * H))
    O.convert("RGBA").save(S + n + ".webp", quality=90, method=5); A[n] = {"n": a["n"], "quadro": [W, H], "pe": [round(a["pe"][0] * W / w, 1), round(a["pe"][1] * H / h, 1)]}; print(n, O.size, os.path.getsize(S + n + ".webp") // 1024, "KB")
json.dump({"tamanho": round(640 * HD * K), "pe_quadro": [round(320 * HD * K, 1), round(461.9 * HD * K, 1)], "anims": A, "escala": round(ESC / K, 4), "sombra": [30, 12]}, open(S + "sprites.json", "w"))
# lanterna (x, y), ponta e base da lâmina, em pixels do mundo a partir do pé; por animação, direção e quadro
json.dump({n: [[[round(v * ESC, 1) for v in q[:6]] for q in d] for d in p] for n, p in J["pontos"].items()}, open("godot/data/ceifador_pontos.json", "w"), separators=(",", ":"))
Image.open(E + "alma.webp").save("godot/assets/vf/magia/ceifador_alma.webp", quality=90)
