import cv2,numpy as np
import os; R=os.environ['ONE_WRONG_PIN_REFS']
F={12:'12-style.png',13:'13.png',14:'14.png',16:'16.png',17:'17.png'}
I=[cv2.GaussianBlur(cv2.imread(R+f),(0,0),1.2).astype(np.float32) for f in F.values()]
O=[cv2.imread(R+f).astype(np.float32) for f in F.values()]
S=np.stack(I);O=np.stack(O)
n=len(S); best=np.zeros(S.shape[1:3],int); out=np.zeros(S.shape[1:]); 
for i in range(n):
    d=np.abs(S-S[i]).max(3); m=(d<14); c=m.sum(0)
    avg=(O*m[...,None]).sum(0)/c[...,None]
    u=c>best; best[u]=c[u]; out[u]=avg[u]
cv2.imwrite('bg_votes.png',(best*50).astype(np.uint8)); cv2.imwrite('bg_raw.png',out)
v=out.copy(); v[best<3]=(255,0,255); cv2.imwrite('bg_v.png',np.hstack([v,cv2.cvtColor((best*50).astype(np.uint8),cv2.COLOR_GRAY2BGR)]))
