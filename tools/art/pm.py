"""Exemplar inpainting: multi-scale PatchMatch with patch voting (Wexler et al.)."""
import numpy as np, cv2
from numba import njit, prange
P=3
@njit(cache=True)
def dist(T,S,ty,tx,sy,sx,best):
    d=0.0
    for j in range(-P,P+1):
        for i in range(-P,P+1):
            for c in range(3):
                e=T[ty+j,tx+i,c]-S[sy+j,sx+i,c]; d+=e*e
        if d>=best: return d
    return d
@njit(cache=True)
def pm(T,S,hole,ok,nn,nd,iters,seed):
    np.random.seed(seed)
    H,W=hole.shape; h2,w2=ok.shape
    ys,xs=np.where(ok); n=len(ys)
    for y in range(P,H-P):
        for x in range(P,W-P):
            if hole[y,x]:
                a,b=nn[y,x]
                if a<P or b<P or a>=h2-P or b>=w2-P or not ok[a,b]:
                    k=np.random.randint(n); nn[y,x,0]=ys[k]; nn[y,x,1]=xs[k]
                nd[y,x]=dist(T,S,y,x,nn[y,x,0],nn[y,x,1],1e18)
    for it in range(iters):
        s=1 if it%2==0 else -1
        yr=range(P,H-P) if s==1 else range(H-P-1,P-1,-1)
        for y in yr:
            xr=range(P,W-P) if s==1 else range(W-P-1,P-1,-1)
            for x in xr:
                if not hole[y,x]: continue
                for (oy,ox) in ((-s,0),(0,-s)):
                    yy=y+oy; xx=x+ox
                    if P<=yy<H-P and P<=xx<W-P and hole[yy,xx]:
                        a=nn[yy,xx,0]-oy; b=nn[yy,xx,1]-ox
                        if P<=a<h2-P and P<=b<w2-P and ok[a,b]:
                            d=dist(T,S,y,x,a,b,nd[y,x])
                            if d<nd[y,x]: nd[y,x]=d; nn[y,x,0]=a; nn[y,x,1]=b
                r=max(h2,w2)
                while r>=1:
                    a=nn[y,x,0]+np.random.randint(-r,r+1); b=nn[y,x,1]+np.random.randint(-r,r+1)
                    if P<=a<h2-P and P<=b<w2-P and ok[a,b]:
                        d=dist(T,S,y,x,a,b,nd[y,x])
                        if d<nd[y,x]: nd[y,x]=d; nn[y,x,0]=a; nn[y,x,1]=b
                    r//=2
@njit(cache=True)
def vote(S,hole,nn,nd,sig):
    H,W=hole.shape; o=np.zeros((H,W,3)); w=np.zeros((H,W))
    for y in range(P,H-P):
        for x in range(P,W-P):
            if hole[y,x]:
                k=np.exp(-nd[y,x]/sig)+1e-6; a,b=nn[y,x]
                for j in range(-P,P+1):
                    for i in range(-P,P+1):
                        w[y+j,x+i]+=k
                        for c in range(3): o[y+j,x+i,c]+=k*S[a+j,b+i,c]
    return o,w
def inpaint(img,hole,src=None,levels=5,seed=1):
    """img float BGR; hole bool; src bool mask of pixels allowed as source."""
    img=img.astype(np.float64); src=(~hole) if src is None else (src&~hole)
    ims=[img];hs=[hole];ss=[src]
    for l in range(levels-1):
        a=ims[-1];sz=(max(16,a.shape[1]//2),max(16,a.shape[0]//2))
        wt=(~hs[-1]).astype(np.float64); num=cv2.resize(a*wt[...,None],sz,interpolation=cv2.INTER_AREA); den=cv2.resize(wt,sz,interpolation=cv2.INTER_AREA)
        ims.append(num/np.maximum(den,1e-3)[...,None]); hs.append(den<.5)
        ss.append(cv2.resize(ss[-1].astype(np.float64),sz,interpolation=cv2.INTER_AREA)>.95)
    cur=None;nn=None
    for l in range(levels-1,-1,-1):
        a,h,s=ims[l],hs[l],ss[l]; H,W=h.shape
        ok=cv2.erode(s.astype(np.uint8),np.ones((2*P+1,2*P+1),np.uint8),borderValue=0)>0
        if ok.sum()<30: continue
        if cur is None:
            k=cv2.inpaint(np.clip(a,0,255).astype(np.uint8),h.astype(np.uint8)*255,5,cv2.INPAINT_TELEA).astype(np.float64); cur=k
            nn=np.zeros((H,W,2),np.int64)
        else:
            cur=cv2.resize(cur,(W,H),interpolation=cv2.INTER_LINEAR)
            nn=np.stack([cv2.resize(nn[...,c].astype(np.float64),(W,H),interpolation=cv2.INTER_NEAREST)*2 for c in (0,1)],-1).astype(np.int64)
            nn[...,0]+=np.arange(H)[:,None]%2; nn[...,1]+=np.arange(W)[None]%2
        cur[~h]=a[~h]
        hd=cv2.dilate(h.astype(np.uint8),np.ones((2*P+1,2*P+1),np.uint8))>0
        nd=np.zeros((H,W))
        for e in range(8 if l>1 else 5):
            pm(cur,a,hd,ok,nn,nd,4,seed+e)
            sig=2*np.percentile(nd[hd],60)*.3+1e-3
            o,w=vote(a,hd,nn,nd,sig); v=o/np.maximum(w,1e-9)[...,None]
            cur=np.where((h&(w>0))[...,None],v,cur); cur[~h]=a[~h]
    return cur
