# Põe em godot/data/conjuntos_pacotes.json (tamanho e SHA-256) as bolsas de missão prontas (<classe>_b<nível>.conj), sem mexer nos conjuntos: só bolsa que está na lista existe no jogo.
# uso: python bolsas_lista.py   (rodar antes de publicar; depois conjuntos_subir.sh manda os arquivos)
import os, json, glob, hashlib
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot"); arq = os.path.join(RAIZ, "data", "conjuntos_pacotes.json"); L = json.load(open(arq)); n = 0
for f in glob.glob(os.path.join(RAIZ, "assets", "classe", "pacotes", "*_b[0-9]*.conj")): L[os.path.basename(f)[:-5]] = {"tam": os.path.getsize(f), "sha256": hashlib.sha256(open(f, "rb").read()).hexdigest()}; n += 1
json.dump(L, open(arq, "w", newline="\n"), indent=1); print(n, "bolsas,", len(L), "pacotes")
