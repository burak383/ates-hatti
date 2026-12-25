"""12.51, 3. perde "Öteki Dünya": 22-27. bölümler.  python3 perde3_tasarla.py [22 ...]
asama2_bolumler.Bolum parçalarının üstüne: çöken köprü (cok), şalterli odalar (oda1, oda2), kuyu inişi, asılı adalar.
Sonra: godot --headless --path . -- --bolum-yap"""
import sys
from tasarim import Harita
from asama2_bolumler import Bolum, G, YARATIK


class B(Bolum):
    """satır sayısı ve zemin satırı değişebilen Bolum; başlıklar toplanır."""
    def __init__(s, w, zemin='#', tohum=1):
        super().__init__(w, zemin, tohum)
        s.coken, s.kapi, s.dur, s.bolge = [], [], [], []

    def yer(s, ad):
        s.bolge.append('%s %d' % (ad, s.x))

    def cok(s, n, bos=(), ust=''):
        """n karoluk çöken köprü; bos: (başlangıç, en) gerçek boşluklar."""
        s.h.satir(s.x, s.x + n - 1, G, '+')
        for a, en in bos:
            s.h.satir(s.x + a, s.x + a + en - 1, G, '.')
        s.coken.append('%d:%d' % (s.x, s.x + n))
        for i, ch in enumerate(ust):
            s.d.append((s.x + (i + 1) * n // (len(ust) + 1), ch, G - 8))
        s.x += n

    def _iki_kat(s, n):
        a, z = s.x, '%'
        s.h.zemin(a, a + n - 1, G, z)
        s.h.blok(a, a + n - 1, 0, 3, z)
        s.h.blok(a + 2, a + n - 1, 10, 11, z)
        s.h.duvar(a, a + n - 1, 4, G - 1, 'W')
        for xx in range(a + 3, a + n - 2, 8):
            s.h.duvar(xx, xx, 13, 14, 'v')
            s.h.duvar(xx, xx, 6, 7, 'n')
        return a

    def _merdiven(s, x):
        s.h.put(x, 10, '=')
        s.h.blok(x, x, 11, G - 1, '|')

    def oda1(s, alt='', ust=''):
        """Alt kapının şalteri üst katta; '=' kapaktan aşağı inilir."""
        a = s._iki_kat(26)
        s.h.blok(a + 23, a + 25, 4, 9, '%')
        s._merdiven(a + 5)
        s.h.bosalt(a + 13, a + 15, 10, 11)
        s.h.satir(a + 13, a + 15, 10, '=')
        s.kapi.append('%d:12:4>%d:8' % (a + 18, a + 21))
        s._koy(a, alt, ust)

    def oda2(s, alt='', ust=''):
        """İki kapı: alttakinin şalteri üstte, üsttekinin şalteri altta. Çıkış üst kattan."""
        a = s._iki_kat(26)
        s.h.blok(a + 24, a + 25, 12, G - 1, '%')
        s._merdiven(a + 3)
        s.h.bosalt(a + 7, a + 8, 10, 11)
        s.h.satir(a + 7, a + 8, 10, '=')
        s._merdiven(a + 14)
        s.kapi.append('%d:12:4>%d:8' % (a + 11, a + 11))
        s.kapi.append('%d:4:6>%d:14' % (a + 18, a + 21))
        s._koy(a, alt, ust)
        # üst kattan basamaklarla iniş
        for k in range(3):
            s.h.zemin(s.x, s.x + 3, 10 + 2 * k, '%')
            s.x += 4

    def _koy(s, a, alt, ust):
        s.dur.append('%d:%d' % (a, a + 24))
        for ox, ch in alt:
            s.d.append((a + ox, ch, G - 1))
        for ox, ch in ust:
            s.d.append((a + ox, ch, 9))
        s.x += 26

    def pres(s, n, xler, dusman=''):
        s.tavan(n, dusman)
        for i, ox in enumerate(xler):
            s.d.append((s.x - n + ox, '}', 7))

    def bant(s, n, ch, dusman=''):
        s.duz(n, dusman)
        s.h.satir(s.x - n + 2, s.x - 3, G, ch)

    def bitir(s, no, ad, tema, muzik, aciklama, dusman, ek='', sus='', sik=6):
        if sus:
            s.sus(sus, sik)
        b = ['# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)', '# %d. bölüm (3. perde "Öteki Dünya"): %s' % (no, aciklama),
             '# araclar/bolum/perde3_tasarla.py yazar.', 'ad: BÖLÜM %d' % no, 'alt_baslik: ' + ad, 'tema: ' + tema, 'muzik: ' + muzik,
             'boss_muzik: patron%d' % no, 'asagi_kaydir: evet', 'bolgeler: ' + ', '.join(s.bolge)]
        for k, v in (('coken', s.coken), ('kapi', s.kapi), ('kamera_dur', s.dur)):
            if v:
                b.append('%s: %s' % (k, ' '.join(v)))
        b += ek.strip().split('\n') if ek else []
        b += ['dusman: %s = %s' % kv for kv in dusman.items()]
        import asama2_bolumler
        asama2_bolumler.KAYMA = 0
        s.yaz(no, '\n'.join(b))


def y(*h):
    return {c: 'yaratik %d' % YARATIK[c] for c in h}


def b22():
    b = B(420, '#', 22)
    b.yer('kar'); b.d.append((3, '*', None))
    b.duz(16, 'RN'); b.tepe(9, 3, 'V'); b.duz(10, 'JR')
    b.cok(12); b.duz(8, 'N'); b.bayrak()
    b.tavan(20, 'RGR', zemin_ch='#')
    for ox in (4, 8, 13, 16):
        b.d.append((b.x - 20 + ox, 'E', 7))
    b.kapsul('2'); b.basamak(16, 'RT', 'U'); b.bayrak()
    b.arena(30, 'M')
    b.yer('kopru'); b.duz(8, ''); b.kapsul('8')
    b.cok(28, [(12, 2), (20, 2)], 'U'); b.duz(8, 'N'); b.bayrak()
    b.cok(36, [(8, 2), (16, 3), (26, 2)], 'UU'); b.duz(10, 'RV')
    b.yer('yarik'); b.kapsul('6'); b.duz(8, ''); b.bayrak()
    b.arena(34, '@')
    b.bitir(22, 'KIRIK UFUK', 'buzul', 'ufuk22', 'çöken buz köprüsünden yarığa kaçış.',
            {'E': 'dusen 0', 'M': 'ara_uy_avci 0', '@': 'boss_uy_tepegoz 0'}, 'hava: kar; tipi 16:34', 'kn', 8)


def b23():
    b = B(420, '%', 23)
    b.yer('cadde'); b.d.append((3, '*', None))
    b.duz(14, 'RV'); b.cukur(3); b.duz(14, 'NUR'); b.basamak(16, 'LR', 'U'); b.bayrak()
    b.yer('kapilar'); b.oda1([(9, 'R'), (22, 'N')], [(10, 'N'), (18, 'E')])
    b.yer('cadde2'); b.duz(8, ''); b.kapsul('3'); b.bayrak()
    b.arena(30, 'M')
    b.bant(16, '<', 'V'); b.cukur(4, True); b.duz(12, 'GR'); b.bayrak()
    b.yer('kapilar2'); b.oda2([(6, 'R'), (17, 'E')], [(10, 'N'), (21, 'R')])
    b.yer('meydan'); b.duz(10, 'RU'); b.kapsul('9'); b.cukur(3); b.duz(12, 'L'); b.bayrak()
    b.arena(34, '@')
    b.bitir(23, 'TERS ŞEHİR', 'neon', 'sehir23', 'iki katlı, şalterli kapılarla kapanan ayna şehir.',
            {'E': 'elektrik_zemin 2', 'M': 'ara_uy_kapici 0', '@': 'boss_uy_yurutec 0'}, 'hava: yagmur 0:47 125:150', 'gdkjn', 9)


def b24():
    b = B(420, '%', 24)
    def v(n, d=(), ku=0):
        """vagon ve ardındaki kaplin"""
        y0 = G - ku
        b.h.blok(b.x, b.x + n - 1, y0, 18, '%'); b._yerlestir(b.x + 2, b.x + n - 2, d, y0); b.x += n
        b.h.kopru(b.x, b.x + 2, G); b.x += 3
    b.yer('istasyon'); b.d.append((3, '*', None))
    v(16, 'RN'); v(18, 'XVK', 2); b.kapsul('5'); v(14, 'RJ'); b.bayrak()
    v(20, 'KTX'); v(16, 'BRU', 2); b.bayrak()
    b.h.blok(b.x, b.x + 29, G, 18, '%'); b.d.append((b.x + 21, 'M', G - 1)); b.x += 30; b.h.kopru(b.x, b.x + 2, G); b.x += 3
    b.yer('firtina'); v(16, 'RK'); b.bayrak(); b.kapsul('2'); v(18, 'XNX', 2); v(18, 'GKR'); b.bayrak(); v(14, 'KV', 2)
    b.yer('namlu'); b.kapsul('6'); v(12, ''); b.bayrak()
    b.h.blok(b.x, b.x + 35, G, 18, '%'); b.d.append((b.x + 26, '@', G - 1)); b.x += 36
    b.bitir(24, 'FIRTINA HATTI', 'tren', 'firtina24', 'fırtınada giden tren: yıldırım çeken zemin (X), sinyal kirişi (K), geri iten bora.',
            {'K': 'kiris 0', 'X': 'elektrik_zemin 20', 'M': 'ara_uy_firtina 0', '@': 'boss_uy_yildirim 0'}, 'hava: yagmur simsek; bora 60:76 144:160')


def b25():
    b = B(420, '#', 25)
    def ada(n, dy, d=(), bos=4):
        y0 = G + dy
        b.h.blok(b.x, b.x + n - 1, y0, y0 + 1, '#'); b.h.blok(b.x + 2, b.x + n - 3, y0 + 2, y0 + 2, '#')
        b._yerlestir(b.x + 1, b.x + n - 1, d, y0); b.x += n + bos
    b.yer('kiyi'); b.d.append((3, '*', None))
    b.duz(14, 'RN'); b.x += 3; ada(9, -2, 'V', 3); ada(8, -4, 'R', 5); ada(10, -1, 'YN', 3); b.duz(10, 'R'); b.bayrak()
    b.kapsul('3'); b.x += 4; ada(8, -3, 'NU'); b.x += 1
    b.d.append((b.x, ']', G - 1)); b.h.satir(b.x + 3, b.x + 5, G - 2, '-'); b.h.satir(b.x + 9, b.x + 11, G - 3, '-'); b.x += 14; ada(10, -3, 'VU'); b.duz(10, ''); b.bayrak()
    b.arena(30, 'M')
    b.yer('adalar'); b.x += 3; ada(9, -2, 'J'); ada(7, -5, 'N', 5); ada(9, -2, 'VO', 4); b.duz(10, 'RT'); b.bayrak()
    b.kapsul('8'); b.x += 4; ada(8, -3, 'U'); ada(10, -3, 'BN', 4)
    b.yer('halka'); b.duz(12, 'JG'); b.kapsul('6'); b.duz(6, ''); b.bayrak()
    b.arena(34, '@')
    d = y('O'); d.update({'Y': 'yumurta_taret 0', ']': 'yatay_platform 9', 'M': 'ara_uy_gok 0', '@': 'boss_uy_arcura 0'})
    b.bitir(25, 'ASILI ADALAR', 'kalinti', 'adalar25', 'düşük yerçekiminde kopmuş kalıntılar; uzun zıpla, uzun süzül.', d,
            'yercekimi: 0.62 11:300\nhava: yaprak', 'dm', 9)


def b26():
    H = 44
    b = B(420, '#', 26); b.h = Harita(420, H); g = [12]
    def duz(n, d='', lamba=(), tav=8):
        x, s = b.x, g[0]
        b.h.blok(x, x + n - 1, s, H - 1, '#'); b.h.blok(x, x + n - 1, 0, s - tav, '#')
        bos = list(range(x + 2, x + n - 1)); a = max(1, len(bos) // (len(d) + 1))
        for i, ch in enumerate(d):
            b.d.append((bos[min(len(bos) - 1, (i + 1) * a)], ch, s - (5 if ch in 'QO' else 1)))
        for o in lamba:
            b.d.append((x + o, 'l', s - 1))
        b.x += n
    def kuyu(derin, d=''):
        """Basamak basamak iniş: çıkıntılar sağa sola değişir."""
        x, s, n = b.x, g[0], 14
        b.h.blok(x, x + n - 1, s + derin, H - 1, '#'); b.h.blok(x, x + n - 1, 0, s - 8, '#')
        for k in range(derin // 3):
            c = x + (1 if k % 2 == 0 else 8)
            b.h.satir(c, c + 4, s + 2 + 3 * k, '-')
            if k < len(d) and d[k] != ' ':
                b.d.append((c + 2, d[k], s + 1 + 3 * k))
        g[0] = s + derin; b.x += n
    def bay():
        b.d.append((b.x - 2, '!', g[0] - 1))
    b.yer('agiz'); b.d.append((3, '*', g[0] - 1))
    duz(18, 'RN', (6, 15)); duz(14, 'CR', (12,)); kuyu(9, ' N'); b.yer('kuyu')
    duz(20, 'EZC', (2, 13)); bay(); b.d.append((b.x, '2', g[0] - 4)); duz(16, 'NQF', (9,)); kuyu(6)
    duz(18, 'REC', (3, 15)); bay(); duz(30, '', (3, 26), 12); b.d.append((b.x - 9, 'M', g[0] - 1))
    duz(12, 'F', (6,)); b.d.append((b.x, '3', g[0] - 4)); kuyu(9, ' N'); duz(20, 'CEZ', (2, 14)); bay()
    duz(18, 'NQR', (10,)); b.yer('dip'); b.d.append((b.x, '6', g[0] - 4)); duz(16, 'E', (4, 13)); bay()
    duz(36, '', (4, 18), 12); b.d.append((b.x - 10, '@', g[0] - 1))
    d = y('C', 'F', 'Z', 'Q'); d.update({'E': 'gaz_bacasi 0', 'M': 'ara_uy_salyangoz 0', '@': 'boss_uy_karanlik 0'})
    b.bitir(26, 'IŞIKSIZ KUYU', 'magara', 'kuyu26', 'karanlıkta aşağı iniş; fener, lambalar ve mermiler yol gösterir.', d, 'karanlik: 14:300')


def b27():
    b = B(420, '%', 27)
    b.yer('salon'); b.d.append((3, '*', None))
    b.duz(16, 'RV'); b.pres(20, (7, 14), 'RN'); b.duz(8, ''); b.bayrak()
    b.h.satir(b.x, b.x + 19, G + 1, '^'); b.h.blok(b.x, b.x + 19, G + 2, 19, ';'); b.cok(20, [(9, 2)], 'U'); b.duz(12, 'NTR'); b.kapsul('2')
    b.yer('duzenek'); b.oda1([(8, 'R')], [(10, 'N'), (18, 'E')]); b.duz(8, ''); b.bayrak()
    b.arena(30, 'M')
    b.bant(16, '<', 'LR'); x0 = b.x; b.lav(9); b.duz(8, 'N'); b.lav(9); b.duz(10, 'EV'); b.bayrak(); x1 = b.x
    b.kapsul('8'); b.pres(20, (6, 13), 'JR'); b.duz(10, 'GN')
    b.h.satir(b.x, b.x + 23, G + 1, '^'); b.h.blok(b.x, b.x + 23, G + 2, 19, ';'); b.cok(24, [(12, 2)], 'U')
    b.yer('taht'); b.duz(12, 'NLR'); b.kapsul('6'); b.duz(8, ''); b.bayrak()
    b.arena(36, '@')
    b.bitir(27, 'SIFIR NOKTASI', 'cekirdek', 'sifir27', 'bütün düzeneklerin birleştiği son yol.',
            {'E': 'elektrik_zemin 2', 'M': 'ara_uy_taht 0', '@': 'boss_uy_zihin 0'},
            'yercekimi: 0.65 %d:%d\nkaranlik: %d:%d\nhava: kivilcim' % (x0, x1, x1 + 2, x1 + 28))


if __name__ == '__main__':
    for n in sys.argv[1:] or ['22', '23', '24', '25', '26', '27']:
        globals()['b' + n]()
