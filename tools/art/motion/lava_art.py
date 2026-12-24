"""Seamless lava and water surfaces for moving liquid. The colour ramps are measured on the painted boards."""
from common import *
from scipy.ndimage import map_coordinates
N=256; S=2; M=N*S
im=lambda k: cv2.imread(f'{ROOT}/references/{k}.png').astype(np.float64)
rng=np.random.default_rng(8)
def noise(fx,fy,seed):
    """Periodic band-limited noise, fx and fy are the number of features across the tile."""
    r=np.random.default_rng(seed); F=np.fft.fft2(r.normal(size=(M,M))); k=np.fft.fftfreq(M)*M; q=np.hypot(k[None]/fx,k[:,None]/fy)
    o=np.fft.ifft2(F*np.exp(-(q-1)**2*3)).real; return o/o.std()
def warp(a,dx,dy):
    y,x=np.mgrid[0:M,0:M].astype(float); return map_coordinates(a,[y+dy,x+dx],order=1,mode='grid-wrap')
def ramp(src,mask,t):
    """Colour lookup: order painted pixels by brightness and spread them over 0..1."""
    p=src[mask]; l=p@np.array([.11,.59,.30]); p=p[np.argsort(l)]; e=np.linspace(0,len(p),65).astype(int); lut=np.array([p[a:max(b,a+1)].mean(0) for a,b in zip(e[:-1],e[1:])])
    i=np.clip(t,0,1)*63; j=np.floor(i).astype(int); f=(i-j)[...,None]; return lut[j]*(1-f)+lut[np.minimum(j+1,63)]*f
rank=lambda a: (np.argsort(np.argsort(a.ravel()))/a.size).reshape(a.shape)
down=lambda a: cv2.resize(a,(N,N),interpolation=cv2.INTER_AREA)
# ---- lava: glowing rivers that wind between darker plates
a=im(17)[836:914,346:572]; b=im('12-style')[772:834,180:735]; lm=np.concatenate([a.reshape(-1,3),b.reshape(-1,3)]); keep=(lm[:,2]>95)
wx=noise(2,2,1)*34+noise(5,5,2)*9; wy=noise(2,2,3)*26+noise(5,5,4)*8
riv=np.abs(warp(noise(3,3,5),wx,wy)); fine=np.abs(warp(noise(9,6,6),wx*1.5,wy*1.5)); big=warp(noise(2,2,7),wx,wy)
v=np.exp(-riv*3.2)*1.0+np.exp(-fine*5)*.33*np.exp(-riv*1.1)+big*.10; t=rank(v)
lava=ramp(lm[None],keep[None],t**1.25); hot=np.clip((np.exp(-riv*9))-.45,0,1)[...,None]; lava=lava+hot*np.array([70,60,10.])
save('art_out/lava_flow.png',down(lava),np.ones((N,N)))
# ---- water: a net of bright lines around darker cells
c=im('12-style')[430:545,190:720].reshape(-1,3); pts=[]; y,x=np.mgrid[0:M,0:M].astype(float)
r=np.random.default_rng(4); g=5; P=np.array([((i+r.uniform(.12,.88))*M/g,(j+r.uniform(.12,.88))*M/g) for i in range(g) for j in range(g)])
X=x+noise(4,4,11)*9; Y=y+noise(4,4,12)*9; d=np.stack([np.hypot((X-p[0]+M/2)%M-M/2,(Y-p[1]+M/2)%M-M/2) for p in P]); d.sort(0); e=d[1]-d[0]
net=np.exp(-e/7.)*.9+np.exp(-e/28.)*.45; v=net+noise(3,3,13)*.05-np.exp(-d[0]/40)*.18
water=ramp(c[None],np.ones((1,len(c)),bool),np.clip(rank(v)**1.15,0,1))
save('art_out/water_flow.png',down(water),np.ones((N,N)))
