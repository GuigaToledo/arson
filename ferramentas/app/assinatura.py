"""Assinatura do jogo instalado: muda quando o instalador precisa ser rodado de novo.

O app baixa só o pacote do jogo (.pck). Isso funciona enquanto não mudam coisas lidas quando
o Godot abre: nomes de classe (class_name), autoloads, a versão do Godot e o boot.gd.
Esta assinatura junta tudo isso; se o pacote novo tiver outra assinatura, o jogo baixa
o instalador novo em vez do pacote.
Uso: python3 ferramentas/app/assinatura.py godot  (escreve godot/app/assinatura.txt)
"""
import hashlib, pathlib, re, sys

raiz = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "godot")
partes = []
for f in sorted(raiz.rglob("*.gd")):
    if ".godot" in f.parts:
        continue
    for m in re.finditer(r"^class_name\s+(\w+)", f.read_text(encoding="utf-8"), re.M):
        partes.append(f"{m.group(1)}={f.relative_to(raiz).as_posix()}")
proj = (raiz / "project.godot").read_text(encoding="utf-8")
auto = re.search(r"\[autoload\](.*?)(\n\[|\Z)", proj, re.S)
partes.append("autoload:" + (auto.group(1).strip() if auto else ""))
partes.append("boot:" + hashlib.md5((raiz / "scripts/app/boot.gd").read_bytes()).hexdigest())
# extensões nativas (ex.: WebRTC do multijogador) vão dentro do instalador
for g in sorted(raiz.rglob("*.gdextension")):
    if ".godot" not in g.parts:
        partes.append("ext:" + g.relative_to(raiz).as_posix() + ":" + hashlib.md5(g.read_bytes()).hexdigest())
partes.append("godot:" + (sys.argv[2] if len(sys.argv) > 2 else "4.4.1"))
# o renderizador é lido do próprio app ao abrir: quando muda no Windows, precisa do instalador novo
if len(sys.argv) > 3 and sys.argv[3] == "windows":
    partes.append("render:" + " ".join(re.findall(r"^(?:renderer/rendering_method|rendering_device/driver)\.windows=.*$", proj, re.M)))
sig = hashlib.md5("\n".join(partes).encode()).hexdigest()[:12]
(raiz / "app").mkdir(exist_ok=True)
(raiz / "app/assinatura.txt").write_text(sig + "\n")
print(sig)
