"""24 fps version (frame numbers doubled). After the export of campana_robusto.mp4: erase what is left of the ivory crest once the head is gone
(frames 58 and 60-71: the head stays on until the third blow), by colour, only inside boxes around the head (the bell has the same glints).
python3 -I -B campana_cresta.py <site-packages> <esecuzione folder> [preview.png]"""
import sys,json
sys.path.append(sys.argv[1])
import numpy as np
from PIL import Image
from scipy import ndimage as nd
d=sys.argv[2];m=json.load(open(f'{d}/anim.json'))
S=0.7212;AX,AY=m['anchor']
def box(x0,y0,x1,y1): return (AX+(x0-402.3)*S,AY+(y0-650)*S,AX+(x1-402.3)*S,AY+(y1-650)*S)   # video px -> stored
BOX={}
BOX[116]=BOX[117]=box(695,395,780,480)
for i in range(120,m['frames']): BOX[i]=box(580,592,690,652)
FR=sorted(BOX)
show=[]
for i in FR:
    p=np.asarray(Image.open(f'{d}/{i:03d}.png').convert('RGBA')).copy();c=p[...,:3].astype(float)/255
    mx=c.max(2);s=(mx-c.min(2))/np.maximum(mx,1e-6);r,g,b=c[...,0],c[...,1],c[...,2];gr=g/np.maximum(r,1e-6)
    x=np.arange(p.shape[1])[None,:];y=np.arange(p.shape[0])[:,None];bx=BOX[i]
    crest=(p[...,3]>0)&(mx>.55)&(r-b>.16)&(gr>.72)&(gr<.95)&(s<.55)&(x>bx[0])&(x<bx[2])&(y>bx[1])&(y<bx[3])
    crest=nd.binary_dilation(crest,iterations=2)&(p[...,3]>0)&(x>bx[0]-3)&(x<bx[2]+3)&(y>bx[1]-3)&(y<bx[3]+3)
    p[crest,3]=0;Image.fromarray(p).save(f'{d}/{i:03d}.png')
    if i in (78,88,106,116,118,124,142): show.append((i,crest))
# Leftover tufts the colour test misses (stored px, this export's anchor): a straw over the neck in 116-117,
# the plume hanging out of the bell in 118-119.
for i,(x0,y0,x1,y1) in {116:(450,318,471,349),117:(450,318,471,349),118:(394,348,427,381),119:(394,348,427,381)}.items():
    p=np.asarray(Image.open(f'{d}/{i:03d}.png').convert('RGBA')).copy();p[y0:y1,x0:x1,3]=0;Image.fromarray(p).save(f'{d}/{i:03d}.png')
if len(sys.argv)>3:
    W,H=m['size'];o=Image.new('L',(W*len(show)//2,H//2))
    for k,(i,cm) in enumerate(show): o.paste(Image.fromarray((cm*255).astype(np.uint8)).resize((W//2,H//2)),(k*W//2,0))
    o.save(sys.argv[3])
print('ok',len(FR))
