"""B_robusto.png -> C_robusto.png: widen the body row by row (shoulders most, helmet least); the
sword right of the hands only moves. python3 -I -B robusto_allarga.py <site-packages> <in> <out>"""
import sys
sys.path.append(sys.argv[1])
import numpy as np
from PIL import Image
a=np.asarray(Image.open(sys.argv[2]).convert('RGB')).astype(float)
h,w,_=a.shape
ys=[0,180,228,275,400,470,760,850,h]
ks=[1.14,1.14,1.22,1.55,1.50,1.38,1.38,1.28,1.28]
k=np.interp(np.arange(h),ys,ks)
for _ in range(3): k=np.convolve(np.pad(k,8,'edge'),np.ones(17)/17,'valid')
axis,right=545.0,722.0      # right of it the sword only moves
out=np.empty_like(a);x=np.arange(w,dtype=float)
for y in range(h):
    d=(x-axis)/k[y]+axis
    edge=axis+(right-axis)*k[y]
    d=np.where(x>edge,x-edge+right,d)
    for c in range(3): out[y,:,c]=np.interp(d,x,a[y,:,c])
Image.fromarray(out.round().clip(0,255).astype('uint8')).save(sys.argv[3])
