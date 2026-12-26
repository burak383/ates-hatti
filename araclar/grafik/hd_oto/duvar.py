"""İç mekân arka duvarı -> assets/hd/karo/tas_duvar_doku.webp (256x256 birim, 8 piksel = 1 birim, dikişsiz) ve izgara.webp (16x16 birim).
İkisi de gri çizilir; cevre64.gd `_duvar` temanın kendi karosunun ortalama rengine boyar."""
import cv2, numpy as np, os
K = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../assets/hd/karo/'); N = 2048; r = np.random.default_rng(1271)

def gurultu(olcek, n=N):      # dikişsiz yumuşak gürültü, -1..1
    k = r.uniform(-1, 1, (olcek, olcek)).astype(np.float32); k = np.pad(k, 2, mode='wrap'); f = n//olcek
    b = cv2.resize(k, None, fx=f, fy=f, interpolation=cv2.INTER_CUBIC); return b[2*f:2*f+n, 2*f:2*f+n]

def tasla():
    z = np.full((N, N), .30, np.float32); derz = np.ones((N, N), np.float32); SIRA = 64
    for y in range(0, N, SIRA):
        kes = [0]
        while kes[-1] < N-150: kes.append(kes[-1]+int(r.integers(104, 200)))
        kes[-1] = N if N-kes[-1] < 104 else kes[-1]
        if kes[-1] != N: kes.append(N)
        kay = int(r.integers(0, 128))
        for a, b in zip(kes, kes[1:]):
            ton = 1+r.normal(0, .085); p = 5; j = r.integers(-3, 4, 8)
            kose = np.array([[a+p+9, y+p+j[0]], [b-p-9, y+p+j[1]], [b-p+j[2]//2, y+p+9], [b-p+j[3]//2, y+SIRA-p-9], [b-p-9, y+SIRA-p+j[4]], [a+p+9, y+SIRA-p+j[5]], [a+p+j[6]//2, y+SIRA-p-9], [a+p+j[7]//2, y+p+9]])+[kay, 0]
            w, h = b-a+40, SIRA+20; yerel = kose-[a+kay-20, y-10]
            m = np.zeros((h, w), np.uint8); cv2.fillPoly(m, [yerel.astype(np.int32)], 255, cv2.LINE_AA); m = cv2.GaussianBlur(m, (0, 0), 1.2).astype(np.float32)/255
            y_ = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 3); kabart = np.clip(y_/9, 0, 1); kabart = cv2.GaussianBlur(kabart, (0, 0), 2)
            gx = cv2.Sobel(kabart, cv2.CV_32F, 1, 0, ksize=3); gy = cv2.Sobel(kabart, cv2.CV_32F, 0, 1, ksize=3)
            yuz = ton*(1+.75*gy+.35*gx)
            if r.random() < .13:      # çatlak
                x0 = int(r.integers(35, max(36, w-35))); q = [(x0, 12)]
                while q[-1][1] < h*r.uniform(.45, .95): q.append((q[-1][0]+int(r.integers(-9, 10)), q[-1][1]+int(r.integers(6, 13))))
                c = np.zeros((h, w), np.float32); cv2.polylines(c, [np.array(q, np.int32)], False, 1.0, 2, cv2.LINE_AA); yuz *= 1-.5*c; yuz += .16*np.roll(c, 2, 1)*m
            for _ in range(int(r.integers(0, 4))):      # oyuk
                cv2.circle(yuz, (int(r.integers(25, w-25)), int(r.integers(18, h-18))), int(r.integers(2, 5)), float(ton*.84), -1, cv2.LINE_AA)
            xs = np.arange(a+kay-20, a+kay-20+w) % N; ys = np.arange(y-10, y-10+h) % N; ix = np.ix_(ys, xs)
            z[ix] = z[ix]*(1-m)+yuz*m
    z *= 1+.05*gurultu(256)+.05*gurultu(64)+.09*gurultu(8)+.07*gurultu(4)
    return z

def panel():      # metal temalar: perçinli sac levhalar
    z = np.full((N, N), .22, np.float32); SIRA = 256
    for y in range(0, N, SIRA):
        kes = [0]
        while N-kes[-1] > 576: kes.append(kes[-1]+int(r.choice([192, 256, 320, 384])))
        kes.append(N); kay = int(r.integers(0, 4))*64
        for a, b in zip(kes, kes[1:]):
            w, h = b-a, SIRA; t = 1+r.normal(0, .06); p = np.full((h, w), .22, np.float32)
            egim = np.linspace(1.07, .93, h, dtype=np.float32)[:, None]; m = np.zeros((h, w), np.uint8); cv2.rectangle(m, (5, 5), (w-6, h-6), 255, -1); m = cv2.GaussianBlur(m, (0, 0), 1).astype(np.float32)/255
            yuz = np.full((h, w), t, np.float32)*egim
            cv2.line(yuz, (7, 7), (w-8, 7), t*1.45, 3, cv2.LINE_AA); cv2.line(yuz, (7, 7), (7, h-8), t*1.25, 3, cv2.LINE_AA); cv2.line(yuz, (7, h-8), (w-8, h-8), t*.6, 4, cv2.LINE_AA); cv2.line(yuz, (w-8, 7), (w-8, h-8), t*.72, 4, cv2.LINE_AA)
            tur = r.random()
            if tur < .45:      # içe gömük alan
                cv2.rectangle(yuz, (38, 38), (w-39, h-39), t*.9, -1, cv2.LINE_AA); cv2.rectangle(yuz, (38, 38), (w-39, h-39), t*.62, 3, cv2.LINE_AA); cv2.line(yuz, (40, h-37), (w-38, h-37), t*1.3, 3, cv2.LINE_AA); cv2.line(yuz, (w-37, 40), (w-37, h-38), t*1.2, 3, cv2.LINE_AA)
            elif tur < .62:      # havalandırma yarıkları
                for i in range(4):
                    cv2.rectangle(yuz, (60, 78+i*28), (w-61, 90+i*28), t*.3, -1, cv2.LINE_AA); cv2.line(yuz, (60, 92+i*28), (w-61, 92+i*28), t*1.35, 2, cv2.LINE_AA)
            elif tur < .8: cv2.line(yuz, (w//2, 9), (w//2, h-9), t*.55, 4, cv2.LINE_AA); cv2.line(yuz, (w//2+4, 9), (w//2+4, h-9), t*1.25, 2, cv2.LINE_AA)
            for x in np.linspace(22, w-23, max(2, w//96)).astype(int):
                for y_ in (22, h-23): cv2.circle(yuz, (x, y_), 6, t*.6, -1, cv2.LINE_AA); cv2.circle(yuz, (x-1, y_-1), 5, t*1.3, -1, cv2.LINE_AA); cv2.circle(yuz, (x, y_), 3, t*1.05, -1, cv2.LINE_AA)
            for _ in range(int(r.integers(1, 5))):      # çizik
                x, y_ = int(r.integers(30, w-60)), int(r.integers(30, h-40)); cv2.line(yuz, (x, y_), (x+int(r.integers(10, 50)), y_+int(r.integers(-14, 15))), t*float(r.choice([.86, 1.13])), 1, cv2.LINE_AA)
            p = p*(1-m)+yuz*m; xs = np.arange(a+kay, b+kay) % N; z[np.ix_(np.arange(y, y+h), xs)] = p
    akinti = cv2.GaussianBlur(np.repeat(r.uniform(-1, 1, (1, N)).astype(np.float32), N, 0), (0, 0), 7, borderType=cv2.BORDER_WRAP if False else cv2.BORDER_REFLECT)
    z *= 1+.035*gurultu(256)+.06*gurultu(8)+.05*gurultu(4)+.12*akinti*np.clip(gurultu(8), 0, 1)
    return z

def izgara():
    n = 128; z = np.full((n, n), .55, np.float32); cv2.rectangle(z, (6, 6), (121, 121), 1.35, -1, cv2.LINE_AA); cv2.rectangle(z, (8, 118), (121, 121), .8, -1); cv2.rectangle(z, (118, 8), (121, 121), .95, -1)
    cv2.rectangle(z, (17, 17), (110, 110), .16, -1, cv2.LINE_AA)
    for y in range(22, 106, 17):      # eğik kanatlar: üstü aydınlık, altı gölge
        for i in range(10): z[y+i, 19:109] = 1.45-.085*i if i else 1.75
    for x, y in ((12, 12), (115, 12), (12, 115), (115, 115)): cv2.circle(z, (x, y), 3, 1.9, -1, cv2.LINE_AA); cv2.circle(z, (x+1, y+1), 2, .7, -1, cv2.LINE_AA)
    return cv2.GaussianBlur(z, (0, 0), .7)

if __name__ == '__main__':
    for ad, z in (('tas_duvar_doku', tasla()), ('metal_duvar_doku', panel()), ('izgara', izgara())):
        im = np.clip(z*110+.5, 0, 255).astype(np.uint8); cv2.imwrite(K+ad+'.webp', cv2.cvtColor(im, cv2.COLOR_GRAY2BGR), [cv2.IMWRITE_WEBP_QUALITY, 90]); print(ad, im.shape, round(float(im.mean()), 1), os.path.getsize(K+ad+'.webp')//1024, 'KB')
