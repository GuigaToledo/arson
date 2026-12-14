import bpy, sys, numpy as np
a, b = sys.argv[sys.argv.index("--") + 1:]
img = bpy.data.images.load(a); W, H = img.size
px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, 4)
claro = px[:, :, :3].min(axis=2) > 0.90
fora = np.zeros_like(claro); fora[0, :] = claro[0, :]; fora[-1, :] = claro[-1, :]; fora[:, 0] = claro[:, 0]; fora[:, -1] = claro[:, -1]
while True:
    n = fora.copy()
    n[1:] |= fora[:-1]; n[:-1] |= fora[1:]; n[:, 1:] |= fora[:, :-1]; n[:, :-1] |= fora[:, 1:]
    n &= claro
    if n.sum() == fora.sum(): break
    fora = n
px[:, :, 3] = np.where(fora, 0.0, 1.0)
out = bpy.data.images.new("o", W, H, alpha=True); out.pixels = px.ravel(); out.filepath_raw = b; out.file_format = "PNG"; out.save()
print("RECORTE fora=%.0f%%" % (100 * fora.mean()))
