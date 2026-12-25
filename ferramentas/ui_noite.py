#!/usr/bin/env python3
"""Visual "noite arcana" dos menus. uso: ui_noite.py <pasta com as molduras de bronze> <pasta de saída>
A entrada é o que ferramentas/sprites3d/ui_molduras.py (Blender) desenha: bronze, osso e gemas vermelhas. Aqui o metal vira aço frio e escuro,
o osso esfria e as gemas acendem em violeta (só o botão principal fica com a brasa). As peças novas (fundo, folha, abas, cartões, foco, faixa)
são pintadas aqui mesmo, por relevo e luz."""
import sys, os, numpy as np
from PIL import Image

ENT, SAI = sys.argv[1], sys.argv[2]
r = np.random.RandomState(7)


# ------------------------------------------------------------ contas
def borra(a, s):
    F = np.fft.fft2(a)
    for e in (0, 1):
        k = np.exp(-2 * (np.pi * s * np.fft.fftfreq(a.shape[e])) ** 2)
        F = F * (k[:, None] if e == 0 else k[None])
    return np.fft.ifft2(F).real


def ruido(h, w, *ss):
    d = np.zeros((h, w))
    for s, p in ss:
        a = borra(r.randn(h, w), s)
        d += a / a.std() * p
    return d


def rampa(x, pts):
    x = np.clip(x, 0, 1)
    p = [q[0] for q in pts]
    return np.dstack([np.interp(x, p, [q[1][i] for q in pts]) for i in range(3)])


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ler(nome):
    im = np.asarray(Image.open(os.path.join(ENT, nome + '.png')).convert('RGBA')).astype(float) / 255
    return im[..., :3].copy(), im[..., 3].copy()


def salva(nome, rgb, a=None):
    im = np.clip(rgb, 0, 1)
    a = np.ones(im.shape[:2]) if a is None else np.clip(a, 0, 1)
    Image.fromarray((np.dstack([im, a]) * 255 + .5).astype('uint8')).save(os.path.join(SAI, nome + '.png'), optimize=True)


ACO = [(0, (.008, .009, .020)), (.18, (.060, .066, .112)), (.42, (.185, .205, .300)), (.66, (.400, .440, .590)), (.85, (.690, .740, .900)), (1, (.95, .97, 1.0))]
VIOLETA = [(0, (.05, .02, .12)), (.35, (.30, .17, .72)), (.7, (.62, .47, 1.0)), (1, (.96, .93, 1.0))]
APAGADA = [(0, (.02, .02, .03)), (.4, (.09, .095, .13)), (.8, (.20, .21, .27)), (1, (.42, .44, .52))]
BRASA = [(0, (.08, .015, .005)), (.35, (.62, .16, .03)), (.7, (1.0, .50, .16)), (1, (1.0, .93, .72))]


def hsv(rgb):
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = np.maximum(mx - mn, 1e-6)
    R, G, B = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == R, ((G - B) / d) % 6, np.where(mx == G, (B - R) / d + 2, (R - G) / d + 4)) * 60
    return h, (mx - mn) / np.maximum(mx, 1e-6), mx


def esfria(rgb, gema=VIOLETA, osso=.92):
    """bronze -> aço, osso -> osso frio, gema vermelha -> gema acesa"""
    h, s, v = hsv(rgb)
    lum = rgb @ np.array([.35, .45, .20])
    aco = rampa(np.clip(lum * 1.28, 0, 1) ** 1.05, ACO)
    fri = lum[..., None] * np.array([.90, .93, 1.06]) * osso
    m_osso = suave(.46, .30, s) * suave(.26, .42, v)
    m_gema = np.maximum(suave(17, 11, h), suave(345, 352, h)) * suave(.62, .78, s) * suave(.20, .36, v)
    out = aco * (1 - m_osso)[..., None] + fri * m_osso[..., None]
    g = rampa(np.clip(v * .52 + (rgb[..., 1] + rgb[..., 2]) * .30, 0, 1), gema)
    return out * (1 - m_gema)[..., None] + g * m_gema[..., None], m_gema


def halo(rgb, a, m, s, cor, forca):
    """clarão da gema em volta dela, por cima do metal (não sai da silhueta)"""
    c = np.clip(borra(m, s) * forca, 0, 1) * (1 - np.clip(m, 0, 1))
    return rgb + c[..., None] * np.array(cor) * (.22 + rgb * .9), a


# ------------------------------------------------------------ peças que já existiam
for nome in ('janela', 'quadro', 'retrato', 'divisor'):
    rgb, a = ler(nome)
    rgb, g = esfria(rgb)
    rgb, a = halo(rgb, a, g, 5, (.55, .40, 1.0), 4.0)
    salva(nome, rgb, a)


def placa(nome, base, luz, gema, brilho):
    """botão: a borda vem do 3D; o miolo é repintado (pedra escura com a luz subindo do pé)"""
    rgb, a = ler(nome)
    h, w = a.shape
    y, x = np.mgrid[0:h, 0:w].astype(float)
    borda, _ = esfria(rgb * np.array([.86, 1, 1]) + np.array([0, .02, 0]))       # sem confundir o miolo vermelho com gema
    # as duas gemas das pontas (lugar conhecido: 1,84 unidade do meio)
    lum0 = rgb.max(-1)
    g = np.zeros((h, w))
    for cx in (10.2, w - 10.2):
        g = np.maximum(g, suave(1.12, .86, np.hypot((x - cx) / 7.2, (y - 31.5) / 9.4)))
    brilho_g = np.clip((.16 if gema is VIOLETA else .24) + .42 * lum0 + .60 * suave(.45, 1.0, rgb.min(-1) * 1.6 + lum0 * .2), 0, 1)
    borda = borda * (1 - g)[..., None] + rampa(brilho_g, gema) * g[..., None]
    # miolo do botão: dentro do fio de metal
    dentro = suave(8, 11, y) * suave(h - 9, h - 12, y) * suave(13, 17, x) * suave(w - 14, w - 18, x)
    lum = rgb @ np.array([.35, .45, .20])
    grao = ruido(h, w, (1.0, .5), (3.0, .6), (9.0, .6))
    grao = np.dstack([grao] * 3)
    t = (y - 9) / (h - 20)
    pedra = np.array(base) * (.80 + .10 * grao) + np.array(luz) * (np.clip(t, 0, 1) ** 2.2 * brilho)[..., None] * (1 + .25 * grao)
    pedra += np.array(luz) * (np.exp(-((y - 11) / 1.6) ** 2) * .10)[..., None]        # fio de luz no alto
    sombra = suave(0, 9, np.minimum(np.minimum(y - 8, h - 9 - y), np.minimum(x - 13, w - 14 - x)))
    pedra *= (.45 + .55 * sombra)[..., None]
    # o metal da frente (gema e ganchos) é mais claro que o miolo de origem
    hh, s, v = hsv(rgb)
    lado = suave(40, 32, np.minimum(x, w - 1 - x))
    fio = suave(.40, .54, v) * suave(.80, .66, s * suave(.0, .3, v)) * lado
    gancho = suave(30, 26, np.minimum(x, w - 1 - x))
    metal = np.clip(fio * gancho + g, 0, 1)
    m = dentro * (1 - metal)
    out = borda * (1 - m)[..., None] + pedra * m[..., None]
    if gema is not APAGADA:
        out, a = halo(out, a, g, 4, (.55, .40, 1.0) if gema is VIOLETA else (1.0, .45, .12), 2.6)
    salva(nome, out, a)


placa('botao', (.050, .053, .105), (.16, .15, .36), VIOLETA, .34)
placa('botao_luz', (.085, .078, .185), (.40, .32, .86), VIOLETA, .62)
placa('botao_ouro', (.130, .040, .022), (.82, .27, .06), BRASA, .60)
placa('botao_ouro_luz', (.220, .070, .028), (1.0, .42, .12), BRASA, .86)
placa('botao_off', (.040, .042, .060), (.06, .06, .08), APAGADA, .10)

# ------------------------------------------------------------ fundo das janelas: noite com névoa violeta, repete sem emenda
N = 512
n1 = ruido(N, N, (52, 1.0), (24, .55), (11, .25))
n1 = suave(-1.4, 2.0, n1)
n2 = suave(-1.0, 2.2, ruido(N, N, (70, 1.0), (30, .5)))
fino = ruido(N, N, (.7, .5), (1.6, .5))
base = np.dstack([np.full((N, N), c) for c in (.022, .025, .052)])
fundo = base + n1[..., None] * np.array([.036, .024, .086]) + n2[..., None] * np.array([.006, .018, .046])
fundo *= (1 + .075 * fino)[..., None]
pts = np.zeros((N, N))                                                   # poeira de estrelas bem apagada
for _ in range(150):
    pts[r.randint(N), r.randint(N)] = r.uniform(.25, 1)
est = borra(pts, .8) * 3.2 + borra(pts, 2.4) * 6.0
fundo += np.clip(est, 0, 1)[..., None] * np.array([.20, .20, .34]) * n1[..., None]
salva('noite', fundo, np.clip(.945 - .035 * n1, 0, 1))

# ------------------------------------------------------------ folha: página escura de grimório, com a beira gasta
h = ruido(N, N, (1, .25), (4, .4), (14, .6), (40, 1))
F = np.fft.fft2(r.randn(N, N))
fx = np.fft.ifft2(F * np.exp(-2 * (np.pi * .8 * np.fft.fftfreq(N)) ** 2)[:, None] * np.exp(-2 * (np.pi * 10 * np.fft.fftfreq(N)) ** 2)[None]).real
fx /= fx.std()
y, x = np.mgrid[0:N, 0:N].astype(float)
b = np.minimum(np.minimum(x, N - 1 - x), np.minimum(y, N - 1 - y)) + 4.0 * ruido(N, N, (3, .7), (9, 1))
q = np.clip(1 - (b - 6) / 60, 0, 1) ** 1.5
t = .5 + .055 * h + .035 * fx + .02 * ruido(N, N, (.7, 1))
rgb = np.dstack([.052 + .062 * t, .055 + .064 * t, .105 + .118 * t]) * (1 - .52 * q)[..., None]
rgb += (np.exp(-((b - 9) / 2.4) ** 2) * .30)[..., None] * np.array([.36, .38, .58])     # fio claro na beira
salva('folha', rgb, np.clip((b - 6) / 3, 0, 1) * .97)


# ------------------------------------------------------------ peças novas, por relevo e luz
def dist_caixa(w, h, m, corte):
    """distância até a beira de uma caixa de cantos cortados (positiva por dentro)"""
    y, x = np.mgrid[0:h, 0:w].astype(float)
    x += .5; y += .5
    dx, dy = np.minimum(x, w - x) - m, np.minimum(y, h - y) - m
    return np.minimum(np.minimum(dx, dy), (dx + dy - corte) / np.sqrt(2)), x, y


def fio_metal(d, centro, larg, tom=1.0, sem=11):
    """perfil arredondado de metal em volta da distância 'centro'; a luz vem do alto à esquerda"""
    u = np.clip((d - centro) / larg, -1, 1)
    alt = np.sqrt(np.maximum(1 - u * u, 0))
    gy, gx = np.gradient(alt * larg)
    n = np.dstack([-gx, -gy, np.full(d.shape, .75)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    luz = np.clip(n @ (np.array([-.45, -.70, .56])), 0, 1)
    rr = np.random.RandomState(sem)
    gr = borra(rr.randn(*d.shape), 1.1); gr /= gr.std()
    v = (.10 + .62 * luz ** 1.5 + .45 * luz ** 9) * tom * (1 + .07 * gr)
    return rampa(v, ACO), suave(1.0, .72, np.abs(d - centro) / larg)


def compor(camadas):
    """[(rgb, alfa)] de baixo para cima"""
    h, w = camadas[0][1].shape
    C = np.zeros((h, w, 3)); A = np.zeros((h, w))
    for c, a in camadas:
        a = np.clip(a, 0, 1)
        o = a + A * (1 - a)
        C = np.where(o[..., None] > 1e-6, (np.asarray(c) * a[..., None] + C * (A * (1 - a))[..., None]) / np.maximum(o, 1e-6)[..., None], 0)
        A = o
    return C, A


def cheio(h, w, cor):
    return np.ones((h, w, 3)) * np.array(cor)


def losango(x, y, cx, cy, tam):
    return tam - (np.abs(x - cx) + np.abs(y - cy))


def gema(x, y, cx, cy, tam, pal, brilho=1.0):
    d = losango(x, y, cx, cy, tam)
    ld = suave(-.6, .9, d)
    face = .42 + .30 * np.sign(cy - y) * .5 + .22 * np.sign(cx - x) * .5 + .25 * np.exp(-((x - cx + tam * .25) ** 2 + (y - cy + tam * .3) ** 2) / (tam * .32) ** 2)
    return rampa(np.clip(face * brilho, 0, 1), pal), ld


def cartao(nome, aceso):
    """cartão de escolha (raça, classe, vaga, aba de lista): pedra escura, fio de aço, cantos cortados"""
    w = h = 128
    d, x, y = dist_caixa(w, h, 10, 12)
    t = y / h
    gr = ruido(h, w, (1.0, .4), (4, .5), (14, .6))
    if aceso:
        miolo = np.array([.070, .058, .165]) + (t ** 1.6)[..., None] * np.array([.115, .080, .270])
    else:
        miolo = np.array([.040, .043, .086]) + (t ** 1.6)[..., None] * np.array([.022, .022, .052])
    miolo = miolo * (1 + .10 * gr)[..., None] * (.62 + .38 * suave(0, 16, d))[..., None]
    cam = []
    if aceso:
        cam.append((cheio(h, w, (.52, .40, 1.0)), .62 * np.exp(-(np.minimum(d, 0) / 5.2) ** 2) * (d < 1)))
    else:
        cam.append((cheio(h, w, (0, 0, 0)), .45 * np.exp(-(np.minimum(d, 0) / 5.0) ** 2) * (d < 1)))
    cam.append((miolo, suave(-.4, .8, d) * .94))
    c, a = fio_metal(d, 1.7, 1.9, 1.15 if aceso else .80)
    if aceso:
        c = c * np.array([.95, .88, 1.10]) + np.array([.09, .05, .20])
    cam.append((c, a))
    c2, a2 = fio_metal(d, 6.0, .8, .75 if aceso else .45)
    cam.append((c2 * (np.array([1.2, 1.0, 1.6]) if aceso else 1), a2 * .75))
    if aceso:
        cam.append((cheio(h, w, (.60, .48, 1.0)), .34 * np.exp(-((d - 5) / 7.5) ** 2) * (d > 0)))
        for cx, cy in ((w / 2, 11.5), (w / 2, h - 11.5)):
            pass
    salva(nome, *compor(cam))


cartao('cartao', False)
cartao('cartao_on', True)


def aba(nome, aceso):
    """aba do menu: chapa que nasce na linha de baixo; acesa, sobe a luz arcana"""
    w, h = 160, 72
    y, x = np.mgrid[0:h, 0:w].astype(float); x += .5; y += .5
    m = 5
    dx = np.minimum(x, w - x) - m
    dy = y - m
    d = np.minimum(np.minimum(dx, dy), (dx + dy - 9) / np.sqrt(2))
    t = np.clip((y - m) / (h - m), 0, 1)
    gr = ruido(h, w, (1.0, .4), (5, .5), (16, .6))
    if aceso:
        miolo = np.array([.120, .092, .285]) + (t ** 1.4)[..., None] * np.array([.300, .205, .560])
        al = .97
    else:
        miolo = np.array([.034, .037, .076]) + (t ** 1.4)[..., None] * np.array([.020, .021, .044])
        al = .80
    miolo = miolo * (1 + .08 * gr)[..., None] * (.70 + .30 * suave(0, 11, d))[..., None]
    cam = []
    if aceso:
        cam.append((cheio(h, w, (.52, .40, 1.0)), .55 * np.exp(-(np.minimum(d, 0) / 3.4) ** 2) * (d < 1)))
    cam.append((miolo, suave(-.4, .8, d) * al))
    c, a = fio_metal(d, 1.5, 1.7, 1.2 if aceso else .62)
    if aceso:
        c = c * np.array([.98, .92, 1.08]) + np.array([.12, .08, .22])
    cam.append((c, a * suave(h, h - 14, y) if not aceso else a))
    if aceso:
        lin = np.exp(-((y - (h - 2.5)) / 2.0) ** 2)
        cam.append((cheio(h, w, (.88, .82, 1.0)), lin * .95 * suave(0, 14, dx)))
        cam.append((cheio(h, w, (.62, .50, 1.0)), .42 * np.exp(-((y - h) / 20) ** 2) * suave(0, 10, dx)))
    salva(nome, *compor(cam))


aba('aba', False)
aba('aba_on', True)


def foco():
    """anel do foco: fio de luz com cantos marcados e clarão em volta (estica em nove partes)"""
    w = h = 96
    d, x, y = dist_caixa(w, h, 16, 7)
    cam = [(cheio(h, w, (.50, .38, 1.0)), .85 * np.exp(-(d / 6.2) ** 2) * suave(9, 1, d)),
           (cheio(h, w, (.80, .73, 1.0)), np.exp(-(d / 1.55) ** 2)),
           (cheio(h, w, (1.0, .99, 1.0)), .95 * np.exp(-(d / .80) ** 2))]
    canto = np.minimum(np.abs(np.minimum(x, w - x) - 16), 99) + np.minimum(np.abs(np.minimum(y, h - y) - 16), 99)
    cam.append((cheio(h, w, (.93, .90, 1.0)), .9 * np.exp(-(d / 2.6) ** 2) * suave(24, 12, canto)))
    c, a = compor(cam)
    salva('foco', c, a)


foco()


def faixa():
    """faixa do alto e do rodapé: véu escuro com um fio de metal e gemas no meio (512 de largura, estica nas pontas)"""
    w, h = 512, 24
    y, x = np.mgrid[0:h, 0:w].astype(float); x += .5; y += .5
    cx, cy = w / 2, h / 2
    esp = 1.9 * np.clip(1 - np.abs(x - cx) / (w * .5), 0, 1) ** .45
    d = esp - np.abs(y - cy)
    luz = np.clip(.78 - (y - cy) * .26, .10, 1.0)
    cam = [(cheio(h, w, (.50, .40, 1.0)), .50 * np.exp(-((y - cy) / 4.5) ** 2) * np.exp(-((x - cx) / 120) ** 2)),
           (rampa(luz, ACO), suave(-.5, .5, d))]
    for s in (-1, 1):
        for k, (pos, tam) in enumerate(((26, 3.6), (44, 2.2))):
            c, a = gema(x, y, cx + s * pos, cy, tam, ACO, 1.3)
            cam.append((c, a))
    c, a = gema(x, y, cx, cy, 10.5, ACO, .95); cam.append((c, a))
    c, a = gema(x, y, cx, cy, 7.2, VIOLETA, 1.25); cam.append((c, a))
    salva('fio', *compor(cam))


faixa()


def tecla(nome, aceso=False):
    """tecla do rodapé (Esc, Enter...): botãozinho de metal com relevo"""
    w = h = 48
    d, x, y = dist_caixa(w, h, 4, 4)
    t = y / h
    miolo = (np.array([.120, .130, .205]) * (1.25 - .60 * t)[..., None])
    cam = [(cheio(h, w, (0, 0, 0)), .55 * suave(-3.5, .5, d)),
           (miolo, suave(-.4, .8, d))]
    c, a = fio_metal(d, 1.4, 1.6, .95); cam.append((c, a))
    cam.append((cheio(h, w, (.01, .012, .03)), .55 * np.exp(-((y - (h - 8)) / 2.4) ** 2) * suave(2, 5, d)))
    salva(nome, *compor(cam))


tecla('tecla')
print('pronto', sorted(os.listdir(SAI)))
