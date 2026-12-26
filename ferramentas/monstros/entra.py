# python entra.py <pasta com os prontos> : copia para o jogo e liga cada variação ao seu tipo em monstros.json
import json, os, re, shutil, sys
A = os.path.dirname(os.path.abspath(__file__)); G = os.path.join(A, "..", "..", "godot"); P = os.path.join(G, "data", "monstros.json"); V = set(re.findall(r'^ "([a-z_]+)": \("', open(os.path.join(A, "receita_var.py"), encoding="utf8").read(), re.M))
txt = open(P, encoding="utf8", newline="").read(); J = json.loads(txt); novos = []
for n in sorted(os.listdir(sys.argv[1])):
    o = os.path.join(sys.argv[1], n); s = os.path.join(o, "sprites.json")
    if not os.path.exists(s): continue
    d = os.path.join(G, "assets", "summons" if n == "colosso" else "monstros", n); j = os.path.join(d, "sprites.json")
    le = lambda x: open(x, "rb").read() if os.path.exists(x) else None
    if any(le(os.path.join(o, f)) != le(os.path.join(d, f)) for f in os.listdir(o) if f.endswith((".webp", ".json"))):
        os.makedirs(d, exist_ok=True); novos.append(n); [shutil.copy(os.path.join(o, f), d) for f in os.listdir(o) if f.endswith((".webp", ".json"))]
    for t in ([n] if n in V else [k for k, v in J.items() if v.get("sprite", "").split("/")[-2:-1] == [n] and k not in V]):
        if t not in J: print("SEM TIPO", t); continue
        q = J[t]; velho = q["sprite"].split("/")[-2]
        if n in V and velho != n: q.setdefault("familia", velho); q["sprite"] = "res://assets/monstros/%s/sprites.json" % n
        q.get("colors", {}).pop("tinta", None)      # a cor própria já vem no desenho
novo = json.dumps(J, ensure_ascii=False, indent=1) + ("\n" if txt.endswith("\n") else ""); novo = novo.replace("\n", "\r\n") if "\r\n" in txt else novo; open(P, "w", encoding="utf8", newline="").write(novo); print("ENTROU", len(novos), " ".join(novos))
