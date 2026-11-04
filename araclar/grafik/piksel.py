"""Small pixel-art toolkit: ASCII drawings -> PIL images.

Each drawing is a block of text where every character is one pixel. '.' and
' ' are transparent, other characters are looked up in a palette dict
(char -> (r, g, b)). Parts can be outlined automatically and composited at
offsets relative to an origin, which is how the characters are built.
"""
from PIL import Image

OUTLINE = (14, 12, 22)


def hexc(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def rows(text):
    lines = [l.rstrip('\n') for l in text.strip('\n').split('\n')]
    # allow indentation in source: strip common leading whitespace
    pad = min((len(l) - len(l.lstrip(' ')) for l in lines if l.strip()), default=0)
    lines = [l[pad:] for l in lines]
    w = max(len(l) for l in lines)
    return [l.ljust(w, '.') for l in lines]


class Part:
    """A drawing with an anchor: pixel (ax, ay) of the drawing is placed at
    the requested position when composited."""

    def __init__(self, text, pal, anchor=(0, 0), outline=True):
        self.rows = rows(text)
        self.pal = pal
        self.anchor = anchor
        self.outline = outline

    def image(self):
        h = len(self.rows)
        w = len(self.rows[0])
        im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        px = im.load()
        for y, r in enumerate(self.rows):
            for x, ch in enumerate(r):
                if ch in '. ':
                    continue
                if ch not in self.pal:
                    raise KeyError('palette has no %r' % ch)
                c = self.pal[ch]
                px[x, y] = (c[0], c[1], c[2], 255)
        return im

    def flipped(self):
        p = Part('\n'.join(r[::-1] for r in self.rows), self.pal,
                 (len(self.rows[0]) - 1 - self.anchor[0], self.anchor[1]), self.outline)
        return p


def outlined(im, color=OUTLINE, diagonal=False):
    """1 px outline around the opaque pixels (grows the image by 1 on each side)."""
    w, h = im.size
    out = Image.new('RGBA', (w + 2, h + 2), (0, 0, 0, 0))
    out.paste(im, (1, 1))
    src = out.load()
    res = out.copy()
    dst = res.load()
    nb = [(-1, 0), (1, 0), (0, -1), (0, 1)]
    if diagonal:
        nb += [(-1, -1), (1, -1), (-1, 1), (1, 1)]
    for y in range(h + 2):
        for x in range(w + 2):
            if src[x, y][3]:
                continue
            for dx, dy in nb:
                xx, yy = x + dx, y + dy
                if 0 <= xx < w + 2 and 0 <= yy < h + 2 and src[xx, yy][3]:
                    dst[x, y] = color + (255,)
                    break
    return res


class Canvas:
    """A frame being built around an origin (ox, oy) inside a w x h image."""

    def __init__(self, w=64, h=64, ox=32, oy=32):
        self.im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        self.ox = ox
        self.oy = oy

    def put(self, part, x, y, flip=False):
        """Composite `part` with its anchor at (x, y) relative to the origin."""
        if flip:
            part = part.flipped()
        im = part.image()
        ax, ay = part.anchor
        if part.outline:
            im = outlined(im)
            ax += 1
            ay += 1
        self.im.alpha_composite(im, (self.ox + x - ax, self.oy + y - ay))
        return self

    def paste_image(self, im, x, y):
        self.im.alpha_composite(im, (self.ox + x, self.oy + y))
        return self

    def pixel(self, x, y, c):
        self.im.putpixel((self.ox + x, self.oy + y), tuple(c) + (255,))


def recolor(im, mapping):
    """Swap exact colours (rgb -> rgb)."""
    im = im.copy()
    px = im.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            r, g, b, a = px[x, y]
            if a and (r, g, b) in mapping:
                c = mapping[(r, g, b)]
                px[x, y] = (c[0], c[1], c[2], a)
    return im


def bbox_trim(im, ox, oy):
    """Crop transparent borders; returns (image, new origin)."""
    b = im.getbbox()
    if b is None:
        return Image.new('RGBA', (1, 1), (0, 0, 0, 0)), (0, 0)
    return im.crop(b), (ox - b[0], oy - b[1])


class Sheet:
    """Packs frames into one atlas. Frames keep their own size and origin."""

    def __init__(self, width=1024):
        self.width = width
        self.frames = {}   # key -> (image, ox, oy)

    def add(self, key, im, ox=32, oy=32, trim=True):
        if trim:
            im, (ox, oy) = bbox_trim(im, ox, oy)
        self.frames[key] = (im, ox, oy)

    def add_canvas(self, key, cv):
        self.add(key, cv.im, cv.ox, cv.oy)

    def build(self):
        # shelf packing, tallest first; identical images share one region
        items = sorted(self.frames.items(), key=lambda kv: (-kv[1][0].size[1], kv[0]))
        x = y = shelf = 0
        placed = {}
        index = {}
        regions = []
        for key, (im, ox, oy) in items:
            sig = (im.size, im.tobytes())
            if sig in placed:
                px_, py_ = placed[sig]
            else:
                w, h = im.size
                if x + w > self.width:
                    x = 0
                    y += shelf + 1
                    shelf = 0
                px_, py_ = x, y
                placed[sig] = (x, y)
                regions.append((im, x, y))
                x += w + 1
                shelf = max(shelf, h)
            index[key] = [px_, py_, im.size[0], im.size[1], ox, oy]
        total_h = y + shelf + 1
        h2 = 1
        while h2 < total_h:
            h2 *= 2
        atlas = Image.new('RGBA', (self.width, h2), (0, 0, 0, 0))
        for im, x, y in regions:
            atlas.paste(im, (x, y))
        return atlas, index


def preview(frames, scale=4, cols=8, cell=(64, 64), bg=(70, 90, 110)):
    """Grid preview of canvases/images (for checking the art by eye)."""
    n = len(frames)
    r = (n + cols - 1) // cols
    W, H = cell
    out = Image.new('RGBA', (cols * W, r * H), bg + (255,))
    for i, im in enumerate(frames):
        if isinstance(im, Canvas):
            im = im.im
        out.alpha_composite(im.crop((0, 0, min(W, im.size[0]), min(H, im.size[1]))),
                            ((i % cols) * W, (i // cols) * H))
    return out.resize((out.size[0] * scale, out.size[1] * scale), Image.NEAREST)
