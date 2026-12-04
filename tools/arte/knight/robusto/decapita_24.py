"""24 fps version (crollo exported at 24: key frames doubled). crollo_decapitato for the Robusto: the head (helmet + crest) erased by hand-placed polygons.
tools/behead_frames.py loses the head when it turns face down, so the head is keyed by hand here
on a few frames of crollo and interpolated in between.
python3 -I -B decapita.py <site-packages> <repo>"""
import sys,json,shutil
sys.path.append(sys.argv[1])
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as nd
K=sys.argv[2]+'/assets/characters/knight_sprites'
KEYS={0:[(208,5),(286,0),(286,45),(272,82),(238,82),(225,40)],
      6:[(262,40),(335,40),(325,88),(318,128),(282,128),(272,85)],
      10:[(288,95),(358,95),(352,150),(348,192),(302,192),(296,140)],
      12:[(305,132),(380,132),(380,190),(345,200),(318,195),(312,150)],
      14:[(322,148),(402,148),(402,202),(360,204),(325,204),(320,170)],
      18:[(318,136),(406,136),(406,204),(362,204),(320,204),(316,170)]}
src,dst=f'{K}/crollo',f'{K}/crollo_decapitato'
meta=json.load(open(f'{src}/anim.json'))
shutil.rmtree(dst,ignore_errors=True);shutil.copytree(src,dst)
ks=sorted(KEYS)
def poly(i):
    if i>=ks[-1]: return KEYS[ks[-1]]
    a=max(k for k in ks if k<=i);b=min(k for k in ks if k>i);t=(i-a)/(b-a)
    return [(x0+(x1-x0)*t,y0+(y1-y0)*t) for (x0,y0),(x1,y1) in zip(KEYS[a],KEYS[b])]
for i in range(meta['frames']):
    im=Image.open(f'{src}/{i:03d}.png').convert('RGBA')
    m=Image.new('L',im.size,0);ImageDraw.Draw(m).polygon(poly(i),fill=255);m=m.filter(ImageFilter.GaussianBlur(1.2))
    a=np.asarray(im).copy();a[...,3]=(a[...,3]*(1-np.asarray(m)/255)).astype(np.uint8)
    lab,n=nd.label(a[...,3]>20)
    if n>1:
        size=nd.sum(np.ones(lab.shape),lab,range(1,n+1));keep=np.zeros(n+1,bool);keep[1:]=size>=0.02*size.max()
        a[...,3]=np.where(keep[lab]|(a[...,3]<=20)&~nd.binary_dilation(~keep[lab]&(lab>0),iterations=2),a[...,3],0)
    Image.fromarray(a,'RGBA').save(f'{dst}/{i:03d}.png')
meta['name']='crollo_decapitato';meta['source']=str(meta.get('source'))+' (head erased by tools/arte/knight/robusto/decapita.py)'
json.dump(meta,open(f'{dst}/anim.json','w'),indent=1)
print('ok',meta['frames'])
