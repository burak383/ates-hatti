"""A small chiptune synthesizer: band-limited pulse waves, a stepped triangle,
LFSR noise and synthesized drums, an MML-like note language and helpers to
write WAV / OGG files. Used by efektler.py (sound effects) and muzik.py
(songs). Needs numpy; OGG output uses ffmpeg.
"""
import math
import os
import re
import subprocess
import wave

import numpy as np

SR = 44100


# ------------------------------------------------------------ oscillators --
def _polyblep(t, dt):
    """PolyBLEP correction for a discontinuity at phase 0 (t = phase in [0,1))."""
    out = np.zeros_like(t)
    m = t < dt
    x = t[m] / dt[m]
    out[m] = x + x - x * x - 1.0
    m2 = t > 1.0 - dt
    x = (t[m2] - 1.0) / dt[m2]
    out[m2] = x * x + x + x + 1.0
    return out


def phase_of(freq):
    """Running phase (cycles) for a per-sample frequency array."""
    return np.cumsum(freq / SR)


def pulse(freq, duty=0.25):
    ph = phase_of(freq)
    t = ph % 1.0
    dt = np.clip(freq / SR, 1e-6, 0.5)
    y = np.where(t < duty, 1.0, -1.0)
    y += _polyblep(t, dt)
    y -= _polyblep((t - duty) % 1.0, dt)
    return y


def triangle(freq, steps=16):
    t = phase_of(freq) % 1.0
    y = 1.0 - 4.0 * np.abs(t - 0.5)
    if steps:
        y = np.round((y + 1) * (steps - 1) / 2) / ((steps - 1) / 2) - 1
    return y


def saw(freq):
    t = phase_of(freq) % 1.0
    dt = np.clip(freq / SR, 1e-6, 0.5)
    return 2.0 * t - 1.0 - _polyblep(t, dt)


def sine(freq):
    return np.sin(2 * np.pi * phase_of(freq))


_LFSR = {}


def _lfsr(short):
    if short in _LFSR:
        return _LFSR[short]
    reg = 1
    n = 93 if short else 32767
    out = np.empty(n)
    tap = 6 if short else 1
    for i in range(n):
        bit = (reg ^ (reg >> tap)) & 1
        reg = (reg >> 1) | (bit << 14)
        out[i] = 1.0 if reg & 1 else -1.0
    _LFSR[short] = out
    return out


def noise(rate, n, short=False):
    """Sample-and-hold LFSR noise clocked at `rate` Hz (scalar or array)."""
    seq = _lfsr(short)
    rate = np.broadcast_to(np.asarray(rate, dtype=float), (n,))
    idx = np.floor(np.cumsum(rate / SR)).astype(np.int64) % len(seq)
    return seq[idx]


def white(n, seed=1):
    return np.random.default_rng(seed).uniform(-1, 1, n)


# -------------------------------------------------------------- envelopes --
def env_adsr(n, a=0.002, d=0.1, s=0.6, r=0.05, hold=None):
    """Attack / decay to sustain / release. `hold` = samples before release
    (defaults to the whole note minus the release)."""
    t = np.arange(n) / SR
    if hold is None:
        hold = max(n - int(r * SR), 1)
    e = np.where(t < a, t / max(a, 1e-6), s + (1 - s) * np.exp(-(t - a) / max(d, 1e-6)))
    rel = np.arange(n) >= hold
    if rel.any():
        level = e[hold - 1] if hold > 0 else 1.0
        tr = (np.arange(n)[rel] - hold) / SR
        e[rel] = level * np.clip(1 - tr / max(r, 1e-6), 0, 1)
    return e


def env_exp(n, decay):
    return np.exp(-np.arange(n) / SR / decay)


def sweep(f0, f1, n, curve='exp'):
    if curve == 'exp':
        return f0 * (f1 / f0) ** (np.arange(n) / max(n - 1, 1))
    return np.linspace(f0, f1, n)


def note_freq(midi):
    return 440.0 * 2 ** ((midi - 69) / 12.0)


# ------------------------------------------------------------- filtering --
def lowpass(x, cutoff):
    a = math.exp(-2 * math.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    b = 1 - a
    for i in range(len(x)):          # small arrays only (sfx); songs use lowpass_fast
        acc = b * x[i] + a * acc
        y[i] = acc
    return y


def lowpass_fast(x, cutoff):
    """One-pole low-pass via scipy if available, else a cheap moving average."""
    try:
        from scipy.signal import lfilter
        a = math.exp(-2 * math.pi * cutoff / SR)
        return lfilter([1 - a], [1, -a], x)
    except ImportError:
        k = max(1, int(SR / cutoff / 2))
        return np.convolve(x, np.ones(k) / k, mode='same')


def highpass_fast(x, cutoff):
    return x - lowpass_fast(x, cutoff)


# ---------------------------------------------------------------- output --
def normalize(x, peak=0.89):
    m = np.max(np.abs(x)) or 1.0
    return x * (peak / m)


def write_wav(path, x):
    x = np.clip(x, -1, 1)
    data = (x * 32767).astype('<i2').tobytes()
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def write_ogg(path, x, quality=5):
    tmp = path + '.tmp.wav'
    write_wav(tmp, x)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'libvorbis',
                    '-q:a', str(quality), path], check=True)
    os.remove(tmp)


# ------------------------------------------------------------------ drums --
def drum(kind, vol=1.0):
    if kind == 'k':      # kick: falling sine + click
        n = int(0.22 * SR)
        f = sweep(150, 42, n)
        x = sine(f) * env_exp(n, 0.09)
        x[:200] += noise(18000, 200) * np.linspace(0.5, 0, 200)
        return x * 1.0 * vol
    if kind == 's':      # snare: noise + tone
        n = int(0.2 * SR)
        x = noise(16000, n) * env_exp(n, 0.07) * 0.75
        x += triangle(sweep(220, 160, n), 0) * env_exp(n, 0.04) * 0.6
        return x * vol
    if kind == 'h':      # closed hat
        n = int(0.05 * SR)
        x = highpass_fast(noise(30000, n, short=False), 6000) * env_exp(n, 0.012)
        return x * 0.55 * vol
    if kind == 'o':      # open hat
        n = int(0.22 * SR)
        x = highpass_fast(noise(30000, n), 5000) * env_exp(n, 0.07)
        return x * 0.45 * vol
    if kind == 'x':      # crash
        n = int(1.0 * SR)
        x = highpass_fast(noise(26000, n), 3000) * env_exp(n, 0.35)
        return x * 0.5 * vol
    if kind == 't':      # tom
        n = int(0.3 * SR)
        x = sine(sweep(160, 90, n)) * env_exp(n, 0.12)
        return x * 0.9 * vol
    if kind == 'u':      # low tom
        n = int(0.35 * SR)
        x = sine(sweep(110, 60, n)) * env_exp(n, 0.14)
        return x * 0.9 * vol
    raise KeyError(kind)


# ------------------------------------------------------------ instruments --
class Inst:
    """wave: 'pulse' (duty), 'tri', 'saw', 'sine'. Envelope a/d/s/r in seconds,
    gate = fraction of the note length that is held, vib = (depth semitones,
    rate Hz, delay s), arp = semitone offsets cycled every arp_rate s."""

    def __init__(self, wave='pulse', duty=0.25, a=0.003, d=0.15, s=0.55, r=0.04, gate=0.92,
                 vib=(0, 0, 0), vol=1.0, arp_rate=1 / 60, detune=0.0, slide=0.0):
        self.__dict__.update(locals())
        del self.__dict__['self']

    def render(self, midi, beats_len, spb, vol, arp=None):
        n_note = int(beats_len * spb * SR)
        held = max(int(n_note * self.gate), 1)
        n = held + int(self.r * SR)
        t = np.arange(n) / SR
        semis = np.full(n, float(midi))
        if arp:
            step = (t / self.arp_rate).astype(int) % len(arp)
            semis += np.asarray(arp)[step]
        if self.vib[0]:
            depth, rate, delay = self.vib
            ramp = np.clip((t - delay) / 0.15, 0, 1)
            semis += depth * ramp * np.sin(2 * np.pi * rate * t)
        if self.slide:
            semis += self.slide * np.exp(-t / 0.03)
        f = note_freq(semis)
        if self.wave == 'pulse':
            x = pulse(f, self.duty)
            if self.detune:
                x = 0.6 * x + 0.4 * pulse(f * 2 ** (self.detune / 1200), self.duty)
        elif self.wave == 'tri':
            x = triangle(f)
        elif self.wave == 'saw':
            x = saw(f)
        else:
            x = sine(f)
        e = env_adsr(n, self.a, self.d, self.s, self.r, hold=held)
        return x * e * self.vol * (vol / 15.0)


# -------------------------------------------------------------------- MML --
NOTE = {'c': 0, 'd': 2, 'e': 4, 'f': 5, 'g': 7, 'a': 9, 'b': 11}


def expand(s):
    """[ ... ]N repeats (nested)."""
    while '[' in s:
        s = re.sub(r'\[([^\[\]]*)\](\d*)', lambda m: m.group(1) * int(m.group(2) or 2), s)
    return s


def parse(mml, drums=False):
    """-> list of events (start_beat, len_beats, midi or drum char, vol, inst, arp)."""
    s = expand(re.sub(r';[^\n]*', '', mml))
    i = 0
    pos = 0.0
    octave = 4
    length = 4.0
    vol = 12
    inst = 0
    arp = None
    ev = []

    def read_len(i, default):
        m = re.match(r'(\d+)?(\.*)', s[i:])
        num, dots = m.group(1), m.group(2)
        L = 4.0 / float(num) if num else default
        add = L
        for _ in dots:
            add /= 2
            L += add
        return i + m.end(), L

    while i < len(s):
        ch = s[i]
        if ch in ' \t\n\r|':
            i += 1
        elif drums and ch in 'kshoxtu':
            i, L = read_len(i + 1, length)
            ev.append((pos, L, ch, vol, inst, None))
            pos += L
        elif ch == 'o':
            m = re.match(r'o(\d)', s[i:])
            octave = int(m.group(1))
            i += m.end()
        elif ch == '<':
            octave -= 1
            i += 1
        elif ch == '>':
            octave += 1
            i += 1
        elif ch == 'l':
            i, length = read_len(i + 1, length)
        elif ch == 'v':
            m = re.match(r'v(\d+)', s[i:])
            vol = int(m.group(1))
            i += m.end()
        elif ch == '@':
            m = re.match(r'@(\d+)', s[i:])
            inst = int(m.group(1))
            i += m.end()
        elif ch == 'A':
            m = re.match(r'A([\d,-]*)', s[i:])
            vals = [int(v) for v in m.group(1).split(',') if v != '']
            arp = vals if len(vals) > 1 else None
            i += m.end()
        elif ch == 'r':
            i, L = read_len(i + 1, length)
            pos += L
        elif ch == '^':
            i, L = read_len(i + 1, length)
            if ev:
                e = ev[-1]
                ev[-1] = (e[0], e[1] + L) + e[2:]
            pos += L
        elif ch in NOTE:
            i += 1
            semi = NOTE[ch]
            while i < len(s) and s[i] in '+#-':
                semi += 1 if s[i] in '+#' else -1
                i += 1
            i, L = read_len(i, length)
            midi = 12 * (octave + 1) + semi
            ev.append((pos, L, midi, vol, inst, arp))
            pos += L
        else:
            raise ValueError('MML: unexpected %r at %d: ...%s' % (ch, i, s[max(0, i - 20):i + 20]))
    return ev, pos


def render_track(events, insts, bpm, total_beats, drums=False):
    spb = 60.0 / bpm
    n = int(total_beats * spb * SR) + SR * 2
    out = np.zeros(n)
    for start, L, note, vol, inst, arp in events:
        o = int(start * spb * SR)
        if drums:
            x = drum(note, vol / 12.0)
        else:
            x = insts[inst].render(note, L, spb, vol, arp)
        end = min(n, o + len(x))
        out[o:end] += x[:end - o]
    return out


def song(tracks, bpm, loop_beat=None):
    """tracks: list of (mml, insts or 'drums', gain). Returns (samples, loop_start_s, length_s).
    The song is cut at the end of the longest track; tails past the end are
    folded back onto the loop start so the loop is seamless."""
    parsed = []
    total = 0.0
    for mml, insts, gain in tracks:
        ev, length = parse(mml, drums=(insts == 'drums'))
        parsed.append((ev, insts, gain))
        total = max(total, length)
    spb = 60.0 / bpm
    n_total = int(round(total * spb * SR))
    mix = np.zeros(n_total + SR * 2)
    for ev, insts, gain in parsed:
        x = render_track(ev, insts if insts != 'drums' else None, bpm, total, drums=(insts == 'drums'))
        mix[:len(x)] += x[:len(mix)] * gain
    loop_s = None
    if loop_beat is not None:
        lo = int(round(loop_beat * spb * SR))
        tail = mix[n_total:]
        mix[lo:lo + len(tail)] += tail
        loop_s = lo / SR
    mix = mix[:n_total]
    mix = highpass_fast(mix, 40)
    mix = lowpass_fast(mix, 14000)
    mix = np.tanh(mix * 0.9)
    return normalize(mix, 0.8), loop_s, n_total / SR


# ------------------------------------------------- v5.32: distorsiyonlu gitar --
class DistInst(Inst):
    """v5.32: "güç akoru" elektro gitar hissi. Testere dalgaları (akor aralıkları
    x hafif detune) toplanır, tanh ile kırpılır (overdrive), tiz uçtan yumuşatılır.
    chord = yarım ses cinsinden akor aralıkları (güç akoru: kök, beşli, oktav)."""

    def __init__(self, chord=(0, 7, 12), drive=4.0, cutoff=4200, spread=9.0, **kw):
        super().__init__(wave='saw', **kw)
        self.chord = chord
        self.drive = drive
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
        raw = np.zeros(n)
        for iv in self.chord:
            for dt in (-self.spread, self.spread):
                f = note_freq(semis + iv + dt / 100.0)
                raw += saw(f) * (1.0 if iv == 0 else 0.8)
        raw /= max(len(self.chord), 1) * 1.2
        raw = np.tanh(raw * self.drive)
        raw = lowpass_fast(raw, self.cutoff)
        e = env_adsr(n, self.a, self.d, self.s, self.r, hold=held)
        return raw * e * self.vol * (vol / 15.0)
