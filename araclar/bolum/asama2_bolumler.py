"""v3.5, 2. aşama "İstila": levels 11-20 (levels/bolum11.txt ... bolum20.txt).
# NOTE v3.6/v3.7: levels 11, 12, 16, 18, 19 were edited by hand after
# generation (mechanics, 2-tile pits) - regenerating them loses that.

Each level is put together from a few kinds of stretches (flat ground,
hills, pits with catwalks, pools, low ceilings, step platforms, arenas) in
its own order, with the creatures of its place:

  C yengeç   F sıçrayan  O ahtapot  Z salyangoz  X solucan  K kurbağa
  I balık    Q spor      P yumurta  A mayın      (game/enemies/yaratik.gd)
  E the level's hazard (fire vents, spore vents, acid drips, beams...)
  R S J N V B G U W L T D  the infected soldiers, eye-wasps, turrets... as
  in the first stage (enemy set "x", see araclar/grafik/dusmanlar_v2.py)
  M mid-boss, @ boss; 1-9, 0 weapon capsules; ! checkpoints

Rules kept everywhere (the player can do all of it): steps of at most 3
rows, gaps of at most 4 tiles, a checkpoint every ~40 tiles, nothing
standing on a landing spot, arenas of 26+ flat tiles without a ceiling.

    python3 asama2_bolumler.py [11 ...]
"""
import random
import sys

from tasarim import Harita

H = 20
G = 16

YARATIK = {'C': 0, 'F': 1, 'O': 2, 'Z': 3, 'X': 4, 'K': 5, 'I': 6, 'Q': 7, 'P': 8, 'A': 9}


class Bolum:
    def __init__(self, w, zemin='#', seed=1):
        self.h = Harita(w, H)
        self.w = w
        self.x = 0
        self.z = zemin
        self.d = []                 # enemies: (x, ch, y)
        self.rnd = random.Random(seed)
        self.son_bayrak = 0

    # ------------------------------------------------------- stretches --
    def duz(self, n, dusman=(), y=G):
        self.h.zemin(self.x, self.x + n - 1, y, self.z)
        self._yerlestir(self.x + 2, self.x + n - 2, dusman, y)
        self.x += n

    def tepe(self, n, yuk, dusman=()):
        """Up a slope, a plateau (n tiles), down again."""
        x = self.h.rampa_yukari(self.x, G, G - yuk)
        self.h.zemin(x, x + n - 1, G - yuk, self.z)
        self._yerlestir(x + 1, x + n - 2, dusman, G - yuk)
        x = self.h.rampa_asagi(x + n, G - yuk, G)
        self.x = x

    def cukur(self, n=3, kopru=False):
        """A pit (falling in kills); with a catwalk over it if kopru."""
        if kopru:
            self.h.kopru(self.x - 1, self.x + n, G - 3)
        self.x += n

    def havuz(self, n, ust='~', alt='w', dusman=()):
        self.h.bosalt(self.x, self.x + n - 1, G, H - 1)
        self.h.satir(self.x, self.x + n - 1, G, ust)
        self.h.blok(self.x, self.x + n - 1, G + 1, H - 1, alt)
        for d in dusman:
            ch, ox = d[0], d[1]
            self.d.append((self.x + ox, ch, d[2] if len(d) > 2 else G))
        self.x += n

    def lav(self, n, kopru=True):
        self.h.bosalt(self.x, self.x + n - 1, G, H - 1)
        self.h.satir(self.x, self.x + n - 1, G, '^')
        self.h.blok(self.x, self.x + n - 1, G + 1, H - 1, ';')
        if kopru:
            # stepping stones of catwalk over it
            for k in range(1, n - 1, 4):
                self.h.kopru(self.x + k, self.x + min(k + 2, n - 2), G - 2)
        self.x += n

    def basamak(self, n, dusman=(), ust=()):
        """Flat ground with two levels of catwalks over it."""
        self.h.zemin(self.x, self.x + n - 1, G, self.z)
        a = self.x + 2
        self.h.kopru(a, a + 5, G - 3)
        self.h.kopru(a + 6, a + 11, G - 6)
        self._yerlestir(self.x + 1, self.x + n - 2, dusman, G)
        for ch in ust:
            self.d.append((a + 8, ch, G - 7))
        self.x += n

    def tavan(self, n, dusman=(), duvar='W', zemin_ch='%'):
        """An interior: metal floor, a ceiling, back walls."""
        self.h.zemin(self.x, self.x + n - 1, G, zemin_ch)
        self.h.blok(self.x, self.x + n - 1, 3, 6, zemin_ch)
        self.h.duvar(self.x, self.x + n - 1, 7, G - 1, duvar)
        self.h.duvar(self.x, self.x + n - 1, 7, 7, 't')
        for xx in range(self.x + 3, self.x + n - 2, 9):
            self.h.duvar(xx, xx, 9, 10, 'v')
        self._yerlestir(self.x + 2, self.x + n - 3, dusman, G)
        self.x += n

    def adalar(self, n, dusman=()):
        """A chain of islands over a pit: 5 wide, 2 apart, a row up or down
        at a time (bot report: narrower ones left too little run-up)."""
        x = self.x
        ys = [G - 1, G - 2, G - 3, G - 2, G - 1]
        i = 0
        while x + 5 <= self.x + n:
            y = ys[i % len(ys)]
            self.h.kopru(x, x + 4, y)
            if i < len(dusman) and dusman[i]:
                self.d.append((x + 2, dusman[i], y - 1))
            x += 7
            i += 1
        self.x += n

    def arena(self, n, kim, zemin_ch=None):
        self.h.zemin(self.x, self.x + n - 1, G, zemin_ch or self.z)
        self.d.append((self.x + n - 9, kim, G - 1))
        self.x += n

    # ----------------------------------------------------------- helpers --
    def bayrak(self):
        self.d.append((self.x - 2, '!', None))

    def kapsul(self, ch, y=G - 7):
        self.d.append((self.x, ch, y))

    def _yerlestir(self, x0, x1, dusman, y):
        if not dusman:
            return
        bos = list(range(x0, max(x0 + 1, x1)))
        adim = max(1, len(bos) // (len(dusman) + 1))
        for i, ch in enumerate(dusman):
            xx = bos[min(len(bos) - 1, (i + 1) * adim)]
            self.d.append((xx, ch, None if ch not in 'UWQOA' else y - 6))

    def sus(self, chars, sik=7):
        """Decorations along the ground, where nothing else stands."""
        dolu = {d[0] for d in self.d}
        for xx in range(2, self.w - 2, sik):
            if xx in dolu:
                continue
            gy = self.h.zemin_ust(xx)
            if gy is not None and gy == G and self.h.get(xx, G - 1) == '.':
                self.h.koy(xx, self.rnd.choice(chars))

    def yaz(self, n, header):
        # the level ends where the last arena ends
        if self.x < self.w:
            self.h.Z = [r[:self.x] for r in self.h.Z]
            self.h.A = [r[:self.x] for r in self.h.A]
            self.h.w = self.x
            self.d = [e for e in self.d if e[0] < self.x]
        for e in self.d:
            xx, ch, yy = e
            self.h.koy(xx, ch, yy)
        self.h.yaz('bolum%d.txt' % (n + KAYMA), header)


# v5.3: 8. sıraya tekne bölümü (Nehir Geçidi) girdi; bu aşamanın bölümleri
# içeride 11-20 diye anılır ama 12-21 olarak yazılır.
KAYMA = 1


def baslik(n, ad, tema, muzik, boss_muzik, aciklama, dusman, ek=''):
    sat = ['# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)',
           '# %d. bölüm (2. aşama "İstila"): %s' % (n + KAYMA, aciklama),
           'ad: BÖLÜM %d' % (n + KAYMA), 'alt_baslik: %s' % ad, 'tema: %s' % tema,
           'muzik: %s' % muzik, 'boss_muzik: %s' % boss_muzik]
    if ek:
        sat += ek.strip().split('\n')
    for ch, tur in dusman.items():
        sat.append('dusman: %s = %s' % (ch, tur))
    return '\n'.join(sat) + '\n'


def yaratiklar(*harfler):
    return {ch: 'yaratik %d' % YARATIK[ch] for ch in harfler}


# --------------------------------------------------------------- levels --

def b11():
    b = Bolum(236, '#', 11)
    b.d.append((3, '*', None))
    b.duz(16, 'RC')
    b.tepe(8, 3, 'N')
    b.duz(10, 'PU')
    b.cukur(3)
    b.duz(12, 'ERX')
    b.kapsul('2')
    b.bayrak()
    b.lav(9)
    b.duz(14, 'CJN')
    b.basamak(16, 'RE', 'U')
    b.cukur(4, True)
    b.duz(12, 'PSX')
    b.bayrak()
    b.kapsul('8')
    b.tepe(10, 2, 'VC')
    b.duz(10, 'EUR')
    b.lav(9)
    b.duz(14, 'BXC')
    b.kapsul('6')
    b.duz(10, 'R')
    b.bayrak()
    b.arena(32, '@')
    b.sus('adgh', 6)
    d = yaratiklar('C', 'P', 'X')
    d['E'] = 'alev_jeti 0'
    d['@'] = 'boss_tohum_kovani 0'
    d['8'] = 'flying_capsule 11'          # v5.4: B sekmeli bomba
    b.yaz(11, baslik(11, 'DÜŞÜŞ BÖLGESİ', 'dusus', 'istila', 'boss_kovan',
                     'yanan orman, meteor kraterleri, ilk tohumlar. E: kraterlerin alev ağızları.', d,
                     'asagi_kaydir: evet\nhava: kivilcim'))


def b12():
    b = Bolum(250, '#', 12)
    b.z = '%'
    b.d.append((3, '*', None))
    b.duz(14, 'RZ')
    b.cukur(3)
    b.duz(14, 'NQE')
    b.basamak(16, 'RG', 'U')
    b.bayrak()
    b.kapsul('3')
    b.tavan(22, 'SZBE')
    b.duz(10, 'QU')
    b.cukur(4, True)
    b.bayrak()
    b.arena(30, 'M')
    b.duz(10, 'RV')
    b.tepe(10, 3, 'NZ')
    b.kapsul('9')
    b.duz(12, 'QEU')
    b.cukur(3)
    b.tavan(18, 'BSZ')
    b.duz(8, 'R')
    b.bayrak()
    b.arena(32, '@')
    b.sus('ijm', 9)
    d = yaratiklar('Z', 'Q')
    d['E'] = 'gaz_bacasi 0'
    d['M'] = 'ara_kristal_dev 0'
    d['@'] = 'boss_yuruyen_kovan 0'
    b.yaz(12, baslik(12, 'KARANTİNA ŞEHRİ', 'karantina', 'bolum4', 'boss3',
                     'boşaltılmış şehir; spor bacaları (E), tükürgen salyangozlar, sporlar.', d,
                     'asagi_kaydir: evet\nhava: yaprak; yagmur'))


def b13():
    b = Bolum(240, '%', 13)
    b.d.append((3, '*', None))
    b.tavan(16, 'RC')
    b.havuz(8, dusman=[('I', 4, G)])
    b.tavan(16, 'KEP')
    b.bayrak()
    b.havuz(10, dusman=[('I', 3, G), ('O', 6, G - 6)])
    b.duz(12, 'XCN')
    b.kapsul('2')
    b.basamak(16, 'KE', 'O')
    b.havuz(9, dusman=[('I', 5, G)])
    b.bayrak()
    b.tavan(20, 'PRXE')
    b.havuz(8)
    b.duz(12, 'KC')
    b.kapsul('9')
    b.tavan(16, 'SXE')
    b.havuz(7, dusman=[('I', 3, G)])
    b.duz(8, 'R')
    b.bayrak()
    b.arena(34, '@', '%')
    d = yaratiklar('C', 'O', 'X', 'K', 'I', 'P')
    d['E'] = 'dusen 3'
    d['@'] = 'boss_kanal_yiyici 0'
    b.yaz(13, baslik(13, 'KANALLAR', 'kanal', 'bolum7', 'boss_kovan',
                     'kanalizasyon: yüzülen sular, tavandan damlayan asit (E), kurbağa adamlar.', d,
                     'asagi_kaydir: evet'))


def b14():
    b = Bolum(248, '%', 14)
    b.d.append((3, '*', None))
    b.duz(12, 'RK')
    b.havuz(12, dusman=[('A', 3, G - 1), ('I', 8, G)])
    b.duz(10, 'LO')
    b.havuz(10, dusman=[('I', 4, G), ('A', 7, G - 1)])
    b.bayrak()
    b.tavan(18, 'KZE')
    b.kapsul('3')
    b.adalar(22, ['K', '', 'O'])
    b.duz(8, '')
    b.bayrak()
    b.arena(30, 'M')
    b.duz(10, 'RZ')
    b.havuz(14, dusman=[('A', 3, G - 1), ('I', 7, G), ('A', 11, G - 1)])
    b.kapsul('8')
    b.tavan(18, 'KLE')
    b.havuz(8, dusman=[('I', 4, G)])
    b.duz(8, 'R')
    b.bayrak()
    b.arena(34, '@')
    d = yaratiklar('K', 'O', 'Z', 'I', 'A')
    d['E'] = 'elektrik_zemin 3'
    d['M'] = 'ara_kurbaga_kral 0'
    d['@'] = 'boss_derin_kraken 0'
    d['3'] = 'flying_capsule 10'          # v5.4: Z zincir şimşek
    b.yaz(14, baslik(14, 'BATIK ÜS', 'batik', 'bolum6', 'boss4',
                     'su basmış deniz üssü: mayınlar (A), sıçrayan balıklar (I), kısa devre zeminler (E).', d,
                     'asagi_kaydir: evet'))


def b15():
    b = Bolum(240, '#', 15)
    b.d.append((3, '*', None))
    b.duz(14, 'CF')
    b.tepe(8, 3, 'X')
    b.duz(12, 'PUE')
    b.adalar(21, ['F', 'C', ''])
    b.duz(6, '')
    b.bayrak()
    b.kapsul('2')
    b.duz(14, 'OXC')
    b.lav(9)
    b.basamak(16, 'FE', 'O')
    b.duz(10, 'PC')
    b.bayrak()
    b.kapsul('9')
    b.tepe(10, 3, 'FX')
    b.duz(12, 'EUC')
    b.adalar(21, ['', 'F', 'C'])
    b.duz(10, 'P')
    b.kapsul('6')
    b.bayrak()
    b.arena(34, '@')
    b.sus('nmj', 8)
    d = yaratiklar('C', 'F', 'O', 'X', 'P')
    d['E'] = 'dusen 0'
    d['@'] = 'boss_ana_yengec 0'
    b.yaz(15, baslik(15, 'KOVAN MAĞARASI', 'magara', 'bolum3', 'boss_kovan',
                     'mor mağaralar: kristal sarkıtlar (E), sıçrayanlar, yengeçler, yumurtalar.', d,
                     'asagi_kaydir: evet'))


def b16():
    b = Bolum(250, '#', 16)
    b.d.append((3, '*', None))
    b.duz(14, 'FZ')
    b.tepe(10, 3, 'Q')
    b.duz(12, 'XUE')
    b.havuz(8, dusman=[('K', 4, G)])
    b.duz(12, 'ZF')
    b.bayrak()
    b.kapsul('3')
    b.adalar(21, ['F', '', 'K'])
    b.duz(8, 'Q')
    b.bayrak()
    b.arena(30, 'M')
    b.duz(12, 'XUZ')
    b.basamak(16, 'FE', 'Q')
    b.kapsul('8')
    b.tepe(10, 3, 'Z')
    b.duz(12, 'EQK')
    b.bayrak()
    b.arena(36, '@')
    b.sus('agdhrz', 5)
    d = yaratiklar('F', 'Z', 'Q', 'X', 'K')
    d['E'] = 'gaz_bacasi 0'
    d['M'] = 'ara_dev_salyangoz 0'
    d['@'] = 'boss_orman_ruhu 0'
    b.yaz(16, baslik(16, 'YABAN ORMAN', 'yaban', 'bolum5', 'boss5',
                     'kovanın yeşerttiği dev orman: spor bacaları (E), sporlar, salyangozlar.', d,
                     'asagi_kaydir: evet\nhava: yaprak'))


def b17():
    b = Bolum(244, '#', 17)
    b.d.append((3, '*', None))
    b.duz(14, 'RN')
    b.tepe(10, 3, 'T')
    b.duz(12, 'CEJ')
    b.cukur(4, True)
    b.duz(12, 'LFR')
    b.bayrak()
    b.kapsul('2')
    b.tavan(20, 'NBE', 'W', '%')
    b.duz(10, 'UC')
    b.tepe(8, 2, 'V')
    b.duz(12, 'ERF')
    b.bayrak()
    b.kapsul('0')
    b.basamak(16, 'LE', 'U')
    b.cukur(3)
    b.duz(14, 'RJC')
    b.tavan(16, 'BNE', 'W', '%')
    b.duz(8, '')
    b.bayrak()
    b.arena(34, '@')
    b.sus('stvpq', 7)
    d = yaratiklar('C', 'F')
    d['E'] = 'elektrik_zemin 4'
    d['@'] = 'boss_kadim_bekci 0'
    d['2'] = 'flying_capsule 11'          # v5.4: B sekmeli bomba
    b.yaz(17, baslik(17, 'KADİM KALINTI', 'kalinti', 'bolum8', 'boss_kovan',
                     'çölde kovanın eski izleri: enerji levhaları (E), kadim taretler.', d,
                     'asagi_kaydir: evet\nhava: kum'))


def b18():
    b = Bolum(240, '%', 18)
    b.d.append((3, '*', None))
    b.duz(14, 'RU')
    b.adalar(21, ['N', '', 'R'])
    b.duz(12, 'EQW')
    b.bayrak()
    b.kapsul('9')
    b.basamak(16, 'NE', 'U')
    b.adalar(21, ['', 'R', ''])
    b.duz(8, 'Q')
    b.bayrak()
    b.arena(30, 'M')
    b.duz(12, 'ERW')
    b.adalar(21, ['N', 'Q', ''])
    b.kapsul('8')
    b.duz(12, 'EUR')
    b.bayrak()
    b.arena(34, '@')
    d = yaratiklar('Q')
    d['E'] = 'kiris 0'
    d['M'] = 'ara_ele_gecmis_avci 0'
    d['@'] = 'boss_asansor_kapisi 0'
    b.yaz(18, baslik(18, 'YÖRÜNGE ASANSÖRÜ', 'asansor', 'bolum9', 'boss5',
                     'uzay asansörünün kabinleri: düşük yerçekimi, geçen kirişler (E: yat).', d,
                     'asagi_kaydir: evet\nyercekimi: 0.6 0:240'))


def b19():
    b = Bolum(248, '%', 19)
    b.d.append((3, '*', None))
    b.tavan(18, 'RCP', 'W')
    b.duz(10, 'UE')
    b.lav(9)
    b.tavan(18, 'NSOE', 'W')
    b.bayrak()
    b.kapsul('2')
    b.basamak(16, 'LC', 'U')
    b.duz(8, 'Q')
    b.bayrak()
    b.arena(30, 'M')
    b.tavan(18, 'VPE', 'W')
    b.lav(9)
    b.kapsul('9')
    b.duz(12, 'BXO')
    b.tavan(16, 'SCE', 'W')
    b.duz(8, '')
    b.bayrak()
    b.arena(34, '@')
    d = yaratiklar('C', 'P', 'O', 'Q', 'X')
    d['E'] = 'elektrik_zemin 4'
    d['M'] = 'ara_kovan_muhafizi 0'
    d['@'] = 'boss_kovan_cekirdegi 0'
    b.yaz(19, baslik(19, 'ANA GEMİ', 'anagemi', 'istila', 'boss4',
                     'canlı-makine koridorlar: elektrikli zeminler (E), her türden düşman.', d,
                     'asagi_kaydir: evet'))


def b20():
    b = Bolum(228, '#', 20)
    b.d.append((3, '*', None))
    b.duz(14, 'PC')
    b.lav(9)
    b.duz(12, 'FXE')
    b.adalar(21, ['F', 'O', ''])
    b.duz(10, 'PQ')
    b.bayrak()
    b.kapsul('3')
    b.basamak(16, 'CE', 'O')
    b.lav(9)
    b.duz(12, 'XPF')
    b.bayrak()
    b.kapsul('8')
    b.tepe(10, 3, 'Q')
    b.duz(12, 'ECX')
    b.kapsul('6')
    b.duz(8, '')
    b.bayrak()
    b.arena(36, '@')
    d = yaratiklar('C', 'F', 'O', 'Q', 'X', 'P')
    d['E'] = 'gaz_bacasi 0'
    d['@'] = 'boss_kovan_zihni 0'
    b.yaz(20, baslik(20, 'KIZIL KALP', 'kalp', 'bolum10', 'boss_son',
                     'kovanın kalbi: zehirli gaz (E), yumurtalar, son savaş.', d,
                     'asagi_kaydir: evet'))


BOLUMLER = {11: b11, 12: b12, 13: b13, 14: b14, 15: b15, 16: b16, 17: b17, 18: b18, 19: b19, 20: b20}

if __name__ == '__main__':
    for n in [int(a) for a in sys.argv[1:]] or list(BOLUMLER):
        BOLUMLER[n]()
