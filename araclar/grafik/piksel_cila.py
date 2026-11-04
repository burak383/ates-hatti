"""v3.6: pixel-art finishing for the pictures drawn in code (bosses, eggs,
spores, wheels, story panels...). Drawn shapes came out flat, like vector
art; this gives them what a pixel artist would:

  * volume: light from the upper left - each shape gets a lit rim, a core
    tone and a shadow side, in a few clean bands with Bayer dithering
    between them (no smooth gradients),
  * hue shifting: highlights move toward warm yellow, shadows toward cool
    violet-blue (not just lighter / darker),
  * selective outline ("selout"): the outer edge is a dark version of the
    colour next to it instead of black, and colour areas inside get a
    one-pixel darker seam where they meet,
  * texture: a little speckle in large flat areas (organic or metal),
  * specular dots on the brightest, roundest spots.

    import piksel_cila
    im = piksel_cila.isle(im, doku='organik')     # 'organik', 'metal', 'tas', None
"""
import colorsys

import numpy as np
from PIL import Image
from scipy import ndimage

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def _hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rc = np.where(m, (mx - r) / np.where(m, d, 1), 0)
    gc = np.where(m, (mx - g) / np.where(m, d, 1), 0)
    bc = np.where(m, (mx - b) / np.where(m, d, 1), 0)
    h = np.where(r == mx, bc - gc, np.where(g == mx, 2.0 + rc - bc, 4.0 + gc - rc))
    h = (h / 6.0) % 1.0
    h = np.where(m, h, 0)
    s = np.where(mx > 1e-6, d / np.where(mx > 1e-6, mx, 1), 0)
    return h, s, mx


def _rgb(h, s, v):
    i = np.floor(h * 6).astype(int) % 6
    f = h * 6 - np.floor(h * 6)
    p = v * (1 - s)
    q = v * (1 - s * f)
    t = v * (1 - s * (1 - f))
    out = np.stack([
        np.choose(i, [v, q, p, p, t, v]),
        np.choose(i, [t, v, v, q, p, p]),
        np.choose(i, [p, p, t, v, v, q])], -1)
    return out


def _hue_toward(h, target, k):
    d = ((target - h + 0.5) % 1.0) - 0.5
    return (h + d * k) % 1.0


def isle(im, doku='organik', guc=1.0, seed=1, isik=(-0.6, -0.8), dis_hat=True, ic_hat=True):
    a = np.asarray(im.convert('RGBA')).astype(np.float64) / 255.0
    rgb = a[..., :3].copy()
    al = a[..., 3]
    mask = al > 0.5
    if not mask.any():
        return im
    H, W = mask.shape
    h, s, v = _hsv(rgb)

    # --- volume from the silhouette: a height field from the distance to
    # the edge, its slope against the light
    dist = ndimage.distance_transform_edt(mask)
    alt = np.minimum(dist, 10.0) / 10.0
    # ... and from each colour area (an eye, a plate, a lobe gets its own
    # roundness): distance to the nearest colour change
    q8 = np.round(rgb * 15).astype(int)
    key = q8[..., 0] * 256 + q8[..., 1] * 16 + q8[..., 2]
    sinir = ~mask.copy()
    for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        sinir |= key != np.roll(np.roll(key, dy, 0), dx, 1)
    bolge = ndimage.distance_transform_edt(~sinir)
    alt = 0.6 * alt + 0.4 * np.minimum(bolge, 6.0) / 6.0
    alt = ndimage.gaussian_filter(alt, 1.2)
    gy, gx = np.gradient(alt)
    lx, ly = isik
    dot = -(gx * lx + gy * ly)                        # >0 lit, <0 shadow
    nrm = np.sqrt(gx * gx + gy * gy) + 1e-6
    sh = np.clip(dot / (nrm.max() * 0.6 + 1e-6), -1, 1)
    # broad: the shadow side of the whole shape darker; rim light on the lit edge
    edge = np.clip(1.0 - dist / 6.0, 0, 1)
    sh = sh * (0.35 + 0.65 * edge)
    # quantise into bands with ordered dithering
    by = BAYER[np.arange(H)[:, None] % 4, np.arange(W)[None, :] % 4]
    steps = 3.0
    q = np.floor(sh * steps + (by - 0.5) * 0.9 + 0.5) / steps
    q = np.clip(q, -1, 1) * guc

    light = q > 0
    dark = q < 0
    k = np.abs(q)
    # hue shift: light toward warm yellow (0.14), dark toward cool violet (0.7)
    h2 = np.where(light, _hue_toward(h, 0.14, 0.18 * k), np.where(dark, _hue_toward(h, 0.70, 0.22 * k), h))
    s2 = np.where(light, s * (1 - 0.18 * k), np.where(dark, np.minimum(1, s * (1 + 0.15 * k) + 0.04 * k), s))
    v2 = np.where(light, v + (1 - v) * 0.42 * k, np.where(dark, v * (1 - 0.42 * k), v))

    # --- texture in large flat areas
    if doku:
        rnd = np.random.RandomState(seed)
        noise = rnd.rand(H, W)
        flat = ndimage.uniform_filter(v, 3)
        ici = (dist >= 3)
        if doku == 'organik':
            pore = (noise < 0.05) & ici
            v2 = np.where(pore, v2 * 0.8, v2)
            spec = (noise > 0.985) & ici & (q >= 0)
            v2 = np.where(spec, np.minimum(1, v2 + 0.12), v2)
        elif doku == 'metal':
            scr = (noise < 0.03) & ici
            v2 = np.where(scr, np.minimum(1, v2 * 1.15 + 0.03), v2)
            dent = (noise > 0.975) & ici
            v2 = np.where(dent, v2 * 0.82, v2)
        elif doku == 'tas':
            sp = (noise < 0.08) & ici
            v2 = np.where(sp, v2 * 0.86, v2)
            sp2 = (noise > 0.95) & ici
            v2 = np.where(sp2, np.minimum(1, v2 * 1.1), v2)
        del flat

    # --- seams between colour areas (inside)
    if ic_hat:
        lum = 0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]
        # a pixel next to a clearly brighter neighbour (below/right) gets darker
        nb = np.maximum(np.roll(lum, -1, 0), np.roll(lum, -1, 1))
        seam = mask & ((nb - lum) > 0.16) & (dist >= 2)
        v2 = np.where(seam, v2 * 0.72, v2)
        h2 = np.where(seam, _hue_toward(h2, 0.7, 0.1), h2)

    # --- selective outline: the edge pixels become a dark tone of themselves
    if dis_hat:
        # thin details (beads, tendril tips, wires) keep their colour: a
        # 1-2 pixel feature would otherwise become all outline
        kalin = ndimage.maximum_filter(dist, 5) >= 3.0
        rim = mask & (dist <= 1.01) & kalin
        h2 = np.where(rim, _hue_toward(h, 0.72, 0.25), h2)
        s2 = np.where(rim, np.minimum(1, s * 0.9 + 0.25), s2)
        v2 = np.where(rim, v * 0.32, v2)

    # --- specular dots on the most lit round spots
    hi = mask & (q >= 0.99 * guc) & (dist >= 3) & (dist <= 5)
    if hi.any():
        lab, n = ndimage.label(hi)
        for i in range(1, min(n, 40) + 1):
            ys, xs = np.nonzero(lab == i)
            if len(ys) >= 3:
                j = np.argmin(ys + xs)
                s2[ys[j], xs[j]] = s2[ys[j], xs[j]] * 0.3
                v2[ys[j], xs[j]] = 1.0

    out = _rgb(np.clip(h2, 0, 1), np.clip(s2, 0, 1), np.clip(v2, 0, 1))
    res = np.concatenate([out, al[..., None]], -1)
    res[~mask] = a[~mask]
    return Image.fromarray(np.round(res * 255).astype(np.uint8), 'RGBA')
