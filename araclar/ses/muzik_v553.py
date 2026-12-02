"""v5.53 P7: 2. perde için altı yeni bölüm şarkısı (L8, L13, L15, L17, L19, L21).

Daha önce bu bölümler 1. perdenin şarkılarını (bolum1, bolum4, bolum6, bolum5, bolum9, bolum10) tekrar
çalıyordu. Burada her biri kendi temasına göre yazıldı; motor ve yardımcılar muzik.py'dendir
(muzik.py `kur(globals())` ile çağırır, böylece dairesel içe aktarma olmaz).

    nehir      L8  NEHİR GEÇİDİ     D mixolydian, 126 bpm: akan 16'lık arpej, açık orman nehri
    karantina  L13 KARANTİNA ŞEHRİ  F# minör, 112 bpm: boş şehir, seyrek yalancı, nöbet gibi bas, koro gitar
    batik      L15 BATIK ÜS         Bb minör, 104 bpm: sonar vuruşları, yavaş padler, batmış koridor
    yaban      L17 YABAN ORMAN      A minör (frig. dönüşlü), 142 bpm: davul ağırlıklı, kabile ritmi
    asansor    L19 YÖRÜNGE ASANSÖRÜ A majör, 128 bpm: yükselen arpejler, geniş padler, hafif gerçekdışı
    kalp       L21 KIZIL KALP       C# minör, 108 bpm: kalp atışı kick'i, ağır gitar, son savaş
Her biri: 2 ölçü giriş + 24 ölçü döngü.
"""


def kur(H):
    song, Inst = H['song'], H['Inst']
    arp_bar, pad_bar, power_bar, bass_bar, gtr_bar = (H[k] for k in ('arp_bar', 'pad_bar', 'power_bar', 'bass_bar', 'gtr_bar'))
    LEAD, HARM, BASS, GTR = H['LEAD'], H['HARM'], H['BASS'], H['GTR']
    ROCK, ROCK2, HALF, FILL, FILL2, GALLOP = (H[k] for k in ('ROCK', 'ROCK2', 'HALF', 'FILL', 'FILL2', 'GALLOP'))

    # --- bu şarkılara özel sesler ---
    FLUT = [Inst('tri', a=0.012, d=0.2, s=0.75, r=0.08, gate=0.95, vib=(0.2, 5.0, 0.12), vol=1.0),
            Inst('pulse', 0.25, a=0.004, d=0.18, s=0.62, r=0.06, gate=0.95, vib=(0.16, 5.5, 0.18), vol=0.9),
            Inst('pulse', 0.125, a=0.002, d=0.08, s=0.35, r=0.03, gate=0.7, vol=0.8)]
    SOLUK = [Inst('pulse', 0.5, a=0.02, d=0.3, s=0.7, r=0.25, gate=0.98, vib=(0.3, 4.2, 0.25), vol=0.8),
             Inst('pulse', 0.25, a=0.004, d=0.18, s=0.62, r=0.06, gate=0.95, vib=(0.16, 5.5, 0.18), vol=0.9),
             Inst('pulse', 0.125, a=0.002, d=0.08, s=0.35, r=0.03, gate=0.7, vol=0.8)]
    CAN = [Inst('sine', a=0.003, d=0.5, s=0.2, r=0.4, gate=0.9, vol=1.0),     # sonar çınlaması
           Inst('pulse', 0.5, a=0.02, d=0.3, s=0.7, r=0.25, gate=0.98, vib=(0.3, 4.2, 0.25), vol=0.8),
           Inst('pulse', 0.25, a=0.004, d=0.18, s=0.62, r=0.06, gate=0.95, vib=(0.16, 5.5, 0.18), vol=0.9)]

    TRIB = 't8 t8 u8 t8 u8 t8 u4 '
    TRIB2 = 'k8 t8 u8 t8 k8 t8 u8 s8 '
    TRIB3 = 'k8 h8 t8 h8 s8 t8 u8 u8 '
    PARLA = 'k8 h8 k8 h8 s8 h8 k8 h8 '
    PARLA2 = 'k8 h8 s8 h8 k8 h8 s8 o8 '
    KALP = 'k8 k8 h8 h8 s4 h8 h8 '
    KALP2 = 'k8 k8 h8 k8 s4 h8 o8 '
    KALPG = 'k8 k8 k8 k8 s8 h8 k8 s8 '

    # ------------------------------------------------------------ L8 nehir
    def nehir():
        A = ['D', 'D', 'C', 'C', 'G', 'G', 'A', 'A']
        B = ['Bm', 'G', 'D', 'A', 'Bm', 'G', 'A', 'A']
        C = ['G', 'A', 'D', 'D', 'C', 'G', 'A', 'A']
        lead = """
        v13 @0 l8
        r1 r1
        o5 d4 f+ a4 f+ e d | o5 e2 f+4 a4 | o5 g4 e c4 e g o6 c | o6 c2 o5 b4 g4 |
        o5 b4 g b o6 d4 c o5 b | o5 a2 g4 d4 | o5 e4 a o6 c+4 o5 a e a | o5 g2 e4 r4 |
        @1 o5 f+4 b o6 d4 c+ o5 b a | o5 b4 o6 d g g4 f+ d | o6 d2 f+4 e4 | o6 e4 c+ o5 a2 r |
        @0 o5 d4 f+ b4 a f+ d | o5 g4 b o6 d4 o5 b g b | o5 a4 o6 c+ e4 d c+ o5 a | o5 a2. r4 |
        @0 o6 d4. e g4 b a | o6 e4. c+ o5 a4 o6 c+ e | o6 f+2 d4 o5 a4 | o6 d2 f+4 e4 |
        o6 e4. g o7 c4 o6 g4 | o6 d4 g b4 a g d | o6 c+4 e a4 g e c+ | o6 e2 o5 a2 |
        """
        harm = 'v10 @0 ' + 'r1 r1 ' + ''.join(arp_bar(c, 62, (0, 1, 2, 3, 2, 1)) for c in A + B) + \
            '@1 v11 ' + ''.join(pad_bar(c, 62) for c in C)
        bass = 'v15 @0 ' + bass_bar('D', 'half', 38) * 2 + ''.join(bass_bar(c, 'drive', 38) for c in A) + \
            ''.join(bass_bar(c, 'drive', 38) for c in B) + ''.join(bass_bar(c, 'gallop', 38) for c in C)
        drums = 'v11 ' + HALF * 2 + (ROCK * 7 + FILL) + (ROCK2 * 7 + FILL2) + (ROCK * 3 + FILL2 + ROCK2 * 3 + FILL)
        tracks = [(lead, FLUT, 0.58), (harm, HARM, 0.42), (bass, BASS, 0.62), (drums, 'drums', 0.5)]
        return song(tracks, 126, loop_beat=8)

    # ------------------------------------------------------- L13 karantina
    def karantina():
        A = ['F#m', 'F#m', 'D', 'D', 'E', 'E', 'C#m', 'C#m']
        B = ['F#m', 'D', 'A', 'E', 'F#m', 'D', 'C#m', 'C#m']
        C = ['D', 'E', 'F#m', 'F#m', 'D', 'E', 'C#', 'C#']
        lead = """
        v13 @0 l8
        r1 r1
        @1 o5 f+2. a4 | o5 c+2 r4 e4 | o5 d2. f+4 | o5 e2 d4 o4 b4 |
        o4 g+2. b4 | o5 e2 r2 | o5 c+4 e g+ a g+ e c+ | o5 c+2. r4 |
        @2 o5 f+4 a o6 c+4 o5 a f+ c+ | o5 d4 f+ a4 f+ d f+ | o5 c+4 e a4 e c+ e | o4 b4 o5 e g+4 e o4 b g+ |
        @0 o5 f+4. a o6 c+4 e4 | o6 d4. c+ o5 a4 f+4 | o5 g+4 c+ e g+4 e c+ | o5 c+2 r2 |
        o5 a4. f+ d4 f+4 | o5 g+4. e b4 g+4 | o6 c+4. e f+4 e4 | o6 c+2 o5 a2 |
        o6 d4. c+ o5 a4 f+4 | o5 g+4 b o6 e4 d+ c+ o5 b | o5 c+4 e g+ o6 c+4 o5 g+ e | o5 c+2 @2 o5 c+8 e8 g+8 b8 |
        """
        harm = 'v10 @1 ' + 'r1 r1 ' + ''.join(pad_bar(c, 54) for c in A) + \
            '@0 ' + ''.join(arp_bar(c, 54, (0, 2, 1, 3)) for c in B) + 'v12 ' + ''.join(gtr_bar(c, i % 2, 42) for i, c in enumerate(C))
        bass = 'v15 @1 ' + bass_bar('F#m', 'half', 30) * 2 + ''.join(bass_bar(c, 'half', 30) for c in A) + \
            '@0 ' + ''.join(bass_bar(c, 'drive', 30) for c in B) + ''.join(bass_bar(c, 'gallop', 30) for c in C)
        drums = 'v11 ' + HALF * 2 + (HALF * 7 + FILL2) + (ROCK * 7 + FILL) + (ROCK2 * 3 + FILL2 + GALLOP * 3 + FILL)
        tracks = [(lead, SOLUK, 0.56), (harm, HARM, 0.45), (bass, BASS, 0.64), (drums, 'drums', 0.5)]
        return song(tracks, 112, loop_beat=8)

    # ------------------------------------------------------------ L15 batik
    def batik():
        A = ['A#m', 'A#m', 'F#', 'F#', 'G#', 'G#', 'A#m', 'F']
        B = ['A#m', 'G#', 'F#', 'F', 'A#m', 'G#', 'F', 'F']
        C = ['C#', 'D#', 'A#m', 'A#m', 'G#', 'F#', 'F', 'F']
        lead = """
        v13 @1 l8
        r1 r1
        o5 a+2 c+4 d+4 | o5 f2 d+4 c+4 | o5 c+2. o4 a+4 | o5 f+2 r2 |
        o5 g+4 b o6 d+4 c+ o5 b a+ | o5 g+2 r2 | o5 a+4 o6 c+ f4 d+ c+ o5 a+ | o5 a2 g4 f4 |
        @0 o5 a+4. o6 c+ f4 g+4 | o6 d+4 c+ o5 b4 g+ b o6 d+ | o6 c+4. o5 a+ f+4 a+4 | o5 a2 o6 c4 f4 |
        o6 c+4 d+ f4 d+ c+ o5 a+ | o5 b4 o6 d+ g+4 f+ d+ o5 b | o6 c4 f a4 g f c | o6 c2 r2 |
        @0 o6 f4. c+ g+4 f4 | o6 f4. d+ a+4 g4 | o6 c+4. d+ f4 a+4 | o6 g+2 f4 d+4 |
        o6 d+4. c+ o5 g+4 b4 | o5 a+4. f+ c+4 f+4 | o5 a4 o6 c f4 e d c | o5 a2 @2 o5 a8 c8 f8 a8 |
        """
        harm = 'v11 @2 ' + 'r1 r1 ' + ''.join(pad_bar(c, 58) for c in A) + \
            '@0 v10 ' + ''.join(arp_bar(c, 58, (0, 1, 2, 1)) for c in B) + 'v12 ' + ''.join(power_bar(c, 46) for c in C)
        bass = 'v15 @1 ' + bass_bar('A#m', 'half', 34) * 2 + ''.join(bass_bar(c, 'half', 34) for c in A) + \
            '@0 ' + ''.join(bass_bar(c, 'drive', 34) for c in B) + ''.join(bass_bar(c, 'gallop', 34) for c in C)
        drums = 'v11 ' + 'r1 r1 ' + (HALF * 7 + FILL2) + (HALF * 3 + ROCK * 4 + FILL) + (ROCK2 * 3 + GALLOP * 3 + FILL2 + FILL)
        # alıntı: giriş 2 ölçü sessiz davul (sonar); lead intro'da yok
        tracks = [(lead, CAN, 0.6), (harm, HARM, 0.46), (bass, BASS, 0.62), (drums, 'drums', 0.5)]
        return song(tracks, 104, loop_beat=8)

    # ------------------------------------------------------------ L17 yaban
    def yaban():
        A = ['Am', 'Am', 'G', 'G', 'F', 'F', 'E', 'E']
        B = ['Am', 'F', 'G', 'Em', 'Am', 'F', 'E', 'E']
        C = ['F', 'G', 'Am', 'Am', 'F', 'G', 'E', 'E']
        lead = """
        v13 @1 l8
        r1 r1
        o5 a4 o6 c e4 d c o5 a | o5 g2 e4 a4 | o5 g4 b o6 d4 c o5 b g | o5 a2 g4 d4 |
        o5 a4 o6 c f4 e c o5 a | o5 g2 f4 c4 | o5 g+4 b o6 e4 d o5 b g+ | o5 e2 r4 g+4 |
        @0 o6 e4. d c4 o5 a4 | o6 c4. o5 a f4 a4 | o5 b4. g d4 g4 | o5 e4 g b4 o6 e4 r |
        o5 e4 a o6 c4 o5 b a e | o5 f4 a o6 c4 o5 a f a | o5 g+4 b o6 e4 d o5 b g+ | o5 e2 @2 o5 e8 g+8 b8 o6 e8 |
        @0 o6 f4. e c4 o5 a4 | o6 d4. c o5 b4 g4 | o6 c4. e g4 e4 | o6 e2 c4 o5 a4 |
        o6 c4. d f4 e4 | o6 d4. e g4 d4 | o5 g+4 b o6 e4 g+ e d | o5 b2 g+4 e4 |
        """
        harm = 'v10 @0 ' + 'r1 r1 ' + ''.join(arp_bar(c, 57, (0, 2, 1, 3)) for c in A) + \
            '@1 v11 ' + ''.join(pad_bar(c, 57) for c in B) + '@0 v12 ' + ''.join(power_bar(c, 45) for c in C)
        bass = 'v15 @0 ' + bass_bar('Am', 'half', 33) * 2 + ''.join(bass_bar(c, 'gallop', 33) for c in A) + \
            ''.join(bass_bar(c, 'drive', 33) for c in B) + ''.join(bass_bar(c, 'gallop', 33) for c in C)
        drums = 'v12 ' + (TRIB * 2) + (TRIB * 3 + TRIB2 * 3 + FILL2 + FILL) + \
            (TRIB2 * 3 + TRIB3 * 3 + FILL + FILL2) + (TRIB3 * 3 + GALLOP * 3 + FILL + FILL2) + ''
        tracks = [(lead, SOLUK, 0.58), (harm, HARM, 0.44), (bass, BASS, 0.64), (drums, 'drums', 0.52)]
        return song(tracks, 142, loop_beat=8)

    # ------------------------------------------------------- L19 asansor
    def asansor():
        A = ['A', 'A', 'E', 'E', 'F#m', 'F#m', 'D', 'E']
        B = ['A', 'E', 'F#m', 'C#m', 'D', 'A', 'D', 'E']
        C = ['D', 'E', 'F#m', 'C#m', 'D', 'E', 'A', 'A']
        lead = """
        v13 @1 l8
        r1 r1
        o5 e4 a o6 c+4 e d c+ | o6 c+2 e4 d4 | o5 b4 o6 e g+4 f+ e d+ | o6 e2 g+4 f+4 |
        o6 c+4 f+ a4 g+ f+ e | o6 f+2 c+4 o5 a4 | o6 d4 f+ a4 f+ d f+ | o6 e2 o5 b4 g+4 |
        @0 o5 a4 o6 c+ e4 a e c+ | o5 g+4 b o6 e4 g+ e d+ | o6 c+4 f+ a4 f+ c+ o5 a | o5 g+4 o6 c+ e4 g+ e c+ |
        o6 d4 f+ a4 g f+ d | o6 c+4 e a4 e c+ o5 a | o6 d4. f+ a4 f+4 | o6 e2 r2 |
        @0 o6 a4. f+ d4 f+4 | o6 g+4. e o5 b4 o6 e4 | o6 a4. f+ c+4 f+4 | o6 g+4. e c+4 e4 |
        o6 f+4. d o5 a4 o6 d4 | o6 e4. d+ e4 g+4 | o6 a4. g+ e4 c+4 | o6 e2 @2 o5 a8 c+8 e8 a8 |
        """
        harm = 'v10 @1 ' + 'r1 r1 ' + ''.join(arp_bar(c, 64, (0, 1, 2, 3, 2, 1)) for c in A) + \
            '@0 v10 ' + ''.join(arp_bar(c, 62, (0, 2, 1, 3)) for c in B) + '@1 v11 ' + ''.join(pad_bar(c, 62) for c in C)
        bass = 'v14 @1 ' + bass_bar('A', 'half', 33) * 2 + ''.join(bass_bar(c, 'half', 33) for c in A) + \
            '@0 v15 ' + ''.join(bass_bar(c, 'drive', 33) for c in B) + ''.join(bass_bar(c, 'drive', 33) for c in C)
        drums = 'v11 ' + HALF * 2 + (PARLA * 7 + FILL2) + (PARLA2 * 7 + FILL) + (PARLA * 3 + FILL2 + PARLA2 * 3 + FILL)
        tracks = [(lead, FLUT, 0.56), (harm, HARM, 0.4), (bass, BASS, 0.6), (drums, 'drums', 0.48)]
        return song(tracks, 128, loop_beat=8)

    # ---------------------------------------------------------- L21 kalp
    def kalp():
        A = ['C#m', 'C#m', 'A', 'A', 'B', 'B', 'G#', 'G#']
        B = ['C#m', 'A', 'B', 'G#', 'C#m', 'A', 'B', 'B']
        C = ['A', 'B', 'C#m', 'C#m', 'A', 'B', 'G#', 'G#']
        lead = """
        v13 @1 l8
        r1 r1
        o5 c+2. e4 | o5 g+2 f+4 e4 | o5 e2. c+4 | o5 a2 g+4 e4 |
        o5 d+2. f+4 | o5 b2 a+4 f+4 | o5 g+4 b o6 d+4 c+ o5 b g+ | o5 g+2 r2 |
        @0 o5 c+4 e g+4 o6 c+ o5 g+ e | o5 c+4 e a4 g+ e c+ | o5 d+4 f+ b4 a+ f+ d+ | o5 b4 o6 d+ g+4 f+ d+ o5 b |
        o6 c+4. e g+4 e4 | o6 c+4. o5 a e4 a4 | o5 b4. a+ f+4 d+4 | o5 f+2 r2 |
        @0 o6 e4. c+ o5 a4 o6 c+4 | o6 d+4. f+ o5 b4 o6 f+4 | o6 g+4. e c+4 e4 | o6 c+2 o5 g+4 e4 |
        o6 e4. d+ c+4 o5 a4 | o6 d+4. c+ o5 b4 a+4 | o5 g+4 b o6 d+4 g+ f+ d+ | o6 d+2 o5 b4 g+4 |
        """
        harm = 'v11 @1 ' + 'r1 r1 ' + ''.join(gtr_bar(c, 2, 45) for c in A) + \
            ''.join(gtr_bar(c, i % 2, 45) for i, c in enumerate(B)) + ''.join(gtr_bar(c, 3 if i % 2 else 0, 45) for i, c in enumerate(C))
        bass = 'v15 @1 ' + bass_bar('C#m', 'half', 37) * 2 + ''.join(bass_bar(c, 'half', 37) for c in A) + \
            '@0 ' + ''.join(bass_bar(c, 'drive', 37) for c in B) + ''.join(bass_bar(c, 'gallop', 37) for c in C)
        drums = 'v12 ' + ('k8 k8 r2 r4 ' * 2) + (KALP * 7 + FILL2) + (KALP2 * 7 + FILL) + (KALPG * 3 + FILL + KALPG * 3 + FILL2)
        harm2 = 'v10 @0 ' + 'r1 r1 ' + ''.join(arp_bar(c, 61, (0, 1, 2, 1)) for c in A) + \
            ''.join(arp_bar(c, 61, (0, 2, 1, 3)) for c in B) + ''.join(arp_bar(c, 61, (0, 1, 2, 3, 2, 1)) for c in C)
        tracks = [(lead, SOLUK, 0.54), (harm, GTR, 0.62), (harm2, HARM, 0.34), (bass, BASS, 0.6), (drums, 'drums', 0.54)]
        x, loop_s, length = song(tracks, 108, loop_beat=8)
        return x, loop_s, length

    return {'nehir': nehir, 'karantina': karantina, 'batik': batik, 'yaban': yaban, 'asansor': asansor, 'kalp': kalp}
