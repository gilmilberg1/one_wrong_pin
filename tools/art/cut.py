import cv2,numpy as np,sys
from pymatting import estimate_alpha_cf, estimate_foreground_ml
import os; R=os.environ['ONE_WRONG_PIN_REFS']
def cut(name,k,box,fgpoly,bgpolys=(),band=5,bg_thr=None,holes=(),iters=6,extra_unknown=(),sure=()):
    x0,y0,x1,y1=box; im=cv2.imread(R+k)[y0:y1,x0:x1]
    h,w=im.shape[:2]; loc=lambda p:[(np.array(p)-[x0,y0]).astype(np.int32)]
    m=np.full((h,w),cv2.GC_BGD,np.uint8); z=np.zeros((h,w),np.uint8); cv2.fillPoly(z,loc(fgpoly),1)
    m[z>0]=cv2.GC_PR_FGD
    er=cv2.erode(z,np.ones((25,25),np.uint8)); m[er>0]=cv2.GC_FGD
    for p in bgpolys: 
        q=np.zeros_like(z); cv2.fillPoly(q,loc(p),1); m[q>0]=cv2.GC_PR_BGD
    for p in sure:
        q=np.zeros_like(z); cv2.fillPoly(q,loc(p),1); m[q>0]=cv2.GC_FGD
    im2=np.clip(255*(im/255.)**.5,0,255).astype(np.uint8)
    cv2.grabCut(im2,m,None,np.zeros((1,65)),np.zeros((1,65)),iters,cv2.GC_INIT_WITH_MASK)
    f=((m==1)|(m==3)).astype(np.uint8)
    n,l,st,_=cv2.connectedComponentsWithStats(f); 
    for i in range(1,n):
        if st[i,4]<60: f[l==i]=0
    n,l,st,_=cv2.connectedComponentsWithStats(1-f)
    for i in range(1,n):
        if st[i,4]<40: f[l==i]=1
    k_=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(band,band))
    tri=np.full((h,w),.5); tri[cv2.erode(f,k_)>0]=1; tri[cv2.dilate(f,k_)==0]=0
    for p in extra_unknown:
        q=np.zeros_like(z); cv2.fillPoly(q,loc(p),1); tri[(q>0)&(tri<1)]=.5
    I=im[...,::-1]/255.
    a=estimate_alpha_cf(I**.6,tri); a=np.clip((a-.04)/.92,0,1)
    F=estimate_foreground_ml(I,a)
    o=np.dstack([np.clip(F[...,::-1]*255,0,255),a*255]).astype(np.uint8)
    cv2.imwrite(f'{name}.png',o)
    def on(c): c=np.array(c)[::-1]; return (o[...,:3]*(a[...,None])+c*(1-a[...,None])).astype(np.uint8)
    cv2.imwrite(f'{name}_v.png',np.hstack([im,on((30,30,36)),on((200,60,200)),cv2.cvtColor((tri*255).astype(np.uint8),cv2.COLOR_GRAY2BGR)]))
if __name__=='__main__':
    w=sys.argv[1]
    if w=='miner':
        cut('miner','12-style.png',(126,950,412,1340),[(150,1088),(192,1086),(188,1040),(205,995),(250,978),(268,985),(272,966),(300,960),(326,972),(328,1005),(342,1020),(340,1045),(332,1048),(338,1062),(356,1068),(360,1082),(370,1092),(376,1106),(374,1122),(382,1138),(398,1165),(402,1200),(388,1216),(372,1214),(386,1240),(384,1262),(378,1282),(394,1305),(396,1322),(300,1324),(256,1328),(180,1328),(180,1300),(192,1284),(192,1276),(160,1274),(146,1262),(148,1236),(138,1205),(136,1180),(144,1160),(133,1140),(134,1110)],
          bgpolys=[[(255,1280),(300,1276),(300,1322),(258,1322)],[(345,1060),(420,1040),(420,1110),(384,1130),(374,1090)]])
    if w=='chest':
        cut('chest','12-style.png',(498,1040,806,1335),[(502,1300),(540,1276),(548,1288),(546,1225),(540,1205),(556,1194),(582,1180),(604,1166),(628,1150),(612,1090),(605,1072),(616,1066),(664,1064),(676,1055),(700,1057),(706,1064),(776,1060),(790,1072),(802,1110),(802,1160),(796,1190),(792,1200),(790,1222),(786,1290),(782,1302),(770,1322),(716,1324),(560,1322),(520,1316)],
          sure=[[(612,1078),(622,1072),(770,1066),(786,1080),(796,1120),(790,1190),(636,1160),(622,1120)]],bgpolys=[[(540,1284),(549,1284),(549,1296),(540,1296)]])
    if w=='croc':
        cut('croc','13.png',(266,1138,660,1385),[(296,1155),(312,1146),(330,1142),(362,1146),(372,1164),(420,1184),(418,1184),(430,1182),(445,1188),(470,1185),(490,1200),(495,1208),(530,1210),(560,1216),(595,1230),(620,1242),(650,1260),(660,1270),(660,1350),(640,1360),(600,1368),(578,1373),(560,1373),(548,1374),(522,1370),(510,1358),(440,1366),(390,1362),(356,1358),(330,1368),(298,1366),(276,1362),(276,1348),(296,1332),(312,1330),(296,1316),(294,1300),(302,1280),(330,1276),(340,1240),(330,1210),(302,1204),(296,1180)],
          bgpolys=[[(316,1200),(330,1206),(345,1212),(356,1230),(352,1255),(340,1285),(322,1290),(310,1280),(308,1210)]],
          sure=[[(420,1200),(520,1230),(620,1280),(640,1340),(560,1340),(420,1340),(350,1325),(400,1260)]])
