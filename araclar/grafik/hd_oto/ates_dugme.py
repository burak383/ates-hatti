"""Ateş düğmesi: nano1280/ates.png -> assets/hd/arayuz/ates.webp (daire kesilir, beyaz zemin ve dış parıltı atılır)."""
import os
from PIL import Image, ImageDraw
B = os.path.dirname(os.path.abspath(__file__))
R = os.path.join(B, "../../..")
M, Y = 512, 317                     # merkez, dış yarıçap (piksel)
a = Image.open(os.path.join(B, "nano1280/ates.png")).convert("RGB")
m = Image.new("L", (4096, 4096), 0)
ImageDraw.Draw(m).ellipse([(M - Y) * 4, (M - Y) * 4, (M + Y) * 4, (M + Y) * 4], fill=255)
a.putalpha(m.resize((1024, 1024), Image.LANCZOS))
a.crop((M - Y - 1, M - Y - 1, M + Y + 1, M + Y + 1)).resize((512, 512), Image.LANCZOS).save(
    os.path.join(R, "assets/hd/arayuz/ates.webp"), quality=94, method=6)
