"""Junta as saídas de --teste-rendimento em godot/data/rendimento.json (o Grande Sábio lê dali).
Uso: python ferramentas/junta_rendimento.py saida1.txt saida2.txt ...  (as últimas valem mais que as primeiras)"""
import json, sys
R = {}
for a in sys.argv[1:]:
    for l in open(a, encoding='utf8', errors='replace'):
        if l.startswith('REND {'):
            d = json.loads(l[5:]); i = d.pop('id')
            if 0 < d['cinco'] < 1000:      # sem força própria (parte da vida, só efeito) não entra
                R[i] = [round(max(d['um'], 0.05), 2), round(d['cinco'], 2), d['dura']]
open('godot/data/rendimento.json', 'w', encoding='utf8', newline='\n').write('{\n' + ',\n'.join('"%s": %s' % (k, json.dumps(R[k])) for k in sorted(R)) + '\n}\n')
print(len(R), 'magias')
