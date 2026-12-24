"""Split the cave for tall phones and paint a far gallery that only shows when there is spare height."""
from common import *
from props import fbm
C=load('art/shared/cave.png')[...,:3]; H,W=C.shape[:2]; y,x=np.mgrid[0:H,0:W]
wob=fbm(1,W,30,3)[0]*7
st=lambda t: np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))
sides=st((y-wob-188)/52.); ceil_h=330; ce=1-st((y-wob-222)/95.)
save('art_out/cave_sides.png',C[180:],sides[180:]); save('art_out/cave_ceiling.png',C[:ceil_h],ce[:ceil_h])
# ---- far gallery, 941 x 660, its row 0 is board row -400
D=np.zeros((660,W,3)); dy,dx=np.mgrid[0:660,0:W]
top=np.array([44,26,11.]); mid=np.array([118,78,30.]); D[:]=top*(1-st(dy/420.))[...,None]+mid*st(dy/420.)[...,None]
D*=(1+.05*fbm(660,W,60,9))[...,None]
glow=np.exp(-((dx-600)/250.)**2-((dy-250)/210.)**2); D+=glow[...,None]*np.array([58,42,14.])
def tint(p,k,col=np.array([112,74,29.]),gain=1.): return p*gain*(1-k)+col*k
def put(p,a,px,py):
    h,w=p.shape[:2]; y0,x0=max(py,0),max(px,0); y1,x1=min(py+h,660),min(px+w,W); s=(slice(y0-py,y1-py),slice(x0-px,x1-px)); t=(slice(y0,y1),slice(x0,x1)); D[t]=over(D[t],p[s],a[s])
def feather(h,w,l=0,r=0,t=0,b=0):
    a=np.ones((h,w)); Y,X=np.mgrid[0:h,0:w]
    if l: a*=st(X/l)
    if r: a*=st((w-1-X)/r)
    if t: a*=st(Y/t)
    if b: a*=st((h-1-Y)/b)
    return a
# far viaduct: one straightened arch pair of the left aqueduct, repeated in alternating order
R=cv2.imread(f'{ROOT}/references/13.png').astype(np.float64)
src=np.zeros((190,104,3))
for k in range(104): 
    s=int(round(568+k*.235)); src[:,k]=R[s:s+190,k]
bay=src[:,8:100]; unit=np.hstack([bay,bay[:,::-1]]); via=np.tile(unit,(1,7,1)); lum=via.mean(2)
sc=.78; via=cv2.resize(via,None,fx=sc,fy=sc,interpolation=cv2.INTER_AREA); h,w=via.shape[:2]; vy=np.arange(h)[:,None]
va=np.ones((h,w))*st((vy-3)/5.)*(1-st((vy-h*.62)/(h*.36)))
b2=cv2.resize(via,None,fx=.62,fy=.62,interpolation=cv2.INTER_AREA); a2=cv2.resize(va,(b2.shape[1],b2.shape[0]))
put(tint(b2,.66,gain=1.25),a2*.95,-60,372)
# slim far waterfalls dropping behind and through the viaduct
F=R[378:545,872:930]; fw=cv2.resize(F,None,fx=.62,fy=1.25,interpolation=cv2.INTER_AREA); br=np.clip((fw.max(2)-70)/110.,0,1)
for px,py,k in ((236,210,.8),(352,250,.6),(690,236,.6)): put(tint(fw,.25,np.array([190,130,50.])),br*feather(*fw.shape[:2],6,6,60,90)*k,px,py)
put(tint(via,.40,gain=1.35),va,-24,436)
for px,py,k in ((452,452,.7),(150,452,.6)): put(tint(fw,.2,np.array([200,140,56.])),br*feather(*fw.shape[:2],6,6,20,110)*k,px,py)
# side walls: the painted galleries of the opposite side, mirrored, a little deeper in the mist
L=C[232:640,763:941][:,::-1]; Rr=C[232:640,0:178][:,::-1]
put(tint(L,.24,gain=1.1),feather(*L.shape[:2],0,60,90,120),0,250); put(tint(Rr,.24,gain=1.1),feather(*Rr.shape[:2],60,0,90,120),W-178,236)
# light shafts across the gallery
t=np.arctan2(dx-600,dy+170.); sh=sum(k*np.exp(-((t-c)/w)**2) for c,w,k in ((-.42,.03,.5),(-.27,.022,.8),(-.13,.032,1.),(.03,.024,.9),(.17,.03,.7),(.31,.02,.4)))
D+=(sh*np.clip(1-dy/560.,0,1)*.9)[...,None]*np.array([40,29,10.]); D+=np.exp(-((dy-640)/60.)**2)[...,None]*np.array([22,15,5.])
save('art_out/cave_far.png',D,st(dy/60.))
