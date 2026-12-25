"""16 ve 8 bit görünümün renk tabloları: assets/hd/palet_16.png (240 renk) ve palet_8.png (54 renk).
Renkler oyunun HD çizimlerinden OKLab uzayında kümelenir; tablo her 15 bit renge en yakın olanı yazar (game/bit.gdshader okur)."""
import cv2,glob,os,numpy as np
AG=[1,2.1,2.1]
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../'); rng=np.random.default_rng(8)
def lab(c):
    c=np.asarray(c,np.float64)/255; c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
    l=np.cbrt(c@np.array([[.4122214708,.2119034982,.0883024619],[.5363325363,.6806995451,.2817188376],[.0514459929,.1073969566,.6299787005]]))
    return l@np.array([[.2104542553,1.9779984951,.0259040371],[.793617785,-2.428592205,.7827717662],[-.0040720468,.4505937099,-.808675766]])
def al(yol,n):
    i=cv2.imread(yol,-1); i=i if i.ndim==3 else cv2.cvtColor(i,cv2.COLOR_GRAY2BGR); p=i.reshape(-1,i.shape[2]); p=p[p[:,3]>200] if i.shape[2]==4 else p
    return p[rng.integers(0,len(p),n),:3][:,::-1]
P=[al(f,6000) for f in sorted(glob.glob(R+'assets/hd/ufuk/*.jpg'))]+[al(f,5000) for f in sorted(glob.glob(R+'assets/hd/poz/*.webp'))]
P+=[al(R+'assets/hd/'+f,14000) for f in ('kosu10.png','piyade.png','menu/logo_tr.webp','menu/asker.webp','menu/satir.webp','menu/secili.webp','menu/harita.webp')]
P=np.concatenate(P).astype(np.float64)
for bit,n,doy in ((16,240,1.08),(8,54,1.3)):
    g=P.mean(1,keepdims=True); q=np.clip(g+(P-g)*doy,0,255); L=lab(q).astype(np.float32)*AG
    _,e,m=cv2.kmeans(L.astype(np.float32),n,None,(3,40,1e-4),2,cv2.KMEANS_PP_CENTERS); e=e[:,0]
    renk=np.array([np.median(q[e==i],0) for i in range(n)]); renk=np.vstack([renk,[[0,0,0],[255,255,255]]]).round(); rl=lab(renk)*AG
    b,gr,r=np.meshgrid(np.arange(32),np.arange(32),np.arange(32),indexing='ij'); c=np.stack([r,gr,b],-1).reshape(-1,3)*255/31.; g=c.mean(1,keepdims=True); c=lab(np.clip(g+(c-g)*(1.0 if bit==16 else 1.12),0,255))*AG
    en=np.concatenate([((c[i:i+4096,None]-rl[None])**2).sum(2).argmin(1) for i in range(0,len(c),4096)]); t=renk[en].reshape(32,32,32,3)     # b,g,r
    cv2.imwrite(R+f'assets/hd/palet_{bit}.png',t.transpose(1,0,2,3).reshape(32,1024,3)[:,:,::-1].astype(np.uint8)); print(bit,len(renk))
