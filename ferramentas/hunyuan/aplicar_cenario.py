"""Recorta, redimensiona e grava as peças em godot/assets/objetos (e as texturas do portão).
python aplicar_cenario.py <renders> <foto_do_portao> <pasta_objetos>"""
import sys, json
from PIL import Image, ImageEnhance

renders, foto, obj = sys.argv[1:4]
anc = json.load(open(obj + "/ancoras.json", encoding="utf-8"))


def peca(nome, tam=None, altura=None, brilho=1.0):
    im = Image.open(f"{renders}/{nome}.png").convert("RGBA")
    bb = im.split()[3].point(lambda a: 255 if a > 12 else 0).getbbox()
    im = im.crop(bb)
    ax, ay = json.load(open(f"{renders}/{nome}.json"))["apoio"]
    ax, ay = ax - bb[0], ay - bb[1]
    if tam:
        sx, sy = tam[0] / im.width, tam[1] / im.height
    else:
        sx = sy = altura / im.height
    im = im.resize((round(im.width * sx), round(im.height * sy)), Image.LANCZOS)
    if brilho != 1.0:
        rgb = ImageEnhance.Brightness(im.convert("RGB")).enhance(brilho)
        rgb.putalpha(im.split()[3])
        im = rgb
    im.save(f"{obj}/{nome}.png")
    print(nome, im.size, "apoio", round(ax * sx), round(ay * sy))
    return [round(ax * sx), round(ay * sy)]


# rochedos: mesmo tamanho e mesmo ponto de apoio de antes (a colisão sai da largura)
peca("rochedo", tam=(230, 270), brilho=0.8)
peca("rochedo2", tam=(301, 262), brilho=0.8)
anc["estatua"] = peca("estatua", altura=330)
anc["lampiao"] = peca("lampiao", altura=292)

# portão: uma folha de madeira com as ferragens e um trecho de pedra, da foto de referência
im = Image.open(foto).convert("RGB")
folha = im.crop((256, 262, 517, 934)).resize((192, 496), Image.LANCZOS)
ImageEnhance.Brightness(folha).enhance(0.9).save(f"{obj}/portao_folha.png")
pedra = im.crop((196, 76, 456, 150)).resize((256, 74), Image.LANCZOS)
ImageEnhance.Brightness(pedra).enhance(0.62).save(f"{obj}/portao_pedra.png")

txt = json.dumps(anc, indent=1, ensure_ascii=False)
open(obj + "/ancoras.json", "w", encoding="utf-8", newline="\n").write(txt + "\n")
