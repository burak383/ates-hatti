"""Sefer haritaları: çizim Real-ESRGAN ile 4 kat büyütülüp 3200 piksele indirilir (torch gerekir, bkz. sr.py).
harita.py NO RESİM [GENİŞLİK] -> assets/hd/haritaNO.jpg. GENİŞLİK piksel çizimin kendi ızgarasıdır (1. harita 800); verilmezse resim olduğu gibi büyür."""
import sys
import cv2
import cila, sr
no, yol = sys.argv[1:3]; a = cv2.imread(yol); w = int(sys.argv[3]) if len(sys.argv) > 3 else a.shape[1]
oran = a.shape[0]/a.shape[1]; a = cv2.resize(a, (w, round(w*oran)), interpolation=cv2.INTER_AREA)
b = sr.buyut(sr.model('RealESRGAN_x4plus_anime_6B'), a[..., ::-1])[..., ::-1]
cv2.imwrite(f'{cila.R}harita{no}.jpg', cv2.resize(b, (3200, round(3200*oran)), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_JPEG_QUALITY, 93])
