"""Bake 2D liquid motion into small flipbooks (position based fluids).

The game never simulates liquids. It plays these frames, so a pull looks the
same on every phone and can never change who survives.
Channels: R amount of liquid, G and B velocity, A foam or fresh heat.
"""
import sys, numpy as np, cv2
from numba import njit, prange
from scipy.ndimage import distance_transform_edt as edt
from polys import FUNNEL, GAL_L, GAL_R, W, H
SCALE=4; VMAX=2200.; FPS=30
def filled(*ps):
    m=np.zeros((H,W),np.uint8)
    for p in ps: cv2.fillPoly(m,[np.array(p,np.int32)],1)
    return m>0
TRENCH=[(266,1160),(644,1160),(644,1366),(266,1366)]
UNDER=[(266,1062),(644,1062),(644,1170),(266,1170)]
def field(free):
    """Signed distance to the walls (positive inside the free space) and its gradient."""
    d=edt(free)-edt(~free); d=cv2.GaussianBlur(d,(0,0),1.2); gy,gx=np.gradient(d); n=np.maximum(np.hypot(gx,gy),1e-6)
    return d.astype(np.float32),(gx/n).astype(np.float32),(gy/n).astype(np.float32)
@njit(cache=True)
def grid(p,n,alive,cs,gw,gh,head,nxt):
    head[:]=-1
    for i in range(n):
        if not alive[i]: continue
        c=min(max(int(p[i,1]/cs),0),gh-1)*gw+min(max(int(p[i,0]/cs),0),gw-1); nxt[i]=head[c]; head[c]=i
@njit(cache=True,parallel=True)
def neigh(p,n,alive,h,cs,gw,gh,head,nxt,nb,nc):
    for i in prange(n):
        k=0
        if alive[i]:
            cx=int(p[i,0]/cs); cy=int(p[i,1]/cs)
            for yy in range(max(cy-1,0),min(cy+2,gh)):
                for xx in range(max(cx-1,0),min(cx+2,gw)):
                    j=head[yy*gw+xx]
                    while j>=0:
                        if j!=i and k<nb.shape[1]:
                            dx=p[i,0]-p[j,0]; dy=p[i,1]-p[j,1]
                            if dx*dx+dy*dy<h*h: nb[i,k]=j; k+=1
                        j=nxt[j]
        nc[i]=k
@njit(cache=True,parallel=True)
def lambdas(p,n,alive,h,nb,nc,rho0,size,lam):
    for i in prange(n):
        if not alive[i]: continue
        r=1.; gx=0.; gy=0.; s=0.
        for k in range(nc[i]):
            j=nb[i,k]; dx=p[i,0]-p[j,0]; dy=p[i,1]-p[j,1]; d=np.sqrt(dx*dx+dy*dy)+1e-6; q=1-d/h
            if q<=0: continue
            r+=q*q; g=-2*q/h; ux=dx/d*g; uy=dy/d*g; gx+=ux; gy+=uy; s+=ux*ux+uy*uy
        tgt=rho0*size[i]; C=r/tgt-1.
        if C<0: C*=.06          # a little cohesion keeps ropes and droplets together
        lam[i]=-C/((s+gx*gx+gy*gy)/(tgt*tgt)+.0009)
@njit(cache=True,parallel=True)
def move(p,n,alive,h,nb,nc,rho0,size,lam,dp):
    for i in prange(n):
        ax=0.; ay=0.
        if alive[i]:
            for k in range(nc[i]):
                j=nb[i,k]; dx=p[i,0]-p[j,0]; dy=p[i,1]-p[j,1]; d=np.sqrt(dx*dx+dy*dy)+1e-6; q=1-d/h
                if q<=0: continue
                g=-2*q/h; c=(lam[i]+lam[j]-.00002*(q/.7)**4)*g/rho0/(.5*(size[i]+size[j])); ax+=c*dx/d; ay+=c*dy/d
        m=np.sqrt(ax*ax+ay*ay); lim=h*.25
        if m>lim: ax*=lim/m; ay*=lim/m
        dp[i,0]=ax; dp[i,1]=ay
    for i in prange(n):
        p[i,0]+=dp[i,0]; p[i,1]+=dp[i,1]
@njit(cache=True)
def walls(p,q,n,alive,D,GX,GY,rad,rod):
    hh,ww=D.shape
    for i in range(n):
        if not alive[i]: continue
        for it in range(2):
            x=min(max(int(p[i,0]),0),ww-1); y=min(max(int(p[i,1]),0),hh-1); d=D[y,x]
            if d<rad: p[i,0]+=GX[y,x]*(rad-d); p[i,1]+=GY[y,x]*(rad-d)
        if rod[0]<p[i,0]<rod[1] and rod[2]-rad<p[i,1]<rod[2]+18:
            p[i,1]=rod[2]-rad if q[i,1]<rod[2]+4 else rod[2]+18+rad
@njit(cache=True,parallel=True)
def xsph(v,p,n,alive,h,nb,nc,visc,out):
    for i in prange(n):
        ax=0.; ay=0.; s=0.
        if alive[i]:
            for k in range(nc[i]):
                j=nb[i,k]; dx=p[i,0]-p[j,0]; dy=p[i,1]-p[j,1]; q=1-np.sqrt(dx*dx+dy*dy)/h
                if q<=0: continue
                ax+=(v[j,0]-v[i,0])*q; ay+=(v[j,1]-v[i,1])*q; s+=q
        if s>0: ax/=s; ay/=s
        out[i,0]=v[i,0]+visc*ax; out[i,1]=v[i,1]+visc*ay
@njit(cache=True)
def splat(p,v,f,n,alive,size,x0,y0,gw,gh,sc,sig,O):
    R=int(3*sig/sc)+1
    for i in range(n):
        if alive[i]<=0: continue
        cx=(p[i,0]-x0)/sc-.5; cy=(p[i,1]-y0)/sc-.5; s=sig/sc*np.sqrt(1/size[i])
        for y in range(max(int(cy)-R,0),min(int(cy)+R+2,gh)):
            for x in range(max(int(cx)-R,0),min(int(cx)+R+2,gw)):
                w=np.exp(-((x-cx)**2+(y-cy)**2)/(2*s*s))*alive[i]
                O[y,x,0]+=w; O[y,x,1]+=w*v[i,0]; O[y,x,2]+=w*v[i,1]; O[y,x,3]+=w*f[i]
def run(name,seed_poly,free,region,rod,secs,g,visc,space=4.4,grow=0.,sink=None,settle=.35,drag=0.,up=1e9,kill=None,rng=np.random.default_rng(3),out_x=None,crops=None):
    """out_x: drops beyond this x have left the board. crops: {name: region} cuts the sheet into parts."""
    h=space*2.5; m=filled(seed_poly)&free; D,GX,GY=field(free)
    pts=[]; y=0; r=0
    ys=np.arange(min(q[1] for q in seed_poly),max(q[1] for q in seed_poly),space*.87)
    for r,y in enumerate(ys):
        for x in np.arange(0,W,space):
            X=x+(r%2)*space/2
            if 0<=int(X)<W and m[int(y),int(X)] and D[int(y),int(X)]>space*.45: pts.append((X,y))
    p=np.array(pts)+rng.normal(size=(len(pts),2))*.15; n=len(p); print(name,'particles',n)
    v=np.zeros_like(p); alive=np.ones(n); size=np.ones(n); foam=np.zeros(n); life=rng.uniform(.03,1.,n); touch=np.zeros(n)
    cs=h; gw,gh=int(W/cs)+2,int(H/cs)+2; head=np.zeros(gw*gh,np.int64); nxt=np.zeros(n,np.int64); nb=np.zeros((n,48),np.int64); nc=np.zeros(n,np.int64); lam=np.zeros(n); dp=np.zeros((n,2)); out=np.zeros((n,2))
    r0=0.
    for a in range(-4,5):
        for b in range(-4,5):
            d=np.hypot((a+(b%2)*.5)*space,b*.87*space); r0+=max(0,1-d/h)**2 if d>0 else 1.
    x0,y0,rw,rh=region; fw,fh=rw//SCALE,rh//SCALE; sub=8; dt=1/(FPS*sub); T=-settle; frames=[]; steam=[]
    rl,rr,ry,out_dir,t_open=rod
    norm=None
    while len(frames)<int(secs*FPS):
        if T>=-1e-9:
            O=np.zeros((fh,fw,4)); splat(p,v,foam,n,alive,size,x0,y0,fw,fh,SCALE,space*.95,O); 
            if norm is None: norm=np.percentile(O[...,0][O[...,0]>O[...,0].max()*.4],50)
            w=np.maximum(O[...,0],1e-6); fr=np.zeros((fh,fw,4)); fr[...,0]=np.clip(O[...,0]/norm,0,1.)
            for c in (1,2): fr[...,c]=np.clip(O[...,c]/w/VMAX*.5+.5,0,1)
            fr[...,3]=np.clip(O[...,3]/w,0,1); frames.append(fr); steam.append(float((alive<1).sum()))
        for s in range(sub):
            a=np.clip(T/t_open,0,1); a=a*a*(3-2*a) if T>0 else 0.
            if a>=1: rodbox=np.array([1e6,1e6,ry,0.])
            elif out_dir<0: rodbox=np.array([rl-50.,rr-(rr-rl+20)*a,ry,0.])
            else: rodbox=np.array([rl+(rr-rl+20)*a,rr+50.,ry,0.])
            v[:,1]+=g*dt; v*=(1-drag*dt)*(1-np.clip(D[np.clip(p[:,1],0,H-1).astype(int),np.clip(p[:,0],0,W-1).astype(int)]<space*1.4,0,1)*drag*7*dt)[:,None]; q=p.copy(); p=p+v*dt
            walls(p,q,n,alive,D,GX,GY,space*.45,rodbox)
            grid(p,n,alive,cs,gw,gh,head,nxt); neigh(p,n,alive,h,cs,gw,gh,head,nxt,nb,nc)
            for it in range(4):
                lambdas(p,n,alive,h,nb,nc,r0,size,lam); move(p,n,alive,h,nb,nc,r0,size,lam,dp); walls(p,q,n,alive,D,GX,GY,space*.45,rodbox)
            nv=(p-q)/dt; sp=np.maximum(np.linalg.norm(nv,axis=1,keepdims=True),1e-6); nv*=np.minimum(1,VMAX/sp); nv[:,1]=np.maximum(nv[:,1],-up)
            hit=np.linalg.norm(nv-v,axis=1)/900.; foam=np.maximum(foam*(1-1.6*dt),np.clip(hit-.12,0,1)); v=nv
            xsph(v,p,n,alive,h,nb,nc,visc,out); v=out.copy()
            if grow: size=np.where(p[:,1]>1150,np.maximum(size-dt*grow*(T>1.25),1/2.2),size)
            if kill:
                ky,rate,keep=kill; on=(p[:,1]>ky-26)&(alive>0); touch+=on*dt*rate*np.where((p[:,0]<272)|(p[:,0]>638),5.,1.); dead=touch>life
                if keep: dead&=(np.arange(n)*0.61803%1.)>keep
                alive=np.where(dead,np.maximum(alive-dt*9,0),alive)
            if out_x: alive=np.where(p[:,0]>out_x,0.,alive)
            T+=dt
    if crops:
        F=np.array(frames)
        for part,(cx,cy,cw,ch) in crops.items(): sheet(part,F[:,(cy-y0)//SCALE:(cy-y0+ch)//SCALE,(cx-x0)//SCALE:(cx-x0+cw)//SCALE])
        return
    sheet(name,np.array(frames)); print(name,'alive',float(alive.sum())/n)
def sheet(name,F):
    fh,fw=F.shape[1:3]; A=np.round(F*255).astype(np.uint8)
    # neighbouring empty pixels inherit velocity so blending never pulls towards zero
    cols=min(18,2048//fw); rows=(len(A)+cols-1)//cols; at=np.zeros((rows*fh,cols*fw,4),np.uint8); at[...,1:3]=128
    for k,f in enumerate(A): r,c=divmod(k,cols); at[r*fh:(r+1)*fh,c*fw:(c+1)*fw]=f
    cv2.imwrite(f'bake/{name}.png',at[...,[2,1,0,3]])
    print(name,'frames',len(A),'cell',fw,fh,'cols',cols,'atlas',at.shape)
LAVA=[(286,770),(330,758),(380,748),(430,755),(520,762),(600,765),(656,772),(640,857),(300,857)]
WATER=[(226,440),(290,434),(380,436),(460,428),(540,436),(620,417),(716,434),(700,602),(226,602)]
if __name__=='__main__':
    which=sys.argv[1]; fun=filled(FUNNEL)
    if which=='lava':
        free=fun|filled(TRENCH,UNDER); run('lava_drop',LAVA,free,(240,640,440,736),(300,626,856,-1,.17),3.2,1700,.45,space=3.9,grow=.40,drag=1.5,up=330)
    if which=='water':
        free=fun|filled(UNDER,GAL_L,GAL_R); free[1182:]=False; run('water_drop',WATER,free,(212,400,512,800),(236,712,602,1,.17),2.4,2300,.012,space=5.,up=520,kill=(1180,3.6,0))
    if which=='plug':
        free=fun.copy(); free[764:]=False; run('water_plug',WATER,free,(212,400,512,376),(236,712,602,1,.17),3.2,2300,.02,space=5.,drag=.55,kill=(764,1.3,.42))
