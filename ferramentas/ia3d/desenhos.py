# desenha monstros com o Z-Image no PC. uso: desenhos.py nome[,nome] [sementes] [lado]
import subprocess,sys,os,time
from leve import roda
os.chdir(os.path.dirname(os.path.abspath(__file__))); os.makedirs('desenhos',exist_ok=True)
E2=" Dark fantasy horror game creature, ultra detailed realistic 3D sculpt render, sharply defined face, crisp separation between skin, cloth and metal, even soft studio lighting, plain light grey background, the whole body visible with margin around it, no ground shadow, no text."
H="Full body front view of a single {}. Standing upright facing the camera in a symmetrical A-pose, both arms straight and lowered diagonally away from the hips, open space between arms and body, legs apart, empty hands, head up looking forward."
Q="Full body exact side profile view of a single {}. Standing still facing right, all four legs separated and clearly visible, tail visible, head raised."
G="Exact side view of a single {}, vertical, whole weapon visible, no hands."
D={
'lanca':G.format("crude kobold hunting spear, long slightly crooked dark wood shaft with leather wrapped grip, broad jagged leaf-shaped black iron spearhead lashed with thick sinew cords, two small bone charms and a dark red feather tied below the spearhead"),
'cajado_tribal':G.format("tribal shaman staff, thick gnarled dark wood shaft with leather and rope wraps, a horned beast skull on top with red feathers, bone beads and small teeth hanging, faint orange glow inside the eye sockets"),
'cajado_lich':G.format("ancient lich staff, tall blackened metal and bone shaft, top shaped as twisted horns closing around a glowing green soul gem, tarnished gold rings with engraved runes"),
'espada_gelo':G.format("frozen death knight two-handed runic greatsword, long broad dark steel blade with pale blue glowing runes and frost on the edge, horned skull crossguard, leather wrapped grip, spiked pommel"),
'espada_velha':G.format("ancient undead warrior broadsword, long straight rusted iron blade with chipped edge and dark stains, simple curved bronze crossguard, worn leather grip, round pommel"),
'adaga':G.format("assassin long dagger, narrow curved dark steel blade with polished sharp edge, small ornate crossguard, black leather wrapped grip, ring pommel"),
'foice':G.format("grim reaper scythe shaped like the number seven, very long dark twisted wood pole, a single long curved black steel blade attached at the top and pointing to the left side like a crescent moon, pale ghostly sharp inner edge, small bird skull at the joint"),
'clava':G.format("ogre giant wooden club, thick rough tree trunk narrowing to a leather wrapped handle, wide knotted head with iron bands and big rusty spikes"),
'machado':G.format("massive brutal orc two-handed battle axe, thick dark wood haft wrapped in leather with iron rings, one huge jagged forged dark iron blade with a notched cutting edge stained with dried blood, short back spike"),
'rei_goblin':H.format("huge demonic goblin king, broad and heavily muscled, bright crimson skin, massive defined muscles, wide fanged grin with thin sharp yellowish teeth, very long pointed ears, yellow eyes, two large lower tusks, gold rings in the ears, jagged crown of dark gold and long bones, thick brown fur mantle over the shoulders held by two beast skulls, necklace of big teeth and gold, scars on the chest, wide leather belt with a large gold skull buckle, gold and leather bracers, long ragged dark red cloth and fur loincloth, brown fur boots with gold studs"),
'goblin':H.format("small demonic goblin raider, bright crimson skin, lean defined muscles, wide fanged grin with thin sharp yellowish teeth, very long pointed ears, yellow eyes, dark brown shaggy hair tied in a topknot, small bone earrings, one worn black leather shoulder pad with two small bone spikes, crossed brown leather chest strap with small bones and teeth, leather wrist wraps, wide leather belt with a small beast skull, ragged brown leather and fur loincloth, brown fur leg wraps, bare clawed feet"),
'goblin_lanceiro':H.format("tall lanky demonic goblin spearman, bright crimson skin, lean defined muscles, wide fanged grin with thin sharp yellowish teeth, very long pointed ears, yellow eyes, black war paint stripes across the eyes, dark leather helmet with bone ridge and short red feather crest, long dark brown hair behind, studded dark leather breastplate with sewn bone plates, two leather shoulder pads with fur trim, leather bracers, ragged leather strip skirt with fur trim, brown fur boots with leather straps"),
'goblin_xama':H.format("small demonic goblin shaman, bright crimson skin, lean defined muscles, tall horned headdress of bones and feathers, wide fanged grin, pointed ears, yellow eyes, bone necklace, spiked leather shoulders, shaggy fur leggings, ragged loincloth"),
'chefe_orc':H.format("gigantic butcher demon, enormous fat and muscular body, pale flesh covered with crude stitches and scars, bull-like horns curving upward, brutal pig-like tusked face with small burning eyes, crossed leather straps over a huge belly, blood stained leather apron, hooks and chains at the belt, iron bracers"),
'troll':H.format("frost troll, ape-like brute, broad flat face with three small eyes and wide fanged underbite, shaggy pale grey mane around neck and shoulders, bare muscular chest, extremely long thick arms ending in huge claws, short strong legs"),
'ogro':H.format("ogre, towering brute with sloping massive shoulders, thick fat belly over heavy muscle, small bald head sunk between the shoulders, dull yellowish warty skin, crooked underbite teeth, tiny angry eyes, patched animal hides, thick rope belt, iron wrist bands"),
'yeti':H.format("yeti, towering and heavy, thick shaggy snow white fur over the whole body, bare dark blue grey face, chest center, hands and feet, short dark curved ram horns, roaring fanged mouth, pale icy eyes, long black claws"),
'gigante':H.format("stone giant, tall lean chiseled body with very defined muscles, smooth slate grey stone-like skin with fine cracks, bald gaunt solemn face, deep set black eyes, simple rough hide kilt, stone bracers"),
'orc':H.format("orc warrior, huge muscular body, pale blue grey skin, bald head with small black topknot, pointed ears, two long curved ivory tusks, short black beard, angry eyes, dark engraved iron shoulder plates with bronze rims, dark iron and leather bracers, wide black belt with round iron buckle, torn dark red loincloth, dark leather and iron shin guards, bare feet"),
'minotauro':H.format("minotaur, massive detailed bull head with long curved horns, iron nose ring, flared nostrils, furious eyes, dark brown fur on head shoulders and legs, huge bare muscular human torso, hoofed legs, wide iron and leather belt, studded leather harness, cloth kilt"),
'demonio':H.format("pit fiend devil lord, enormous muscular body with dark red scales, great curved horns, snarling fanged devil face with burning orange eyes, heavy black iron plates on shoulders, waist and shins, clawed hands, small folded bat wings behind the shoulders"),
'demonio_menor':H.format("imp, small skinny devil with sinewy dark red body, long pointed ears, small horns, wicked grin with needle teeth, glowing yellow eyes, small folded bat wings, thin tail, clawed hands and feet"),
'esqueleto':H.format("undead human skeleton, anatomically correct aged ivory bones, full ribcage, spine and pelvis, cracked skull with deep dark eye sockets and complete teeth, shreds of rotten cloth hanging from the pelvis"),
'esqueleto_guerreiro':H.format("undead skeleton warrior, anatomically correct aged bones, cracked skull under an old dented iron and bronze helmet, broken steel breastplate showing ribs, one steel pauldron, ragged dark red cloth, iron greaves"),
'lich':H.format("ancient lich archmage, dried mummified skull face with glowing green eyes, tall crown of twisted horns and spikes, layered black and purple ornate robes with tarnished gold trim, wide ribbed collar, bony hands with rings"),
'cavaleiro_gelo':H.format("frozen death knight king, full ornate dark steel plate armor with pale gold edges and frost, helmet with a tall jagged crown and narrow glowing blue eyes, large skull pauldrons, long pale hair, fur collar, ragged dark cape"),
'fantasma':"Full body front view of a single floating spectre, gaunt skeletal torso with stretched skin, screaming hollow face, long thin clawed arms lowered away from the body, no legs, the lower body is a long trailing shroud of torn cloth and exposed spine, pale spectral blue green color.",
'cultista':H.format("dark cultist, pointed deep hood, iron half mask, pale scarred jaw visible, long deep purple and crimson robe split at the legs with an ornate gold plated panel down the front, leather straps, bandaged forearms, boots"),
'mago_sombrio':H.format("necromancer mage, gaunt pale man with visible stern face and dark sunken eyes, open black hood, layered black robe with bone ornaments, leather belts with vials and small skulls, silver clasps, black gloves"),
'druida':H.format("corrupted forest spriggan matron, humanoid body of twisted pale bark and roots with visible carved muscles, wooden mask-like female face, glowing amber eyes, crown of thorny antler branches, long twig claws, moss and fungus patches"),
'bandido':H.format("rogue assassin, athletic man, dark hood, lower face covered by a cloth mask, fierce visible eyes, layered black and brown leather armor with many buckles, belts, pouches and throwing knives, bracers, high boots, short cape"),
'zumbi':H.format("rotting zombie man, grey green decayed flesh with visible muscle fibers, exposed ribs on one side, torn cheek showing teeth, milky eyes, patches of hair, torn dirty linen shirt and trousers, bare feet"),
'lobo':Q.format("arctic wolf, real wolf anatomy, broad short muzzle, thick neck, deep chest, strong legs, big paws, dense white grey fur, amber eyes"),
'lobo_chifre':Q.format("monstrous worg, giant wolf with massive hunched shoulders and thick dark mane, broad short muzzle with huge fangs, two short bone horns, muscular legs with big claws, scars, dark brown fur"),
'cao_infernal':Q.format("hell hound, muscular mastiff-like dog, broad short muzzle with fangs and ember glow inside the mouth, charcoal black skin with glowing red cracks, spiky short mane, strong defined legs"),
'urso':Q.format("grizzly bear, real bear anatomy, big shoulder hump, thick brown fur, long claws, roaring mouth"),
'pantera':Q.format("black panther, real big cat anatomy, short rounded cat head, sleek defined muscles, glossy black fur, green eyes, long tail"),
'onca':Q.format("leopard, real big cat anatomy, short rounded cat head, golden fur with black rosettes, defined muscles, long tail"),
'rato':Q.format("giant black rat, real rat anatomy, pointed snout with whiskers and incisors, round ears, coarse black fur, long bare tail"),
}
import d2; D.update(d2.D)
if __name__=='__main__':
    L0=[x for x in open('fila.txt',encoding='utf8').read().split()] if sys.argv[1]=='fila' else sys.argv[1].split(',')
    for n in L0:
        n,_,sem=n.partition(':')
        for s in (sem or (sys.argv[2] if len(sys.argv)>2 else '5')).split(','):
            f=f'desenhos/{n}_{s}.png'; t=time.time(); L=sys.argv[3] if len(sys.argv)>3 else '1024'
            if os.path.exists(f): continue
            r=roda([os.path.abspath('zimage/prog/sd-cli.exe'),'--diffusion-model','zimage/zimage.gguf','--llm','zimage/qwen.gguf','--vae','zimage/vae.safetensors','-p',D[n]+E2,'-o',f,'--steps','9','--cfg-scale','1.0','-W',L,'-H',L,'-s',s,'--offload-to-cpu','--diffusion-fa','--vae-tiling'])
            print(n,s,'ok' if os.path.exists(f) else 'FALHOU '+r[-1500:],'%ds'%(time.time()-t),flush=True)
            if not os.path.exists(f): sys.exit(1)
