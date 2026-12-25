# python3 kurgu.py kare T... OUT  -> o anların tam boy karesi ; python3 kurgu.py yap [AD...] -> parçaları kodla, birleştir
import cv2,numpy as np,subprocess,sys,os,math
from PIL import Image,ImageDraw,ImageFont
from edl import *
cv2.setNumThreads(2)
W,H=1080,1920; K=os.path.dirname(os.path.abspath(__file__))+'/'; REPO=K+'../../../'; YF=REPO+'assets/yazi/SairaCondensed-Bold.ttf'
par=parcalar(); R=np.random.default_rng(3)
# --- renk: yumuşak S eğrisi, gölgeler hafif mavi, ışıklar sıcak ---
x=np.arange(256)/255.
def egri(kon,golge,isik): 
    y=x-kon*np.sin(2*np.pi*x)/(2*np.pi); return np.clip((y+golge*(1-x)**3*.9+isik*x**2*(1-x)*2.2)*255,0,255).astype(np.uint8)
LUT=np.dstack([egri(.34,.020,-.045),egri(.34,.002,.0),egri(.34,-.008,.045)])     # B,G,R
yy,xx=np.mgrid[0:H//4,0:W//4]; d=np.hypot((xx/(W/4)-.5)*1.05,(yy/(H/4)-.47)*1.0); v=np.clip(1-np.maximum(0,d-.30)**1.6*1.55,.35,1)
VIN=cv2.merge([cv2.resize((v*255).astype(np.uint8),(W,H),interpolation=cv2.INTER_CUBIC)]*3)
def _gren():
    g=cv2.GaussianBlur(R.standard_normal((H+64,W+64)).astype(np.float32),(0,0),.8); g=g/g.std()*1.7
    return cv2.merge([np.clip(g+128,0,255).astype(np.uint8)]*3)
GREN=[_gren() for _ in range(2)]
def renk(im,n,vin=True):
    im=cv2.LUT(im,LUT)
    if vin: im=cv2.multiply(im,VIN,scale=1/255.)
    a,b=(n*37)%64,(n*53)%64; return cv2.addWeighted(im,1,GREN[n%2][b:b+H,a:a+W],1,-128)
def kucult(im,m,dx=0,dy=0):        # merkezden büyütme ve kaydırma
    M=np.float32([[m,0,W/2*(1-m)+dx],[0,m,H/2*(1-m)+dy]]); return cv2.warpAffine(im,M,(W,H),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
def karart(im,k): return im if k>=.999 else cv2.convertScaleAbs(im,alpha=max(k,0))
def ortu(im,ov,al,x0,y0):          # ov BGR, al 0..255 (tek kanal), konumla bindir
    h,w=al.shape; X0,Y0=max(0,x0),max(0,y0); X1,Y1=min(W,x0+w),min(H,y0+h)
    if X1<=X0 or Y1<=Y0: return im
    o=ov[Y0-y0:Y1-y0,X0-x0:X1-x0]; a=cv2.merge([al[Y0-y0:Y1-y0,X0-x0:X1-x0]]*3); b=im[Y0:Y1,X0:X1]
    im[Y0:Y1,X0:X1]=cv2.add(cv2.multiply(o,a,scale=1/255.),cv2.multiply(b,cv2.bitwise_not(a),scale=1/255.)); return im
def metin(satirlar,boy,aralik,vurgu=(),renk1=(246,240,230),renk2=(255,140,40)):
    f=ImageFont.truetype(YF,boy); P=70; S=[]
    for l in satirlar: S.append([(c,f.getlength(c),k) for k in l.split(' ') for c in (k+' ')][:-1])
    g=[sum(w+aralik*boy for _,w,_ in l)-aralik*boy for l in S]; w=int(max(g))+2*P; h=int(len(S)*boy*1.06)+2*P
    a=Image.new('L',(w,h),0); r=Image.new('RGB',(w,h),renk1); da=ImageDraw.Draw(a); dr=ImageDraw.Draw(r)
    for i,l in enumerate(S):
        X=(w-g[i])/2; Y=P+i*boy*1.06
        for c,cw,k in l:
            if k in vurgu: dr.rectangle([X-6,Y,X+cw+aralik*boy,Y+boy*1.2],fill=renk2)
            da.text((X,Y-boy*.12),c,font=f,fill=255); X+=cw+aralik*boy
    a=np.array(a); r=np.array(r)[...,::-1].copy(); gol=cv2.GaussianBlur(a,(0,0),16); gol=np.clip(gol.astype(np.float32)*1.1,0,190)
    A=np.maximum(a,gol).astype(np.uint8); r=(r*(a[...,None]/np.maximum(A,1)[...,None])).astype(np.uint8); return r,A
YZ=[]
for t,a,b,y in YAZI:
    k=t.split(' ')
    if t=='2049': o=metin([t],230,.10)
    elif len(k)==2: o=metin(k,150,.05)
    elif len(k)==3: o=metin([' '.join(k[:2]),k[2]],150,.05,('KOVAN',),renk2=(255,176,60))
    else: o=metin([' '.join(k[:2]),' '.join(k[2:])],140,.045,('HAT',))
    YZ.append((a,b,y,*o))
def yazilar(im,t):
    for a,b,y,ov,al in YZ:
        if a<=t<b:
            k=min(1,(t-a)/.22)*min(1,(b-t)/.16); k=k*k*(3-2*k); m=1+.05*(t-a)/(b-a); w,h=int(al.shape[1]*m),int(al.shape[0]*m)
            o2=cv2.resize(ov,(w,h),interpolation=cv2.INTER_LINEAR); a2=cv2.resize(al,(w,h),interpolation=cv2.INTER_LINEAR); im=ortu(im,o2,cv2.convertScaleAbs(a2,alpha=k),(W-w)//2,int(y*H-h/2))
    return im
# --- kapanış ---
lg=cv2.imread(REPO+'assets/hd/menu/logo_tr.webp',-1); LA=lg[...,3]; LB=cv2.multiply(lg[...,:3],cv2.merge([LA]*3),scale=1/255.)
KOR=[(R.uniform(0,W),R.uniform(0,H),R.uniform(90,330),R.uniform(1.2,4.2),R.uniform(0,6.28),R.uniform(.5,1)) for _ in range(150)]
YAK=metin(['YAKINDA'],104,.30); ADR=metin(['@ateshattigame'],58,.04,renk1=(255,176,92))
def logo(son,t):                    # t: parça içi saniye, son: önceki son kare
    ark=cv2.addWeighted(son,max(.0,.20-.02*t),son,0,0); im=ark.copy()
    kat=np.zeros((H//2,W//2,3),np.uint8)
    for x0,y0,hz,r,f,p in KOR:
        y=(y0-hz*(t+1.2*(1-math.exp(-3*t))))%H; xk=x0+26*math.sin(f+t*1.7+y*.006); q=p*(.55+.45*math.sin(f*3+t*9)); cv2.circle(kat,(int(xk*4),int(y*4)),int(r*7),(int(40*q),int(130*q),int(255*q)),-1,cv2.LINE_AA,3)
    par2=cv2.GaussianBlur(kat,(0,0),6); kat=cv2.resize(cv2.addWeighted(kat,1,par2,2.2,0),(W,H),interpolation=cv2.INTER_LINEAR); im=cv2.add(im,kat)
    m=1+.55*math.exp(-t*15)+.012*t; w=int(990*m); h=int(w*LA.shape[0]/LA.shape[1]); a=cv2.resize(LA,(w,h),interpolation=cv2.INTER_AREA); b=cv2.resize(LB,(w,h),interpolation=cv2.INTER_AREA)
    u=(t-.75)/.75
    if 0<u<1:                       # logonun üstünden geçen ışık
        X=np.arange(w)[None]+np.arange(h)[:,None]*.5; p=np.exp(-((X-(-.2+1.5*u)*w)/(w*.05))**2)*105; b=cv2.add(b,cv2.merge([cv2.multiply(p.astype(np.uint8),a,scale=1/255.)]*3))
    sal=9*math.exp(-t*7); x0=int((W-w)//2+sal*math.sin(t*70)); y0=int(H*.43-h/2+sal*math.cos(t*57))
    hal=cv2.GaussianBlur(cv2.resize(a,(w//8,h//8)),(0,0),7,borderType=cv2.BORDER_CONSTANT); 
    zem=np.zeros((H//8,W//8),np.uint8); hh,ww=hal.shape; Y0,X0=max(0,int(y0/8)),max(0,int(x0/8)); zem[Y0:Y0+hh,X0:X0+min(ww,W//8-X0)]=hal[:min(hh,H//8-Y0),:min(ww,W//8-X0)]; zem=cv2.GaussianBlur(zem,(0,0),9)
    zem=cv2.resize(zem,(W,H),interpolation=cv2.INTER_CUBIC); im=cv2.add(im,cv2.merge([cv2.convertScaleAbs(zem,alpha=c) for c in (.05,.22,.55)]))
    M=b.copy(); im2=im[max(0,y0):y0+h,max(0,x0):min(W,x0+w)]; xs=max(0,-x0); a3=cv2.merge([a]*3)[:im2.shape[0],xs:xs+im2.shape[1]]; M=M[:im2.shape[0],xs:xs+im2.shape[1]]
    im[max(0,y0):y0+h,max(0,x0):min(W,x0+w)]=cv2.add(M,cv2.multiply(im2,cv2.bitwise_not(a3),scale=1/255.))
    for (ov,al),y,g in ((YAK,.565,1.45),(ADR,.625,1.75)):
        if t>g: k=min(1,(t-g)/.25); im=ortu(im,ov,cv2.convertScaleAbs(al,alpha=k),(W-al.shape[1])//2,int(y*H-al.shape[0]/2))
    k=math.exp(-t*7); 
    if k>.01: im=cv2.addWeighted(im,1,np.full_like(im,(225,240,255)),k,0)
    return karart(im,min(1,(SON-t)/.5))
class Kaynak:
    def __init__(s,ad):
        s.b=open(K+f'son/{ad}.mjpg','rb').read(); s.p=[]; i=0
        while True:
            j=s.b.find(b'\xff\xd8\xff',i); e=s.b.find(b'\xff\xd9',j) if j>=0 else -1
            if e<0: break
            s.p.append((j,e+2)); i=e+2
    def kare(s,n): j,e=s.p[min(n,len(s.p)-1)]; return cv2.imdecode(np.frombuffer(s.b[j:e],np.uint8),1)
UST={'F21':.86,'F05':.42,'F02':.15,'F03':.25}       # yazının arkasındaki üst karartma
def ust(im,k):
    g=np.clip(1-k*np.clip(1-(np.arange(H)/H-.10)/.42,0,1)**1.2,0,1)*255; return cv2.multiply(im,cv2.merge([np.repeat(g.astype(np.uint8)[:,None],W,1)]*3),scale=1/255.)
VURGU={'F10':(1.05,14),'F14':(1.0,0),'F30':(1.07,8),'F31':(1.05,0),'F32':(1.05,0),'F33':(1.05,0),'F34':(1.05,0),'F35':(1.05,0),'F36':(1.05,6),'F37':(1.05,6),'F38':(1.05,6),'F39':(1.04,8),'F11':(1.03,0),'F12':(1.03,0),'F13':(1.03,0),'F18':(1.03,0),'F15':(1.04,0),'F16':(1.04,0),'F17':(1.04,0)}
SARS=[(T0,22,.35),(vur(9),18,.0),(vur(24),14,.30)]        # an, piksel, beyaz parlama
SON_KARE=None
def cerceve(i,n,src):                # i: parça no, n: videodaki kare
    ad,skip,a,b=par[i]; t=n/FPS; u=t-a
    if ad is None: im=np.zeros((H,W,3),np.uint8); return yazilar(im,t)
    if ad=='LOGO':
        global SON_KARE
        if SON_KARE is None: q=Kaynak('F39'); SON_KARE=cv2.resize(cv2.GaussianBlur(cv2.resize(q.kare(44),(W//4,H//4),interpolation=cv2.INTER_AREA),(0,0),9),(W,H),interpolation=cv2.INTER_CUBIC)
        return renk(logo(SON_KARE,u),n,False)
    im=src.kare(skip+n-round(a*FPS)); m,sh=VURGU.get(ad,(1,0)); m=1+(m-1)*math.exp(-u*11); dx=dy=0
    for z,px,_ in SARS:
        if 0<=t-z<.6: g=px*math.exp(-(t-z)*8); dx+=g*math.sin((t-z)*88); dy+=g*math.cos((t-z)*71); m+=g*.0013
    if m>1.0005 or dx or dy: im=kucult(im,m,dx,dy)
    if ad in UST: im=ust(im,UST[ad])
    im=renk(im,n)
    if ad in('F02','F03','F04','F05'): im=karart(im,min(1,(u+.02)/.16)*min(1,(b-t+.017)/.12))
    if ad=='F21': im=karart(im,min(1,(u+.02)/.35))
    if ad=='F20': im=karart(im,min(1,(b-t)/.10))
    im=yazilar(im,t)
    for z,_,p in SARS:
        if p and 0<=t-z<.3: im=cv2.addWeighted(im,1,np.full_like(im,(220,238,255)),p*math.exp(-(t-z)*16),0)
    return im
def hangi(n):
    for i,(_,_,a,b) in enumerate(par):
        if round(a*FPS)<=n<round(b*FPS): return i
    return len(par)-1
if sys.argv[1]=='kare':
    r=[]
    for t in sys.argv[2:-1]:
        n=round(float(t)*FPS); i=hangi(n); r.append(cerceve(i,n,Kaynak(par[i][0]) if par[i][0] not in(None,'LOGO') else None))
    cv2.imwrite(sys.argv[-1],np.hstack([cv2.resize(x,(480,853),interpolation=cv2.INTER_AREA) for x in r]) if len(r)>1 else r[0],[1,92])
elif sys.argv[1]=='yap':
    os.makedirs(K+'parca',exist_ok=True); sec=sys.argv[2:]
    for i,(ad,_,a,b) in enumerate(par):
        o=K+f'parca/{i:02d}.mp4'
        if sec and (ad or f'b{i}') not in sec: continue
        src=Kaynak(ad) if ad not in(None,'LOGO') else None
        p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-vf','scale=out_color_matrix=bt709:out_range=tv,format=yuv420p','-c:v','libx264','-preset','medium','-crf','19','-maxrate','45M','-bufsize','60M','-g','60','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-color_range','tv',o+'.g.mp4'],stdin=subprocess.PIPE)
        for n in range(round(a*FPS),round(b*FPS)): p.stdin.write(cerceve(i,n,src).tobytes())
        p.stdin.close()
        if p.wait()==0: os.replace(o+'.g.mp4',o); print(i,ad,flush=True)
    open(K+'l.txt','w').write(''.join(f"file 'parca/{i:02d}.mp4'\n" for i in range(len(par))))
    subprocess.run(['ffmpeg','-v','error','-y','-f','concat','-safe','0','-i',K+'l.txt','-i',K+'ses.wav','-map','0:v','-map','1:a','-c:v','copy','-c:a','aac','-b:a','320k','-ar','48000','-movflags','+faststart','-shortest',K+'fragman.mp4'],check=True)
