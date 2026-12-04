"""The linen of the exported walk back to warm ivory, so it takes the player's colour whole (the video
turns it pink and dark). Crest and boots are left alone.
python3 -I -B lino.py <site-packages> <exported folder> <folder to write> <preview.png> [HMIN,HMAX]
HMIN,HMAX: height above the feet (stored px, from anim.json's anchor) of the linen patches that seed the
mask; default 62,248 keeps crest and boots out of a standing pose."""
import sys,os
sys.path.append(sys.argv[1])
import numpy as np
from PIL import Image
from scipy import ndimage as nd
import json
src,dst=sys.argv[2:4];AY=json.load(open(f'{src}/anim.json'))['anchor'][1]
HMIN,HMAX=(float(x) for x in (sys.argv[5] if len(sys.argv)>5 else '62,248').split(','))
W,H=json.load(open(f'{src}/anim.json'))['size'];o=Image.new('RGB',(4*W,2*H),(70,78,62))
fs=sorted(f for f in os.listdir(src) if f.endswith('.png'));N=len(fs);SHOW=sorted({0,N//3,2*N//3,N-1})
for i,f in enumerate(fs):
    p=np.asarray(Image.open(f'{src}/{f}').convert('RGBA')).astype(float)/255
    r,g,b,a=[p[...,j] for j in range(4)]
    mx=p[...,:3].max(2);s=(mx-p[...,:3].min(2))/np.maximum(mx,1e-6);gr=g/np.maximum(r,1e-6)
    base=(a>.5)&(r>=g)&(r-b>.06)&(gr>.64)&(s>.22)&(s<.58)
    core=base&(mx>.5)
    core=nd.binary_opening(core,iterations=1)
    lab,n=nd.label(core);size=nd.sum(core,lab,range(1,n+1));ok=np.zeros(n+1,bool);ok[1:]=size>=40
    cy=np.array([0]+[q[0] for q in nd.center_of_mass(core,lab,range(1,n+1))]);ok&=(AY-cy>HMIN)&(AY-cy<HMAX)&(np.append(0,size)>=75)
    core=ok[lab]
    grow=nd.binary_dilation(core,iterations=14,mask=base&(mx>.33))|core
    grow=nd.binary_closing(grow)&(a>.5)&(gr>.6)&(mx>.3)
    w=np.clip(nd.gaussian_filter(grow.astype(float),.6)*1.2,0,1)
    v=np.maximum(mx,.50+(mx-.3)*.55)
    tgt=np.dstack([v,v*.86,v*.64])
    tgt*= (v/np.maximum(tgt.max(2),1e-6))[...,None]
    out=p.copy();out[...,:3]=p[...,:3]*(1-w[...,None])+tgt*w[...,None]
    im=Image.fromarray((out*255).round().clip(0,255).astype('uint8'));im.save(f'{dst}/{f}')
    if i in SHOW:
        k=SHOW.index(i);o.paste(im,(k*W,0),im)
        Image.fromarray  # mask below
        o.paste(Image.fromarray((grow*255).astype('uint8')).convert('RGB'),(k*W,H))
o.save(sys.argv[4])
