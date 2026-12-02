"""v5.53 P7: ses düzeyi ölçümü (BS.1770 K-ağırlıklı, kapılı) - efektler.py ve ölçüm betikleri kullanır.

lufs(x): kısa efektler için "etkin" ses düzeyi: 50 ms bloklar, tepe bloğun 20 dB altındakiler elenir
(sessiz kuyruk ve boşluk ortalamayı düşürmesin). Entegre LUFS ile birebir aynı değildir ama efektler
arası karşılaştırma için tutarlıdır.
"""
import math

import numpy as np
from scipy.signal import lfilter

SR = 44100


def kw(x, fs=SR):
    f0 = 1681.974450955533
    G = 3.999843853973347
    Q = 0.7071752369554196
    K = math.tan(math.pi * f0 / fs)
    Vh = 10 ** (G / 20)
    Vb = Vh ** 0.4996667741545416
    a0 = 1 + K / Q + K * K
    b = [(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0]
    a = [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]
    y = lfilter(b, a, x)
    f0 = 38.13547087602444
    Q = 0.5003270373238773
    K = math.tan(math.pi * f0 / fs)
    d = 1 + K / Q + K * K
    a = [1, 2 * (K * K - 1) / d, (1 - K / Q + K * K) / d]
    return lfilter([1, -2, 1], a, y)


def lufs(x, fs=SR):
    y = kw(x, fs)
    b = int(fs * 0.05)
    m = np.array([np.mean(y[i:i + b] ** 2) for i in range(0, max(1, len(y) - b + 1), b // 2)])
    L = -0.691 + 10 * np.log10(m + 1e-12)
    g = L > (L.max() - 20)
    return -0.691 + 10 * np.log10(np.mean(m[g]) + 1e-12)


def hedefe(x, hedef, tepe=0.89):
    """x'i hedef LUFS'a getirir; tepe `tepe`'yi aşarsa tanh ile yumuşak sınırlar (hafif doygunluk)."""
    def uygula(g):
        return tepe * np.tanh(x * g / tepe)
    g = 10 ** ((hedef - lufs(x)) / 20)
    lo, hi = g * 0.25, g * 8
    y = uygula(g)
    for _ in range(14):
        d = lufs(y) - hedef
        if abs(d) < 0.15:
            break
        if d < 0:
            lo = g
        else:
            hi = g
        g = math.sqrt(lo * hi) if hi / lo > 1.001 else g
        y = uygula(g)
    return y
