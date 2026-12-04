"""Finisher start frames with the Robusto knight kneeling (from the last frame of ferito.mp4).
python3 -I -B start2.py <site> <repo> <monster> <out.png>"""
import sys
sys.dont_write_bytecode=True
sys.path.append(sys.argv[1])
import numpy as np
from PIL import Image
from scipy import ndimage as nd
K,MON,OUT=sys.argv[2:5]
sys.path.insert(0,K+'/tools')
import video_to_sprites as v
S=1.6; GROUND=650
P={'melmoide':(470,265/300,44,118+120-36),'annegato':(430,260/300,20,118+150-36),
   'troll':(520,340/300,26,118+182-36,1.25),'guardiano':(430,330/300,7,118+159-36),
   'spettro':(430,250/300,44,118+128-36),'cavaliere_caduto':(430,255/300,11,118+135-36),
   'lupo_mannaro':(430,260/300,21,118+122-36),'testimone':(430,370/300,19,118+84-36,1.35),'testimone_lontano':(400,370/300,19,118+84-36+200,1.35),'cornuto':(470,360/300,5,118+158-36,1.35)}
MX,MK,SHIFT,DIST=P[MON][:4]
S=P[MON][4] if len(P[MON])>4 else S   # smaller: room to swing a big weapon
DIR={'testimone':'guardiano_finale','testimone_lontano':'guardiano_finale'}.get(MON,MON)
src=np.asarray(Image.open(f'{K}/art_src/mostri/{DIR}/inizio_16x9.png').convert('RGB'))
m=v.drop_specks(v.key(src,v.background_green(src)))
ax,ay,h=v.feet_anchor(m,0.1)
out=Image.new('RGBA',(1280,720),(0,255,0,255))
def put(im,anchor,scale,x):
    im=im.resize((round(im.width*scale),round(im.height*scale)),Image.LANCZOS)
    out.alpha_composite(im,(round(x-anchor[0]*scale),round(GROUND-anchor[1]*scale)))
put(Image.fromarray(m,'RGBA'),(ax,ay),300/h*MK*S,MX-SHIFT*MK*S)
ks=np.asarray(Image.open(f'{K}/art_src/knight/robusto/inginocchio_16x9.png').convert('RGB'))
k=v.drop_specks(v.key(ks,v.background_green(ks))).astype(np.float32)/255
c=k[...,:3];a=k[...,3];r,g,b=c[...,0],c[...,1],c[...,2]
mx=c.max(2);s=(mx-c.min(2))/np.maximum(mx,1e-6);gr=g/np.maximum(r,1e-6)
y,x=np.mgrid[0:k.shape[0],0:k.shape[1]]
base=(a>.5)&(r-b>.21)&(gr>.6)&(gr<.75)&(s>.34)&(s<.62)&(mx>.40)&(y>390)
lab,n=nd.label(base);size=nd.sum(base,lab,range(1,n+1));keep=np.zeros(n+1,bool);keep[1:]=size>=60
cloth=nd.binary_closing(keep[lab],iterations=2)&(a>.5)
w=np.clip(nd.gaussian_filter(cloth.astype(float),.8)*1.2,0,1)
lum=(c*[.3,.59,.11]).sum(2)
blue=np.clip(lum[...,None]*np.array([0x3b,0x6e,0xa8])/255*1.6,0,1)   # blue cloth: the game recolours it
c=c+(blue-c)*(w*.95)[...,None]
k[...,:3]=c
kim=Image.fromarray((k*255).clip(0,255).astype(np.uint8),'RGBA').transpose(Image.FLIP_LEFT_RIGHT)
KS=0.486*0.8*S        # video->stored (walk export) * stored->screen * screen->video
put(kim,(kim.width-602,669),KS,MX+DIST*S)
out.convert('RGB').save(OUT)
if len(sys.argv)>5: Image.fromarray((cloth*255).astype(np.uint8)).save(sys.argv[5])
print(MON,'knight x',MX+DIST*S,'scale',round(KS,3),'cloth px',int(cloth.sum()),
      '--place',round(MX-SHIFT*MK*S,2),GROUND,round(1/(MK*S),4))
