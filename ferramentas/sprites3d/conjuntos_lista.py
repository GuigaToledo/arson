# Escreve godot/data/conjuntos_pacotes.json (tamanho e SHA-256 de cada pacote): só conjunto que está nessa lista existe no jogo.
# uso: python conjuntos_lista.py <nivel maximo>   (rodar antes de publicar; os pacotes acima do nível 1 vão para o lançamento "conjuntos")
import sys, os, json, glob, hashlib, re
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot"); ate = int(sys.argv[1]); L = {}
for f in glob.glob(os.path.join(RAIZ, "assets", "classe", "pacotes", "*.conj")):
    n = os.path.basename(f)[:-5]
    if n == "aparencia": continue      # o corpo: vai junto do jogo, fora da lista
    cl, nv = n.removesuffix("_hd").rsplit("_", 1)      # _hd: o mesmo conjunto em alta, para os menus
    if int(nv.lstrip("b")) <= ate and (nv[0] == "b" or os.path.exists(os.path.join(RAIZ, "assets", "classe", "icones", n.removesuffix("_hd") + ".webp"))): L[n] = {"tam": os.path.getsize(f), "sha256": hashlib.sha256(open(f, "rb").read()).hexdigest()}
json.dump(dict(sorted(L.items(), key=lambda x: (x[0].removesuffix("_hd").rsplit("_", 1)[0], int(x[0].removesuffix("_hd").rsplit("_", 1)[1].lstrip("b")), x[0]))), open(os.path.join(RAIZ, "data", "conjuntos_pacotes.json"), "w", newline="\n"), indent=1); print(len(L), "conjuntos,", round(sum(v["tam"] for v in L.values()) / 1e6, 1), "MB")
