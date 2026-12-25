# python3 kurgu.py KLASOR tr|en [kare SANIYE...]: cek.sh sahnelerini yazı, müzik ve kapanışla birleştirir -> KLASOR/tanitim_<dil>.mp4
import cv2,numpy as np,subprocess,sys,os,glob,soundfile as sf
from PIL import Image,ImageDraw,ImageFont
K,D=sys.argv[1].rstrip('/')+'/',sys.argv[2]; REPO=os.path.dirname(os.path.abspath(__file__))+'/../../../'; W,H,FPS,SON=1920,1080,30,3.2
# sahne, Türkçe yazı, İngilizce yazı
S=[('s1','DEV PATRONLAR','GIANT BOSSES'),('s2','KIZIL MUHAFIZ','THE RED GUARD'),('s3','PARÇA PARÇA DAĞIT','BLOW THEM APART'),('s4','HER BİRİ BAŞKA SALDIRIR','EVERY ONE FIGHTS DIFFERENTLY'),
('s5','RASTGELE KOŞU: 10 ODA, TEK CAN','RANDOM RUN: 10 ROOMS, 1 LIFE'),('s6','27 BÖLÜM','27 LEVELS'),('s7','TEK BAŞINA YA DA ARKADAŞINLA','SOLO OR WITH A FRIEND'),('s8','KOVAN UYANDI','THE HIVE IS AWAKE'),('s9','','')]
F=lambda b: ImageFont.truetype(REPO+'assets/yazi/SairaCondensed-Bold.ttf',b)
def serit(t):                       # alttaki yazı levhası (BGR, alfa)
    f=F(84); g=int(f.getlength(t))+160; im=Image.new('RGBA',(g,132),(0,0,0,0)); d=ImageDraw.Draw(im)
    d.polygon([(34,0),(g,0),(g-34,132),(0,132)],fill=(10,14,24,225)); d.polygon([(34,0),(48,0),(14,132),(0,132)],fill=(255,140,40,255)); d.text((g/2,64),t,font=f,fill=(255,244,226,255),anchor='mm')
    a=np.array(im); return a[...,2::-1].copy(),a[...,3]
def bas(im,ov,al,x,y,k=1.):
    h,w=al.shape; x,y=int(x),int(y); X0,X1=max(0,x),min(W,x+w)
    if X1<=X0: return
    a=(al[:,X0-x:X1-x,None].astype(np.float32)/255*k); b=im[y:y+h,X0:X1]; b[:]=(ov[:,X0-x:X1-x]*a+b*(1-a)).astype(np.uint8)
def kareler():
    son=None
    for ad,tr,en in S:
        c=cv2.VideoCapture(f'{K}ham_{D}/{ad}.mp4'); n=int(c.get(7)); y=serit(tr if D=='tr' else en) if tr else None
        for i in range(n):
            _,im=c.read(); t=i/FPS
            m=1+.05*np.exp(-t*9)
            if m>1.001: im=cv2.warpAffine(im,np.float32([[m,0,W/2*(1-m)],[0,m,H/2*(1-m)]]),(W,H))
            if y: u=min(1,t/.22); u=1-(1-u)**3; bas(im,*y,-y[1].shape[1]+(y[1].shape[1]+70)*u,H-200,1)
            if i<2: im=cv2.addWeighted(im,1,np.full_like(im,255),.35-.15*i,0)
            son=im; yield im
    lg=cv2.imread(REPO+f'assets/hd/menu/logo_{D}.webp',-1); ark=cv2.resize(cv2.GaussianBlur(cv2.resize(son,(W//8,H//8)),(0,0),4),(W,H),interpolation=cv2.INTER_CUBIC)
    alt=Image.new('L',(W,90),0); ImageDraw.Draw(alt).text((W/2,45),'KOŞ  ·  VUR  ·  GERİ GÖNDER' if D=='tr' else 'RUN  ·  GUN  ·  DEFLECT',font=F(58),fill=255,anchor='mm'); alt=np.array(alt); renk=np.full((90,W,3),(200,225,255),np.uint8)
    for i in range(int(SON*FPS)):
        t=i/FPS; im=cv2.convertScaleAbs(ark,alpha=.38); w=int(1000*(1+.5*np.exp(-t*14)+.012*t)); h=int(w*lg.shape[0]/lg.shape[1]); o=cv2.resize(lg,(w,h),interpolation=cv2.INTER_AREA)
        if h>H-20: o=o[:H-20]; h=H-20
        bas(im,o[...,:3],o[...,3],(W-w)/2,max(10,H*.44-h/2)); bas(im,renk,alt,0,H-190,min(1,max(0,t-.8)/.3))
        yield cv2.convertScaleAbs(im,alpha=min(1,(SON-t)/.4))
if len(sys.argv)>3:
    al={round(float(x)*FPS) for x in sys.argv[4:]}; q=[cv2.resize(k,(960,540),interpolation=3) for i,k in enumerate(kareler()) if i in al]
    cv2.imwrite(K+'bak.jpg',np.vstack([np.hstack(q[i:i+2]) for i in range(0,len(q)//2*2,2)]),[1,85]); sys.exit()
p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-vf','scale=out_color_matrix=bt709,format=yuv420p','-c:v','libx264','-crf','17','-preset','medium','-colorspace','bt709',K+'g.mp4'],stdin=subprocess.PIPE)
n=0
for k in kareler(): p.stdin.write(k.tobytes()); n+=1
p.stdin.close(); p.wait(); U=n/FPS
def oku(f):
    y,r=sf.read(f); y=y if y.ndim==2 else np.stack([y,y],1)
    if r!=48000: x=np.arange(0,len(y)-1,r/48000); y=np.stack([np.interp(x,np.arange(len(y)),y[:,c]) for c in (0,1)],1)
    return y
m=oku(REPO+'assets/music/'+os.environ.get('MUZIK','patron21_ofke.ogg')); N=int(U*48000); m=np.tile(m,(N//len(m)+1,1))[:N]; m*=.5/np.sqrt((m**2).mean())*.32
def koy(ad,t,g):
    y=oku(REPO+f'assets/sfx/{ad}.wav'); i=int(t*48000); y=y[:max(0,N-i)]; m[i:i+len(y)]+=y*g
t=0
for ad,_,_ in S:
    koy('buyuk_patlama' if ad in('s1','s3','s8') else 'gok_vurus',t,.55 if t else .7); t+=int(cv2.VideoCapture(f'{K}ham_{D}/{ad}.mp4').get(7))/FPS
koy('dev_kukre',.35,.6); koy('buyuk_patlama',t,.8)
s=np.linspace(0,1,48000*2)[:,None]; m[-len(s):]*=1-s**2; m=np.tanh(m*1.1)*.9; sf.write(K+'ses.wav',m,48000)
subprocess.run(['ffmpeg','-v','error','-y','-i',K+'g.mp4','-i',K+'ses.wav','-map','0:v','-map','1:a','-c:v','copy','-c:a','aac','-b:a','256k','-movflags','+faststart',K+f'tanitim_{D}.mp4'],check=True); print(round(U,2),'sn')
