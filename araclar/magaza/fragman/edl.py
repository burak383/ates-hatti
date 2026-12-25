# Kurgu: her parça (çekim, baştan atlanan kare, süre sn). Vuruş aralığı P, müziğin girişi T0.
P=0.48388983; FPS=60
E0=[('F01',0,1.55),(None,0,.30),('F02',0,1.90),('F03',0,1.70),('F04',0,1.00),('F05',0,1.80),(None,0,.25)]
T0=round(sum(x[2] for x in E0),4)
V=[('F10',2,6),('F11',2),('F12',2),('F13',2),('F14',3),('F15',1),('F16',1),('F17',1),('F18',2),('F20',5),('F21',3),
   ('F30',2),('F31',2),('F32',2),('F33',2),('F34',2),('F35',2),('F36',1),('F37',1),('F38',1),('F39',1)]
SON=3.6
def parcalar():
    r=[]; t=0.
    for a,s,d in E0: r.append((a,s,t,t+d)); t+=d
    b=0
    for a,n,*s in V: r.append((a,s[0] if s else 0,T0+b*P,T0+(b+n)*P)); b+=n
    r.append(('LOGO',0,T0+b*P,T0+b*P+SON)); return r
def vur(b): return T0+b*P
YAZI=[('2049',2.15,3.70,.255),('MAKİNELER AYAKLANDI',3.95,5.40,.30),('GERİYE TEK BİR HAT KALDI',6.60,8.20,.245),('VE KOVAN UYANDI',vur(21)+.12,vur(24)-.05,.20)]
if __name__=='__main__':
    for x in parcalar(): print(x[0],round(x[2],3),round(x[3]-x[2],3),'kare',round((x[3]-x[2])*60))
