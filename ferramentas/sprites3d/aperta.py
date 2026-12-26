# python aperta.py <pasta com sprites.json> [qualidade] : folhas em grade viram folhas de quadros justos ("recortes"), sem perder nitidez e gastando bem menos placa de vídeo
import json, os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from encaixe import encaixa
D = sys.argv[1]; Q = int(sys.argv[2]) if len(sys.argv) > 2 else 92; P = os.path.join(D, "sprites.json"); s = json.load(open(P, encoding="utf8")); a0 = a1 = 0
K = min(1., s["escala"] / float(sys.argv[3])) if len(sys.argv) > 3 else 1.      # 3o argumento: escala final desejada (.36 = nítido no zoom normal); 4o: escala do desenho antigo, para os efeitos medidos nele
def enc(v): return [round(x * K, 1) for x in v] if isinstance(v, list) else round(v * K)
if K < 1: s["escala"] = round(s["escala"] / K, 4); s["tamanho"] = enc(s["tamanho"]); s["pe_quadro"] = enc(s["pe_quadro"])
if len(sys.argv) > 4: s["nitidez"] = round(float(sys.argv[4]) / s["escala"], 4)
for an, i in s["anims"].items():
    f = next((os.path.join(D, an + e) for e in (".webp", ".png") if os.path.exists(os.path.join(D, an + e))), None)
    if not f or ("recortes" in i and K == 1): continue
    im = Image.open(f).convert("RGBA"); w, h = i["quadro"]; w, h = int(w), int(h); q = []
    if "recortes" in i:
        for x, y, a, b, dx, dy in i["recortes"]: m = Image.new("RGBA", (w, h)); m.paste(im.crop((x, y, x + a, y + b)), (dx, dy)); q.append(m)
    else: q = [im.crop((x * w, y * h, x * w + w, y * h + h)) for y in range(8) for x in range(i["n"])]
    if K < 1: w, h = round(w * K), round(h * K); q = [m.resize((w, h), Image.LANCZOS) for m in q]; i["quadro"] = [w, h]; i["pe"] = enc(i["pe"])
    fo, r = encaixa(q); a0 += im.width * im.height; a1 += fo.width * fo.height; i["recortes"] = r; fo.save(f, **(dict(quality=Q, method=5) if f.endswith("webp") else {}))
json.dump(s, open(P, "w", encoding="utf8"), separators=(",", ":")); print("APERTOU %s: %.0f -> %.0f MB de video, escala %s" % (os.path.basename(D.rstrip("/\\")), a0 * 4e-6, a1 * 4e-6, s.get("escala")))
