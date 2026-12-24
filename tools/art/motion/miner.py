"""Cut the miner into a layered rig and paint what each layer was hiding."""
from common import *; from pm import inpaint
S=load('art/shared/miner.png'); H,W=S.shape[:2]; rgb=S[...,:3].copy(); A=S[...,3]/255.
yy,xx=np.mgrid[0:H,0:W]; P=lambda p,b=.7,s=False: poly(H,W,p,b,s)
OUT='rig/miner_'
# ---- remove leftovers of the old backdrop (dark blue between the legs, blue behind the neck)
b,g,r=rgb[...,0],rgb[...,1],rgb[...,2]
bluish=((b>r+3)&(rgb.max(2)<95))
gap=P([(141,311),(150,315),(170,316),(189,316),(188,324),(184,336),(178,350),(176,368),(127,368),(128,352),(121,340),(127,331),(134,328),(140,320)],.8)
blue_top=P([(30,142),(40,124),(60,124),(80,140),(84,168),(76,172),(70,160),(58,156),(48,146),(38,146)],.8)
under_r=P([(218,250),(226,250),(236,262),(246,268),(240,275),(222,266)],.8)
kill=np.zeros((H,W)); kill=np.maximum(kill,gap)
kill=np.maximum(kill,cv2.GaussianBlur((bluish&(blue_top>.1)).astype(float),(0,0),1)*1.6)
kill=np.maximum(kill,under_r*bluish)
edge=(xx<75)&(yy>255)&(yy<352)|(xx>236)&(yy>300)&(yy<340)|(yy>360)
kill=np.maximum(kill,(edge&(rgb.max(2)<34)&(A<.999))*1.)
kill=np.maximum(kill,((xx<62)&(yy>318)&(yy<345)&(rgb.max(2)<40))*1.)
dk=((rgb.max(2)<52)&(b>=r-4)&(yy>262)&~((xx>84)&(xx<215)&(yy<308))).astype(np.uint8); dk=cv2.morphologyEx(dk,cv2.MORPH_OPEN,np.ones((2,2),np.uint8)); kill=np.maximum(kill,cv2.GaussianBlur(cv2.dilate(dk,np.ones((3,3)))*1.,(0,0),.7)*(P([(121,328),(131,328),(131,362),(126,362),(124,350)])+P([(236,312),(246,312),(243,342),(236,336)])+P([(48,316),(72,316),(67,344),(52,344)])+P([(66,262),(84,262),(84,280),(74,300),(70,325),(62,325)])))
A=A*(1-np.clip(kill,0,1))
# ---- outlines
HELMET=[(66,95),(70,70),(88,46),(112,32),(136,34),(146,18),(168,13),(188,22),(198,42),(194,58),(210,66),(214,78),(206,95),(198,97),(194,86),(186,77),(172,74),(152,78),(134,86),(118,98),(106,112),(97,130),(90,148),(84,162),(72,160),(68,146),(76,120),(68,118)]
HEAD=[(66,60),(110,28),(140,10),(200,20),(222,70),(224,112),(236,124),(250,140),(252,156),(247,168),(243,176),(236,186),(226,192),(217,200),(208,200),(190,197),(170,192),(152,186),(138,179),(130,169),(122,166),(106,165),(97,158),(88,164),(66,164)]
ARM_L=[(97,173),(82,180),(70,197),(66,212),(60,225),(62,237),(65,250),(71,255),(80,265),(95,269),(112,268),(126,262),(134,263),(144,258),(144,254),(152,253),(160,247),(170,247),(175,240),(177,231),(181,222),(178,216),(175,211),(168,206),(152,205),(145,212),(138,221),(130,221),(129,216),(127,207),(126,197),(120,185),(110,176)]
ARM_R=[(242,176),(237,183),(234,196),(233,207),(225,210),(218,217),(212,225),(213,234),(219,239),(222,247),(230,253),(236,259),(250,264),(263,259),(271,248),(274,236),(272,215),(264,203),(256,199),(251,187)]
PACK=[(4,130),(72,130),(92,160),(80,176),(70,192),(65,214),(59,226),(61,240),(65,252),(74,258),(80,264),(80,276),(76,296),(70,322),(58,332),(18,332),(4,250)]
LEGS=[(68,300),(78,276),(92,268),(110,268),(140,266),(150,274),(172,280),(200,282),(208,276),(222,262),(240,262),(262,285),(262,312),(245,322),(242,338),(275,345),(275,378),(150,378),(50,380),(50,340),(72,318)]
helmet=P(HELMET); head=P(HEAD); arm_l=P(ARM_L); arm_r=P(ARM_R); pack=P(PACK)*(1-arm_l)*(1-np.clip(P(HELMET,0)*1.,0,1))*(1-P([(72,120),(100,120),(100,166),(82,166),(70,160)],1.)); legs=P(LEGS)
# ---- helmet and head
save(OUT+'helmet.png',rgb,A*helmet)
face=rgb.copy(); 
skinhole=np.zeros((H,W)); 
EYE_L=P([(149,112),(151,104),(158,100),(166,101),(171,107),(172,114),(167,121),(157,122),(150,118)],.5,True)
EYE_R=P([(180,96),(184,93),(190,95),(195,101),(197,106),(190,107),(183,106),(181,101)],.5,True)
BROW_L=P([(138,107),(140,99),(147,92),(154,88),(157,82),(162,81),(166,86),(164,94),(156,98),(148,103),(143,110),(139,110)],.6)
BROW_R=P([(174,79),(180,78),(190,82),(198,89),(197,95),(190,90),(180,88),(176,84)],.6)
TEAR=P([(139,142),(136,136),(140,126),(142,121),(145,126),(148,136),(146,142)],.8); TEAR2=P([(133,115),(137,115),(139,122),(137,126),(133,125)],.8)
known=~((EYE_L+EYE_R+BROW_L+BROW_R+TEAR+TEAR2)>.02)
known=cv2.erode(known.astype(np.uint8),np.ones((3,3)))>0
skin=(rgb[...,2]>150)&(rgb[...,1]>70)&(rgb[...,2]-rgb[...,0]>55)&(rgb[...,1]<rgb[...,2]*.70)&(rgb[...,0]>rgb[...,2]*.28)
region=P([(126,95),(150,80),(175,76),(196,90),(200,108),(178,112),(172,126),(160,140),(150,150),(132,142),(128,120)],0)>.5
fill=smoothfill(rgb,known&skin,(20,9,4,2)); face=np.where((~known&region)[...,None],fill,rgb)
face=np.where((~known&region)[...,None],cv2.GaussianBlur(face,(0,0),1.2),face)
# mouth: fill with beard so other mouths can be drawn over it
MOUTH=P([(172,160),(174,150),(180,140),(186,134),(196,130),(206,131),(213,137),(219,146),(217,151),(206,150),(196,152),(188,157),(182,163),(176,163)],.8)
hole=MOUTH>.02; src=(P([(150,140),(180,126),(226,130),(240,150),(236,185),(170,190),(146,170)],0)>.5)&~(cv2.dilate(hole.astype(np.uint8),np.ones((3,3)))>0)&(rgb[...,2]<150)
y0,y1,x0,x1=118,200,136,246; q=inpaint(face[y0:y1,x0:x1],(cv2.dilate(hole.astype(np.uint8),np.ones((3,3)))>0)[y0:y1,x0:x1],src[y0:y1,x0:x1],levels=4); 
nomouth=face.copy(); nomouth[y0:y1,x0:x1]=q
# hair continues under the helmet brim
under=(helmet>.3); hh=smoothfill(nomouth,(~under)&(head>.9)&(A>.9),(14,6,3)); nm=np.where(under[...,None],hh*.55,nomouth)
Ahead=np.clip(A*head,0,1)*P([(84,166),(84,140),(110,96),(140,74),(180,66),(196,72),(205,80),(204,96),(260,96),(260,210),(60,210)],1.)*cv2.GaussianBlur((cv2.dilate(((helmet<.3)&(head>.9)&(xx>86)).astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(17,17)))*1.),(0,0),1.)
save(OUT+'head.png',nm,Ahead)
save(OUT+'mouth_fear.png',rgb,A*MOUTH)
save(OUT+'brow_l.png',rgb,A*BROW_L); save(OUT+'brow_r.png',rgb,A*BROW_R*(1-helmet)); save(OUT+'sweat.png',rgb[118:146,132:152],(A*TEAR)[118:146,132:152])
# ---- torso: vest continues behind both arms and the beard
torso_shape=P([(88,170),(104,160),(128,150),(180,150),(226,160),(237,176),(236,200),(233,230),(226,256),(216,270),(208,279),(200,283),(172,281),(140,272),(100,272),(82,268),(78,240),(78,200),(80,182)],1.)
free=(1-np.clip(arm_l+arm_r+head+pack,0,1))>.95
free=cv2.erode(free.astype(np.uint8),np.ones((3,3)))>0
srcv=free&(torso_shape>.9)&(yy<283)&(A>.98)&~bluish
hole=(torso_shape>.02)&~srcv
y0,y1,x0,x1=140,292,66,246; t=rgb.copy()
base=smoothfill(rgb,srcv,(18,8,4)); t[y0:y1,x0:x1]=inpaint(rgb[y0:y1,x0:x1],hole[y0:y1,x0:x1],srcv[y0:y1,x0:x1],levels=4)
# the scarf reaches up behind the beard
sc=P([(100,166),(130,150),(190,150),(238,168),(233,196),(210,206),(170,200),(140,190),(118,176)],2.)*(head>.3)
red=np.array([22,26,120.])*(.55+.45*np.clip((yy-150)/50.,0,1))[...,None]; t=over(t,red,sc*hole)
save(OUT+'torso.png',t,torso_shape*np.maximum(np.where(srcv,A,0),(hole)*1.))
# ---- arms, pack
save(OUT+'arm_r.png',rgb,A*arm_r); 
# near arm: split at the elbow, both halves overlap under the rolled cuff
UP=P([(97,173),(82,180),(70,197),(64,212),(58,225),(60,240),(64,252),(72,256),(74,244),(82,232),(96,224),(112,221),(124,224),(131,221),(129,212),(126,197),(120,185),(110,176)],.6)
fore=np.clip(arm_l-UP,0,1); 
sk=(arm_l>.9)&(UP<.02); f2=smoothfill(rgb,sk,(10,5,2)); cap=P([(72,250),(76,232),(90,218),(108,214),(122,216),(130,224),(124,250),(100,262),(80,262)],1.)
save(OUT+'forearm_l.png',np.where((UP>.02)[...,None],f2*.8,rgb),np.maximum(A*fore,cap*(arm_l>.0)*np.clip(arm_l,0,1)))
save(OUT+'sleeve_l.png',rgb,A*UP*arm_l)
pk=(pack>.02); srcp=(pack>.95)&(A>.95)&~bluish; pf=smoothfill(rgb,srcp,(12,6,3)); big=P([(20,175),(75,160),(100,175),(100,262),(84,268),(64,262),(32,262),(28,220)],1.)
bl=np.clip((b-r-14)/20.,0,1)*(yy<175); pack=pack*(1-cv2.GaussianBlur(bl,(0,0),.8))
save(OUT+'pack.png',np.where((big>.02)[...,None]&~srcp[...,None],pf*.75,rgb),np.maximum(A*pack,big*(pack<.5)*(1-kill)))
# ---- legs (one skinned layer). Continue the trousers up under the torso
l=legs*(1-pack*np.clip((300-yy)/10.,0,1)*0); srcl=(A>.97)&(legs>.9)&(arm_l<.02)&(arm_r<.02)&(pack<.02)&~((yy<283)&(xx>140)&(xx<212)&(torso_shape>.5))
lf=smoothfill(rgb,srcl,(14,6,3)); up=P([(84,280),(92,258),(150,255),(230,255),(244,268),(238,292),(160,300),(100,300)],1.)
col=np.where(srcl[...,None],rgb,lf*.8); save(OUT+'legs.png',np.where((A*legs*(1-pack)>.5)[...,None]&srcl[...,None],rgb,col),np.clip(np.maximum(A*legs*(1-pack)*(yy>262),up),0,1))
