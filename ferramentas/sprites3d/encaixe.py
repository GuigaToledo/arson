# Encaixa quadros recortados justos numa folha só: encaixa([imagens RGBA do mesmo tamanho]) -> (folha, [[x, y, largura, altura, dx, dy], ...])
import os
from PIL import Image
def encaixa(ims, folga=int(os.environ.get("FOLGA", 2))):
    cr = []
    for im in ims: b = im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox() or (0, 0, 2, 2); cr.append((max(0, b[0] - folga), max(0, b[1] - folga), min(im.width, b[2] + folga), min(im.height, b[3] + folga)))
    ordem = sorted(range(len(cr)), key=lambda i: cr[i][1] - cr[i][3]); melhor = None
    for L in range(512, 8193, 128):
        if L < max(c[2] - c[0] for c in cr) + 2: continue
        x = y = l = 0; pos = {}
        for i in ordem:
            a, b = cr[i][2] - cr[i][0], cr[i][3] - cr[i][1]
            if x + a + 2 > L: x = 0; y += l + 2; l = 0
            pos[i] = (x, y); x += a + 2; l = max(l, b)
        H = (y + l + 3) // 4 * 4
        if H <= 8192 and (melhor is None or L * H < melhor[0] * melhor[1]): melhor = (L, H, pos)
    L, H, pos = melhor; f = Image.new("RGBA", (L, H))
    for i, im in enumerate(ims): f.paste(im.crop(cr[i]), pos[i])
    return f, [[pos[i][0], pos[i][1], c[2] - c[0], c[3] - c[1], c[0], c[1]] for i, c in enumerate(cr)]
