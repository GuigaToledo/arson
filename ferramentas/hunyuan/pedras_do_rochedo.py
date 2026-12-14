"""Pedras soltas (pedra, pedra2, pedregulho) montadas a partir dos rochedos 3D.
python ferramentas/hunyuan/pedras_do_rochedo.py   (na raiz do repositório)
As três estão em DE_MODELO_3D para o build não redesenhar por cima."""
import json
from PIL import Image, ImageEnhance

obj = "godot/assets/objetos"
base = {n: Image.open(f"{obj}/{n}.png").convert("RGBA") for n in ("rochedo", "rochedo2")}
anc = json.load(open(f"{obj}/ancoras.json", encoding="utf-8"))


def pedra(nome, tam, partes, brilho=1.0):
    """partes: (rochedo, largura, altura, x, y_da_base, espelhar), das de trás para as da frente."""
    img = Image.new("RGBA", tam)
    for quem, w, h, x, y, esp in partes:
        p = base[quem].resize((w, h), Image.LANCZOS)
        if esp:
            p = p.transpose(Image.FLIP_LEFT_RIGHT)
        img.alpha_composite(p, (x, y - h))
    rgb = ImageEnhance.Brightness(img.convert("RGB")).enhance(brilho)
    rgb.putalpha(img.split()[3])
    rgb.save(f"{obj}/{nome}.png")
    # apoio no chão: meio da peça, um pouco acima da borda de baixo
    anc[nome] = [round(tam[0] * 0.52, 1), float(tam[1] - 30)]
    print(nome, tam, anc[nome])


pedra("pedra", (202, 124), [("rochedo2", 136, 104, 30, 108, False), ("rochedo", 62, 66, 2, 122, True),
                            ("rochedo2", 74, 54, 122, 123, True)], 1.05)
pedra("pedra2", (182, 112), [("rochedo", 70, 76, 14, 92, False), ("rochedo2", 108, 82, 68, 100, True),
                             ("rochedo2", 70, 46, 34, 111, False)], 1.05)
pedra("pedregulho", (228, 236), [("rochedo", 172, 196, 14, 214, False), ("rochedo2", 118, 96, 106, 232, True),
                                 ("rochedo2", 70, 50, 2, 234, False)], 1.0)
open(f"{obj}/ancoras.json", "w", encoding="utf-8", newline="\n").write(json.dumps(anc, indent=1, ensure_ascii=False) + "\n")
