import cv2,numpy as np
from polys import *; from pm import inpaint
from pymatting import estimate_alpha_cf, estimate_foreground_ml
import os; R=os.environ['ONE_WRONG_PIN_REFS']; O='out/'
import os; os.makedirs(O,exist_ok=True)
g=lambda k:cv2.imread(R+('12-style' if k==12 else str(k))+'.png').astype(np.float64)
im=g(13); wall_=np.load('wall.npy'); bgv=cv2.imread('bg_raw.png').astype(np.float64); votes=cv2.imread('bg_votes.png',0)/50
def save(n,c,a=None):
    c=np.clip(c,0,255)
    if a is not None: c=np.dstack([c,np.clip(a,0,1)*255])
    cv2.imwrite(O+n+'.png',np.round(c).astype(np.uint8)); print(n,c.shape[1],c.shape[0])
def poly(ps,w=W,h=H,blur=.6): 
    m=np.zeros((h,w),np.uint8)
    for p in ps: cv2.fillPoly(m,[np.round(np.array(p)*16).astype(np.int32)],255,cv2.LINE_AA,4)
    m=m/255.; return cv2.GaussianBlur(m,(0,0),blur) if blur else m
def spline(p,n=12):
    from scipy.interpolate import PchipInterpolator as P
    p=np.array(p,float); x=np.linspace(p[0,0],p[-1,0],n*len(p)); return list(zip(x,P(p[:,0],p[:,1])(x)))

# ---------------- masonry
def masonry():
    hole=np.zeros((H,W),np.uint8)
    for q in ((223,591,250,642),(240,602,722,635),(707,590,732,642),(722,576,765,656),(755,596,790,628),(338,855,606,889),(290,838,348,904),(596,850,627,896),(268,850,300,886)): cv2.rectangle(hole,q[:2],q[2:],1,-1)
    cv2.circle(hole,(830,611),64,1,-1); cv2.circle(hole,(234,869),56,1,-1)
    # glowing mushrooms belong to the foreground rocks
    cv2.fillPoly(hole,[np.array([(854,1436),(852,1384),(880,1366),(905,1372),(918,1356),(941,1352),(941,1436)],np.int32)],1)
    sol=mask([OUTER],[FUNNEL,GAL_L,GAL_R],0); hole=(hole>0); src=(sol>.99)&~hole
    res=im.copy(); t=hole&(sol>0)
    t[1300:]=hole[1300:]; s=slice(1240,1440); r=inpaint(im[s],t[s],src[s]&(np.arange(W)[None]>690)); res[s]=np.where(t[s][...,None],r,res[s])
    s=slice(560,930); r=inpaint(im[s],t[s],src[s]); res[s]=np.where(t[s][...,None],r,res[s])
    # the wall is built symmetrically: take the hidden right block from the left one
    m=np.zeros((H,W),np.float64); m[640:658,722:775]=1; m=cv2.GaussianBlur(m,(0,0),3)*(hole*1.); m=cv2.GaussianBlur(m,(0,0),1)[...,None]
    fl=np.zeros_like(im); X=938-np.arange(W); ok=(X>=0)&(X<W); fl[:,ok]=im[:,X[ok]]; res=res*(1-m)+fl*m
    # paving under the miner, gate foot and chest: the paved strip of level 14, scaled to this ledge
    pav=g(14)[1300:1339]; pav=np.hstack([pav[:,246:372],pav[:,500:594]]); pav=np.hstack([pav,pav[:,::-1]])
    pav=cv2.resize(pav,None,fx=.52,fy=.46,interpolation=cv2.INTER_AREA)
    for (x0,x1,yt) in ((77,262,1157),(640,853,1155)):
        n=x1-x0; p=np.tile(pav,(1,n//pav.shape[1]+1,1))[:,:n]; h=p.shape[0]
        d=im[yt+2:yt+14,216:262].reshape(-1,3).mean(0); 
        a=np.ones((h,n)); a[-5:]*=np.linspace(1,0,5)[:,None]; a[:3]*=np.linspace(.4,1,3)[:,None]; a[:,:8]*=np.linspace(0,1,8); a[:,-14:]*=np.linspace(1,0,14)
        p=p*np.linspace(.55,1.0,h)[:,None,None]
        res[yt:yt+h,x0:x1]=res[yt:yt+h,x0:x1]*(1-a[...,None])+p*a[...,None]
    # soft matte on the outside contour, hard-edged openings, shaft ribs fade into the wall
    z=(mask([OUTER],(),0)>.5).astype(np.uint8); e=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(7,7))
    tri=np.full((H,W),.5); tri[cv2.erode(z,e)>0]=1; tri[cv2.dilate(z,e)==0]=0
    rr=res.copy(); ring=np.zeros((H,W),np.uint8); cv2.circle(ring,(830,611),66,1,-1)
    al=np.zeros((H,W)); 
    for (y0,y1,x0,x1) in ((160,880,0,430),(160,880,520,941),(170,240,400,560)):
        I=rr[y0:y1,x0:x1,::-1]/255; tt=tri[y0:y1,x0:x1].copy(); al[y0:y1,x0:x1]=np.maximum(al[y0:y1,x0:x1],estimate_alpha_cf(np.clip(I,0,1)**.6,tt))
    base=mask([OUTER],(),.8); al=np.where((ring>0)|(tri!=.5),base,al); al[636:770,:300]=base[636:770,:300]; al[880:]=base[880:]; al=np.clip((al-.05)/.9,0,1); al=np.where(z*1.+cv2.dilate(z,e)>0,al,0)
    op=mask([FUNNEL,GAL_L,GAL_R],(),.55); al*=1-op
    yy=np.arange(H)[:,None]; xx=np.arange(W)[None]
    rib=(xx>300)&(xx<630)&(yy>930)&(yy<1200); al=np.where(rib,al*np.clip((1150-yy)/110,0,1),al)
    al=np.where((yy>=1130)&(xx>276)&(xx<630)&(yy<1200),0,al)
    # base rocks dissolve into the lake
    al*=np.clip((1441-yy)/10,0,1)
    F=estimate_foreground_ml(np.clip(res/255,0,1),al)*255; F=np.where((al>.98)[...,None],res,F)
    save('masonry',F[170:1445],al[170:1445]); np.save('mas_a.npy',al)
    save('chamber_wall',wall_[270:1440],np.clip(cv2.GaussianBlur((cv2.dilate((mask([FUNNEL,GAL_L,GAL_R],(),0)>0).astype(np.uint8),np.ones((9,9)))|poly([[(262,1130),(655,1130),(655,1425),(262,1425)],[(262,866),(655,866),(655,1200),(262,1200)]],blur=0).astype(np.uint8)).clip(0,1).astype(np.float64),(0,0),.6),0,1)[270:1440])
# ---------------- fluids
def fluids():
    x0,y0,x1,y1=212,400,722,628
    crest=spline([(212,447),(236,440),(262,434),(290,432),(312,437),(345,442),(380,436),(410,426),(435,423),(460,425),(485,433),(515,439),(540,436),(570,428),(600,419),(625,415),(650,416),(675,421),(692,427),(722,436)])
    a=poly([crest+[(722,640),(212,640)]],blur=.7)
    vis=(cv2.erode((mask([FUNNEL],(),0)>.99).astype(np.uint8),np.ones((5,5)))>0); yy=np.arange(H)[:,None]; vis=vis&(yy<602)&(a>.9); vis[585:,:256]=False; vis[585:,684:]=False
    h=(~vis)[y0:y1,x0:x1]; r=inpaint(im[y0:y1,x0:x1],h&(a[y0:y1,x0:x1]>0),vis[y0:y1,x0:x1],levels=4)
    # above crest is wall, do not bleed it
    save('water',r,a[y0:y1,x0:x1])
    x0,y0,x1,y1=286,736,656,882
    top=[(286,773),(302,770),(318,766),(325,762),(334,756),(346,749),(362,747),(378,744),(394,745),(412,748),(428,754),(440,760),(452,764),(470,763),(520,762),(556,765),(566,762),(580,763),(594,763),(606,766),(620,769),(640,770),(656,772)]
    a=poly([top+[(656,890),(286,890)]],blur=.8)
    vis=(cv2.erode((mask([FUNNEL],(),0)>.99).astype(np.uint8),np.ones((5,5)))>0)&(yy<857)&(a>.9); vis[828:,:352]=False; vis[838:,596:]=False
    h=(~vis)[y0:y1,x0:x1]; r=inpaint(im[y0:y1,x0:x1],h&(a[y0:y1,x0:x1]>0),vis[y0:y1,x0:x1],levels=4)
    lim=poly([[(x+(-7 if x<469 else 7),y) for x,y in FUNNEL if y<960]],blur=.6); save('lava',r,(a*lim)[y0:y1,x0:x1])
# ---------------- light layers (added on top)
def glows():
    inn=(cv2.erode((mask([FUNNEL,GAL_L,GAL_R],(),0)>.99).astype(np.uint8),np.ones((5,5)))>0)
    med=cv2.medianBlur(im.astype(np.uint8),21).astype(np.float64)
    d=np.clip(med-wall_,0,None)
    yy,xx=np.mgrid[0:H,0:W]
    # haze over the lava
    k=(inn&(yy>640)&(yy<742)).astype(float)
    s=np.clip(im-wall_,0,None); lum=im.max(2)-med.max(2); em=cv2.dilate((lum>14).astype(np.uint8),np.ones((7,7))); s=np.where((em>0)[...,None],d,s)
    row=(s*k[...,None]).sum(1)/np.maximum(k.sum(1),1)[:,None]
    h=np.zeros_like(im); 
    def ext(src,k,sg): return cv2.GaussianBlur(src*k[...,None],(0,0),sg)/np.maximum(cv2.GaussianBlur(k,(0,0),sg),1e-4)[...,None]
    h=np.where((k>0)[...,None],s,ext(s,k,14)); last=h[736:741].mean(0); 
    for y in range(741,800): h[y]=last*(1+(y-741)*.012)
    low=cv2.GaussianBlur(h,(0,0),sigmaX=22,sigmaY=2); u=np.clip((yy-722)/16,0,1)[...,None]; h=h*(1-u)+low*u
    f=np.clip((yy-640)/18,0,1)*np.clip((800-yy)/20,0,1); h=cv2.GaussianBlur(h,(0,0),1)*f[...,None]
    save('glow_lava',h[636:804,250:690])
    # chest rays, taken from the painting without the star glints
    i=im.copy()
    for (x,y,r) in ((711,968,9),(793,985,9),(697,1057,5)):
        q=np.zeros((H,W),np.uint8); cv2.circle(q,(x,y),r,1,-1); i=np.where((q>0)[...,None],med,i)
    ch=poly([[(684,1080),(698,1070),(745,1062),(730,1000),(780,990),(850,1000),(856,1080),(850,1170),(640,1175),(650,1140),(684,1132)]],blur=0)>0
    k=(inn&~ch&(xx>606)&(yy>880)).astype(float); s=np.clip(i-wall_-2,0,None)
    h=np.where((k>0)[...,None],s,ext(s,k,9)); 
    rad=np.hypot((xx-765)/170,(yy-1060)/170); h=h*np.clip((1.02-rad)*2.2,0,1)[...,None]
    save('glow_chest',cv2.GaussianBlur(h,(0,0),.7)[890:1180,600:866])
    r=np.hypot(*np.mgrid[-128:128,-128:128])/128; a=np.clip(1-r,0,1)**2.2
    save('glow_soft',np.full((256,256,3),255.),a)
    # tiny ember: a soft tilted grain
    e=np.zeros((32,32)); cv2.ellipse(e,(16,16),(6,2),-58,0,360,1,-1,cv2.LINE_AA); core=cv2.GaussianBlur(e,(0,0),.8); halo=cv2.GaussianBlur(e,(0,0),3.2); halo/=halo.max()
    save('ember',halo[...,None]*np.array([0,38,150.])+core[...,None]*np.array([30,150,255.]))
# ---------------- cave, lake, rocks
def cave():
    z=(mask([OUTER],(),0)>0).astype(np.uint8); z[178:]|=(poly([[(262,1100),(655,1100),(655,1440),(262,1440)]],blur=0)[178:]>0).astype(np.uint8)
    z=cv2.dilate(z,np.ones((13,13),np.uint8)); ring=np.zeros((H,W),np.uint8); cv2.circle(ring,(830,611),64,1,-1); cv2.circle(ring,(832,611),29,0,-1); cv2.rectangle(ring,(760,570),(797,655),1,-1)
    c=im.copy(); use=((z|ring)>0)&(votes>=3); 
    known=((z|ring)==0)
    # consensus pixels of the other levels, only near the outline where they show cave
    near=cv2.dilate(known.astype(np.uint8),np.ones((41,41)))>0
    other=np.stack([g(k) for k in (12,14,16,17)]); med=np.median(other,0); agree=(np.abs(other-med).max(3)<16).sum(0)>=3
    blueish=(med[...,0]>med[...,2]*1.55)&(med[...,0]>34)&(med[...,1]>med[...,2]*1.15)
    add=near&~known&agree&blueish; add=cv2.erode(cv2.morphologyEx(add.astype(np.uint8),cv2.MORPH_OPEN,np.ones((9,9))),np.ones((3,3)))>0
    hole=~known
    # a small crystal-topped post on the left aqueduct reads as a cross from afar: remove it
    b=(slice(215,330),slice(0,100)); q=np.zeros((115,100),np.uint8); cv2.fillPoly(q,[np.array([(27,38),(58,38),(60,66),(48,72),(47,84),(33,78),(33,60),(27,54)],np.int32)],1); q=q>0; c[b]=np.where(q[...,None],inpaint(c[b],q,known[b]&~q&(c[b].max(2)<150),levels=3),c[b])
    # the header strip and its buttons
    hd=np.zeros((H,W),bool); hd[0:99,118:823]=True; hd[0:108,:125]=True; hd[0:108,816:]=True
    hole|=hd
    hole[1440:]=False
    s=slice(0,1440); sm=cv2.resize(c[s],None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA); hs=cv2.resize(hole[s].astype(np.uint8),None,fx=.5,fy=.5)>0
    # big hidden area: smooth misty fill is enough, nothing ever shows it at full size
    k=(~hs).astype(float); o=None
    for sg in (90,40,18,8):
        d=cv2.GaussianBlur(k,(0,0),sg); n=cv2.GaussianBlur(sm*k[...,None],(0,0),sg)/np.maximum(d,1e-6)[...,None]; t=np.clip(d*2.5,0,1)[...,None]; o=n if o is None else o*(1-t)+n*t
    f=np.where(hs[...,None],o,sm)
    # carry the aqueducts inward by reflection and let them sink into the mist
    hf,wf=f.shape[:2]; X=np.arange(wf); eL,eR=44,424
    for side in (0,1):
        src_x=np.clip(2*eL-X,0,wf-1) if side==0 else np.clip(2*eR-X,0,wf-1)
        d=(X-eL) if side==0 else (eR-X); w=np.where((d>0)&(d<eL if side==0 else d<wf-eR-1),np.clip(1-d/70.,0,1)**1.2,0)
        w=w[None,:,None]*hs[...,None]*np.clip((np.arange(hf)[:,None,None]-120)/40.,0,1); w=cv2.GaussianBlur(np.repeat(w,3,2),(0,0),2); f=f*(1-w)+f[:,src_x]*w
    # daylight shafts continue below the opening
    yy_,xx_=np.mgrid[0:hf,0:wf]; t_=np.arctan2(xx_-306,yy_+60.); sh=np.zeros((hf,wf))
    for c_,w_,k_ in ((-.30,.028,.5),(-.17,.02,.7),(-.08,.03,1.),(.02,.022,.8),(.11,.03,.9),(.2,.02,.5)): sh+=k_*np.exp(-((t_-c_)/w_)**2)
    sh*=np.clip((yy_-78)/20.,0,1)*np.clip((250-yy_)/150.,0,1)*hs; f=f+cv2.GaussianBlur(sh,(0,0),1.5)[...,None]*np.array([34,24,9.])
    r=inpaint(f,hs&(np.arange(hs.shape[0])[:,None]<56),(~hs)&(np.arange(hs.shape[0])[:,None]<330)&(f.max(2)<60),levels=5)
    f[:56]=r[:56]
    F=cv2.resize(f,(W,1440),interpolation=cv2.INTER_CUBIC)
    # rebuild the waterfall that was behind the big ring
    b=(slice(520,710),slice(700,941)); far=np.zeros((H,W),np.uint8); far[:,806:]=1; rh=(ring[b]>0)&(far[b]>0); q=inpaint(np.where(rh[...,None],F[b],c[b]),rh,known[b]&(far[b]>0),levels=4); F[b]=np.where(rh[...,None],q,F[b]); hole[b]&=~rh; c[b]=np.where(rh[...,None],q,c[b])
    hh=cv2.GaussianBlur(cv2.dilate(hole[s].astype(np.uint8),np.ones((3,3))).astype(float),(0,0),1.5)[...,None]
    # rock hanging behind the tower dissolves into mist instead of ending in a cut
    dt=cv2.distanceTransform((~hole[s]).astype(np.uint8),cv2.DIST_L2,5); yr=np.arange(1440)[:,None]; w=np.clip((26-dt)/26.,0,1)**1.5*((yr>120)&(yr<250)); w[:, :100]=0; w[:,845:]=0; w=cv2.GaussianBlur(w,(0,0),3); fog=cv2.resize(o,(W,1440),interpolation=cv2.INTER_CUBIC)
    hh=np.maximum(hh,0); F=F*hh+c[s]*(1-hh); F=F*(1-w[...,None]*.85)+fog*w[...,None]*.85
    rng=np.random.default_rng(4); n=cv2.GaussianBlur(rng.normal(size=(1,W)),(0,0),16)[0]; n=n/np.abs(n).max()*4; n=n-6*np.exp(-((np.arange(W)-612)/110.)**2)
    yy=np.arange(1440)[:,None]; edge=np.clip((yy-(106+n[None]))/16,0,1); edge=edge*edge*(3-2*edge)
    up=np.roll(F,0,0).copy(); rock=np.array([33,20,8.])*(.55+yy[...,None]/190.); rock=rock*(F[:100].mean((0,1))*0+1)
    tex=F[:99]/np.maximum(cv2.GaussianBlur(F[:99],(0,0),12),1); tt=np.ones_like(F); tt[:198]=np.vstack([tex,tex[::-1]]); 
    m_=((np.arange(W)>118)&(np.arange(W)<823))[None,:,None]*1.; m_=cv2.GaussianBlur(np.repeat(m_[...,0],3,0),(0,0),14)[:1,:,None]
    e3=edge[...,None]*m_+(1-m_)*np.clip((yy[...,None]-60)/90,0,1); F=F*e3+rock*tt*(1-e3)
    save('cave',F); np.save('cave.npy',F)
def lake():
    y0=1425; L=im[y0:].copy(); hh=H-y0; yy,xx=np.mgrid[y0:H,0:W]
    hole=((np.hypot(xx-470,yy-1576)<78)|((yy>1562)&(yy<1592)&(xx>262)&(xx<676)))
    # rocks on both sides become their own sprites
    left=poly([[(0,1425),(120,1425),(130,1450),(150,1490),(160,1530),(222,1528),(243,1560),(238,1585),(300,1610),(322,1672),(0,1672)]],blur=0)[y0:]>0
    right=poly([[(941,1360),(900,1378),(860,1390),(862,1448),(790,1436),(735,1448),(690,1480),(664,1535),(690,1548),(738,1560),(620,1625),(575,1672),(941,1672)]],blur=0)[y0:]>0
    top=(yy<1441)&((xx<325)|(xx>598))
    glint=(xx>330)&(xx<610)&(yy<1500)
    src=~(hole|left|right|top|glint)&(yy>1440)
    allh=hole|left|right|top|glint
    
    o=None; k=src.astype(float)
    for sg in (70,30,12):
        d=cv2.GaussianBlur(k,(0,0),sg); n=cv2.GaussianBlur(L*k[...,None],(0,0),sg)/np.maximum(d,1e-6)[...,None]; t=np.clip(d*2.5,0,1)[...,None]; o=n if o is None else o*(1-t)+n*t
    rng=np.random.default_rng(2); rip=cv2.GaussianBlur(rng.normal(size=L.shape[:2]),(0,0),sigmaX=26,sigmaY=1.3); rip=rip/rip.std()
    f=o*(1+.10*rip)[...,None]; a=cv2.GaussianBlur(cv2.erode(src.astype(np.uint8),np.ones((5,5))).astype(float),(0,0),3)[...,None]
    r=L*a+f*(1-a)
    save('lake',r)
    save('lake_glint',np.clip(cv2.GaussianBlur(np.where(glint[...,None],L,0),(0,0),.8)-r-3,0,None)[14:78,320:620]*np.minimum(1,np.minimum(np.linspace(0,8,64),np.linspace(8,0,64)))[:,None,None])
    return left,right
def rocks():
    e=lambda p,b:poly([p],blur=b)
    src=bgv.copy(); 
    y0=1425; bl=np.array([(0,1440),(20,1446),(36,1470),(40,1452),(70,1444),(104,1458),(106,1476),(86,1482),(80,1512),(104,1512),(110,1500),(130,1492),(156,1506),(146,1522),(162,1530),(222,1536),(240,1560),(236,1588),(290,1612),(318,1672),(0,1672)])
    a=e(bl,3.0); src2=np.where((votes>=3)[...,None],bgv,im); save('rocks_left',src2[y0:,:330],a[y0:,:330])
    y1=1370; br=np.array([(941,1376),(925,1376),(908,1404),(906,1386),(884,1384),(862,1398),(864,1412),(884,1416),(884,1436),(862,1456),(862,1470),(845,1468),(832,1452),(792,1440),(740,1450),(690,1488),(670,1536),(700,1548),(738,1562),(622,1628),(582,1672),(941,1672)])
    a=e(br,2.4); save('rocks_right',src2[y1:,570:],a[y1:,570:])
# ---------------- trench floor
def floor():
    f=g(14); x0,x1,y0,y1=240,612,1300,1384; f=f[y0:y1,x0:x1].copy()
    # boots of the level 14 miner stood here: refill from the free paving beside them
    hole=np.zeros(f.shape[:2],bool); hole[:22,112:270]=True; hole[:,358:]=True; hole[:12]=True
    f=inpaint(f,hole,None,levels=4)
    f=np.hstack([f[:,8:356],f[:,8:70][:,::-1]])[:, :400]
    h,w=f.shape[:2]; a=np.ones((h,w)); a[:8]*=np.linspace(0,1,8)[:,None]; a[-4:]*=np.linspace(1,0,4)[:,None]
    save('trench_floor',f,a)
# ---------------- golden pins: one reusable kit, cut from the longest pin
def pins():
    x0,y0,x1,y1=218,544,896,678; I=im[y0:y1,x0:x1]
    sh=np.zeros((H*8//1,1)); a=np.zeros((y1-y0,x1-x0)); S=8
    big=np.zeros(((y1-y0)*S,(x1-x0)*S),np.uint8); q=lambda x,y:(int((x-x0)*S),int((y-y0)*S))
    def gold(I,parts,ring,name):
        """Cut a pin: soft matte on the straight parts, exact circles on the ring."""
        h,w=I.shape[:2]; m=np.zeros((h,w),np.uint8); o=np.zeros((h,w),np.uint8)
        for (a_,b_,c_,d_) in parts: cv2.rectangle(m,(a_+3,b_+3),(c_-3,d_-3),1,-1); cv2.rectangle(o,(a_-4,b_-4),(c_+4,d_+4),1,-1)
        tri=np.full((h,w),.5); tri[m>0]=1; tri[o==0]=0
        al=estimate_alpha_cf(np.clip(I[...,::-1]/255,0,1)**.6,tri); al=np.clip((al-.1)/.8,0,1)*np.clip((I[...,2]-38)/40,0,1)
        cx,cy,r1,r0=ring; yy,xx=np.mgrid[0:h,0:w]; d=np.hypot(xx-cx,yy-cy)
        an=np.clip(r1-d+.5,0,1)*np.clip(d-r0+.5,0,1); al=np.where(d<r0,an,np.maximum(al,an))
        F=estimate_foreground_ml(np.clip(I/255,0,1),al)*255; save(name,F,al)
    def fit(I,cx,cy,lo,hi):
        """Refine ring centre and radii from the gold/dark transition."""
        G=cv2.GaussianBlur(np.clip(I[...,2]-I[...,0],0,255),(0,0),.8); best=None
        for r0,r1,sg in ((lo-6,lo+7,1),(hi-7,hi+7,-1)):
            P=[]
            for t in np.linspace(0,2*np.pi,240,endpoint=False):
                rs=np.arange(r0,r1,.25); v=cv2.remap(G.astype(np.float32),(cx+rs*np.cos(t)).astype(np.float32)[None],(cy+rs*np.sin(t)).astype(np.float32)[None],cv2.INTER_LINEAR)[0]
                q=np.argmax(np.gradient(v)*sg); P.append((cx+rs[q]*np.cos(t),cy+rs[q]*np.sin(t)))
            P=np.array(P); k=np.ones(len(P),bool)
            for _ in range(5):
                A=np.c_[2*P[k],np.ones(k.sum())]; c=np.linalg.lstsq(A,(P[k]**2).sum(1),rcond=None)[0]; r=np.sqrt(c[2]+c[0]**2+c[1]**2); e=np.abs(np.hypot(P[:,0]-c[0],P[:,1]-c[1])-r); k=e<max(1.0,np.percentile(e,60))
            best=(best or [])+[c[0],c[1],r]
        print('ring',[round(float(v),1) for v in best]); return ((best[0]+best[3])/2,(best[1]+best[4])/2,best[5]-.3,best[2]+.3)
    cx,cy=832-x0,611-y0
    gold(I,[(a-x0,b-y0,c-x0,d-y0) for a,b,c,d in ((227,595,245,638),(242,605,716,632),(711,594,729,638),(726,580,761,652),(757,600,790,623))],fit(I,cx,cy,41,57),'pin_long')
    X0,Y0,X1,Y1=410,858,530,1340; J=g(12)[Y0:Y1,X0:X1]; 
    gold(J,[(a-X0,b-Y0,c-X0,d-Y0) for a,b,c,d in ((448,964,492,985),(456,983,484,1300),(442,1294,496,1322),(435,1318,502,1331))],(59.1,59.1,50.0,34.6),'pin_gate')
def mist():
    rng=np.random.default_rng(9); h,w=96,512; n=np.zeros((h,w))
    for sx,sy,k in ((60,14,1),(28,8,.6),(12,4,.25)):
        q=np.tile(rng.normal(size=(h,w)),(1,3)); q=cv2.GaussianBlur(q,(0,0),sigmaX=sx,sigmaY=sy)[:,w:2*w]; n+=k*q/q.std()
    n=np.clip((n-n.min())/(n.max()-n.min())*1.5-.35,0,1); y=np.arange(h)[:,None]/h
    save('mist',np.full((h,w,3),255.),n*np.clip(y*2.2,0,1)*np.clip((1-y)*3,0,1))
def hud():
    b=bgv
    for n,cx,cy,r,src in (('btn_pause',71,57,48,im),('btn_restart',870,57,48,im),('btn_hint',470,1576,71,im)):
        c=src[cy-r-4:cy+r+4,cx-r-4:cx+r+4].copy(); n_=c.shape[0]
        yy,xx=np.mgrid[0:n_,0:n_]; d=np.hypot(xx-n_/2+.5,yy-n_/2+.5)
        if n=='btn_pause':   # the painted rim carries a star glint, replace it with the opposite rim
            fl=c[::-1,::-1]; m=np.zeros((n_,n_)); m[:44,66:]=1; m=cv2.GaussianBlur(m,(0,0),3)[...,None]*(d>38)[...,None]; c=c*(1-m)+fl*m
        save(n,c,np.clip(r-d,0,1))
    s=im[40:72,128:306]; bgc=np.median(s.reshape(-1,3),0); d=np.clip(s-bgc-5,0,None); a=np.clip(d.max(2)/170,0,1); col=np.clip(s/np.maximum(s.max(2,keepdims=True),1)*225,0,255)
    save('hud_rule',np.where(a[...,None]>.02,col,(80,170,225)),a)
masonry(); fluids(); glows(); cave(); lake(); rocks(); floor(); pins(); hud(); mist()
