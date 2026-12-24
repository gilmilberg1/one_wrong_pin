"""Shared helpers for the rig art scripts."""
import numpy as np, cv2, os
from scipy.interpolate import splprep, splev
ROOT=os.environ['ONE_WRONG_PIN']
def load(p): return cv2.imread(os.path.join(ROOT,p),cv2.IMREAD_UNCHANGED).astype(np.float64)
def poly(h,w,pts,blur=.7,smooth=False):
    """Anti-aliased polygon mask. smooth=True runs a closed spline through the points."""
    p=np.array(pts,float)
    if smooth:
        q=np.vstack([p,p[:1]]); t,_=splprep([q[:,0],q[:,1]],s=0,per=True); p=np.stack(splev(np.linspace(0,1,len(p)*10),t),1)
    m=np.zeros((h,w),np.uint8); cv2.fillPoly(m,[np.round(p*16).astype(np.int32)],255,cv2.LINE_AA,4); m=m/255.
    return cv2.GaussianBlur(m,(0,0),blur) if blur else m
def save(path,rgb,a):
    o=np.dstack([np.clip(rgb,0,255),np.clip(a,0,1)*255]); o=np.round(o).astype(np.uint8)
    os.makedirs(os.path.dirname(path) or '.',exist_ok=True); cv2.imwrite(path,o)
def over(dst,rgb,a):
    a=np.clip(a,0,1)[...,None]; return dst*(1-a)+rgb*a
def smoothfill(rgb,known,sig=(24,12,6,3)):
    """Fill unknown pixels with a smooth blend of the known ones, coarse to fine."""
    k=known.astype(float); o=None
    for s in sig:
        d=cv2.GaussianBlur(k,(0,0),s); n=cv2.GaussianBlur(rgb*k[...,None],(0,0),s)/np.maximum(d,1e-6)[...,None]
        t=np.clip(d*3,0,1)[...,None]; o=n if o is None else o*(1-t)+n*t
    return np.where(known[...,None],rgb,o)
