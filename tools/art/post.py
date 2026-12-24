import cv2,numpy as np,sys
from pm import inpaint
import os; O='out/'; im=cv2.imread(os.environ['ONE_WRONG_PIN_REFS']+'13.png').astype(float)
c=cv2.imread('chest.png',-1); h=np.zeros(c.shape[:2],bool); cx,cy=684-498,1147-1040
for (a,b) in ((4,15),(15,4)): h|=(np.abs(np.arange(c.shape[1])[None]-cx)<=a)&(np.abs(np.arange(c.shape[0])[:,None]-cy)<=b)
h|=np.hypot(np.arange(c.shape[1])[None]-237,np.arange(c.shape[0])[:,None]-128)<7
r=inpaint(c[...,:3].astype(float),h,(c[...,3]>250)&(np.arange(c.shape[0])[:,None]<165),levels=3); c[...,:3]=np.where(h[...,None],r,c[...,:3]); cv2.imwrite(O+'chest.png',c)
cv2.imwrite(O+'miner.png',cv2.imread('miner.png',-1))
k=cv2.imread('croc.png',-1).astype(float); x=np.arange(k.shape[1])+266; y=np.arange(k.shape[0])+1138
k[...,3]*=np.clip(645-x,0,1)[None]
# waterline foam: fade the last pixels so the belly rests on the floor
lo=np.interp(x,[266,276,300,345,360,400,440,505,520,545,600,645],[1366,1366,1371,1371,1360,1360,1362,1360,1370,1374,1373,1362]); k[...,3]*=np.clip((lo[None]-y[:,None])/4.,0,1)
# drool thread between the front teeth
Y,X=np.mgrid[1196:1302,308:326]; I=im[1196:1302,308:326]; b=np.median(im[1225:1280,300:311].reshape(-1,3),0); lum=np.clip((I.max(2)-b.max()-14)/110,0,1)
cxl=np.interp(Y[:,0],[1196,1240,1302],[317,320,319.5]); lum*=np.clip(1.6-np.abs(X-cxl[:,None])/3.2,0,1); ya,xa=1196-1138,308-266
A=k[ya:ya+106,xa:xa+18]; u=lum*255>A[...,3]; A[...,:3]=np.where(u[...,None],np.maximum(I,150),A[...,:3]); A[...,3]=np.maximum(A[...,3],lum*255)
cv2.imwrite(O+'crocodile.png',np.clip(k,0,255).astype(np.uint8))
