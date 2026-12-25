# Junta a folha de ícones das bolsas de missão (BOLSAS=... conjunto_classe.py ... icones) em godot/assets/classe/icones/<classe>_bolsas.webp: 4 por linha, células de 160, na ordem de conj_bolsas.NIVEIS.
# uso: python bolsas_icones.py <pasta da foto> <classe>
import sys, os
from PIL import Image
im = Image.open(os.path.join(sys.argv[1], "icones.png")).convert("RGBA"); im = im.resize((640, im.height * 640 // im.width), Image.LANCZOS)
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "assets", "classe", "icones", sys.argv[2] + "_bolsas.webp"), quality=88, method=6); print(sys.argv[2], im.size)
