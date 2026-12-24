"""Cut the crocodile into a lower body, a rigid upper head and a longer hidden tail end."""
from common import *; from pm import inpaint
S=load('art/level_13/crocodile.png'); H0,W0=S.shape[:2]; PADX=110; PADY=0
S=np.pad(S,((0,0),(0,PADX),(0,0))); H,W=S.shape[:2]; rgb=S[...,:3].copy(); A=S[...,3]/255.; yy,xx=np.mgrid[0:H,0:W]
P=lambda p,b=.6,s=False: poly(H,W,p,b,s)
OUT='rig/croc_'
# upper head outline: snout, gum line with its teeth, then up around the cheek into the neck
UP=[(26,60),(28,20),(50,0),(105,5),(120,32),(150,45),(165,38),(215,42),(232,64),(262,92),(262,118),(240,122),(226,116),(214,113),(202,114),(190,112),(180,111),(176,107),
 (172,118),(168,118),(164,106),(161,104),(157,114),(154,114),(151,99),(147,97),(141,108),(138,108),(135,92),(131,86),(127,93),(124,93),(122,83),(118,82),(113,94),(109,94),(107,72),(104,69),(102,72),(99,70),(97,62),(92,68),(87,78),(83,78),(82,58),(79,49),(73,56),(70,54),(69,44),(64,42),(60,50),(57,49),(56,46),(54,58),(50,58),(49,47),(45,46),(39,67),(34,66)]
up=P(UP,.5)
# far side teeth, they hang behind the near ones and belong to the same jaw
FAR=[(46,46),(52,58),(57,58),(56,66),(54,84),(57,88),(64,76),(66,86),(70,88),(74,78),(76,84),(73,100),(75,110),(81,104),(85,94),(88,100),(87,112),(92,114),(98,104),(92,88),(80,72),(66,60),(60,50)]
far=P(FAR,.5)*(1-up)
strand=P([(49,59),(55,59),(58,120),(58,162),(51,160),(50,110)],1.)
drip=P([(118,171),(125,171),(127,206),(125,218),(120,217),(119,200)],1.)
lum=rgb.max(2)
# keep far teeth only where they are light, the red behind them stays with the mouth
farA=far*np.clip((lum-120)/60.,0,1)*(1-strand)
save(OUT+'upper.png',rgb,A*np.maximum(up,farA))
# lower layer: rebuild the mouth lining behind the upper teeth
mouth=P([(60,40),(100,60),(140,85),(178,108),(184,140),(170,158),(90,168),(74,150),(100,120),(96,96),(80,70)],0)>.5
hole=((up+farA)>.03)|(strand>.05); hole=cv2.dilate(hole.astype(np.uint8),np.ones((3,3)))>0
low=rgb.copy()
dark=(rgb[...,2]>rgb[...,1]*1.9)&(lum<120)&~hole&(A>.98)&(yy<150)
lin=smoothfill(rgb,dark,(16,8,4))
inside=P([(52,34),(70,36),(100,52),(140,80),(180,104),(190,112),(186,130),(176,150),(100,140),(78,92),(62,60)],1.5)
low=np.where((hole&(inside>.02))[...,None],lin,low)
d=(P([(119,172),(126,172),(126,200),(126,217),(120,217),(120,200)],0)>.5).astype(np.uint8); low=np.where(d[...,None]>0,cv2.inpaint(np.clip(low,0,255).astype(np.uint8),cv2.dilate(d,np.ones((3,3))),4,cv2.INPAINT_TELEA).astype(float),low)
Al=A.copy(); Al=np.where((up>.03)&(inside<.5)&(xx<200),0,Al); Al=Al*(1-P([(180,30),(222,30),(230,60),(238,86),(236,108),(224,113),(212,111),(190,112),(180,108)],1.)); Al=np.where((xx<100)&(yy<118)&(farA>.02)&(inside<.5),0,Al)
Al=Al*(1-strand*((xx<60)&(yy<166)))
Al=np.maximum(Al*1.,(inside*(up>.02))*1.)
# grey leftovers of the wall seen through the open mouth on the far left
g=((np.abs(rgb-rgb.mean(2,keepdims=True)).max(2)<14)&(lum<95)&(xx<92)&(yy>88)&(yy<160)); Al*=1-cv2.GaussianBlur(cv2.dilate(g.astype(np.uint8),np.ones((3,3)))*1.,(0,0),.7)
# back of the head stays painted on the body too, so a turning head never opens a hole
# ---- extra tail, normally hidden behind the right wall
x0=W0-18; 
for x in range(x0,W):
    k=x-x0; per=62; q=k%(2*per); q=q if q<per else 2*per-1-q; sx=x0-2-q; sh=k*.42
    m=np.float64([[1,0,0],[0,max(.35,1-k/170.),0]]); col=low[:,sx].copy()[None]; ca=Al[:,sx].copy()
    ys=np.arange(H); base=222.; src=base-(base-ys-0)/max(.35,1-k/150.); src=np.clip(src,0,H-1)
    low[:,x]=np.stack([np.interp(src,ys,low[:,sx,c]) for c in range(3)],1)*(1-min(k/150.,.6)); al=np.interp(src,ys,ca); Al[:,x]=np.maximum(al,0) if k>0 else Al[:,x]
Al[226:,x0:]=0
Al[(xx<62)&(yy<122)&(yy<150)&(xx<56)]=0
save(OUT+'lower.png',low,Al)
