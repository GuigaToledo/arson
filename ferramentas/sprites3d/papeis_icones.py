# Ícones das magias de papel de classe (godot/scripts/game/papeis.gd, ICONES), montados com a arte pintada do jogo e as armaduras.
# uso: python papeis_icones.py   (da raiz do projeto) -> godot/assets/vf/magia/papeis_icones.webp, 14 quadros de 96 px
import random, math
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageEnhance
V = "godot/assets/vf/magia/"; P = "godot/assets/personagens/"; T = 192
def abre(f): return Image.open(f).convert("RGBA")
def fundo(c1, c2):
    m = Image.new("L", (T, T)); d = ImageDraw.Draw(m); random.seed(str(c1))
    for _ in range(26): x, y, r = random.randint(20, 172), random.randint(30, 180), random.randint(20, 70); d.ellipse([x - r, y - r, x + r, y + r], fill=random.randint(60, 190))
    return Image.composite(Image.new("RGBA", (T, T), (*c1, 255)), Image.new("RGBA", (T, T), (*c2, 255)), m.filter(ImageFilter.GaussianBlur(22)))
def poe(b, im, larg, x=.5, y=.5, giro=0, brilho=None, tinta=None):
    im = im.crop(im.getbbox())
    if giro: im = im.rotate(giro, expand=True, resample=Image.BICUBIC)
    k = larg * T / max(im.size); im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
    if tinta: im = Image.merge("RGBA", [c.point(lambda v, t=t: min(255, int(v * t))) for c, t in zip(im.split()[:3], tinta)] + [im.split()[3]])
    pos = (int(x * T - im.width / 2), int(y * T - im.height / 2))
    if brilho: a = Image.new("L", (T, T)); a.paste(im.split()[3], pos); a = a.filter(ImageFilter.GaussianBlur(11)); b.alpha_composite(Image.merge("RGBA", [Image.new("L", (T, T), c) for c in brilho] + [a]))
    c = Image.new("RGBA", (T, T)); c.paste(im, pos, im); b.alpha_composite(c); return b
def quadro(f, x, y, w, h): return abre(f).crop((x, y, x + w, y + h))
def busto(pasta):
    import json
    j = json.load(open(P + pasta + "/sprites.json"))["anims"]["idle"]; w, h = j["quadro"]; q = quadro(P + pasta + ("/idle.png" if pasta == "casca" else "/idle.webp"), 0, h * 2, w, h); q = q.crop(q.getbbox()); return q.crop((0, 0, q.width, int(q.height * .56)))
def raio(b, x0, larg, cor):
    q = Image.new("RGBA", (T, T)); d = ImageDraw.Draw(q); random.seed(5)
    def ramo(x, y, ate, w):
        while y < ate:
            nx, ny = x + random.uniform(-15, 14), y + random.uniform(5, 13); d.polygon([(x - w, y), (x + w, y), (nx + w * .85, ny), (nx - w * .85, ny)], fill=(255, 255, 255, 255))
            if w > 1.4 and random.random() < .3: ramo(nx, ny, ny + 50, w * .5)
            x, y = nx, ny; w *= random.uniform(.86, 1.06)
    ramo(x0, -4, T, larg); a = q.split()[3]
    for r, f in ((16, 255), (6, 255)): b.alpha_composite(Image.merge("RGBA", [Image.new("L", (T, T), c) for c in cor] + [a.filter(ImageFilter.GaussianBlur(r)).point(lambda v: min(255, v * 2))]))
    b.alpha_composite(q.filter(ImageFilter.GaussianBlur(1))); return b
F = abre(V + "primluz_fenix.webp"); W, H = F.size; chama = F.crop((int(W * .29), int(H * .55), int(W * .70), H)); arv = quadro(V + "primnat_arvore.webp", 1920, 576, 480, 576); rosto = quadro(V + "necro_rosto.webp", 2240, 0, 320, 384); raiz = abre(V + "primnat_raizes.webp")
flor = quadro(V + "natureza_flores.png", 512, 0, 256, 256); magma = abre(V + "magma_pedra.png").crop((0, 0, 256, 256)); ex = abre(V + "primcata_explosao.webp"); print("explosão", ex.size)
fogo = ((120, 34, 8), (22, 7, 5)); mata = ((28, 84, 30), (7, 20, 10)); roxo = ((52, 24, 92), (12, 6, 22))
I = [poe(fundo(*fogo), busto("magma"), 1.02, .5, .56, brilho=(255, 110, 20)), poe(fundo(*mata), busto("casca"), 1.02, .5, .56, brilho=(150, 200, 90)), poe(fundo(*roxo), busto("ossos"), 1.02, .5, .56, brilho=(140, 70, 255)),
     poe(fundo(*roxo), rosto, .98, .5, .5, brilho=(150, 80, 255), tinta=(.85, .72, 1.1)), poe(fundo(*fogo), chama, .98, .5, .5, 180, (255, 120, 20)), poe(fundo(*fogo), magma, .95, .5, .52, brilho=(255, 90, 10)),
     poe(poe(poe(fundo((130, 96, 30), (28, 18, 6)), abre(V + "primluz_pena.webp"), .8, .34, .55, 62, (255, 200, 80)), abre(V + "primluz_pena.webp"), .8, .66, .55, 118, (255, 200, 80)), abre(V + "primluz_pena.webp"), .95, .5, .48, 90, (255, 220, 120)),
     poe(fundo(*fogo), F, 1.0, .5, .5, brilho=(255, 150, 40)), raio(poe(fundo(*fogo), magma, .7, .5, .62, brilho=(255, 90, 10)), 96, 6, (255, 150, 60)), raio(fundo((44, 36, 110), (9, 8, 28)), 104, 8, (130, 120, 255)),
     poe(poe(fundo((150, 30, 8), (24, 4, 4)), magma, .62, .5, .74, brilho=(255, 60, 0)), F, .92, .5, .36, brilho=(255, 80, 10), tinta=(1.1, .62, .5)),
     poe(poe(fundo(*mata), raiz, 1.25, .5, .5, 45, (110, 255, 90)), raiz, 1.25, .5, .5, 135, (110, 255, 90)), poe(fundo((20, 84, 104), (5, 18, 30)), flor, .62, .5, .66, brilho=(120, 255, 220)), poe(fundo(*mata), arv, .98, .5, .5, brilho=(120, 255, 110))]
g = Image.new("RGBA", (T, T)); d = ImageDraw.Draw(g); random.seed(3)
for _ in range(34): x, y, c = random.randint(0, T), random.randint(-10, T), random.randint(14, 30); d.line([(x, y), (x - c * .28, y + c)], fill=(190, 240, 255, random.randint(110, 230)), width=2)
I[12].alpha_composite(g.filter(ImageFilter.GaussianBlur(.6)))
o = Image.new("RGB", (96 * len(I), 96)); [o.paste(q.convert("RGB").resize((96, 96), Image.LANCZOS), (k * 96, 0)) for k, q in enumerate(I)]; o.save(V + "papeis_icones.webp", quality=92); print("ÍCONES", len(I))
