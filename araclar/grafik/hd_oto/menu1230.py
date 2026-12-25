"""Ana menünün çizimleri: nano1230 klasöründeki menü resimlerinden assets/hd/menu ve iki dilde logo (9 piksel = 1 birim).

menu.jpg yazılı menü, menu_bos.jpg yazısız menü, menu_en.jpg İngilizce logolu menü; üçü aynı kadrajda, 1344x756 (426x240 birim).
Bölgeler sr.py ile 4 kat büyütülür ve ARA klasöründe saklanır. Yeni logo gelince yalnız ARA/logo_*.png dosyasını silip çalıştır."""
import os,sys,cv2,numpy as np
B=os.path.dirname(os.path.abspath(__file__)); R=os.path.join(B,'../../../'); ARA=os.environ.get('MENU_ARA','/tmp/menu/'); K=1344/426.0; F=9/K/4
C=R+'assets/hd/menu/'; os.makedirs(C,exist_ok=True); os.makedirs(ARA,exist_ok=True)
BOLGE={'asker':('menu_bos',1036,344,1344,684),'logo':('menu',112,0,1240,208),'logo_en':('menu_en',112,0,1240,208),'satir':('menu_bos',296,296,1048,380),
 'ust':('menu_bos',296,208,1048,300),'alt':('menu_bos',296,606,1048,700),'harita':('menu_bos',40,282,282,628)}
def bolge(ad):
    y=ARA+ad+'.png'
    if not os.path.exists(y):
        import sr; kay,x0,y0,x1,y1=BOLGE[ad]; im=cv2.imread(f'{B}/nano1230/{kay}.jpg')[y0:y1,x0:x1,::-1].copy()
        cv2.imwrite(y,sr.buyut(sr.model('RealESRGAN_x4plus'),im)[:,:,::-1])
    return cv2.imread(y)
def kes(ad,x0,y0,x1,y1):          # özgün resmin pikselinde dikdörtgen -> 9 piksel/birim
    _,bx,by,_,_=BOLGE[ad]; im=bolge(ad).astype(np.float32); w,h=round((x1-x0)*4*F),round((y1-y0)*4*F)
    M=np.float32([[1/F,0,(x0-bx)*4+.5/F-.5],[0,1/F,(y0-by)*4+.5/F-.5]])
    return cv2.warpAffine(cv2.GaussianBlur(im,(0,0),.45),M,(w,h),flags=cv2.INTER_LINEAR|cv2.WARP_INVERSE_MAP,borderMode=cv2.BORDER_REPLICATE)
def yaz(ad,rgb,a=None,q=94):
    o=np.clip(rgb,0,255).astype(np.uint8); o=o if a is None else np.dstack([o,np.clip(a*255,0,255).astype(np.uint8)]); cv2.imwrite(C+ad+'.webp',o,[cv2.IMWRITE_WEBP_QUALITY,q]); print(ad,o.shape)
def yuvarlak(h,w,x0,y0,x1,y1,r):   # yumuşak kenarlı yuvarlak köşeli dikdörtgen
    m=np.zeros((h*4,w*4),np.uint8); X0,Y0,X1,Y1,r=[int(round(v*4)) for v in (x0,y0,x1,y1,r)]
    cv2.rectangle(m,(X0+r,Y0),(X1-r,Y1),255,-1); cv2.rectangle(m,(X0,Y0+r),(X1,Y1-r),255,-1)
    for x in (X0+r,X1-r):
        for y in (Y0+r,Y1-r): cv2.circle(m,(x,y),r,255,-1)
    return cv2.resize(m,(w,h),interpolation=cv2.INTER_AREA)/255.0
p=4*F                              # özgün piksel -> çıktı pikseli

def logo(ad,kay):
    """Harfler yazısız resimle farktan, kanatlar ve yıldız rengin kendisinden ayrılır; kenarı grabCut bulur."""
    im=bolge(ad); f=2; imk=cv2.resize(im,None,fx=1/f,fy=1/f,interpolation=cv2.INTER_AREA); h,w=imk.shape[:2]
    a,b=[cv2.imread(f'{B}/nano1230/{x}.jpg')[0:208,112:1240].astype(np.int32) for x in (kay,'menu_bos')]
    fark=cv2.resize(cv2.GaussianBlur(np.abs(a-b).max(2).astype(np.float32),(0,0),.8),(w,h),interpolation=cv2.INTER_CUBIC)
    hsv=cv2.cvtColor(imk,cv2.COLOR_BGR2HSV); s,v=hsv[...,1].astype(int),hsv[...,2].astype(int); bgr=imk.astype(int)
    kirmizi=(bgr[...,2]-np.maximum(bgr[...,0],bgr[...,1])>45)&(v>85); celik=(v>105)&(s<60)
    xx=np.arange(w)[None,:]*np.ones((h,1)); yy=np.arange(h)[:,None]*np.ones((1,w))
    kanat=((xx<w*.24)|(xx>w*.76))&(yy<h*.78)&(yy>h*.05); orta=(xx>w*.42)&(xx<w*.58)&(yy<h*.99)
    if ad=='logo_en': fark[(xx>w*.46)&(xx<w*.51)&(yy<h*.5)]=0      # yazısız resimdeki eski yıldızın yeri
    kesin=(fark>55)|((kirmizi|celik)&kanat)|((kirmizi|celik|((bgr[...,2]>170)&(bgr[...,1]>120)&(bgr[...,0]<120)))&orta)
    kesin=cv2.morphologyEx(kesin.astype(np.uint8),cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
    n,l,st,_=cv2.connectedComponentsWithStats(cv2.dilate(kesin,np.ones((9,9),np.uint8)))
    for i in range(1,n):
        if st[i,4]<2600: kesin[l==i]=0                    # kıvılcımlar
    el=lambda r:cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*r+1,2*r+1))
    dis=cv2.dilate(kesin,el(9)); t=np.full((h,w),cv2.GC_BGD,np.uint8); t[dis>0]=cv2.GC_PR_BGD
    koyu=(v<34)&(dis>0); t[koyu|(cv2.dilate(kesin,el(4))>0)]=cv2.GC_PR_FGD; t[cv2.erode(kesin,el(1))>0]=cv2.GC_FGD
    cv2.grabCut(imk,t,None,np.zeros((1,65)),np.zeros((1,65)),4,cv2.GC_INIT_WITH_MASK)
    m=((t==1)|(t==3)).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,el(2)); m=cv2.morphologyEx(m,cv2.MORPH_OPEN,el(2))
    n,l,st,_=cv2.connectedComponentsWithStats(m)
    for i in range(1,n):
        if st[i,4]<900: m[l==i]=0
    # yüz: parlak metal ve turuncu; çevresine koyu dış çizgi, altına harfin kalınlığı
    harfte=(xx>w*.155)&(xx<w*.848)&~((xx>w*.428)&(xx<w*.56)&(yy>h*.6)&(ad=='logo_en'))
    m[harfte&~orta&(yy<h*.112)]=0; kalinlik=(bgr[...,2]-bgr[...,1]>24)&(s>105)&(v>40)&(np.abs(bgr[...,0]-bgr[...,1]-(-8))<17)&(fark>16)&harfte&(yy>h*.14); kalinlik=cv2.morphologyEx(kalinlik.astype(np.uint8),cv2.MORPH_OPEN,el(4))>0; yuz=((m>0)&(v>78))|((m>0)&(bgr[...,2]-bgr[...,0]>40)&(v>62))|kalinlik; yuz&=~harfte|((bgr[...,0]-bgr[...,2]<14)&(bgr[...,0]-bgr[...,1]<18)); yuz=cv2.morphologyEx(yuz.astype(np.uint8),cv2.MORPH_CLOSE,el(4)); ac=cv2.morphologyEx(yuz,cv2.MORPH_OPEN,el(3)); yuz=np.where(harfte,ac,yuz)
    n,l,st,_=cv2.connectedComponentsWithStats(yuz)
    for i in range(1,n):
        if st[i,4]<1500: yuz[l==i]=0
    harf=yuz*((xx>w*.135)&(xx<w*.865)&(fark>18)).astype(np.uint8); alt=harf.copy()
    for d in range(1,6): alt[d:]|=harf[:-d]
    dis=cv2.dilate(yuz,el(5))|cv2.dilate(alt,el(3))
    ara=cv2.morphologyEx(dis,cv2.MORPH_CLOSE,el(15)); dis=np.where(((xx>w*.125)&(xx<w*.17))|((xx>w*.83)&(xx<w*.872)),ara,dis)      # tüylerin harfin arkasına giren ucu
    n,l,st,_=cv2.connectedComponentsWithStats(1-dis)
    for i in range(1,n):
        if st[i,4]<260: dis[l==i]=1
    A=np.clip((cv2.GaussianBlur(cv2.resize(dis.astype(np.float32),(w*f,h*f),interpolation=cv2.INTER_LINEAR),(0,0),2.4)-.25)/.5,0,1)
    Y=np.clip((cv2.GaussianBlur(cv2.resize(yuz.astype(np.float32),(w*f,h*f),interpolation=cv2.INTER_LINEAR),(0,0),1.6)-.2)/.5,0,1)
    g=im.astype(np.float32); kiz=np.clip((g[...,2]-np.maximum(g[...,0],g[...,1])-14)/22,0,1)*cv2.resize(cv2.dilate(alt,el(2)).astype(np.float32),(w*f,h*f))
    tut=np.maximum(Y,cv2.GaussianBlur(kiz,(0,0),1.5))[...,None]
    return g*tut+(g*.12+np.float32([14,9,9])*.88)*(1-tut),A
def asker():
    """Eski HD askerin dış çizgisi yeni çizime oturtulur, kenarı grabCut bulur; mavi parçalar kırmızıya döner (rengi gölgelendirici verir)."""
    im=bolge('asker'); H,W=im.shape[:2]; at=cv2.imread(R+'assets/hd/kosu10.png',-1)[...,3]; yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
    ux,uy=(xx/4+1036)/K,(yy/4+344)/K; dx,dy,b=.75,-2.25,.196*.98        # eski çizimin yeni resimdeki yeri
    e=(cv2.remap(at,(320-(ux-373-dx)/b).astype(np.float32),(1209+(uy-215-dy)/b).astype(np.float32),cv2.INTER_LINEAR,borderValue=0)>127).astype(np.uint8)
    el=lambda n:cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(n,n)); sag=np.zeros_like(e); sag[:int(H*.74),int(W*.55):]=1
    dis=np.where(sag>0,cv2.dilate(e,el(95)),cv2.dilate(e,el(41))); ic=np.where(sag>0,cv2.erode(e,el(81)),cv2.erode(e,el(41)))
    t=np.full((H,W),cv2.GC_BGD,np.uint8); t[dis>0]=cv2.GC_PR_BGD; t[(e>0)&(dis>0)]=cv2.GC_PR_FGD; t[ic>0]=cv2.GC_FGD
    uc=t[:int(H*.74),int(W*.68):]; uc[uc==cv2.GC_BGD]=cv2.GC_PR_BGD                    # pelerinin ucu eskisinden uzun
    cv2.fillPoly(t,[(np.array([[457,42],[461,70],[466,138],[448,138],[453,70]])/.7).astype(np.int32)],cv2.GC_FGD)     # anten
    tk=t[::2,::2].copy(); cv2.grabCut(cv2.resize(im,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA),tk,None,np.zeros((1,65)),np.zeros((1,65)),6,cv2.GC_INIT_WITH_MASK)
    a=((tk==1)|(tk==3)).astype(np.uint8); n,l,st,_=cv2.connectedComponentsWithStats(a); a=(l==1+np.argmax(st[1:,4])).astype(np.float32)
    A=np.clip((cv2.GaussianBlur(cv2.resize(a,(W,H),interpolation=cv2.INTER_LINEAR),(0,0),2.2)-.5)/.36,0,1)
    k=(A>.97).astype(np.uint8); _,l=cv2.distanceTransformWithLabels(1-k,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); ys,xs=np.where(k>0)
    yer=np.zeros((l.max()+1,2),np.int32); yer[l[ys,xs]]=np.stack([ys,xs],1); q=yer[l]; g=im[q[...,0],q[...,1]].astype(np.float32)       # kenar rengi gövdeden
    mavi=np.clip((g[...,0]-g[...,2]-22)/40,0,1)*(1-((xx>W*.32)&(xx<W*.42)&(yy>H*.12)&(yy<H*.155)))      # vizör mavi kalır
    kir=np.dstack([g[...,2]*.62,g[...,2]*.62,g[...,0]]); g=g*(1-mavi[...,None])+kir*mavi[...,None]
    ys,xs=np.where(A>.02); x0,y1=xs.min(),ys.max()+1; y0=ys.min(); boy=(round((W-x0)*F),round((y1-y0)*F))
    o=cv2.resize(np.dstack([g*A[...,None],A*255])[y0:y1,x0:],boy,interpolation=cv2.INTER_AREA); al=o[...,3]/255; yaz('asker',o[...,:3]/np.maximum(al,1e-3)[...,None],al)
    print('ayak hizası (birim)',(y1/4+344)/K)
    u,v=np.mgrid[0:boy[1]//6,0:boy[0]//6].astype(np.float32); u=u/(boy[1]//6)*(y1-y0)+y0; v=v/(boy[0]//6)*(W-x0)+x0; y=lambda a,b,c:np.clip((c-a)/(b-a),0,1)**2*(3-2*np.clip((c-a)/(b-a),0,1))
    w=y(W*.66,W*1.02,v)*(1-y(H*.62,H*.74,u)*(v<W*.77)); cv2.imwrite(C+'pelerin.webp',np.clip(cv2.GaussianBlur(w,(0,0),3)*255,0,255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,95])

def ana():
    # satır: x 98..328, y 95..119 birim; dışına 1,4 birim
    s=kes('satir',96.6*K,93.6*K,329.4*K,120.4*K); h,w=s.shape[:2]; a=yuvarlak(h,w,.2*9,.5*9,w-.2*9,h-.4*9,26); yaz('satir',s,a)
    s=kes('ust',97.6*K,70*K,213.2*K,94*K); h,w=s.shape[:2]; yaz('secili',s,yuvarlak(h,w,12,14,w-8,h-10,14))
    s=kes('ust',213.6*K,70*K,329.6*K,94*K); h,w=s.shape[:2]
    x0,x1=[round((v*4-(213.6*K-296)*4)*F) for v in (700-296,752-296)]; q=np.linspace(0,1,x1-x0)[None,:,None]      # iki kişi simgesi silinir
    s[:,x0:x1]=s[:,x0-6:x0-2].mean(1,keepdims=True)*(1-q)+s[:,x1+2:x1+6].mean(1,keepdims=True)*q; yaz('yarim',s,yuvarlak(h,w,8,15,w-13,h-12,16))
    # çerçeve: üst ve alt köşelikler, ortası koyu
    X=(95*K,331*K); u=kes('ust',X[0],67.8*K,X[1],84*K); l=kes('alt',X[0],204*K,X[1],219.6*K); k=np.vstack([u,l]); h,w=k.shape[:2]; y,x=np.mgrid[0:h,0:w]
    U=lambda l:[((a/4+296-X[0])*p,(b/4+208-67.8*K)*p) for a,b in l]; L=lambda l:[((a/4+296-X[0])*p,len(u)+(b/4+606-204*K)*p) for a,b in l]
    def cok(l):
        m=np.zeros((h*4,w*4),np.uint8); cv2.fillPoly(m,[(np.array(l)*4).round().astype(np.int32)],255); return cv2.resize(m,(w,h),interpolation=cv2.INTER_AREA)/255.0
    ic=cok(U([(52,112),(92,68),(345,68),(360,76),(2650,76),(2665,70),(2905,70),(2958,122)])+L([(2955,262),(2912,311),(95,311),(55,270)]))[...,None]
    dis=cok(U([(20,85),(65,30),(378,30),(418,50),(2592,50),(2622,30),(2940,30),(2990,85)])+L([(2988,290),(2938,345),(2630,345),(2600,326),(400,326),(380,345),(75,345),(22,293)]))
    k=k*(1-ic)+np.float32([38,27,19])*(1.12-.3*(y/h)[...,None])*ic; yaz('kutu',k,dis)
    # harita: tarama ışını ve nokta sırası silinir, ikisini de oyun çizer
    s=kes('harita',15.6*K,91.6*K,86.4*K,197.4*K); h,w=s.shape[:2]; c=np.float32([(160.5-15.6*K)*p,(425-91.6*K)*p]); y,x=np.mgrid[0:h,0:w].astype(np.float32); r=np.hypot(x-c[0],y-c[1]); aci=np.arctan2(y-c[1],x-c[0])
    isin=((r<66*p)&(aci>-1.32)&(aci<-.72)).astype(np.float32); isin=np.maximum(isin,(r<7*p)*1.0); yan=cv2.warpAffine(s,np.float32([[1,0,0],[0,-1,2*c[1]]]),(w,h),flags=cv2.INTER_LINEAR); isin=cv2.GaussianBlur(isin,(0,0),4)[...,None]; s=s*(1-isin)+yan*isin
    y0=round((541-91.6*K)*p); y1=round((555-91.6*K)*p); d=y1-y0; q=np.linspace(0,1,d)[:,None,None]; s[y0:y1]=s[y0-3:y0-2]*(1-q)+s[y1+2:y1+3]*q
    yaz('harita',s,yuvarlak(h,w,2,2,w-3,h-3,3)*.96)

def logolar():
    for ad,kay,kod in (('logo','menu','tr'),('logo_en','menu_en','en')):
        g,A=logo(ad,kay); o=cv2.resize(np.dstack([g*A[...,None],A*255]).astype(np.float32),None,fx=F,fy=F,interpolation=cv2.INTER_AREA); al=o[...,3]/255; rgb=o[...,:3]/np.maximum(al,1e-3)[...,None]
        yaz('logo_'+kod,rgb,al)
if __name__=='__main__':
    for f in (sys.argv[1:] or ['logolar','asker','ana']): globals()[f]()
