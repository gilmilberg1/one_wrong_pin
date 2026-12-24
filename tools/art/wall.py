import cv2,numpy as np
from polys import *
import os; R=os.environ['ONE_WRONG_PIN_REFS']
g=lambda k:cv2.imread(R+f'{k}.png').astype(np.float64)
im=g(13); i14=g(14); rng=np.random.default_rng(7)
def flat(p,s): return p/cv2.GaussianBlur(p,(0,0),s,borderType=cv2.BORDER_REFLECT)
def wall(w,h,rowh=47,seed=7,off=0):
    """Running-bond masonry relief (mean 1). Joints of adjacent rows never align."""
    rng=np.random.default_rng(seed); m=np.ones((h,w)); y=-off; prev=[]
    tone=np.ones((h,w)); edge=np.full((h,w),1e3); hi=np.zeros((h,w))
    while y<h:
        rh=int(rowh*rng.uniform(.88,1.12)); x=-rng.integers(20,90); js=[]
        while x<w:
            bw=int(rowh*rng.uniform(1.7,2.7))
            while any(abs(x+bw-p)<18 for p in prev): bw+=9
            a=np.zeros((h,w),np.uint8); cv2.rectangle(a,(x+2,y+2),(x+bw-3,y+rh-3),1,-1)
            if a.any():
                t=1+rng.normal(0,.055); tone[a>0]=t
            x+=bw; js.append(x)
        prev=js; y+=rh
    solid=np.zeros((h,w),np.uint8); solid[tone!=1]=1
    d=cv2.distanceTransform(solid,cv2.DIST_L2,5)
    # wobble the joints so they look hand laid
    nx=cv2.GaussianBlur(rng.normal(size=(h,w)),(0,0),9)*22; ny=cv2.GaussianBlur(rng.normal(size=(h,w)),(0,0),9)*22
    X,Y=np.meshgrid(np.arange(w),np.arange(h))
    f=lambda a:cv2.remap(a.astype(np.float32),(X+nx).astype(np.float32),(Y+ny).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT)
    d=f(d); tone=cv2.GaussianBlur(f(tone),(0,0),1.5)
    j=1-np.exp(-(d/3.2)**1.3); amp=np.clip(.55+cv2.GaussianBlur(rng.normal(size=(h,w)),(0,0),40)*28,.15,1); m=1+(tone-1)*amp; m*=1-.17*amp*(1-j)
    lit=np.exp(-((d-5)/2.2)**2); gy=cv2.Sobel(cv2.GaussianBlur(d,(0,0),1.2),cv2.CV_32F,0,1,ksize=3)
    m+=.035*amp*lit*np.clip(gy/6,-1,1)
    return m
# real stone grain, taken from the painted wall
G=flat(i14[900:1100,325:570],3.5); G=np.clip(G,.8,1.25)
G=np.vstack([np.hstack([G,G[:,::-1]]),np.hstack([G[::-1],G[::-1,::-1]])])
def grain(h,w): return np.tile(G,(h//G.shape[0]+1,w//G.shape[1]+1,1))[:h,:w]

base=np.array([31,26,25.5])
W0=wall(W,H,seed=11)[...,None]*grain(H,W)*base

def fill(l,w=W):
    pass
inn=(mask([FUNNEL,GAL_L,GAL_R],(),0)>.5).astype(np.uint8)
def region(pts): 
    k=np.zeros((H,W),np.uint8); cv2.fillPoly(k,[np.array(pts,np.int32)],1); return k
wat=region([(180,270),(760,270),(760,402),(180,402)])
gl=region([(66,868),(172,868),(172,930),(166,966),(66,975)])
gr=region([(645,868),(862,868),(862,925),(700,925),(600,968),(600,868)])
sh=region([(330,898),(600,898),(600,1040),(330,1040)])
inn2=cv2.erode(inn,np.ones((5,5),np.uint8))
# painted pins drop a shadow on the wall, leave a margin around them
ringo=np.zeros((H,W),np.uint8); cv2.circle(ringo,(234,869),62,1,-1)
gal=((gl|gr|sh)&inn2&(1-ringo)); wat=wat&inn2
def field(k,levels=(12,30,70,160)):
    """Smoothly extend the painted colours outside the visible pixels."""
    o=None
    K=cv2.resize(k.astype(np.float64),None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA); I=cv2.resize(im*k[...,None],None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA)
    for s_ in levels[::-1]:
        d=cv2.GaussianBlur(K,(0,0),s_/4); n=cv2.GaussianBlur(I,(0,0),s_/4)/np.maximum(d,1e-6)[...,None]
        c=np.clip(d*3,0,1)[...,None]
        o=n if o is None else o*(1-c)+n*c
    return cv2.resize(o,(W,H),interpolation=cv2.INTER_CUBIC)
tex=wall(W,H,seed=11)[...,None]*grain(H,W)
yy=np.arange(H)[:,None,None]/1.
Fg=field(gal); Fw=field(wat)*np.clip(1-(yy-400)/600,.6,1)
def soft(k,r=7): 
    d=cv2.distanceTransform((k|(1-inn2)).astype(np.uint8),cv2.DIST_L2,5); return (np.clip(d/r,0,1)*k)[...,None]
G1=Fg*tex*(1-.45*np.clip((yy-1130)/250,0,1)); a=soft(gal,14); G1=im*a+G1*(1-a)
W1=Fw*(1+(tex-1)*.6); a=soft(wat,14); W1=im*a+W1*(1-a)
t=np.clip((640-yy)/30,0,1)
wall_=W1*t+G1*(1-t)
np.save('wall.npy',wall_)
v=wall_*inn[...,None]
cv2.imwrite('bw.png',np.hstack([np.clip(255*(wall_/255)**.5,0,255),np.clip(255*(v/255)**.5,0,255)])) 
