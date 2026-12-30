# confere_costas.py nome : o recorte do desenho das costas tem que cobrir a silhueta do corpo; se o fundo "comeu" o corpo (pelo branco), refaz com recorte_claro.py e avisa
import sys,subprocess,numpy as np
from PIL import Image
from gera_recorte import recorta
n=sys.argv[1]; p=f'desenhos/{n}_costas.png'
def area():
    a=np.array(recorta(p)[1])[...,3]>127; y,x=np.where(a); v=np.array(Image.open(f'm3d/{n}/v_atras.png').convert('RGBA'))[...,3]>127; q,w=np.where(v); return (a.sum()/(np.ptp(y)*np.ptp(x)))/(v.sum()/(np.ptp(q)*np.ptp(w)))
k=area(); print(n,'recorte das costas cobre %.0f%% da silhueta'%(100*k))
if k<.85: subprocess.run([sys.executable,'recorte_claro.py',p]); k=area(); print(n,'refeito: %.0f%%'%(100*k),'' if k>.85 else 'CONFERIR A OLHO')
