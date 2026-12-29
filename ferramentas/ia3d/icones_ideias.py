# icones_ideias.py [lado] [números...] : ideias de ícone do jogo (caveira com chifres, ferro e fogo do logotipo) -> icones/NN.png
import os,sys,time
from leve import roda
F=" Epic dark fantasy video game app icon, one single bold centered emblem filling most of the square frame, strong readable silhouette, very high contrast, dramatic glowing orange rim light, near black dark red background with embers, highly detailed realistic 3D render, polished premium quality, plain surfaces, only the emblem."
I=["a fierce horned demon skull of aged ivory bone, front view, eyes burning with orange fire, flames rising behind it",
"a horned ivory skull inside a round black iron ring with spikes and glowing lava behind it",
"a horned skull with its whole top engulfed in roaring orange flames, open jaw with fire inside, front view",
"a capital letter A forged from cracked black iron with glowing lava edges, sharp blade-like pointed shape, flames around it",
"a capital letter A made of jagged black metal with a small horned ivory skull at its center, fire behind",
"a big stylized flame made of molten lava with the face of a demon skull formed inside the fire",
"a red dragon head in profile breathing orange fire, scales glinting, black horns",
"a red dragon head seen from the front, glowing orange eyes, open jaws with fire in the throat",
"a red dragon coiled in a circle around a burning orange fireball",
"a great flaming sword pointing down, black steel blade with glowing lava cracks, demon horned crossguard",
"two crossed black steel swords in front of a burning horned skull",
"a double bladed black war axe with glowing lava cracks, wreathed in flames",
"a round black iron shield with a horned skull boss at the center and fire around the rim",
"a heraldic black iron shield with golden border and a burning phoenix emblem",
"a phoenix with wide spread burning wings, front view, golden and red feathers of fire",
"a black steel knight helmet with curved horns, two orange eyes glowing inside the dark visor, front view",
"a hooded dark sorcerer face hidden in shadow with two glowing orange eyes, fire around the hood",
"an armored demon gauntlet fist holding a burning flame, front view",
"an open clawed demon hand holding a swirling fireball above the palm",
"a glowing orange dragon eye with vertical slit pupil, surrounded by dark red scales",
"a black spiked iron crown on fire, glowing rubies, embers rising",
"a glowing faceted fire crystal held by four black iron claws, lava light inside",
"an erupting volcano with the shape of a horned skull carved in its rock, lava pouring from the eyes",
"a hooded grim reaper skull with a curved burning scythe blade behind its head",
"a roaring crimson demon lord face with huge curved ram horns, glowing orange eyes, fire behind"]
if __name__=='__main__':
    L=sys.argv[1] if len(sys.argv)>1 else '640'; so=[int(x) for x in sys.argv[2:]] or range(1,len(I)+1)
    for i in so:
        f=f'icones/{i:02d}.png'
        if os.path.exists(f): continue
        t=time.time(); roda([os.path.abspath('zimage/prog/sd-cli.exe'),'--diffusion-model','zimage/zimage.gguf','--llm','zimage/qwen.gguf','--vae','zimage/vae.safetensors','-p',I[i-1]+'.'+F,'-o',f,'--steps','9','--cfg-scale','1.0','-W',L,'-H',L,'-s',str(100+i),'--offload-to-cpu','--diffusion-fa','--vae-tiling'])
        print(i,os.path.exists(f),round(time.time()-t),'s',flush=True)
        if not os.path.exists(f): sys.exit(1)
