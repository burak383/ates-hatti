"""v5.33: patron müzikleri - motor. Her patron (ve ara patron) için kendi teması.

muzik.py bu dosyadan PATRON_SONGS / QUALITY / EXTRA alır. Tema tanımları
muzik_patron_temalar.py içindedir (BOSS, ARA sözlükleri).

Bir patron dosyası: [giriş "sting" = 1 ölçü] + [24 ölçülük döngü]. dongu.json'daki
dongu_basi = sting süresi, böylece Godot sting'i bir kez çalar, temayı döngüler.
`<ad>_ofke` aynı uzunlukta, aynı tempoda yoğunlaştırılmış sürümdür (Ses'te aynı
konumdan, ölçü başında geçilir).

Melodi dili (derece tabanlı, her tonda/dizide çalışır): 1..7 derece, b/# önek,
' bir oktav yukarı, , bir oktav aşağı, :N süre (8, 4., 16 ...; son süre geçerli),
r:N es, ~:N bağ (önceki notayı uzat). Ölçü çizgisi | yok sayılır.
"""
import os
import re

import numpy as np

from sentez import (SR, Inst, DistInst, drum, saw, sine, pulse, noise, white, sweep, env_exp,
                    note_freq, lowpass_fast, highpass_fast, env_adsr, song, normalize)

PC = {'C': 0, 'C#': 1, 'Db': 1, 'D': 2, 'D#': 3, 'Eb': 3, 'E': 4, 'F': 5, 'F#': 6, 'Gb': 6,
      'G': 7, 'G#': 8, 'Ab': 8, 'A': 9, 'A#': 10, 'Bb': 10, 'B': 11}
NAMES = ['c', 'c+', 'd', 'd+', 'e', 'f', 'f+', 'g', 'g+', 'a', 'a+', 'b']

MODES = {
    'min': [0, 2, 3, 5, 7, 8, 10], 'maj': [0, 2, 4, 5, 7, 9, 11], 'dor': [0, 2, 3, 5, 7, 9, 10],
    'phr': [0, 1, 3, 5, 7, 8, 10], 'lyd': [0, 2, 4, 6, 7, 9, 11], 'mix': [0, 2, 4, 5, 7, 9, 10],
    'hmin': [0, 2, 3, 5, 7, 8, 11], 'pdom': [0, 1, 4, 5, 7, 8, 10], 'loc': [0, 1, 3, 5, 6, 8, 10],
    'hijaz': [0, 1, 4, 5, 7, 9, 10], 'dmin': [0, 2, 3, 6, 7, 8, 11],
}
CHORDS = {'': [0, 4, 7], 'm': [0, 3, 7], 'd': [0, 3, 6], '5': [0, 7, 12], 's': [0, 5, 7],
          '7': [0, 4, 7, 10], 'm7': [0, 3, 7, 10], 'a': [0, 4, 8]}

# şarkı adı -> ogg kalitesi; şarkı adı -> dongu.json'a eklenecek ek bilgi
QUALITY = {}
EXTRA = {}

HEDEF_RMS = -10.8       # dBFS; mevcut şarkıların ortalaması (-10.3 .. -11.3)
TEPE = 0.90             # sınırlayıcı tavanı (ogg sonrası < -0.5 dBFS beklenir)


# ------------------------------------------------------------------ yardımcı --
def midi_n(midi, length=''):
    return 'o%d%s%s ' % (midi // 12 - 1, NAMES[midi % 12], length)


def beats(l):
    m = re.fullmatch(r'(\d+)(\.*)', l)
    L = 4.0 / float(m.group(1))
    add = L
    for _ in m.group(2):
        add /= 2
        L += add
    return L


def chord(name):
    m = re.match(r'([A-G][#b]?)(.*)$', name)
    return PC[m.group(1)], CHORDS[m.group(2)]


def root_near(pc, base):
    r = base + ((pc - base) % 12)
    if r > base + 6:
        r -= 12
    return r


# ----------------------------------------------------------------- melodi dili --
def mparse(text):
    """Derece metni -> olaylar [(tur, idx, acc, uzunluk)]. tur: n / r / ~."""
    ev = []
    last = '8'
    for tok in text.replace('|', ' ').split():
        m = re.fullmatch(r"(r|~|[b#]?[1-7])([',]*)(?::(\d+\.*))?", tok)
        if not m:
            raise ValueError('melodi simgesi anlasilmadi: %r' % tok)
        d, marks, ln = m.groups()
        if ln:
            last = ln
        if d == 'r':
            ev.append(('r', 0, 0, last))
        elif d == '~':
            ev.append(('~', 0, 0, last))
        else:
            acc = 0
            if d[0] == 'b':
                acc = -1
            elif d[0] == '#':
                acc = 1
            deg = int(d[-1]) - 1
            idx = deg + 7 * (marks.count("'") - marks.count(','))
            ev.append(('n', idx, acc, last))
    return ev


def mbeats(ev):
    return sum(beats(e[3]) for e in ev)


def mshift(ev, k):
    """Dizi basamağı kaydır (diyatonik dizilim); aksan düşer."""
    return [(t, i + k, 0, l) if t == 'n' else (t, i, a, l) for t, i, a, l in ev]


def mml_of(ev, pc, mode, base, shift=0, octave=0, keep_acc=True):
    """Olayları MML'ye çevir. base: tonik MIDI (melodinin 0 basamağı)."""
    sc = MODES[mode]
    out = []
    for t, idx, acc, ln in ev:
        if t == 'r':
            out.append('r%s ' % ln)
        elif t == '~':
            out.append('^%s ' % ln)
        else:
            i = idx + shift
            midi = base + 12 * (i // 7) + sc[i % 7] + (acc if (keep_acc and shift == 0) else 0) + 12 * octave
            out.append(midi_n(midi, ln))
    return ''.join(out)


# ----------------------------------------------------------------- enstrümanlar --
class SawStack(Inst):
    """Detune'lu testere yığını (geniş sentezleyici sesi)."""

    def __init__(self, cutoff=5000, spread=11.0, **kw):
        super().__init__(wave='saw', **kw)
        self.cutoff = cutoff
        self.spread = spread

    def render(self, midi, beats_len, spb, vol, arp=None):
        n_note = int(beats_len * spb * SR)
        held = max(int(n_note * self.gate), 1)
        n = held + int(self.r * SR)
        t = np.arange(n) / SR
        semis = np.full(n, float(midi))
        if self.vib[0]:
            depth, rate, delay = self.vib
            semis += depth * np.clip((t - delay) / 0.15, 0, 1) * np.sin(2 * np.pi * rate * t)
        x = np.zeros(n)
        tones = list(arp) if arp else [0]       # arp: akor aralıkları (pad) -> hepsi birlikte
        for iv in tones:
            for d in (-self.spread, 0.0, self.spread):
                x += saw(note_freq(semis + iv + d / 100.0))
        x = lowpass_fast(x / (3.0 * len(tones) ** 0.5), self.cutoff)
        return x * env_adsr(n, self.a, self.d, self.s, self.r, hold=held) * self.vol * (vol / 15.0)


class Bell(Inst):
    """Çan: uyumsuz kısmi sesler, üstel sönüm."""

    def render(self, midi, beats_len, spb, vol, arp=None):
        n = int(max(beats_len * spb, 0.35) * SR * 1.6)
        f = note_freq(midi)
        t = np.arange(n) / SR
        x = np.zeros(n)
        tones = list(arp) if arp else [0]
        for iv in tones:
            fi = f * 2 ** (iv / 12.0)
            for ratio, w, dec in ((1.0, 1.0, 0.9), (2.76, 0.5, 0.45), (5.4, 0.25, 0.22), (8.9, 0.12, 0.12)):
                x += w * np.sin(2 * np.pi * fi * ratio * t) * np.exp(-t / dec) / len(tones) ** 0.5
        x *= np.minimum(t / 0.002, 1.0)
        return x * self.vol * (vol / 15.0) * 0.8


class Flute(Inst):
    """Ney / flüt: sinüs + hafif nefes gürültüsü, geç başlayan vibrato."""

    def render(self, midi, beats_len, spb, vol, arp=None):
        n_note = int(beats_len * spb * SR)
        held = max(int(n_note * self.gate), 1)
        n = held + int(self.r * SR)
        t = np.arange(n) / SR
        semis = np.full(n, float(midi)) + 0.28 * np.clip((t - 0.15) / 0.2, 0, 1) * np.sin(2 * np.pi * 5.3 * t)
        f = note_freq(semis)
        x = sine(f) + 0.22 * sine(f * 2) + 0.08 * sine(f * 3)
        x += 0.07 * lowpass_fast(white(n, 5 + int(midi)), 3500)
        return x * env_adsr(n, self.a, self.d, self.s, self.r, hold=held) * self.vol * (vol / 15.0)


class FuzzBass(Inst):
    """Bulanık bas: kare dalga + tanh + alçak geçiren."""

    def __init__(self, cutoff=700, drive=2.5, **kw):
        super().__init__(wave='pulse', **kw)
        self.cutoff = cutoff
        self.drive = drive

    def render(self, midi, beats_len, spb, vol, arp=None):
        n_note = int(beats_len * spb * SR)
        held = max(int(n_note * self.gate), 1)
        n = held + int(self.r * SR)
        f = note_freq(np.full(n, float(midi)))
        x = pulse(f, self.duty) * 0.6 + saw(f) * 0.4
        x = lowpass_fast(np.tanh(x * self.drive), self.cutoff)
        return x * env_adsr(n, self.a, self.d, self.s, self.r, hold=held) * self.vol * (vol / 15.0)


def _lead(kind):
    if kind == 'pulse25':
        return Inst('pulse', 0.25, a=0.004, d=0.18, s=0.62, r=0.06, gate=0.95, vib=(0.18, 5.5, 0.18), vol=0.9)
    if kind == 'pulse50':
        return Inst('pulse', 0.5, a=0.004, d=0.12, s=0.5, r=0.05, gate=0.9, vib=(0.12, 5.5, 0.12), vol=0.8)
    if kind == 'thin':
        return Inst('pulse', 0.125, a=0.003, d=0.1, s=0.5, r=0.04, gate=0.88, vib=(0.1, 6.0, 0.2), vol=0.85)
    if kind == 'brass':
        return Inst('pulse', 0.5, a=0.025, d=0.2, s=0.72, r=0.07, gate=0.95, vib=(0.2, 5.0, 0.25), vol=0.8,
                    detune=9)
    if kind == 'pluck':
        return Inst('pulse', 0.125, a=0.002, d=0.1, s=0.04, r=0.05, gate=0.8, vol=0.95)
    if kind == 'saw':
        return Inst('saw', a=0.006, d=0.25, s=0.55, r=0.06, gate=0.95, vib=(0.15, 5.5, 0.2), vol=0.55)
    if kind == 'stack':
        return SawStack(cutoff=5200, a=0.01, d=0.3, s=0.6, r=0.08, gate=0.96, vib=(0.12, 5.0, 0.3), vol=0.6)
    if kind == 'wob':
        return Inst('pulse', 0.25, a=0.004, d=0.2, s=0.65, r=0.05, gate=0.95, vib=(0.55, 7.5, 0.1), vol=0.85)
    if kind == 'dist':
        return DistInst(chord=(0,), drive=5.0, cutoff=3600, spread=7.0, a=0.01, d=0.3, s=0.7, r=0.06,
                        gate=0.96, vib=(0.2, 5.5, 0.25), vol=0.62)
    if kind == 'bell':
        return Bell(vol=0.9)
    if kind == 'flute':
        return Flute('sine', a=0.05, d=0.1, s=0.82, r=0.08, gate=0.93, vol=0.9)
    if kind == 'organ':
        return Inst('pulse', 0.5, a=0.008, d=0.05, s=0.85, r=0.04, gate=0.97, vib=(0.1, 6.0, 0.3), vol=0.7,
                    detune=1200)
    raise KeyError(kind)


def _bass(kind):
    if kind == 'tri':
        return Inst('tri', a=0.002, d=0.2, s=0.9, r=0.02, gate=0.85, vol=1.0)
    if kind == 'triL':
        return Inst('tri', a=0.002, d=0.4, s=0.95, r=0.08, gate=0.98, vol=1.0)
    if kind == 'sub':
        return Inst('sine', a=0.004, d=0.3, s=0.9, r=0.05, gate=0.9, vol=1.0)
    if kind == 'fuzz':
        return FuzzBass(duty=0.5, a=0.002, d=0.25, s=0.8, r=0.03, gate=0.85, vol=0.9)
    if kind == 'saw':
        return FuzzBass(cutoff=450, drive=1.2, duty=0.5, a=0.003, d=0.2, s=0.85, r=0.03, gate=0.88, vol=1.0)
    raise KeyError(kind)


def _gtr(kind):
    """Gitar çifti: @0 kısık (palm mute) kısa, @1 uzun akor, @2 tek nota (solo)."""
    if kind == 'std':
        ch, dr, co = (0, 7, 12), 4.5, 4200
    elif kind == 'low':
        ch, dr, co = (0, 7), 5.5, 2600
    elif kind == 'wide':
        ch, dr, co = (0, 7, 12, 19), 4.0, 5000
    elif kind == 'bright':
        ch, dr, co = (0, 12), 3.0, 6000
    else:
        raise KeyError(kind)
    return [DistInst(chord=ch, drive=dr, cutoff=co, a=0.003, d=0.22, s=0.55, r=0.03, gate=0.55, vol=0.5),
            DistInst(chord=ch, drive=dr * 0.9, cutoff=co, a=0.01, d=0.6, s=0.8, r=0.08, gate=0.97, vol=0.5),
            DistInst(chord=(0,), drive=3.5, cutoff=3800, a=0.01, d=0.4, s=0.75, r=0.06, gate=0.95,
                     vib=(0.15, 5.0, 0.3), vol=0.45)]


def _pad(kind):
    if kind == 'soft':
        return [Inst('pulse', 0.5, a=0.01, d=0.2, s=0.7, r=0.1, gate=0.98, vol=0.42)]
    if kind == 'choir':
        return [SawStack(cutoff=1800, spread=14.0, a=0.18, d=0.5, s=0.8, r=0.2, gate=0.98, vol=0.5)]
    if kind == 'tri':
        return [Inst('tri', a=0.03, d=0.3, s=0.8, r=0.15, gate=0.98, vol=0.9)]
    if kind == 'arp':
        return [Inst('pulse', 0.125, a=0.002, d=0.06, s=0.4, r=0.02, gate=0.8, vol=0.5)]
    if kind == 'arp25':
        return [Inst('pulse', 0.25, a=0.002, d=0.08, s=0.3, r=0.03, gate=0.75, vol=0.5)]
    if kind == 'bellp':
        return [Bell(vol=0.7)]
    raise KeyError(kind)


# --------------------------------------------------------------------- ölçüler --
def bass_bar(name, style, base):
    r, iv = chord(name)
    root = root_near(r, base)
    f = root + 7
    third = root + iv[1]
    N = midi_n
    if style == 'pump':
        return ''.join(N(m, '8') for m in [root, root + 12] * 4)
    if style == 'drive':
        return ''.join(N(m, '8') for m in [root, root, root + 12, root, f, root, root + 12, f])
    if style == 'gallop':
        return ''.join(N(m, '8') + N(m, '16') + N(m, '16') for m in [root, root + 12, f, root + 12])
    if style == 'half':
        return N(root, '2') + N(f - 12 if f - 12 >= base - 5 else f, '4') + N(root, '4')
    if style == 'whole':
        return N(root, '1')
    if style == 'off':
        return ('r8 ' + N(root, '8')) * 4
    if style == 'trem':
        return N(root, '16') * 16
    if style == 'syn':
        return N(root, '4.') + N(root, '4.') + N(f, '4')
    if style == 'walk':
        return N(root, '4') + N(third, '4') + N(f, '4') + N(third, '4')
    if style == 'step':
        return N(root, '4') + N(root, '8') + 'r8 ' + N(f, '4') + N(root, '4')
    if style == 'heart':
        return N(root, '8') + N(root, '8') + 'r2 ' + N(root, '8') + N(f, '8')
    if style == 'sync16':
        return ''.join(N(m, '16') if m else 'r16 ' for m in
                       [root, 0, root, root, 0, root + 12, 0, root, root, 0, f, 0, root, root + 12, 0, root])
    if style == 'rest':
        return 'r1 '
    raise KeyError(style)


def gtr_bar(name, style, base):
    r, iv = chord(name)
    root = root_near(r, base)
    N = midi_n
    if style == 'chug8':
        return '@0 ' + N(root, '8') * 8
    if style == 'chug16':
        return '@0 ' + N(root, '16') * 16
    if style == 'gal':
        return '@0 ' + (N(root, '8') + N(root, '16') * 2) * 4
    if style == 'sus':
        return '@1 ' + N(root, '1')
    if style == 'sus2':
        return '@1 ' + N(root, '2') + N(root + 5 if iv[1] == 3 else root + 7, '2')
    if style == 'off':
        return '@0 ' + ('r8 ' + N(root, '8')) * 4
    if style == 'syn':
        return '@0 ' + N(root, '4.') + N(root, '4.') + N(root, '4')
    if style == 'stab':
        return '@0 ' + (N(root, '8') + 'r8 r8 ') * 2 + N(root, '8') + 'r8 '
    if style == 'oct':
        return '@0 ' + ''.join(N(root + o, '8') for o in [0, 0, 12, 0, 0, 12, 0, 12])
    if style == 'riff1':
        return '@0 ' + ''.join(N(root + o, '8') for o in [0, 0, 0, 0, 0, 0, 5, 7])
    if style == 'riff2':
        return '@0 ' + ''.join(N(root + o, '8') for o in [0, 0, 0, 12, 0, 0, 7, 5])
    if style == 'riff3':
        return '@0 ' + ''.join(N(root + o, '16') for o in [0, 0, 3, 0, 0, 5, 0, 0, 0, 0, 3, 0, 7, 0, 6, 5])
    if style == 'rest':
        return 'r1 '
    raise KeyError(style)


def arp_bar(name, base, pat, rate):
    r, iv = chord(name)
    root = root_near(r, base)
    tones = [root + iv[0], root + iv[1], root + iv[2], root + 12]
    if len(iv) > 3:
        tones.append(root + iv[3])
    cnt = {'16': 16, '8': 8, '12': 12, '32': 32}[rate]
    return ''.join(midi_n(tones[pat[i % len(pat)] % len(tones)], rate) for i in range(cnt))


def pad_bar(name, base, length='1'):
    r, iv = chord(name)
    root = root_near(r, base)
    return 'A0,%d,%d %s A0 ' % (iv[1], iv[2], midi_n(root, length).strip())


def stab_bar(name, base, rhythm='syn'):
    """Akor darbesi (arp kısa): 3+3+2 ya da dörtlükler."""
    r, iv = chord(name)
    root = root_near(r, base)
    a = 'A0,%d,%d ' % (iv[1], iv[2])
    if rhythm == 'syn':
        return a + midi_n(root, '8.') + 'r16 ' + midi_n(root, '8.') + 'r16 ' + midi_n(root, '8') + 'r8 ' + 'A0 '
    return a + (midi_n(root, '8') + 'r8 ') * 4 + 'A0 '


def conv_d(s):
    return ''.join(('%s16 ' % c) if c != '.' else 'r16 ' for c in s)


# davul: (kick/tom, zil, ??) -> üç iz: K (k t u x), S (s), H (h o x)
DR = {
    'rock':   ('k.......k.k.....', '....s.......s...', 'h.h.h.h.h.h.h.h.'),
    'rock2':  ('k.....k.k.k.....', '....s.......s..s', 'h.h.h.h.h.h.hoh.'),
    'gallop': ('k.kk.kk.k.kk.kk.', '....s.......s...', 'h...h...h...h...'),
    'four':   ('k...k...k...k...', '....s.......s...', '..h...h...h...h.'),
    'four16': ('k...k...k...k...', '....s.......s..s', 'h.hhh.hhh.hhh.hh'),
    'half':   ('k.........k.....', '........s.......', 'h.h.h.h.h.h.h.h.'),
    'half2':  ('k.....k...k.....', '........s.......', 'h...h...h...h...'),
    'brk':    ('k..k..k.....k...', '....s.....s.s...', 'h.h.h.h.h.h.h.h.'),
    'brk2':   ('k..k..k..k..k...', '....s..s..s.s..s', 'h.h.h.h.h.h.hhh.'),
    'tribal': ('k.....k.t.....t.', '..u..u..u..t..u.', 'h...h...h...h...'),
    'tribal2': ('k..t..k.t..t..k.', '..u..t..u..t..tu', 'h.h...h.h.h...h.'),
    'march':  ('k.......k.......', 's.s.s.s.s.s.s.s.', '..h...h...h...h.'),
    'march2': ('k.k.....k.k.....', 's.s.s.s.s.ssssss', 'h.....h.h.....h.'),
    'train':  ('k.......k.......', 's.sss.s.s.sss.s.', '..h...h...h...h.'),
    'rotor':  ('k.k.k.k.k.k.k.k.', '....s.......s...', 'h.h.h.h.h.h.h.oh'),
    'rotor2': ('kkkkkkkkkkkkkkkk', '....s.......s...', 'h...h...h...h...'),
    'synco':  ('k..k..k...k..k..', '....s.......s...', 'h.h.h.h.h.h.h.h.'),
    'synco2': ('k..k..k.k.k..k..', '....s..s....s.s.', 'h.hhh.h.h.hhh.h.'),
    'heart':  ('k.k.......k.k...', '........s.......', '..........h.....'),
    'heart2': ('k.k...k...k.k.k.', '........s.......', 'h...h...h...h...'),
    'double': ('kk.kk.kkkk.kk.kk', '....s.......s...', 'h.h.h.h.h.h.h.h.'),
    'dub':    ('k.......k.......', '....s.......s...', 'o...o...o...o...'),
    'stomp':  ('k.......k.k.....', '........s.......', 'h.......h.......'),
    'stomp2': ('k...k...k..kk...', '....s...s...s...', 'h.h.h.h.h.h.h.h.'),
    'ind':    ('k.k.k.k.k.k.k.k.', '....s.......s...', '.o.o.o.o.o.o.o.o'),
    'shuf':   ('k.....k.k.....k.', '....s.......s...', 'h..h..h..h..h..h'),
    'fastg':  ('k.kkk.kkk.kkk.kk', 's...s...s...s...', 'h.h.h.h.h.h.h.h.'),
    'lite':   ('k.......k.......', '................', 'h.h.h.h.h.h.h.h.'),
    'none':   ('................', '................', '................'),
}
# öfke: daha yoğun karşılık
OFKE_DR = {'rock': 'gallop', 'rock2': 'gallop', 'gallop': 'fastg', 'four': 'four16', 'four16': 'double',
           'half': 'rock', 'half2': 'rock2', 'brk': 'brk2', 'brk2': 'double', 'tribal': 'tribal2',
           'tribal2': 'double', 'march': 'march2', 'march2': 'fastg', 'train': 'rotor', 'rotor': 'rotor2',
           'rotor2': 'double', 'synco': 'synco2', 'synco2': 'double', 'heart': 'heart2', 'heart2': 'gallop',
           'double': 'fastg', 'dub': 'four', 'stomp': 'stomp2', 'stomp2': 'gallop', 'ind': 'double',
           'shuf': 'gallop', 'fastg': 'double', 'lite': 'rock', 'none': 'rock'}
FILLS = {
    'f1': ('................', 'ssssssss........', '........ttttuuxx'),
    'f2': ('k.......s.s.....', '..sss.ss..tt....', '..............xx'),
    'f3': ('k.k.k.k.........', 's.s.s.sssssssss.', '..............xx'),
    'f4': ('k.....t.t.t.u.u.', '..t.t...u.u.....', '...............x'),
    'f5': ('kkkkkkkkkkkkkkkk', '........s.s.ssss', '...............x'),
    'f6': ('k...............', 'ssssttttuuuukkss', '...............x'),
}
FILL_ROT = ['f1', 'f2', 'f3', 'f4', 'f5', 'f6']


def drum_bar(pat, crash=False, fill=None):
    if fill is not None:
        k, s, h = FILLS[fill]
    else:
        k, s, h = DR[pat]
    if crash:
        h = 'x' + h[1:]
    return conv_d(k), conv_d(s), conv_d(h)


# ------------------------------------------------------------------- toplayıcı --
def build_loop(sp, ofke=False):
    """Tema tanımından 24 ölçülük döngüyü üretir -> (örnekler, bpm)."""
    pc = PC[sp['key']]
    mode = sp['mode']
    bpm = sp['bpm']
    base = 60 + pc + 12 * sp.get('oct', 0)
    leads = [_lead(sp.get('lead', 'pulse25')), _lead(sp.get('lead2', sp.get('lead', 'pulse25')))]
    gk = sp.get('gtr', 'std')
    sections = ('A', 'B', 'A2')
    progs = {'A': sp['pa'].split(), 'B': sp['pb'].split(), 'A2': sp.get('pa2', sp['pa']).split()}
    for k in progs:
        assert len(progs[k]) == 8, (sp['ad'], k, len(progs[k]))
    mel = {'A': mparse(sp['mA'])}
    mel['B'] = mparse(sp['mB']) if 'mB' in sp else mshift(mel['A'], sp.get('bshift', 2))
    mel['A2'] = mparse(sp['mA2']) if 'mA2' in sp else mel['A']
    for k, e in mel.items():
        assert abs(mbeats(e) - 32) < 1e-6, (sp['ad'], 'melodi', k, mbeats(e))
    bs = sp.get('bass_st', ('drive', 'half', 'gallop'))
    gs = sp.get('gtr_st', ('chug8', 'sus', 'gal'))
    ar = sp.get('arp_st', (None, 'arp', None))      # (desen, hız) ya da 'arp' / 'pad' / None
    ds = sp.get('drums', ('rock', 'half', 'gallop'))
    fills = sp.get('fills', FILL_ROT)
    tonic_bass = sp.get('bass_base', 36)
    gbase = sp.get('gtr_base', 45)
    abase = sp.get('arp_base', 60)
    harm_on = sp.get('harm', (False, False, True))

    def listify(x):
        return list(x) if isinstance(x, (list, tuple)) else [x] * 8

    lead = bass = gtr = arp = harm = dbl = ''
    dk = ds_ = dh = ''
    for si, sec in enumerate(sections):
        prog = progs[sec]
        e = mel[sec]
        tonic = base + (sp.get('mod', 0) if sec == 'A2' else 0)
        # melodi (A2: kanca bir oktav yukarı değil, ek armoni + farklı ses)
        lead += 'v13 @%d l8 ' % (1 if sec == 'B' and sp.get('lead2') else 0) + mml_of(e, pc, mode, tonic) + ' '
        if harm_on[si] or ofke:
            harm += 'v9 @0 ' + mml_of(e, pc, mode, tonic, shift=-2) + ' '
        else:
            harm += 'r1 ' * 8
        if ofke and sec != 'B':
            dbl += 'v8 @0 ' + mml_of(e, pc, mode, tonic, octave=1) + ' '
        else:
            dbl += 'r1 ' * 8
        # bas
        b_style = listify(bs[si])
        g_style = listify(gs[si])
        if ofke:
            b_style = [{'half': 'drive', 'whole': 'drive', 'rest': 'drive', 'pump': 'gallop', 'off': 'pump',
                        'walk': 'drive', 'drive': 'gallop', 'step': 'drive', 'heart': 'half', 'syn': 'gallop',
                        'trem': 'trem', 'gallop': 'gallop', 'sync16': 'sync16'}[s] for s in b_style]
            g_style = [{'rest': 'chug8', 'sus': 'chug8', 'sus2': 'chug8', 'chug8': 'chug16', 'off': 'gal',
                        'syn': 'gal', 'stab': 'gal', 'oct': 'riff3', 'riff1': 'riff3', 'riff2': 'riff3',
                        'gal': 'chug16', 'chug16': 'chug16', 'riff3': 'riff3'}[s] for s in g_style]
        for i, c in enumerate(prog):
            bass += ('v15 @%d ' % (0 if b_style[i] != 'half' else 0)) + bass_bar(c, b_style[i], tonic_bass)
            gtr += 'v13 ' + gtr_bar(c, g_style[i], gbase) if gk else 'r1 '
        # arp / pad katmanı
        a = ar[si]
        if a is None and ofke:
            a = 'arp'
        if a is None:
            arp += 'r1 ' * 8
        elif isinstance(a, tuple):
            pat, rate, ins = a
            for c in prog:
                arp += 'v10 @%d ' % ins + arp_bar(c, abase, pat, rate)
        elif a == 'arp':
            for c in prog:
                arp += 'v10 @0 ' + arp_bar(c, abase, (0, 1, 2, 3, 2, 1), '16')
        elif a == 'pad':
            for c in prog:
                arp += 'v10 @0 ' + pad_bar(c, abase)
        elif a == 'stab':
            for c in prog:
                arp += 'v10 @0 ' + stab_bar(c, abase)
        else:
            raise KeyError(a)
        # davul
        pat = ds[si]
        if ofke:
            pat = OFKE_DR[pat]
        for i in range(8):
            fl = None
            if i == 7:
                fl = fills[(si * 2 + (1 if ofke else 0)) % len(fills)]
            elif i == 3 and (ofke or si == 2):
                fl = fills[(si * 2 + 3) % len(fills)] if sp.get('midfill', True) and ofke else None
            k, s, h = drum_bar(pat, crash=(i == 0 or (ofke and i == 4)), fill=fl)
            if fl is not None and i == 3:
                pass
            dk += k
            ds_ += s
            dh += h
    pad_kind = sp.get('arp_kind', 'arp')
    harm_kind = sp.get('harm_kind', 'pulse50')
    gain = sp.get('gain', {})
    gsc = 1.0 if not ofke else 1.15
    tracks = [
        (lead, leads, gain.get('lead', 0.55)),
        ('v9 ' + harm, [_lead(harm_kind)], gain.get('harm', 0.35)),
        ('v8 ' + dbl, [_lead('pulse25')], 0.3),
        ('v10 ' + arp, _pad(pad_kind) * 2, gain.get('arp', 0.38)),
        (gtr, _gtr(gk) if gk else [_lead('pulse25')], gain.get('gtr', 0.7) * gsc),
        ('v15 ' + bass, [_bass(sp.get('bass', 'tri'))] * 2, gain.get('bass', 0.6)),
        ('v12 ' + dk, 'drums', gain.get('kick', 0.5)),
        ('v11 ' + ds_, 'drums', gain.get('snare', 0.45)),
        ('v9 ' + dh, 'drums', gain.get('hat', 0.4)),
    ]
    x, _, length = song(tracks, bpm, loop_beat=0)
    return x, bpm


# ----------------------------------------------------------------------- sting --
def _put(buf, x, t0):
    o = int(t0 * SR)
    if o >= len(buf):
        return
    m = min(len(x), len(buf) - o)
    buf[o:o + m] += x[:m]


def make_sting(sp):
    """1 ölçülük giriş vuruşu (+ kuyruk) -> (örnekler, ölçü örnek sayısı)."""
    bpm = sp['bpm']
    spb = 60.0 / bpm
    bar = 4 * spb
    barn = int(round(bar * SR))
    fl = sp.get('sting', 'metal')
    pc = PC[sp['key']]
    rm = root_near(pc, 38)             # kök (alçak)
    buf = np.zeros(barn + int(1.6 * SR))
    f0 = note_freq(rm)
    # ortak: tekme + zil + alçak patlama
    _put(buf, drum('k') * 1.3, 0)
    _put(buf, drum('x') * 0.8, 0)
    nb = int(0.9 * SR)
    boom = sine(sweep(f0 * 1.8, f0 * 0.6, nb)) * env_exp(nb, 0.35) * 0.9
    _put(buf, boom, 0)
    rng = np.random.default_rng(sp.get('seed', 7))

    def snare_roll(t0, t1, n):
        for i in range(n):
            u = (i / max(n - 1, 1)) ** 1.6
            _put(buf, drum('s') * (0.5 + 0.5 * i / n), (t0 + (t1 - t0) * u))

    if fl == 'metal':
        g = DistInst(chord=(0, 7, 12), drive=5.5, cutoff=3800, a=0.002, d=0.8, s=0.7, r=0.15, gate=1.0, vol=0.8)
        _put(buf, g.render(rm + 12, 2.8, spb, 15), 0)
        for i, tm in enumerate([2.0, 2.5, 3.0, 3.25, 3.5, 3.75]):
            _put(buf, drum('t' if i % 2 else 'u') * 0.9, tm * spb)
        snare_roll(3.0 * spb, 3.9 * spb, 8)
    elif fl == 'synth':
        for iv in (0, 7, 12, 19):
            nn = int(1.4 * SR)
            f = np.full(nn, note_freq(rm + 12 + iv))
            _put(buf, pulse(f, 0.25) * env_exp(nn, 0.5) * 0.35, 0)
        for i in range(8):
            nn = int(0.18 * SR)
            f = np.full(nn, note_freq(rm + 24 + MODES[sp['mode']][i % 7] + 12 * (i // 7)))
            _put(buf, pulse(f, 0.125) * env_exp(nn, 0.08) * 0.4, (2.0 + i * 0.25) * spb)
        nn = int(1.9 * spb * SR)
        rs = highpass_fast(white(nn, 3), 2500) * np.linspace(0, 1, nn) ** 2 * 0.5
        _put(buf, rs, 2.0 * spb)
    elif fl == 'bell':
        b = Bell(vol=1.0)
        _put(buf, b.render(rm + 24, 4, spb, 15) * 1.2, 0)
        _put(buf, b.render(rm + 30, 4, spb, 15) * 0.9, 1.5 * spb)
        _put(buf, b.render(rm + 36, 4, spb, 15) * 0.7, 2.5 * spb)
        for i in range(6):
            _put(buf, drum('u') * (0.5 + 0.1 * i), (2.0 + i * 0.33) * spb)
    elif fl == 'siren':
        nn = int(3.6 * spb * SR)
        fr = sweep(note_freq(rm + 12), note_freq(rm + 36), nn)
        fr = fr * (1 + 0.012 * np.sin(2 * np.pi * 6 * np.arange(nn) / SR))
        _put(buf, pulse(fr, 0.25) * np.minimum(np.arange(nn) / (0.2 * SR), 1) * 0.45, 0)
        snare_roll(2.5 * spb, 3.9 * spb, 10)
    elif fl == 'tribal':
        seq = 'tutututt'
        for i in range(16):
            _put(buf, drum(seq[i % 8]) * 0.9, i * 0.25 * spb)
        g = DistInst(chord=(0, 7), drive=6.0, cutoff=2400, a=0.004, d=0.9, s=0.6, r=0.1, gate=1.0, vol=0.7)
        _put(buf, g.render(rm, 3.0, spb, 15), 0)
    elif fl == 'alarm':
        for i in range(8):
            nn = int(0.24 * spb * SR * 2)
            f = np.full(nn, note_freq(rm + 36 + (0 if i % 2 == 0 else 6)))
            _put(buf, pulse(f, 0.5) * env_exp(nn, 0.12) * 0.45, i * 0.5 * spb)
        snare_roll(3.0 * spb, 3.9 * spb, 8)
    elif fl == 'glitch':
        t = 0.0
        while t < 3.5 * spb:
            ln = float(rng.choice([0.0625, 0.125, 0.25])) * spb
            nn = int(ln * SR)
            kind = int(rng.integers(0, 3))
            if kind == 0:
                x = lowpass_fast(white(nn, int(rng.integers(1, 999))), 5000) * 0.5
            elif kind == 1:
                x = pulse(np.full(nn, note_freq(rm + 24 + int(rng.integers(0, 14)))), 0.25) * 0.4
            else:
                x = sine(np.full(nn, note_freq(rm + 36))) * 0.5
            _put(buf, x * np.minimum(np.arange(nn) / 40.0, 1) * np.exp(-np.arange(nn) / SR / (ln * 0.8)), t)
            t += ln
        snare_roll(3.2 * spb, 3.95 * spb, 8)
    elif fl == 'growl':
        nn = int(3.0 * spb * SR)
        fr = sweep(note_freq(rm + 12), note_freq(rm - 5), nn)
        fr = fr * (1 + 0.03 * np.sin(2 * np.pi * 9 * np.arange(nn) / SR))
        x = lowpass_fast(np.tanh(saw(fr) * 3.0), 1400) * env_exp(nn, 1.2) * 0.7
        _put(buf, x, 0)
        for i in range(6):
            _put(buf, drum('u') * 0.9, (2.0 + i * 0.33) * spb)
        snare_roll(3.3 * spb, 3.95 * spb, 6)
    elif fl == 'choir':
        nn = int(3.8 * spb * SR)
        x = np.zeros(nn)
        for iv in (0, 7, 12, 15 if sp['mode'] in ('min', 'phr', 'dor') else 16, 19):
            f = np.full(nn, note_freq(rm + 12 + iv))
            for d in (-0.14, 0.14):
                x += saw(f * 2 ** (d / 12 / 4)) * 0.12
        x = lowpass_fast(x, 1900) * np.minimum(np.arange(nn) / (1.4 * SR), 1) ** 1.5
        _put(buf, x, 0)
        snare_roll(2.8 * spb, 3.95 * spb, 12)
        g = DistInst(chord=(0, 7, 12), drive=5.0, cutoff=4000, a=0.002, d=0.8, s=0.6, r=0.15, gate=1.0, vol=0.7)
        _put(buf, g.render(rm + 12, 2.0, spb, 15), 0)
    elif fl == 'march':
        for i in range(8):
            _put(buf, drum('s') * 0.8, i * 0.5 * spb)
        _put(buf, drum('x') * 0.7, 0)
        nn = int(2.5 * spb * SR)
        for iv in (0, 7, 12):
            f = np.full(nn, note_freq(rm + 12 + iv))
            _put(buf, pulse(f, 0.5) * env_exp(nn, 0.7) * 0.3, 0)
        snare_roll(3.0 * spb, 3.95 * spb, 8)
    else:
        raise KeyError(fl)
    # sting'in sonu bir sonraki ölçü başına (ana temanın ilk vuruşuna) oturur
    buf = highpass_fast(buf, 35)
    buf = np.tanh(buf * 0.8)
    return normalize(buf, 0.85), barn


# ------------------------------------------------------------------ son işlem --
def _rms_db(x):
    return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)


def leveled(x, ref, hedef, tepe=TEPE):
    """x'e (ref bölgesinin RMS'i hedefe gelecek) kazanç ver, yumuşak tepe sınırı uygula."""
    g = 10 ** ((hedef - _rms_db(ref)) / 20)
    for _ in range(6):
        y = tepe * np.tanh(x * g / tepe)
        gy = _rms_db(y[len(x) - len(ref):] if len(ref) < len(x) else y)
        g *= 10 ** ((hedef - gy) / 20)
    return tepe * np.tanh(x * g / tepe)


def _kodlanmis_tepe(y, kalite):
    """y'yi ogg'a kodlayıp geri çöz; gerçek (çözülmüş) tepe değeri. Kodlayıcı aşımı
    1-2 dB olabildiği için son sınır bu ölçümle ayarlanır."""
    import subprocess
    import tempfile
    from sentez import write_wav
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, 'a.wav')
        o = os.path.join(d, 'a.ogg')
        write_wav(w, y)
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', w, '-c:a', 'libvorbis',
                        '-q:a', str(kalite), o], check=True)
        r = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', o, '-f', 'f32le', '-ac', '1', '-ar',
                            str(SR), '-'], capture_output=True, check=True)
    return float(np.max(np.abs(np.frombuffer(r.stdout, dtype='<f4'))))


def tema_sarki(ad, sp, ofke=False, sting=True):
    """Tam dosya: [sting ölçüsü] + döngü. -> (örnekler, dongu_basi, süre)"""
    loop, bpm = build_loop(sp, ofke)
    bar_s = 240.0 / bpm
    hedef = HEDEF_RMS + (0.8 if ofke else 0.0)
    st = None
    barn = 0
    if sting:
        st, barn = make_sting(sp)
        st = st / (np.max(np.abs(st)) or 1.0)

    def birlestir(tepe):
        yl = leveled(loop, loop, hedef, tepe)
        if not sting:
            return yl
        body = np.concatenate([np.zeros(barn), yl])
        if not ofke:
            n = min(len(st), len(body))
            body[:n] += st[:n] * tepe * 0.97
        return body

    tepe = TEPE
    y = birlestir(tepe)
    for _ in range(6):      # kodlayıcı aşımı: çözülmüş tepe -0.6 dBFS altında kalsın
        p = _kodlanmis_tepe(y, QUALITY.get(ad + ('_ofke' if ofke else ''), 3))
        if p <= 0.93:
            break
        tepe *= 0.93 / p * 0.985
        y = birlestir(tepe)
    pre = barn if sting else 0
    EXTRA[ad + ('_ofke' if ofke else '')] = {'olcu': round(bar_s, 4)}
    return y, pre / SR, len(y) / SR


# ------------------------------------------------------------------ kayıt --
PATRON_SONGS = {}


def kaydet(temalar, onek, sting=True, ofke=True, kalite=3):
    for no, sp in temalar.items():
        ad = onek % no if isinstance(no, int) else no
        PATRON_SONGS[ad] = (lambda a=ad, s=sp: tema_sarki(a, s, False, sting))
        QUALITY[ad] = kalite
        if ofke:
            PATRON_SONGS[ad + '_ofke'] = (lambda a=ad, s=sp: tema_sarki(a, s, True, sting))
            QUALITY[ad + '_ofke'] = kalite
