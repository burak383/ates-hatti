"""Günün koşusu denetimi: ilk 10'un kayıtlarını indirir, oyunu ekransız çalıştırıp yeniden oynatır.
Puanı tutan "ONAYLI" olur. Tutmayan yalnız bildirilir; --sil ile listeden kaldırılır ve o gün yeniden yazılamaz.
Kayıt aynı sürümde ve aynı işlemci ailesinde kesin tutar; telefonda yapılmış bir kaydı silmeden önce telefonda da izle.

  YONETICI_ANAHTARI=... python3 araclar/kosu_denetle.py [--gun GUN] [--godot godot] [--adres URL] [--sil]
"""
import argparse, base64, json, os, re, subprocess, tempfile, time, urllib.request

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def iste(adres, govde):
    r = urllib.request.Request(adres + "/kosu/yonetim", json.dumps(govde).encode(),
                               {"Content-Type": "application/json", "X-Yonetici": os.environ["YONETICI_ANAHTARI"], "User-Agent": "kosu-denetle"})
    with urllib.request.urlopen(r, timeout=30) as c:
        return json.load(c)


def oynat(godot, kayit):
    with tempfile.NamedTemporaryFile(suffix=".ahk") as f:
        f.write(kayit)
        f.flush()
        c = subprocess.run([godot, "--headless", "--fixed-fps", "60", "--path", KOK, "--", "--sessiz", "--kosu-dogrula", f.name],
                           capture_output=True, text=True, timeout=3600)
    m = re.search(r"KOSU (TUTUYOR|TUTMUYOR) puan=(\d+) kayıttaki=\d+ kare=(\d+) ilk_fark=(-?\d+)", c.stdout)
    return (m[1], int(m[2]), int(m[3]), int(m[4])) if m else None


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--gun", type=int)
    a.add_argument("--godot", default="godot")
    a.add_argument("--adres", default="https://ates-hatti.ateshatti-58578.workers.dev")
    a.add_argument("--sil", action="store_true")
    a = a.parse_args()
    bugun = int(time.time() // 86400)
    for gun in [a.gun] if a.gun else [bugun - 1, bugun]:
        for i, s in enumerate(iste(a.adres, {"gun": gun})["liste"], 1):
            ad = f"{gun} {i:2d}. {s['ad']:16s} {s['puan']:7d}"
            if s["durum"] == 1:
                print(ad, "daha önce onaylandı")
                continue
            r = oynat(a.godot, base64.b64decode(s["kayit"])) if s["kayit"] else None
            if r is None:
                print(ad, "OKUNAMADI (kayıt yok, bozuk ya da başka sürüm:", s["surum"] + ")")
            elif r[0] == "TUTUYOR" and r[1] == s["puan"]:
                iste(a.adres, {"gun": gun, "kim": s["kim"], "karar": "onay"})
                print(ad, "ONAYLI")
            else:
                print(ad, f"TUTMUYOR: gerçek puan {r[1]}, ilk fark {r[3]}. adımda")
                if a.sil:
                    iste(a.adres, {"gun": gun, "kim": s["kim"], "karar": "sil"})
                    print(ad, "SİLİNDİ")


main()
