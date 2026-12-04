# Cuts the well out of each square's painting, roof, posts, beam, rope and bucket, with the
# floor seen through it left out, so a knight behind the well shows through the gaps.
# Random walker segmentation from marks in semi.json ("fg": the well, "bg": floor,
# "fgl"/"bgl": the same as lines), all in painting pixels; outside the outline of the marks
# (plus "margin") is floor. Writes assets/village/<square>/pozzo.png (the "box" crop, RGBA).
# python3 -I -B tools/arte/village/pozzi/pozzi.py <site-packages> . tools/arte/village/pozzi/semi.json - [square...]
import sys,json,os
sys.path.insert(0, sys.argv[1])
import numpy as np
from scipy import ndimage as ndi
from PIL import Image
from skimage.color import rgb2lab
import scipy.sparse as sp
import scipy.sparse.linalg as la

def random_walker(img, labels, beta=250.0):
    # Grady's random walker, 4-neighbours: probability of reaching label 1 before label 2.
    h, w = labels.shape
    idx = np.arange(h * w).reshape(h, w)
    ii, jj, ww = [], [], []
    for a, b in ((img[:, 1:], img[:, :-1]), (img[1:, :], img[:-1, :])):
        pass
    d_h = ((img[:, 1:] - img[:, :-1]) ** 2).sum(-1)
    d_v = ((img[1:, :] - img[:-1, :]) ** 2).sum(-1)
    scale = np.concatenate([d_h.ravel(), d_v.ravel()]).mean() + 1e-9
    for d, a, b in ((d_h, idx[:, 1:], idx[:, :-1]), (d_v, idx[1:, :], idx[:-1, :])):
        wgt = np.exp(-beta * d / scale / 10.0) + 1e-6
        ii += [a.ravel(), b.ravel()]; jj += [b.ravel(), a.ravel()]; ww += [wgt.ravel(), wgt.ravel()]
    W = sp.csr_matrix((np.concatenate(ww), (np.concatenate(ii), np.concatenate(jj))), shape=(h * w, h * w))
    L = sp.diags(np.asarray(W.sum(1)).ravel()) - W
    lab = labels.ravel()
    seeded = lab > 0
    U = np.where(~seeded)[0]; Sd = np.where(seeded)[0]
    xs = (lab[Sd] == 1).astype(float)
    Lu = L[U][:, U].tocsc(); B = L[U][:, Sd]
    xu = la.spsolve(Lu, -B @ xs)
    out = np.zeros(h * w); out[Sd] = xs; out[U] = xu
    return out.reshape(h, w)
root,seeds,out=sys.argv[2],sys.argv[3],sys.argv[4]
# out: preview folder ('-' for none)
cfg=json.load(open(seeds))
for z,c in cfg.items():
    if len(sys.argv)>5 and z not in sys.argv[5:]: continue
    im=np.array(Image.open(f'{root}/assets/village/{z}/full.png').convert('RGB'))
    x0,y0,x1,y1=c['box'];crop=im[y0:y1,x0:x1]
    lab=rgb2lab(crop);lab[...,0]*=1.0
    lab=(lab-lab.mean((0,1)))/lab.std((0,1))
    lbl=np.zeros(crop.shape[:2],np.int32)
    lbl[:4,:]=2;lbl[-4:,:]=2;lbl[:,:4]=2;lbl[:,-4:]=2
    for k,v in (('fg',1),('bg',2)):
        for x,y in c[k]:
            lbl[max(0,y-y0-2):y-y0+3,max(0,x-x0-2):x-x0+3]=v
    for line in c.get('fgl',[]):
        (ax,ay),(bx,by)=line
        for t in np.linspace(0,1,60):
            x=int(round(ax+(bx-ax)*t))-x0;y=int(round(ay+(by-ay)*t))-y0;lbl[y-1:y+2,x-1:x+2]=1
    for line in c.get('bgl',[]):
        (ax,ay),(bx,by)=line
        for t in np.linspace(0,1,60):
            x=int(round(ax+(bx-ax)*t))-x0;y=int(round(ay+(by-ay)*t))-y0;lbl[y-1:y+2,x-1:x+2]=2
    # Outside the outline of the marks (plus a margin) it is all floor.
    from PIL import ImageDraw
    pts=[(x-x0,y-y0) for x,y in c['fg']]+[(q[0]-x0,q[1]-y0) for l in c.get('fgl',[]) for q in l]
    from scipy.spatial import ConvexHull
    hull=[pts[i] for i in ConvexHull(np.array(pts)).vertices]
    hm=Image.new('L',(crop.shape[1],crop.shape[0]),0);ImageDraw.Draw(hm).polygon(hull,fill=255)
    from scipy import ndimage as ndi
    inside=ndi.binary_dilation(np.array(hm)>0,iterations=int(c.get('margin',12)))
    lbl[~inside & (lbl==0)]=2
    p=random_walker(lab,lbl,beta=float(c.get('beta',250)))
    m=(p>0.5)
    # Keep the well in one piece: drop specks not joined to the biggest part.
    lab_,n=ndi.label(m)
    if n>1:
        sizes=ndi.sum(m,lab_,range(1,n+1));m=lab_==(1+int(np.argmax(sizes)))
    m=ndi.binary_fill_holes(m) if c.get('fill',False) else m
    # Soft edge: the random walker probability across a 1-2 px band.
    a=np.clip((p-0.35)/0.3,0,1)*ndi.binary_dilation(m,iterations=1)
    rgba=np.dstack([crop,(a*255).astype(np.uint8)])
    Image.fromarray(rgba,'RGBA').save(f'{root}/assets/village/{z}/pozzo.png')
    if out!='-':
        np.save(f'{out}/{z}_p.npy',p)
        vis=crop.copy().astype(float);vis[~m]=vis[~m]*0.25+np.array([255,0,255])*0.25
        v=Image.fromarray(vis.astype(np.uint8));v=v.resize((v.width*3,v.height*3),Image.NEAREST)
        v.save(f'{out}/{z}_cut.png')
    print(z,'box',c['box'],'cover',round(float(m.mean()),3))
