# Fragmanın sesi: oyunun kendi müziği ve efektleri + sentezlenen vuruş, yükseliş ve kükremeler -> ses.wav
import numpy as np, soundfile as sf, subprocess, os, sys, json
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly
from edl import *
SR=44100; K=os.path.dirname(os.path.abspath(__file__))+'/'; A=K+'../../../assets/'; R=np.random.default_rng(7)
par=parcalar(); U=par[-1][3]; N=int(U*SR)+SR
mix=np.zeros((N,2)); yan=np.zeros((N,2))         # kuru yol, yankı gönderimi
def db(x): return 10**(x/20)
def filt(y,f,tip,n=2): return sosfilt(butter(n,np.array(f)/(SR/2),tip,output='sos'),y,axis=0)
def oku(p):
    y,sr=sf.read(p); y=y if y.ndim==2 else np.stack([y,y],1)
    return resample_poly(y,SR,sr,axis=0) if sr!=SR else y
_e={}
def efk(ad):
    if ad not in _e: _e[ad]=oku(A+f'sfx/{ad}.wav')
    return _e[ad]
def perde(y,k):                                   # k>1 tiz ve kısa
    y=y if y.ndim==2 else np.stack([y,y],1); n=int(len(y)/k); x=np.arange(n)*k; i=np.minimum(x.astype(int),len(y)-2); u=(x-i)[:,None]; return y[i]*(1-u)+y[i+1]*u
def koy(y,t,g=0.,pan=0.,yanki=None):
    if y.ndim==1: y=np.stack([y,y],1)
    i=int(t*SR); 
    if i<0: y=y[-i:]; i=0
    y=y[:N-i]*db(g)*np.array([min(1,1-pan),min(1,1+pan)]); mix[i:i+len(y)]+=y
    if yanki is not None: yan[i:i+len(y)]+=y*db(yanki)
def zarf(n,a,s): t=np.arange(n)/SR; return np.minimum(1,t/a)*np.exp(-np.maximum(0,t-a)/s)
def vurus(f0=62.,f1=31.,s=.55,sert=.5):           # sinema davulu: inen sinüs + tok gürültü
    n=int(SR*s*5); t=np.arange(n)/SR; f=f1+(f0*2.2-f1)*np.exp(-t/.045); y=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/s)
    g=filt(R.standard_normal(n),[70,900],'band')*np.exp(-t/.09)*sert; k=filt(R.standard_normal(n),[1500,6000],'band')*np.exp(-t/.012)*sert*.5
    return np.tanh((y+g+k)*1.5)*.8
def yukselis(d,ust=5000.,ton=True):                # gürültü + yükselen ton
    n=int(d*SR); t=np.arange(n)/SR; u=t/d; r=np.zeros((n,2)); B=2048
    for c in range(2):
        w=R.standard_normal(n); X=np.zeros(n+B)
        for i in range(0,n,B//2):
            s=w[i:i+B]
            if len(s)<B: s=np.pad(s,(0,B-len(s)))
            F=np.fft.rfft(s*np.hanning(B)); fr=np.fft.rfftfreq(B,1/SR); m=200*(ust/200)**(i/n); F*=np.exp(-((np.log2((fr+1)/m))**2)/1.1); X[i:i+B]+=np.fft.irfft(F)
        r[:,c]=X[:n]
    r/=np.abs(r).max()
    if ton:
        f=73.4*2**(u*2); f=np.cumsum(f)/SR; s=sum(np.sin(2*np.pi*f*k+k)/k for k in (1,2,3,4)); r+=(.35*s*(.6+.4*np.sin(2*np.pi*np.cumsum(4+14*u**2)/SR)))[:,None]
    return r*(u**2.2)[:,None]*.7
def kukreme(d,f0=62.,ince=1.,tohum=1):             # yaratık sesi: titrek gırtlak darbeleri + hırıltı, kayan ünlü süzgeci
    q=np.random.default_rng(tohum); n=int(d*SR); t=np.arange(n)/SR; u=t/d
    tn=np.arange(0,d+.05,.02); tit=np.interp(t,tn,1+.09*q.standard_normal(len(tn))); f=f0*(.75+.6*np.sin(np.pi*u**.6))*tit; ph=np.cumsum(f)/SR
    saw=2*(ph%1)-1; alt=2*((ph/2)%1)-1; h=q.standard_normal(n)*(.5+.5*np.sign(np.sin(2*np.pi*ph)))
    y=saw*.6+alt*.5+h*.8; o=0
    for (a,b),bw,g in (((420,300),160,1.),((980,680),240,.7),((2100,1500),420,.35),((150,110),70,.9)):
        ya=filt(y,[max(40,(a-bw/2)*ince),(a+bw/2)*ince],'band',1); yb=filt(y,[max(40,(b-bw/2)*ince),(b+bw/2)*ince],'band',1); o=o+g*(ya*(1-u)+yb*u)
    o=np.tanh(o/np.abs(o).max()*4)*np.minimum(1,t/.05)*np.minimum(1,(d-t)/(d*.45)); return o*.7
def dongu(y,d):
    k=int(np.ceil(d*SR/len(y)))+1; x=int(.15*SR); r=y
    for _ in range(k): r=np.vstack([r[:-x],r[-x:]*np.linspace(1,0,x)[:,None]+y[:x]*np.linspace(0,1,x)[:,None],y[x:]])
    return r[:int(d*SR)]
def gecis(y,a,b): n=len(y); z=np.ones(n); a=int(a*SR); b=int(b*SR); z[:a]=np.linspace(0,1,a)**1.5; z[n-b:]*=np.linspace(1,0,b)**1.2; return y*z[:,None]
bas={x[0]:x[2] for x in par if x[0]}

# --- müzik ---
m=oku(A+'music/patron13_ofke.ogg'); M0=1.95529
def muzik(b0,b1,g=0,kuyruk=.02):                    # videonun b0..b1 vuruşları, parçanın aynı vuruşlarından
    i=int((M0+(b0 if b0<20 else b0-8)*P)*SR); n=int((b1-b0)*P*SR); y=m[i:i+n].copy(); k=int(kuyruk*SR); y[-k:]*=np.linspace(1,0,k)[:,None]; y[:60]*=np.linspace(0,1,60)[:,None]; koy(y,vur(b0),g,yanki=-22); return y
muzik(0,16,-1.5); muzik(24,40,-.5)
son=m[int((M0+32*P)*SR):int((M0+32*P)*SR)+int(.42*SR)].copy(); son*=np.linspace(1,0,len(son))[:,None]**1.3; koy(son,vur(40),-1,yanki=-3)
kes=m[int((M0+16*P)*SR):int((M0+16*P)*SR)+int(.4*SR)].copy(); kes*=np.linspace(1,0,len(kes))[:,None]**1.3; koy(kes,vur(16),-2,yanki=-4)
# --- giriş: alçak uğultu (re) ---
d0,d1=1.55,T0-.25; n=int((d1-d0)*SR); t=np.arange(n)/SR; u=t/t[-1]
ug=np.stack([sum(a*np.sin(2*np.pi*f*(1+.0015*s)*t+k+.6*np.sin(2*np.pi*.23*t+k)) for k,(f,a) in enumerate(((36.7,.6),(73.4,.5),(110.1,.22),(146.8,.12),(174.6,.07)))) for s in (-1,1)],1)
koy(gecis(np.tanh(ug*1.2)*(.35+.65*u[:,None]),.6,.12),d0,-13,yanki=-14)
koy(yukselis(2.3,6500),T0-.25-2.3,-9,yanki=-20)
# --- soğuk açılış ---
koy(vurus(70,34,.5),0.02,-5,yanki=-14); koy(perde(efk('carpma'),.6),.10,-6,yanki=-14)
koy(gecis(filt(dongu(efk('tipi'),1.6),2500,'low'),.05,.1),0,-8); koy(kukreme(1.5,58,1.,3),.22,-4.5,yanki=-12); koy(perde(efk('tirpan'),.5),.55,-14)
koy(vurus(60,28,1.1,.8),1.55,-1.5,yanki=-7)
# --- bölümler ---
koy(vurus(52,30,.9,.25),bas['F02'],-6,yanki=-10); koy(gecis(filt(dongu(efk('tipi'),1.9),900,'low'),.4,.3),bas['F02'],-9)
koy(vurus(52,30,.9,.25),bas['F03'],-6,yanki=-10); koy(perde(efk('motor'),.7)[:int(1.7*SR)],bas['F03'],-14)
koy(vurus(52,30,.7,.25),bas['F04'],-7,yanki=-10); koy(gecis(dongu(efk('yagmur'),1.0),.05,.1),bas['F04'],-3)
koy(vurus(52,30,.9,.25),bas['F05'],-6,yanki=-10); koy(gecis(filt(dongu(efk('tipi'),1.8),3000,'low'),.15,.05),bas['F05'],-7)
# --- düşüş ---
koy(vurus(66,30,1.2,.9),T0,-.5,yanki=-9); koy(efk('buyuk_patlama'),T0,-7,yanki=-14)
for k,g in ((2,-9),(4,-9),(6,-9),(12,-9),(13,-9),(14,-8)): koy(vurus(60,34,.35,.5),vur(k),g,yanki=-16)
koy(vurus(66,28,1.0,.9),vur(9),-2,yanki=-9); koy(perde(efk('carpma'),.6),vur(9),-5,yanki=-12); koy(kukreme(1.0,70,1.05,5),vur(9)+.1,-9,yanki=-12)
# --- ara: kalp atışı, uzaylı, kovan ---
for k in (16,18,20,22):
    koy(vurus(48,34,.22,.12),vur(k)+.02,-4,yanki=-14); koy(vurus(44,32,.2,.1),vur(k)+.24,-8,yanki=-14)
n=int(3.9*SR); t=np.arange(n)/SR; g=filt(R.standard_normal((n,2)),[60,260],'band')*3; koy(gecis(np.tanh(g+.7*np.sin(2*np.pi*36.7*t)[:,None]),.3,.05),vur(16),-17,yanki=-14)
koy(perde(kukreme(1.1,150,1.7,9),.8),vur(16)+.55,-9,yanki=-8)
koy(vurus(64,28,1.0,.9),vur(16)+90/60,-3,yanki=-8); koy(perde(efk('buyuk_patlama'),.8),vur(16)+90/60,-6,yanki=-12); koy(perde(efk('tirpan'),.45),vur(16)+.75,-12,yanki=-12); koy(gecis(dongu(efk('yagmur'),2.4),.1,.2),vur(16),-16)
koy(kukreme(1.5,44,.75,11),vur(21)+.05,-6,yanki=-8); koy(yukselis(1.45,7000),vur(24)-1.45,-10,yanki=-20)
# --- patronlar ---
koy(vurus(66,30,1.2,.9),vur(24),-.5,yanki=-9); koy(efk('buyuk_patlama'),vur(24),-7,yanki=-14)
for k,g in ((26,-6),(28,-7),(30,-6),(32,-7),(34,-6),(36,-6),(37,-6),(38,-6),(39,-5)): koy(vurus(62,32,.4,.6),vur(k),g,yanki=-15)
koy(kukreme(.9,75,1.1,21),vur(24)+.1,-6,yanki=-13); koy(kukreme(.95,95,1.35,22),vur(26)+.12,-6,yanki=-13); koy(kukreme(.9,50,.8,23),vur(28)+.2,-7,yanki=-13)
koy(vurus(60,28,.8,.8),vur(29)+.1,-6,yanki=-12); koy(perde(kukreme(.8,120,1.5,24),.9),vur(30)+.1,-9,yanki=-13); koy(filt(kukreme(.9,60,.8,25),1200,'low'),vur(32)+.1,-6,yanki=-12)
koy(kukreme(.6,58,.9,26),vur(38)+.02,-7,yanki=-12)
# --- son ---
koy(vurus(72,27,1.7,1.),vur(40),0,yanki=-6); koy(perde(efk('buyuk_patlama'),.75),vur(40),-3,yanki=-9); koy(vurus(50,30,.8,.2),vur(40)+1.45,-8,yanki=-9)
n=int(SON*SR); t=np.arange(n)/SR; koy(gecis(np.stack([sum(a*np.sin(2*np.pi*f*(1+.002*s)*t+s*k) for k,(f,a) in enumerate(((73.4,.5),(110.1,.35),(146.8,.3),(220.2,.12),(293.7,.08)))) for s in (-1,1)],1),.05,2.2),vur(40),-14,yanki=-10)
# --- oyunun kendi olayları (çekim günlüğünden) ---
KAZ={'fire_1':-17,'fire_2':-13,'fire_3':-12,'fire_4':-13,'fire_6':-11,'hit':-24,'hit_metal':-22,'hit_organic':-20,'part_hit':-22,'explosion':-7,'big_explosion':-4,'slam':-6,'land':-14,'step':-18,'dash':-12,'turret':-6,'charge':-12,'cannon':-7,'enemy_fire':-15,'enemy_down':-14,'enemy_down_metal':-10,'enemy_down_organic':-9,'creature_jump':-10,'gok_gurultusu':-1,'punch':-10,'dive':-10,'warning':-60,'menu':-60,'weapon':-60,'extra_life':-60,'player_hurt':-60,'dogus':-60,'kovan':-60,'vent':-60}
EF=dict(json.load(open(K+'efekt.json')))
for a,skip,t0,t1 in par:
    p=K+f'son/{a}.txt'
    if not a or not os.path.exists(p): continue
    sonra={}
    for l in open(p):
        w=l.split()
        if len(w)!=3 or w[0] in('SON','K'): continue
        t=t0+(int(w[0])-skip)/FPS; ad=w[2]; g=KAZ.get(ad,-60)
        if g<=-60 or not t0<=t<t1 or t-sonra.get(ad,-9)<.05: continue
        sonra[ad]=t; y=efk(EF.get(ad,ad)); y=perde(y,1+R.uniform(-.05,.05)); k=int((t1+.25-t)*SR)
        if len(y)>k and 'patlama' not in EF.get(ad,''): y=y[:k].copy(); y[-2000:]*=np.linspace(1,0,2000)[:,None]
        koy(y,t,g+R.uniform(-1,1),R.uniform(-.25,.25),yanki=-18)
# --- yankı, denge, sınırlayıcı ---
n=int(2.6*SR); t=np.arange(n)/SR; ir=np.stack([R.standard_normal(n) for _ in range(2)],1)*np.exp(-t/.55)[:,None]; ir=filt(filt(ir,5200,'low'),110,'high'); ir/=np.sqrt((ir**2).sum(0)); ir[:int(.018*SR)]=0
y=mix+np.stack([fftconvolve(yan[:,c],ir[:,c])[:N] for c in range(2)],1)*.9
i0=int((T0-.25)*SR); i1=int(T0*SR); y[i0:i1]*=np.linspace(1,.0,i1-i0)[:,None]**.4     # düşüşten önceki sessizlik
y=filt(y,28,'high'); son=int(U*SR); k=int(.7*SR); y=y[:son]; y[-k:]*=np.linspace(1,0,k)[:,None]
g=float(sys.argv[1]) if len(sys.argv)>1 else 0; y=y*db(g)
# bakan sınırlayıcı: 5 ms önce kıs, 120 ms bırak
h=int(.005*SR); a=np.abs(y).max(1); from scipy.ndimage import maximum_filter1d,uniform_filter1d
hed=np.minimum(1,.84/np.maximum(maximum_filter1d(a,2*h+1),1e-9)); r=np.empty_like(hed); c=1.; b=np.exp(-1/(.12*SR))
for i,x in enumerate(hed): c=x if x<c else 1-(1-c)*b if (1-(1-c)*b)<x else x; r[i]=c
r=uniform_filter1d(r,h); y=np.clip(y*r[:,None],-.89,.89); sf.write(K+'ses.wav',y,SR,subtype='PCM_24'); print('kisma en cok',round(20*np.log10(r.min()),1),'dB, süre',round(len(y)/SR,2))
