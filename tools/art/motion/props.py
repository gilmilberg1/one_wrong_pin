"""Bridge, wedged plug, steam, stone light map, coins, mouths and HUD icons for the playable board."""
from common import *; from pm import inpaint
im=lambda k: cv2.imread(f'{ROOT}/references/{k}.png').astype(np.float64)
rng=np.random.default_rng(5)
def fbm(h,w,s,seed,octv=4):
    r=np.random.default_rng(seed); o=np.zeros((h,w))
    for k in range(octv): n=cv2.GaussianBlur(r.normal(size=(h,w)),(0,0),max(s/2**k,.6)); o+=n/n.std()/2**k
    return o/o.std()
# ---------------- cooled lava: boulders of level 15, relit from above
def rocks(w,h,seed,flip=False):
    s=im(15)[262:364,318:618].copy(); m=np.ones(s.shape[:2],bool)
    # drop the keystone tip and the arch corners, refill them with rock
    g=(s[...,1]>s[...,2]*1.08)&(s[...,1]>s[...,0]*1.05)&(s[...,1]>45); g=cv2.dilate(g.astype(np.uint8),np.ones((5,5)))>0
    lum=s.mean(2); s=np.where(g[...,None],inpaint(s,g,~g,levels=4),s)
    if flip: s=s[:,::-1]
    s=cv2.resize(s,(w,h),interpolation=cv2.INTER_CUBIC); l=s@np.array([.11,.59,.30])
    col=np.array([.92,.93,1.06]); return np.clip(l[...,None]*col*1.55+3,0,255)*.75+s*.25*1.5
def finish(rgb,a,name,top):
    h,w=a.shape; l=rgb@np.array([.11,.59,.30]); loc=cv2.GaussianBlur(l,(0,0),7)
    crease=np.clip((loc*.80-l)/np.maximum(loc,8)*2.6,0,1); y,x=np.mgrid[0:h,0:w]
    n=fbm(h,w,26,77); veins=np.exp(-np.abs(fbm(h,w,20,31,3))*9)*.8
    e=np.clip(crease*1.0+veins*np.clip(.9-crease,0,1),0,1); e=cv2.GaussianBlur(e,(0,0),.8)
    save(f'art_out/{name}.png',rgb,a); cv2.imwrite(f'art_out/{name}_heat.png',np.round(np.dstack([np.clip(.5+n*.16,0,1),e,np.clip(cv2.GaussianBlur(e,(0,0),6)*1.6,0,1)])[...,::-1]*255).astype(np.uint8))
def bridge():
    w,h=388,208; t=rocks(w,124,1); b=rocks(w,130,2,True)*.62; r=np.zeros((h,w,3)); r[:124]=t
    u=np.clip((np.arange(h)-86.)/34.,0,1)[:,None]; q=np.zeros((h,w,3)); q[h-130:]=b; q[:h-130]=b[:1]; r=r*(1-u[...,None])+q*u[...,None]
    # walkable crust: an uneven lit rim that sits level with both ledges
    y,x=np.mgrid[0:h,0:w]; edge=9+cv2.GaussianBlur(rng.normal(size=(1,w)),(0,0),9)[0]*9+3*np.sin(np.arange(w)/31.); edge[:26]=edge[:26]*np.linspace(0,1,26)+9*np.linspace(1,0,26); edge[-26:]=edge[-26:]*np.linspace(1,0,26)+9*np.linspace(0,1,26)
    a=np.clip(y-edge[None]+.5,0,1); d=y-edge[None]; tex=rocks(w,h,3); band=np.exp(-((d-7)/6.)**2)
    r=r*(1+.55*band[...,None])+band[...,None]*np.array([30,26,26.]); r*=(1-.6*np.exp(-np.clip(d,0,99)/1.3))[...,None]
    r*=np.clip(1.08-.42*(y/h),0,2)[...,None]; finish(r,a,'bridge',edge)
def plug():
    L=load('art/level_13/lava.png'); h,w=L.shape[:2]; a=L[...,3]/255.; r=np.vstack([rocks(w,h,4)]); y,x=np.mgrid[0:h,0:w]
    top=np.array([np.argmax(a[:,k]>.5) if (a[:,k]>.5).any() else 30 for k in range(w)]); d=y-top[None]; r*=(1+.6*np.exp(-((d-6)/6.)**2))[...,None]; r*=np.clip(1.1-.4*(y/h),0,2)[...,None]; finish(r,a,'plug',top)
# ---------------- steam puffs, lit from above, four shapes in one strip
def steam():
    out=[]; n=128
    for k in range(4):
        r=np.random.default_rng(40+k); y,x=np.mgrid[0:n,0:n].astype(float); z=np.zeros((n,n)); wx=fbm(n,n,14,50+k)*5; wy=fbm(n,n,14,60+k)*5
        for i in range(26):
            an=r.uniform(0,2*np.pi); d=r.uniform(0,1)**.7*31; cx=64+np.cos(an)*d; cy=66+np.sin(an)*d*.86; R=r.uniform(11,25)*(1-.25*d/31)
            q=R*R-(x+wx-cx)**2-(y+wy-cy)**2; z=np.maximum(z,np.sqrt(np.maximum(q,0))+r.uniform(0,5)*(q>0))
        z=cv2.GaussianBlur(z,(0,0),3.2); gy,gx=np.gradient(cv2.GaussianBlur(z,(0,0),3.0)); nz=1/np.sqrt(gx*gx+gy*gy+1); light=np.clip((gy*.75+gx*-.25)*nz*.9+nz*.55,0,1)
        a=np.clip(cv2.GaussianBlur(z,(0,0),5.5)/19.,0,1)**1.35; ed=np.clip((60-np.hypot(x-64,y-64))/16,0,1); a*=ed*ed*(3-2*ed)
        c=150+105*np.clip(light*1.15,0,1); out.append(np.dstack([c*1.0,c*.985,c*.955,a*255*.92]))
    o=np.hstack(out); cv2.imwrite('art_out/steam.png',np.round(np.clip(o,0,255)).astype(np.uint8))
# ---------------- where painted fire light touches the stone (R funnel, G trench)
def lightmap():
    M=load('art/level_13/masonry.png'); a=M[...,3]/255.; r=M[...,:3]; h,w=a.shape; y,x=np.mgrid[0:h,0:w]; Y=y+170
    warm=np.clip((r[...,2]-r[...,0]*1.0-18)/90.,0,1)*np.clip((r[...,2]/np.maximum(r[...,1],1)-1.12)/.5,0,1)
    f=np.clip(1-np.abs(Y-790)/250.,0,1)*np.clip((330-np.abs(x-470))/90.,0,1); f=np.clip(f*1.7,0,1)
    dist=np.minimum(np.abs(x-272),np.abs(x-636)); t=np.clip(1.9-dist/30.,0,1)*np.clip((Y-1000)/60.,0,1); t=np.maximum(t,np.clip((Y-1300)/70.,0,1)*np.clip((215-np.abs(x-456))/20,0,1))
    lo=np.dstack([f,t,np.zeros_like(f)]); lo=cv2.resize(cv2.GaussianBlur(lo,(0,0),6),(w//4,h//4),interpolation=cv2.INTER_AREA); cv2.imwrite('art_out/light_map.png',np.round(np.clip(lo[...,::-1],0,1)*255).astype(np.uint8))
# ---------------- mouths drawn to match the painted beard, at 4x and scaled down
def mouths():
    S=4; w,h=64,48; ox,oy=166,124
    def canvas(): return np.zeros((h*S,w*S,3)),np.zeros((h*S,w*S))
    def shape(pts): return poly(h*S,w*S,[((x-ox)*S,(y-oy)*S) for x,y in pts],2.2,True)
    def out(c,a,n): 
        pre=cv2.resize(c*a[...,None],(w,h),interpolation=cv2.INTER_AREA); al=cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA); save(f'rig/miner_mouth_{n}.png',pre/np.maximum(al,1e-3)[...,None],al)
    skin=np.array([92,132,236.]); lip=np.array([60,92,205.]); dark=np.array([12,10,58.]); teeth=np.array([214,232,244.]); tongue=np.array([62,58,196.])
    gy=np.linspace(1.08,.82,h*S)[:,None,None]
    def paint(lips,inner,tt,tg,n):
        c,a=canvas(); m=shape(lips); c=over(c,skin*gy,(m>0)*1.); a=np.maximum(a,m)
        if inner is not None:
            i=shape(inner); c=over(c,dark,i); 
            if tg: c=over(c,tongue*gy,shape(tg)*i)
            if tt: c=over(c,teeth*gy,shape(tt)*i)
        out(c,a,n)
    paint([(176,141),(186,140),(198,135),(210,130),(217,127),(216,137),(210,148),(199,156),(188,156),(180,150)],[(179,143),(190,141),(201,137),(212,131),(214,131),(212,138),(207,146),(198,152),(189,152),(183,148)],[(178,142),(190,140),(202,136),(214,129),(213,135),(203,141),(191,146),(182,147)],[(186,152),(192,147),(202,144),(208,144),(204,151),(195,155)],'grin')
    paint([(182,151),(186,145),(196,140),(206,139),(211,143),(207,146),(198,147),(190,151),(186,155)],[(185,150),(189,146),(197,142),(205,141),(208,143),(204,144),(197,145),(190,149)],None,None,'sad')
    paint([(186,146),(190,138),(199,135),(206,139),(206,147),(200,153),(191,154)],[(190,145),(193,140),(199,138),(203,141),(203,146),(198,150),(192,150)],None,None,'oh')
# ---------------- one gold coin, eight steps of a turn, coloured from the painted chest
def coin():
    S=6; n=40; out=[]
    for k in range(8):
        t=np.pi*k/8; c=np.cos(t); W=n*S; y,x=np.mgrid[0:W,0:W].astype(float); X=(x-W/2)/S; Y=(y-W/2)/S; R=15.; sx=max(abs(c),.10); th=3.2*abs(np.sin(t))*np.sign(np.sin(t)*c+1e-9)
        d=np.hypot(X/sx,Y); face=np.clip((R-d)*S*sx+.5,0,1); d2=np.hypot((X-th)/sx,Y); side=np.clip((R-d2)*S*sx+.5,0,1); lo=np.minimum(X,X-th)>-99
        band=np.where((np.abs(Y)<R)&(X*np.sign(th)>0)&(X*np.sign(th)<abs(th)+sx*np.sqrt(np.maximum(R*R-Y*Y,0))),1.,0.)
        a=np.maximum(np.maximum(face,side),band*(abs(th)>.2)); col=np.zeros((W,W,3))+np.array([10,96,176.]); col*=(1+.25*np.sin(Y*3.2))[...,None]
        lit=.62+.38*np.clip((-Y*.7-X/sx*.5)/R+.25,-1,1); rim=np.clip(1-np.abs(d-12.6)/1.6,0,1); inner=np.clip(1-np.abs(d-10.4)/1.,0,1); emb=np.clip(1-np.abs(np.maximum(np.abs(X/sx)*.9,np.abs(Y)*.62)+np.minimum(np.abs(X/sx),np.abs(Y))*.55-5.)/1.1,0,1)
        f=np.array([40,176,246.])*lit[...,None]*1.12; f=f+rim[...,None]*np.array([60,70,30.])*(lit[...,None]*1.6-.4)-inner[...,None]*np.array([20,60,70.])*.8+emb[...,None]*np.array([50,60,24.])
        col=over(col,f,face); q=cv2.resize(col*a[...,None],(n,n),interpolation=cv2.INTER_AREA); al=cv2.resize(a,(n,n),interpolation=cv2.INTER_AREA); out.append(np.dstack([np.clip(q/np.maximum(al,1e-3)[...,None],0,255),al*255]))
    cv2.imwrite('art_out/coin.png',np.round(np.hstack(out)).astype(np.uint8))
# ---------------- round buttons without an icon, plus play and retry icons in the painted ivory
def buttons():
    B=load('art/shared/btn_hint.png'); h,w=B.shape[:2]; y,x=np.mgrid[0:h,0:w]; d=np.hypot(x-w/2+.5,y-h/2+.5); rgb=B[...,:3]
    disc=np.array([np.median(rgb[(d>50)&(d<58)],0)]); k=np.clip((61.5-d)/3.,0,1)[...,None]; f=disc*(1.15-.35*(y/h))[...,None]; blank=rgb*(1-k)+f*k; save('art_out/btn_blank.png',blank,B[...,3]/255.)
    S=8; n=96; iv=lambda g:np.dstack([150+70*g,190+45*g,214+34*g])
    def icon(draw,name):
        m=np.zeros((n*S,n*S),np.uint8); draw(m); m=cv2.GaussianBlur((m>0)*1.,(0,0),S*.5); m=np.clip((m-.5)*6+.5,0,1); yy=np.mgrid[0:n*S,0:n*S][0]/(n*S); hi=np.clip(cv2.GaussianBlur(m,(0,0),S*1.6)-np.roll(cv2.GaussianBlur(m,(0,0),S*1.6),-S*2,0),0,1)*2.2
        c=iv(np.clip(1.05-yy*.75,0,1))+hi[...,None]*60; low=np.clip(cv2.GaussianBlur(m,(0,0),S*1.6)-np.roll(cv2.GaussianBlur(m,(0,0),S*1.6),S*2,0),0,1)*1.6; c=c*(1-low[...,None]*.6)
        sh=np.roll(cv2.GaussianBlur(m,(0,0),S*2.2),S*3,0)*.8; a=np.maximum(m,sh); c=c*m[...,None]
        q=cv2.resize(c,(n,n),interpolation=cv2.INTER_AREA); al=cv2.resize(a,(n,n),interpolation=cv2.INTER_AREA); save(f'art_out/{name}.png',q/np.maximum(al,1e-3)[...,None],al)
    P=lambda pts:np.round(np.array(pts)*S).astype(np.int32)
    def rounded(m,pts,r):
        q=np.zeros_like(m); cv2.fillPoly(q,[P(pts)],1); cv2.polylines(q,[P(pts)],True,1,int(r*2*S),cv2.LINE_8); m|=q
    icon(lambda m:rounded(m,[(38,30),(38,66),(67,48)],3),'icon_play')
    def retry(m):
        cv2.ellipse(m,tuple(P((48,50))),tuple(P((21,21))),0,-38,262,1,int(7*S)); 
        a=np.deg2rad(-90-8); c=np.array([48+21*np.cos(a),50+21*np.sin(a)]); rounded(m,[(c[0]-1,c[1]-11),(c[0]-1,c[1]+11),(c[0]+15,c[1]-1)],1.5)
    icon(retry,'icon_retry')
def bubble():
    S=4; n=80; y,x=np.mgrid[0:n*S,0:n*S].astype(float); X=(x/S-n/2)/30.; Y=(y/S-n/2)/30.; r=np.hypot(X,Y); a=np.clip((1-r)*30*S/S*1.,0,1)
    F=cv2.imread('art_out/lava_flow.png').astype(np.float64); z=np.sqrt(np.maximum(1-r*r,0)); u=((X/(z+.6))*70+90)%255; v=((Y/(z+.6))*70+60)%255
    c=cv2.remap(F.astype(np.float32),u.astype(np.float32),v.astype(np.float32),cv2.INTER_LINEAR).astype(float); c=c*(.55+.55*z)[...,None]+np.array([20,110,235.])*(np.clip(1-z,0,1)**2)[...,None]*.9
    hi=np.exp(-((X+.35)**2+(Y+.42)**2)/.035); c+=hi[...,None]*np.array([150,215,255.])*.8; glow=np.clip(1.3-r,0,.3)/.3*.35; al=np.maximum(a,glow*(r>=1)); c=np.where((r>1)[...,None],np.array([20,90,235.]),c)
    q=cv2.resize(np.clip(c,0,255)*al[...,None],(n,n),interpolation=cv2.INTER_AREA); al=cv2.resize(al,(n,n),interpolation=cv2.INTER_AREA); save('art_out/lava_bubble.png',q/np.maximum(al,1e-3)[...,None],al)
# ---------------- launcher icon: the miner inside a pin ring
def icon():
    n=432; y,x=np.mgrid[0:n,0:n].astype(float); C=load('art/shared/cave.png')[...,:3]; bg=cv2.resize(C[250:520,560:830],(n,n),interpolation=cv2.INTER_CUBIC); bg=cv2.GaussianBlur(bg,(0,0),3)*1.15*np.clip(1.25-np.hypot(x-n/2,y-n/2)/(n*.75),.35,1.2)[...,None]
    M=load('art/shared/miner.png')[:232]; k=1.02; m=cv2.resize(M,None,fx=k,fy=k,interpolation=cv2.INTER_CUBIC); h,w=m.shape[:2]; F=np.zeros((n,n,3)); A=np.zeros((n,n)); ox,oy=int(n/2-150*k),int(n/2-118*k); r=np.hypot(x-n/2,y-n/2)
    disc=np.clip(118-r,0,1); F=over(F,np.array([92,52,16.])*np.clip(1.5-r/130,.3,1.5)[...,None],disc); A=np.maximum(A,disc)
    a=np.zeros((n,n)); c=np.zeros((n,n,3)); a[oy:oy+h,ox:ox+w]=np.clip(m[...,3],0,255)/255.; c[oy:oy+h,ox:ox+w]=m[...,:3]; top=np.clip((n/2-20-y)/14.,0,1); a*=np.maximum(np.clip(116-r,0,1),top*(r<150)); 
    P=load('art/shared/pin_gate.png')[:119,:119]; P[60:]=P[:59][::-1]; s=2.52; q=cv2.resize(P,None,fx=s,fy=s,interpolation=cv2.INTER_CUBIC); z=int(n/2-59.1*s); ra=np.zeros((n,n)); rc=np.zeros((n,n,3)); hh=min(q.shape[0],n-z); ra[z:z+hh,z:z+hh]=np.clip(q[:hh,:hh,3],0,255)/255.; rc[z:z+hh,z:z+hh]=q[:hh,:hh,:3]; ra*=(r<50.8*s)*(r>33*s)
    F=over(F,rc,ra); A=np.maximum(A,ra); F=over(F,c,a); A=np.maximum(A,a)
    save('art_out/icon_front.png',F,A); save('art_out/icon_back.png',bg,np.ones((n,n))); full=over(bg,F,A)[66:366,66:366]; rr=np.clip(148-np.hypot(*(np.mgrid[0:300,0:300]-149.5)),0,1); f=cv2.resize(np.dstack([np.clip(full,0,255),rr*255]),(192,192),interpolation=cv2.INTER_AREA); cv2.imwrite('art_out/icon.png',np.round(f).astype(np.uint8))
if __name__=='__main__':
    bridge(); plug(); steam(); lightmap(); mouths(); coin(); buttons(); bubble(); icon()
