"""v5.45: oyun ici ekran goruntuleri (Xvfb :99). Her senaryo icin oyunu girdi dosyasiyla calistirir, F. karede pencere
resmini alir, ATES_OYUNCU_IZ izinden oyuncunun ekran konumunu bulup etrafini 4x kirpar; kareler tek sayfada birlesir.

    python3 oyun_ekran.py CIKTI_DIZIN [--karakter kamuflaj|mor] [senaryo ...]
"""
import csv
import os
import subprocess
import sys

from PIL import Image, ImageDraw

KOK = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))

# ad: (bolum, x, girdi satirlari, kare, ekstra argumanlar)
SEN = {
    "bekle": (1, 0, ["0 -"], 70, []),
    "kos_a": (1, 0, ["0 RIGHT"], 90, []), "kos_b": (1, 0, ["0 RIGHT"], 93, []), "kos_c": (1, 0, ["0 RIGHT"], 96, []),
    "kos_d": (1, 0, ["0 RIGHT"], 99, []), "kos_e": (1, 0, ["0 RIGHT"], 102, []), "kos_f": (1, 0, ["0 RIGHT"], 105, []),
    "kos_ates": (1, 0, ["0 RIGHT+B"], 92, []),
    "ates": (1, 0, ["60 B"], 64, []), "ates_ayakta2": (1, 0, ["60 B"], 67, []),
    "yukari": (1, 0, ["60 UP"], 80, []), "yukari_ates": (1, 0, ["60 UP+B"], 66, []),
    "capraz_yukari": (1, 0, ["60 RIGHT+UP+B"], 90, []),
    "capraz_asagi": (1, 0, ["60 RIGHT+DOWN+B"], 90, []),
    "yatis": (1, 0, ["60 DOWN"], 90, []), "yatis_ates": (1, 0, ["60 DOWN+B"], 66, []),
    "ziplama_a": (1, 0, ["60 A"], 72, []), "ziplama_b": (1, 0, ["60 A"], 80, []), "ziplama_c": (1, 0, ["60 A"], 92, []),
    "takla_a": (1, 0, ["60 RIGHT+A"], 70, []), "takla_b": (1, 0, ["60 RIGHT+A"], 78, []),
    "takla_c": (1, 0, ["60 RIGHT+A"], 86, []), "takla_d": (1, 0, ["60 RIGHT+A"], 96, []),
    "takla_e": (1, 0, ["60 RIGHT+A"], 106, []), "takla_f": (1, 0, ["60 RIGHT+A"], 116, []),
    "takla_ates_a": (1, 0, ["60 RIGHT+A+B"], 80, []), "takla_ates_b": (1, 0, ["60 RIGHT+A+B"], 100, []),
    "havada_ates_yukari": (1, 0, ["60 A+UP+B"], 76, []),
    "havada_capraz": (1, 0, ["60 A+RIGHT+UP+B"], 78, []),
    "havada_asagi": (1, 0, ["60 A+RIGHT+DOWN+B"], 78, []),
    "atil_a": (1, 0, ["60 C+RIGHT"], 63, []), "atil_b": (1, 0, ["60 C+RIGHT"], 68, []), "atil_c": (1, 0, ["60 C+RIGHT"], 73, []),
    "vurul": (1, 0, ["0 -"], 82, ["--vur-kare", "80"]),
    "olum_a": (1, 0, ["0 -"], 84, ["--ol-kare", "80"]), "olum_b": (1, 0, ["0 -"], 96, ["--ol-kare", "80"]),
    "olum_c": (1, 0, ["0 -"], 112, ["--ol-kare", "80"]), "olum_d": (1, 0, ["0 -"], 140, ["--ol-kare", "80"]),
    "merdiven_a": (2, 1140, ["20 DOWN"], 60, []), "merdiven_b": (2, 1140, ["20 DOWN"], 72, []),
    "merdiven_c": (2, 1140, ["20 DOWN"], 84, []), "merdiven_ates": (2, 1140, ["20 DOWN", "40 DOWN+B"], 60, []),
    "nm_ates": (1, 0, ["60 B"], 62, []), "nm_yukari": (1, 0, ["60 UP+B"], 62, []),
    "nm_capraz_yukari": (1, 0, ["60 RIGHT+UP+B"], 62, []), "nm_capraz_asagi": (1, 0, ["60 RIGHT+DOWN+B"], 62, []),
    "nm_kos": (1, 0, ["60 RIGHT+B"], 62, []), "nm_yatis": (1, 0, ["60 DOWN+B"], 62, []),
    "nm_havada": (1, 0, ["50 A", "70 A+B"], 72, []), "nm_havada_yukari": (1, 0, ["50 A", "70 A+UP+B"], 72, []),
    "nm_su": (1, 600, ["0 RIGHT", "120 RIGHT+B"], 122, []),
    "su_a": (1, 600, ["0 RIGHT"], 120, []), "su_b": (1, 600, ["0 RIGHT"], 132, []), "su_ates": (1, 600, ["0 RIGHT+B"], 140, []),
    "su_yukari": (1, 600, ["0 RIGHT+UP+B"], 140, []),
}


OFS = 340      # dogus kalkani (~300 kare) bitsin


def calistir(ad, dizin, karakter):
    bolum, x, girdi, kare, ekstra = SEN[ad]
    kare += kare % 2
    girdi = ["0 -"] + ["%d %s" % (int(g.split()[0]) + OFS, g.split()[1]) for g in girdi if g.strip() != "0 -"]
    kare += OFS
    ekstra = list(ekstra)
    for j, e in enumerate(ekstra):
        if e in ("--vur-kare", "--ol-kare"):
            ekstra[j + 1] = str(int(ekstra[j + 1]) + OFS)
    gf = os.path.join(dizin, "_girdi_%s.txt" % ad)
    open(gf, "w").write("\n".join(girdi) + "\n")
    iz = os.path.join(dizin, "_iz_%s.csv" % ad)
    png = os.path.join(dizin, "_tam_%s.png" % ad)
    env = dict(os.environ, DISPLAY=":99", ATES_OYUNCU_IZ=iz)
    cmd = ["godot", "--path", KOK, "--resolution", "852x480", "--", "--windowed", "--bolum", str(bolum), "--x", str(x),
           "--sessiz", "--god", "--dusmansiz", "--input", gf, "--pencere-resmi", png, str(kare), "--frames", str(kare + 3)]
    if karakter:
        cmd += ["--karakter", karakter]
    cmd += ekstra
    if "--ol-kare" in ekstra or "--vur-kare" in ekstra:
        cmd.remove("--god")
    subprocess.run(cmd, env=env, capture_output=True, timeout=180)
    satir = None
    for r in csv.DictReader(open(iz)):
        if int(r["frame"]) == kare:
            satir = r
    if satir is None or not os.path.exists(png):
        return None, "?"
    im = Image.open(png).convert("RGB")
    sx = (float(satir["px"]) - float(satir["camx"])) * 2.0
    sy = (float(satir["py"]) - float(satir["camy"])) * 2.0
    box = (int(sx - 90), int(sy - 100), int(sx + 90), int(sy + 24))
    k = im.crop(box).resize((360, 248), Image.NEAREST)
    return k, "%s %s" % (satir["kare"], satir["durum"])


if __name__ == "__main__":
    dizin = sys.argv[1]
    os.makedirs(dizin, exist_ok=True)
    args = sys.argv[2:]
    karakter = None
    if "--karakter" in args:
        j = args.index("--karakter")
        karakter = args[j + 1]
        del args[j:j + 2]
    adlar = args or list(SEN)
    kareler = []
    for ad in adlar:
        k, et = calistir(ad, dizin, karakter)
        print(ad, et)
        if k is not None:
            d = ImageDraw.Draw(k)
            d.rectangle((0, 0, 359, 14), fill=(0, 0, 0))
            d.text((3, 2), "%s | %s" % (ad, et), fill=(255, 255, 255))
            k.save(os.path.join(dizin, "ss_%s.png" % ad))
            kareler.append(k)
    suffix = "_" + karakter if karakter else ""
    for j in range(0, len(kareler), 8):
        grup = kareler[j:j + 8]
        sh = Image.new("RGB", (360 * 4, 248 * 2), (20, 20, 20))
        for i, k in enumerate(grup):
            sh.paste(k, ((i % 4) * 360, (i // 4) * 248))
        sh.save(os.path.join(dizin, "sayfa%s_%d.png" % (suffix, j // 8 + 1)))
