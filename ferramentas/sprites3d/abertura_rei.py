# Abertura do jogo: o Rei do Abismo visto de baixo, em alta resolução (usa rei_abismo.py inteiro, troca só câmera, luz e tamanho).
# uso: blender -b --factory-startup --python abertura_rei.py -- <pasta> <pecas de rei_pecas.py> [pose:quadro] [largura] [altura]
import sys, os, math
A0 = sys.argv[sys.argv.index("--") + 1:]; POSE = A0[2] if len(A0) > 2 else "ruge:5"; LW, LH = (int(A0[3]), int(A0[4])) if len(A0) > 4 else (1700, 1300)
AQ = os.path.dirname(os.path.abspath(__file__)); sys.argv = ["x", "--", A0[0], A0[1], "--previa", POSE, "--dirs", "2"]
f = open(os.path.join(AQ, "rei_abismo.py"), encoding="utf-8").read()
a = f.index("cam.location = (0, -16"); b = f.index("\n", a)
f = f[:a] + '''
for o in [o for o in sc.objects if o.type == "LIGHT"]: bpy.data.objects.remove(o, do_unlink=True)
sc.render.resolution_x, sc.render.resolution_y = LW, LH; sc.cycles.samples = 90; cd.type = "PERSP"; cd.lens = 50; cd.sensor_width = 36
cam.location = (0.0, -6.4, .40); cam.rotation_euler = (V((-0.12, 0, 2.02)) - V(cam.location)).to_track_quat("-Z", "Y").to_euler()
bg.inputs[0].default_value = (.30, .10, .16, 1); bg.inputs[1].default_value = .22; sc.view_settings.exposure = .35
lamp(3.4, (1., .26, .07), (128, 0, -18), 25); lamp(9.5, (1., .20, .10), (72, 0, 168), 5); lamp(7.0, (1., .34, .12), (66, 0, -128), 5); lamp(2.6, (.95, .72, .60), (46, 0, 32), 8)
def ponto(e, c, p, r=.3): d = bpy.data.lights.new("p", "POINT"); d.energy = e; d.color = c; d.shadow_soft_size = r; o = bpy.data.objects.new("p", d); o.location = p; sc.collection.objects.link(o)
ponto(260, (1, .22, .05), (0, -1.6, -.2), .8); ponto(120, (1, .3, .1), (-1.6, -.9, 1.2), .5)
''' + f[b:]
exec(compile(f, "rei_abismo.py", "exec"), {"__name__": "rei", "__file__": os.path.join(AQ, "rei_abismo.py"), "LW": LW, "LH": LH})
