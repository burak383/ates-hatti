"""Real-ESRGAN (BSD-3) ile 4 kat büyütme (torch gerekir). Ağırlıklar github.com/xinntao/Real-ESRGAN sürümlerinden
SR_AGIRLIK klasörüne indirilir: RealESRGAN_x4plus_anime_6B.pth, realesr-general-x4v3.pth"""
import torch, torch.nn as nn, torch.nn.functional as F, numpy as np, os
torch.set_num_threads(2); D=os.environ.get("SR_AGIRLIK","/tmp/sr")+"/"
class VGG(nn.Module):
    def __init__(s,n):
        super().__init__(); b=[nn.Conv2d(3,64,3,1,1),nn.PReLU(64)]
        for _ in range(n): b+=[nn.Conv2d(64,64,3,1,1),nn.PReLU(64)]
        b+=[nn.Conv2d(64,48,3,1,1)]; s.body=nn.ModuleList(b)
    def forward(s,x):
        o=x
        for l in s.body: o=l(o)
        return F.pixel_shuffle(o,4)+F.interpolate(x,scale_factor=4,mode='nearest')
class RDB(nn.Module):
    def __init__(s,f=64,g=32):
        super().__init__()
        for i in range(5): setattr(s,f'conv{i+1}',nn.Conv2d(f+i*g,g if i<4 else f,3,1,1))
    def forward(s,x):
        c=[x]
        for i in range(4): c.append(F.leaky_relu(getattr(s,f'conv{i+1}')(torch.cat(c,1)),.2))
        return s.conv5(torch.cat(c,1))*.2+x
class RRDB(nn.Module):
    def __init__(s): super().__init__(); s.rdb1,s.rdb2,s.rdb3=RDB(),RDB(),RDB()
    def forward(s,x): return s.rdb3(s.rdb2(s.rdb1(x)))*.2+x
class Net(nn.Module):
    def __init__(s,n):
        super().__init__(); c=lambda a,b:nn.Conv2d(a,b,3,1,1); s.conv_first=c(3,64); s.body=nn.Sequential(*[RRDB() for _ in range(n)]); s.conv_body=c(64,64); s.conv_up1=c(64,64); s.conv_up2=c(64,64); s.conv_hr=c(64,64); s.conv_last=c(64,3)
    def forward(s,x):
        f=s.conv_first(x); f=f+s.conv_body(s.body(f)); L=lambda t:F.leaky_relu(t,.2)
        f=L(s.conv_up1(F.interpolate(f,scale_factor=2))); f=L(s.conv_up2(F.interpolate(f,scale_factor=2))); return s.conv_last(L(s.conv_hr(f)))
def model(ad):
    w=torch.load(D+ad+'.pth',weights_only=True,map_location='cpu'); w=w.get('params_ema',w.get('params',w))
    m=VGG(32) if 'general' in ad else VGG(16) if 'video' in ad else Net(6 if '6B' in ad else 23); m.load_state_dict(w); return m.eval().to(memory_format=torch.channels_last)
def buyut(m,rgb,p=192,k=16):
    h,w=rgb.shape[:2]; x=torch.from_numpy(np.pad(rgb,((k,k+(-h)%2),(k,k+(-w)%2),(0,0)),'reflect').astype(np.float32)/255).permute(2,0,1)[None]; o=np.zeros((h*4,w*4,3),np.uint8)
    with torch.inference_mode(), torch.autocast('cpu', dtype=torch.bfloat16, enabled='VGG' in type(m).__name__):
        for y in range(0,h,p):
            for z in range(0,w,p):
                hh,ww=min(p,h-y),min(p,w-z); r=m(x[:,:,y:y+hh+2*k,z:z+ww+2*k])[0].float().clamp(0,1).permute(1,2,0).numpy()
                o[y*4:(y+hh)*4,z*4:(z+ww)*4]=(r[k*4:(k+hh)*4,k*4:(k+ww)*4]*255+.5).astype(np.uint8)
    return o
