"""Repair the stone that the pins used to cover, so a pulled pin leaves clean wall behind."""
from common import *
M=load('art/level_13/masonry.png'); OY=170; h,w=M.shape[:2]; y,x=np.mgrid[0:h,0:w]; Y=y+OY
pm=np.dstack([M[...,:3]*(M[...,3:]/255.),M[...,3]])        # premultiplied, so soft edges move cleanly
st=lambda t: np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))
def box(x0,x1,y0,y1,f): return st((x-x0)/f+.5)*st((x1-x)/f+.5)*st((Y-y0)/f+.5)*st((y1-Y)/f+.5)
def sample(sx,sy): return cv2.remap(pm.astype(np.float32),sx.astype(np.float32),(sy-OY).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE).astype(np.float64)
def mix(new,a):
    global pm; pm=pm*(1-a[...,None])+new*a[...,None]
edge=lambda yy: np.interp(yy,[438,470,604,636,850,900,957,1000],[238,226,240,262,327,340,364,364])
# inner face beside the water pin foot: slide the clean face above it down along the wall edge
d=56.; mix(sample(x-(edge(Y)-edge(Y-d))*1.,Y-d),box(224,300,588,646,8)*(x<edge(Y)+9))
# behind the water pin collar: the wall is symmetrical, take the clean left side
mix(sample(938.-x,Y),box(674,806,560,668,12))
# beside the lava pin: continue the slanted band from above, then mirror it
d=66.; mix(sample(x-(edge(Y)-edge(Y-d)),Y-d),box(270,360,836,912,9)*st((x-(edge(Y)-52))/6.)*(x<edge(Y)+8))
sh=9*st((Y-862)/50.); mix(sample(938.-x-sh,Y),box(580,664,836,916,8)*st(((938-edge(Y))+52-x)/6.))
d=30.; mix(sample(x+(edge(Y)-edge(Y-d)),Y-d),box(616,650,764,800,8))
band=(Y>838)&(Y<916); pm[band&(x>470)&(x<938-edge(Y)-2-sh)&(x>560)]=0
k=np.clip((308-(920-Y)*.41)-x,0,1)*(Y>863)*(Y<922)*(x<470)*(x>262)+np.clip(x-(626+(920-Y)*.41),0,1)*(Y>863)*(Y<922)*(x>470)*(x<668); pm=pm*(1-np.clip(k,0,1))[...,None]; pm[band&(x<470)&(x>edge(Y)+3)&(x<372)]=0
k=box(266,288,852,872,5)[...,None]; pm[...,:3]=pm[...,:3]*(1-k*.0)-np.clip(pm[...,:3]-np.array([26,20,18.]),0,None)*k
a=np.clip(pm[...,3],0,255); save('art_out/masonry_open.png',pm[...,:3]/np.maximum(a/255.,1e-3)[...,None],a/255.)
