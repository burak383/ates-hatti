"""Sound effects for Ateş Hattı, synthesized from scratch.

    python3 efektler.py        -> ../../assets/sfx/*.wav
    python3 efektler.py isabet_metal isabet_organik olum_robot olum_organik kalkan_sekme
                               -> only the v5.32 realistic impact sounds (the others stay as they are)

v5.32 impact / death sounds (realistic, not arcade), called by game/ses.gd event name:
    isabet_metal    "hit_metal"          a bullet hits a machine: sharp tick + inharmonic metal ring
    isabet_organik  "hit_organic"        a bullet hits a creature / soldier: dull thud, no splat
    kalkan_sekme    "hit" (armour)       a bullet glances off armour / a shield: ricochet whine
    olum_robot      "enemy_down_metal"   a machine dies: metal collapse + short electric crackle
    olum_organik    "enemy_down_organic" a creature / soldier falls: heavy thud + scuff
Pitch and volume of every effect are varied a little on each play by game/ses.gd.
"""
import os

import numpy as np

from olcum import hedefe
from sentez import (SR, env_adsr, env_exp, highpass_fast, lowpass_fast, noise, normalize, note_freq,
                    pulse, saw, sine, sweep, triangle, white, write_wav)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'sfx')


def N(sec):
    return int(sec * SR)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def at(x, sec, total=None):
    """Delay x by `sec`."""
    pad = np.zeros(N(sec))
    return np.concatenate([pad, x])


def fade_tail(x, sec=0.01):
    k = min(len(x), N(sec))
    x = x.copy()
    x[-k:] *= np.linspace(1, 0, k)
    return x


# ------------------------------------------------------------------ guns ---
def ates_normal():
    n = N(0.11)
    f = sweep(1400, 320, n)
    x = pulse(f, 0.5) * env_exp(n, 0.035) * 0.6
    x += noise(20000, n) * env_exp(n, 0.015) * 0.35
    return x


def ates_makineli():
    n = N(0.08)
    x = pulse(sweep(900, 260, n), 0.25) * env_exp(n, 0.025) * 0.5
    x += noise(14000, n) * env_exp(n, 0.02) * 0.45
    return x


def ates_yayilim():
    n = N(0.16)
    f = sweep(1100, 220, n)
    x = (pulse(f, 0.5) + pulse(f * 1.012, 0.25)) * env_exp(n, 0.05) * 0.35
    x += noise(9000, n) * env_exp(n, 0.04) * 0.45
    return x


def ates_lazer():
    n = N(0.22)
    t = np.arange(n) / SR
    f = sweep(2600, 500, n) * (1 + 0.04 * np.sin(2 * np.pi * 60 * t))
    x = pulse(f, 0.125) * env_adsr(n, 0.002, 0.08, 0.5, 0.08) * 0.45
    x += sine(f * 0.5) * env_exp(n, 0.1) * 0.3
    return x


def ates_alev():
    n = N(0.3)
    x = lowpass_fast(noise(sweep(6000, 1500, n), n), 2500) * env_adsr(n, 0.01, 0.1, 0.6, 0.15) * 1.2
    x += triangle(sweep(180, 70, n), 0) * env_exp(n, 0.12) * 0.5
    return x


def dusman_ates():
    n = N(0.07)
    x = pulse(sweep(700, 300, n), 0.25) * env_exp(n, 0.02) * 0.35
    return x


def taret():
    n = N(0.18)
    x = triangle(sweep(240, 60, n), 0) * env_exp(n, 0.07) * 0.9
    x += noise(7000, n) * env_exp(n, 0.04) * 0.5
    x += pulse(sweep(500, 200, n), 0.5) * env_exp(n, 0.03) * 0.25
    return x


# ---------------------------------------------------------------- impacts --
def zirh():
    """Bullet bouncing off armour."""
    n = N(0.12)
    x = (sine(np.full(n, 2350.0)) * 0.5 + sine(np.full(n, 3720.0)) * 0.35 +
         sine(np.full(n, 5180.0)) * 0.2) * env_exp(n, 0.03)
    x += noise(30000, n) * env_exp(n, 0.004) * 0.4
    return x * 0.7


def parca():
    """A shot bites into a boss weapon (v1.6): a short metallic crunch."""
    n = N(0.11)
    x = noise(sweep(7000, 1800, n), n) * env_exp(n, 0.03) * 0.8
    x += pulse(sweep(320, 110, n), 0.3) * env_exp(n, 0.045) * 0.5
    x += sine(np.full(n, 1320.0)) * env_exp(n, 0.02) * 0.25
    return lowpass_fast(x, 7000)


def vurus():
    """An enemy is destroyed."""
    n = N(0.22)
    x = noise(sweep(12000, 2500, n), n) * env_exp(n, 0.07) * 0.7
    x += pulse(sweep(500, 90, n), 0.5) * env_exp(n, 0.06) * 0.35
    return x


def patlama():
    n = N(0.55)
    x = noise(sweep(5000, 600, n), n) * env_exp(n, 0.16)
    x += sine(sweep(110, 35, n)) * env_exp(n, 0.2) * 0.8
    return lowpass_fast(x, 5000)


def buyuk_patlama():
    n = N(1.3)
    x = noise(sweep(4000, 250, n), n) * env_exp(n, 0.4)
    x += noise(1200, n) * env_exp(n, 0.6) * 0.5
    x += sine(sweep(90, 28, n)) * env_exp(n, 0.45)
    x = lowpass_fast(x, 3500)
    # a second blast
    y = noise(sweep(3500, 300, N(0.7)), N(0.7)) * env_exp(N(0.7), 0.2) * 0.6
    return mix(x, at(y, 0.18))


# ---------------------------------------------------------------- player ---
def olum():
    """The player is hit: a falling three-note figure over a crunch."""
    parts = []
    for i, (m, d) in enumerate(((76, 0.09), (71, 0.09), (64, 0.09), (52, 0.45))):
        n = N(d + 0.05)
        f = np.full(n, note_freq(m))
        if i == 3:
            f = sweep(note_freq(m), note_freq(m - 14), n)
        x = pulse(f, 0.5) * env_adsr(n, 0.002, 0.08, 0.6, 0.05) * 0.5
        parts.append(at(x, sum(dd for _, dd in ((76, 0.09), (71, 0.09), (64, 0.09), (52, 0.45))[:i])))
    crunch = noise(sweep(9000, 800, N(0.35)), N(0.35)) * env_exp(N(0.35), 0.12) * 0.5
    return mix(*parts, crunch)


def silah_al():
    """Power-up: fast rising arpeggio."""
    notes = [60, 64, 67, 72, 76, 79, 84, 88]
    parts = []
    for i, m in enumerate(notes):
        n = N(0.12)
        x = pulse(np.full(n, note_freq(m)), 0.25) * env_exp(n, 0.06) * 0.45
        x += pulse(np.full(n, note_freq(m + 12)), 0.125) * env_exp(n, 0.04) * 0.15
        parts.append(at(x, i * 0.045))
    return mix(*parts)


# ------------------------------------------------------------------ world --
def kapi():
    """A hatch opening: servo whine + clank."""
    n = N(0.32)
    t = np.arange(n) / SR
    whine = pulse(sweep(180, 420, n) * (1 + 0.03 * np.sin(2 * np.pi * 30 * t)), 0.125) * \
        env_adsr(n, 0.02, 0.2, 0.7, 0.05) * 0.25
    clank_n = N(0.12)
    clank = (sine(np.full(clank_n, 820.0)) * 0.4 + noise(15000, clank_n) * 0.4) * env_exp(clank_n, 0.03)
    return mix(whine, at(clank, 0.24))


def uyari():
    """Boss warning siren (three wails)."""
    parts = []
    for i in range(3):
        n = N(0.38)
        t = np.arange(n) / SR
        f = 620 + 280 * np.sin(np.pi * t / 0.38)
        x = (pulse(f, 0.5) * 0.5 + pulse(f * 1.5, 0.25) * 0.2) * env_adsr(n, 0.02, 0.1, 0.9, 0.06)
        parts.append(at(x, i * 0.42))
    return mix(*parts) * 0.6


def duraklat():
    n1, n2 = N(0.06), N(0.1)
    a = pulse(np.full(n1, note_freq(81)), 0.5) * env_exp(n1, 0.05)
    b = pulse(np.full(n2, note_freq(88)), 0.5) * env_exp(n2, 0.06)
    return mix(a * 0.4, at(b * 0.4, 0.07))


def menu():
    n = N(0.06)
    return pulse(np.full(n, note_freq(84)), 0.25) * env_exp(n, 0.03) * 0.4


def basla():
    """Start pressed: bright chime chord."""
    parts = []
    for i, m in enumerate((64, 71, 76, 83, 88)):
        n = N(0.7)
        x = pulse(np.full(n, note_freq(m)), 0.25) * env_exp(n, 0.25) * 0.25
        parts.append(at(x, i * 0.035))
    return mix(*parts)


def hasar():
    """The player loses a heart (armour hit)."""
    n = N(0.28)
    x = pulse(sweep(660, 140, n), 0.25) * env_exp(n, 0.1) * 0.5
    x += noise(9000, n) * env_exp(n, 0.04) * 0.35
    x *= 1 + 0.5 * np.sign(np.sin(2 * np.pi * 30 * np.arange(n) / SR))
    return x


def kontrol():
    """Checkpoint reached: two bright rising notes."""
    parts = []
    for i, m in enumerate((79, 84, 91)):
        n = N(0.22 if i < 2 else 0.45)
        x = pulse(np.full(n, note_freq(m)), 0.25) * env_exp(n, 0.12 if i < 2 else 0.2) * 0.4
        x += pulse(np.full(n, note_freq(m - 12)), 0.5) * env_exp(n, 0.08) * 0.15
        parts.append(at(x, i * 0.09))
    return mix(*parts)


def ekstra_can():
    """Extra life: a bright six-note fanfare."""
    notes = [(72, 0.07), (76, 0.07), (79, 0.07), (84, 0.12), (79, 0.07), (88, 0.35)]
    parts = []
    t = 0.0
    for m, d in notes:
        n = N(d + 0.08)
        x = pulse(np.full(n, note_freq(m)), 0.25) * env_adsr(n, 0.003, 0.08, 0.6, 0.06, hold=N(d)) * 0.4
        x += triangle(np.full(n, note_freq(m - 12))) * env_exp(n, 0.1) * 0.3
        parts.append(at(x, t))
        t += d
    return mix(*parts)


def dalis():
    """A drone dives: falling whistle."""
    n = N(0.4)
    t = np.arange(n) / SR
    f = sweep(1800, 500, n) * (1 + 0.02 * np.sin(2 * np.pi * 40 * t))
    return pulse(f, 0.125) * env_adsr(n, 0.02, 0.2, 0.6, 0.1) * 0.35


def inis():
    """Landing thud (quiet)."""
    n = N(0.06)
    return triangle(sweep(120, 60, n), 0) * env_exp(n, 0.02) * 0.4


def atil():
    """Player dash: a quick airy whoosh with a rising chirp."""
    n = N(0.22)
    t = np.arange(n) / SR
    rate = np.where(t < 0.07, sweep(3000, 14000, n), sweep(14000, 4000, n))
    x = noise(rate, n) * env_adsr(n, 0.015, 0.06, 0.35, 0.08) * 0.6
    x += pulse(sweep(300, 1200, n), 0.125) * env_exp(n, 0.04) * 0.2
    return lowpass_fast(x, 9000)


def sarj():
    """Boss charging an attack: a rising, wobbling hum (the warning sign)."""
    n = N(0.6)
    t = np.arange(n) / SR
    f = sweep(110, 440, n) * (1 + 0.04 * np.sin(2 * np.pi * 14 * t))
    x = pulse(f, 0.25) * 0.35 + triangle(f * 0.5) * 0.4
    return x * env_adsr(n, 0.05, 0.3, 0.9, 0.05)


def top_atis():
    """Heavy tank cannon."""
    n = N(0.7)
    x = noise(sweep(3000, 300, n), n) * env_exp(n, 0.18) * 0.9
    x += sine(sweep(80, 30, n)) * env_exp(n, 0.3)
    x += pulse(sweep(220, 50, n), 0.5) * env_exp(n, 0.06) * 0.4
    return lowpass_fast(x, 4000)


def gaz():
    """Poison gas spraying out: a long hiss."""
    n = N(1.0)
    x = noise(9000, n) * env_adsr(n, 0.08, 0.4, 0.7, 0.3) * 0.5
    x += noise(sweep(2500, 1200, n), n, short=True) * env_adsr(n, 0.1, 0.3, 0.5, 0.3) * 0.15
    return lowpass_fast(x, 7000)


def yumruk():
    """Heavy punch / landing of the brute."""
    n = N(0.25)
    x = sine(sweep(140, 40, n)) * env_exp(n, 0.08)
    x += noise(sweep(6000, 800, n), n) * env_exp(n, 0.03) * 0.6
    return x


def tirpan():
    """Scythe swing: a sharp metallic swish."""
    n = N(0.28)
    x = noise(sweep(16000, 3000, n), n) * env_adsr(n, 0.01, 0.05, 0.3, 0.1) * 0.5
    x += sine(sweep(2600, 1800, n)) * env_exp(n, 0.06) * 0.25
    return x


def asit():
    """v1.9.2: falling into the acid of level 2: a sizzle and a few bubbles."""
    n = N(0.7)
    x = noise(11000, n) * env_adsr(n, 0.005, 0.12, 0.45, 0.4) * 0.55
    x = highpass_fast(x, 2500)
    rnd = np.random.RandomState(7)
    for k in range(6):
        m = N(0.07)
        f0 = 260 + rnd.randint(0, 220)
        b = sine(sweep(f0, f0 * 2.6, m)) * env_exp(m, 0.03) * 0.35
        x = mix(x, at(b, 0.04 + k * 0.09 + rnd.uniform(0, 0.03)))
    return x


def yazi():
    """v2.0: one letter typed on the story screen: a soft click."""
    n = N(0.025)
    x = noise(7000, n) * env_exp(n, 0.006) * 0.5
    x += sine(sweep(1900, 1400, n)) * env_exp(n, 0.008) * 0.3
    return x


# ------------------------------------------------------------ v3.7 world --
def carpma():
    """v3.7: something heavy slams the floor (the press, a boss landing):
    a deep thump, a metal clang and grit."""
    n = N(0.45)
    x = triangle(sweep(110, 38, n), 0) * env_exp(n, 0.16) * 1.0
    x += noise(sweep(5000, 600, n), n) * env_exp(n, 0.07) * 0.6
    m = N(0.25)
    x = mix(x, (sine(np.full(m, 410.0)) * 0.3 + sine(np.full(m, 967.0)) * 0.18) * env_exp(m, 0.06))
    return lowpass_fast(x, 6000)


def bant():
    """v3.7: a conveyor's rollers under the feet: a soft rattle."""
    x = np.zeros(N(0.16))
    for k in range(4):
        m = N(0.02)
        c = noise(9000, m) * env_exp(m, 0.005) * 0.5 + sine(np.full(m, 640.0)) * env_exp(m, 0.006) * 0.3
        x = mix(x, at(c, k * 0.04))
    return x


def asansor():
    """v3.7: a lift / platform moving off: a motor winding up."""
    n = N(0.5)
    t = np.arange(n) / SR
    f = sweep(70, 150, n) * (1 + 0.05 * np.sin(2 * np.pi * 18 * t))
    x = pulse(f, 0.25) * env_adsr(n, 0.06, 0.2, 0.55, 0.2) * 0.35
    x += lowpass_fast(noise(3000, n), 900) * env_adsr(n, 0.05, 0.2, 0.5, 0.2) * 0.4
    return x


def durak():
    """v3.7: a lift / platform stopping: a short metal clunk."""
    n = N(0.16)
    x = triangle(sweep(160, 70, n), 0) * env_exp(n, 0.05) * 0.8
    x += (sine(np.full(n, 520.0)) * 0.25 + noise(8000, n) * 0.3) * env_exp(n, 0.02)
    return x


def merdiven():
    """v3.7: one step on a ladder / rope rung: a tiny knock."""
    n = N(0.05)
    x = triangle(sweep(420, 260, n), 0) * env_exp(n, 0.012) * 0.6
    x += noise(4000, n) * env_exp(n, 0.006) * 0.3
    return x


def zipla_d():
    """v3.7: a creature jumps (it used to borrow the player's dash sound):
    a wet springy chirp."""
    n = N(0.16)
    x = pulse(sweep(180, 520, n), 0.25) * env_exp(n, 0.06) * 0.45
    x += lowpass_fast(noise(5000, n), 2000) * env_exp(n, 0.03) * 0.35
    return x


def gorev():
    """v3.7: a training task is done: a bright two-note tick."""
    a, b = N(0.07), N(0.16)
    x = pulse(np.full(a, note_freq(84)), 0.25) * env_exp(a, 0.05) * 0.45
    y = pulse(np.full(b, note_freq(91)), 0.25) * env_exp(b, 0.08) * 0.45
    y += pulse(np.full(b, note_freq(96)), 0.5) * env_exp(b, 0.06) * 0.2
    return mix(x, at(y, 0.075))


# ------------------------------------------------------------- v4.0 heat --
def asiri_isi():
    """v4.0: the gun overheats: a hiss of steam over a falling alarm."""
    n = N(0.6)
    t = np.arange(n) / SR
    hiss = highpass_fast(noise(16000, n), 2500) * env_adsr(n, 0.01, 0.2, 0.5, 0.3) * 0.5
    al = pulse(sweep(1200, 500, n) * (1 + 0.03 * np.sin(2 * np.pi * 14 * t)), 0.25) * env_exp(n, 0.25) * 0.35
    return mix(hiss, al)


def isi_dalga():
    """v4.0: the heat vented as a blast: a deep whoomp with a rising sizzle."""
    n = N(0.55)
    x = triangle(sweep(150, 40, n), 0) * env_exp(n, 0.2) * 1.0
    x += lowpass_fast(noise(sweep(3000, 9000, n), n), 7000) * env_adsr(n, 0.005, 0.1, 0.4, 0.3) * 0.55
    m = N(0.2)
    return mix(x, pulse(sweep(300, 900, m), 0.5) * env_exp(m, 0.08) * 0.3)


def yagmur():
    """v5.1: steady rain, a seamless 4 s loop (game/hava.gd plays it looped)."""
    rng = np.random.default_rng(7)
    T, X = 4.0, 0.5                      # loop length, crossfade
    n = N(T + X)
    w = rng.standard_normal(n)
    x = (lowpass_fast(w, 5500) - lowpass_fast(w, 500)) * 0.6       # the hiss
    x += lowpass_fast(rng.standard_normal(n), 250) * 0.5           # body
    # single drops: short bright ticks
    for t in rng.uniform(0, T + X, int(45 * (T + X))):
        k = N(t)
        m = min(N(0.025), n - k)
        if m <= 0:
            continue
        burst = rng.standard_normal(m) * np.exp(-np.arange(m) / SR / 0.004)
        x[k:k + m] += highpass_fast(burst, 2500) * rng.uniform(0.15, 0.5)
    # slow swell
    x *= 1.0 + 0.12 * np.sin(np.arange(n) / SR * 2 * np.pi * 0.5)
    # seamless: the extra half second fades into the start
    k = N(X)
    out = x[:N(T)].copy()
    f = np.linspace(0, 1, k)
    out[:k] = out[:k] * f + x[N(T):N(T) + k] * (1 - f)
    return out


def gok_gurultusu():
    """v5.1: thunder after the lightning: a crack, then a long low rumble."""
    rng = np.random.default_rng(3)
    n = N(3.2)
    t = np.arange(n) / SR
    crack = rng.standard_normal(n) * np.exp(-t / 0.05)
    crack = lowpass_fast(crack, 3500) * 0.8
    rumble = lowpass_fast(rng.standard_normal(n), 140)
    rumble += lowpass_fast(rng.standard_normal(n), 60) * 1.5
    # rolls: a few uneven swells
    roll = 0.5 + 0.5 * np.abs(np.sin(t * 2.3 + 0.7)) * (0.6 + 0.4 * np.sin(t * 5.1))
    env = np.minimum(1.0, t / 0.08) * np.exp(-t / 1.1)
    x = crack + rumble * roll * env * 6.0
    return fade_tail(x, 0.4)


def tipi():
    """v5.2: blizzard wind, a seamless 6 s loop (louder while a gust blows)."""
    rng = np.random.default_rng(21)
    T, X = 6.0, 0.8
    n = N(T + X)
    t = np.arange(n) / SR
    w = rng.standard_normal(n)
    # howl: narrow bands of noise, faded into each other so the pitch wanders
    bands = []
    for lo, hi in [(260, 340), (380, 470), (520, 640), (700, 840)]:
        bands.append(lowpass_fast(w, hi) - lowpass_fast(w, lo))
    x = np.zeros(n)
    for i, b in enumerate(bands):
        g = 0.5 + 0.5 * np.sin(t * 2 * np.pi * (0.13 + 0.05 * i) + i * 1.7)
        x += b * g ** 2 * 2.2
    # rush: broad hiss of blown snow, and a low body
    x += (lowpass_fast(rng.standard_normal(n), 3000) - lowpass_fast(rng.standard_normal(n), 900)) * 0.35
    x += lowpass_fast(rng.standard_normal(n), 120) * 0.6
    x *= 0.75 + 0.25 * np.sin(t * 2 * np.pi * 0.31)
    k = N(X)
    out = x[:N(T)].copy()
    f = np.linspace(0, 1, k)
    out[:k] = out[:k] * f + x[N(T):N(T) + k] * (1 - f)
    return out


def motor():
    """v5.3: the boat's outboard motor, a seamless 2 s loop."""
    rng = np.random.default_rng(31)
    T = 2.0
    n = N(T)
    t = np.arange(n) / SR
    f0 = 46.0                                # 2 s holds a whole number of cycles
    x = np.zeros(n)
    for k, a in [(1, 1.0), (2, 0.6), (3, 0.35), (5, 0.18)]:
        x += a * np.sin(2 * np.pi * f0 * k * t)
    # the putter: each firing a short thump
    puls = (0.5 + 0.5 * np.sin(2 * np.pi * 23.0 * t)) ** 4
    x = x * (0.5 + 0.8 * puls)
    w = rng.standard_normal(n)
    x += (lowpass_fast(w, 1800) - lowpass_fast(w, 300)) * 0.25
    # water rush under the hull
    x += lowpass_fast(rng.standard_normal(n), 700) * 0.3
    k = N(0.2)
    x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k)
    return x[:n - k] if False else x


def ates_simsek():
    """v5.4 chain lightning shot: a bright electric zap."""
    rng = np.random.default_rng(41)
    n = N(0.22)
    t = np.arange(n) / SR
    w = rng.standard_normal(n)
    buzz = np.sign(np.sin(2 * np.pi * (900 - 2600 * t) * t)) * 0.5
    x = (highpass_fast(w, 2500) * 0.8 + buzz) * np.exp(-t / 0.06)
    x *= 0.6 + 0.4 * (rng.random(n) > 0.5)
    return fade_tail(x, 0.03)


def zincir():
    """v5.4 the lightning jumping between enemies: crackle."""
    rng = np.random.default_rng(43)
    n = N(0.35)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k in range(9):
        a = N(rng.uniform(0, 0.28))
        m = min(N(0.03), n - a)
        burst = rng.standard_normal(m) * np.exp(-np.arange(m) / SR / 0.008)
        x[a:a + m] += highpass_fast(burst, 1800) * rng.uniform(0.4, 1.0)
    x += np.sin(2 * np.pi * 120 * t) * 0.25 * np.exp(-t / 0.12)
    return fade_tail(x, 0.05)


def ates_sekme():
    """v5.4 bouncing bomb launch: a hollow thunk."""
    n = N(0.25)
    t = np.arange(n) / SR
    f = 260 * np.exp(-t / 0.05) + 90
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.07)
    rng = np.random.default_rng(45)
    x += lowpass_fast(rng.standard_normal(n), 1500) * 0.3 * np.exp(-t / 0.02)
    return fade_tail(x, 0.04)


# ------------------------------------ v5.35: realistic weapon identities ----
# One sound per weapon (game/ses.gd maps fire_0..fire_8 to these). Built from
# filtered noise + body thumps, not square waves: a crack (broadband, very short),
# a body (low, short) and a tail (the room). Old ates_* files stay as they are.
def _crack(n, rng, hp=1800, decay=0.004):
    return highpass_fast(rng.standard_normal(n), hp) * env_exp(n, decay)


def _tail(n, rng, lp=1500, decay=0.09, delay=0.004):
    x = lowpass_fast(rng.standard_normal(n), lp) * env_exp(n, decay)
    k = N(delay)
    x[:k] *= np.linspace(0, 1, k)
    return x


def tufek_atis():
    """v5.35 rifle, single shot: sharp crack, a short chest thump, a thin room tail."""
    rng = np.random.default_rng(71)
    n = N(0.32)
    crack = _crack(n, rng, 1400, 0.0035)
    body = sine(sweep(210, 70, n)) * env_exp(n, 0.03)
    tail = _tail(n, rng, 1800, 0.08, 0.006)
    x = crack * 1.0 + body * 0.75 + tail * 0.35
    return lowpass_fast(np.tanh(x * 1.8), 11000)


def makineli_atis():
    """v5.35 machine gun, one round of a burst: drier and tighter than the rifle,
    plus the bolt's little metal tick right after (it plays 9 times a second)."""
    rng = np.random.default_rng(72)
    n = N(0.15)
    crack = _crack(n, rng, 2200, 0.0025)
    body = sine(sweep(260, 95, n)) * env_exp(n, 0.017)
    tail = _tail(n, rng, 2600, 0.035, 0.002)
    tick = at(highpass_fast(rng.standard_normal(N(0.02)), 3500) * env_exp(N(0.02), 0.003), 0.045)
    x = mix(crack * 0.9 + body * 0.55 + tail * 0.3, tick * 0.22)
    return lowpass_fast(np.tanh(x * 1.7), 12000)


def pompali_atis():
    """v5.35 spread gun (shotgun): a wide boom, long low tail, a heavy kick."""
    rng = np.random.default_rng(73)
    n = N(0.5)
    crack = _crack(n, rng, 900, 0.008)
    body = sine(sweep(150, 42, n)) * env_exp(n, 0.07)
    boom = lowpass_fast(rng.standard_normal(n), 1100) * env_exp(n, 0.06)
    tail = _tail(n, rng, 900, 0.17, 0.01)
    x = crack * 0.8 + body * 1.0 + boom * 0.7 + tail * 0.4
    return lowpass_fast(np.tanh(x * 1.6), 7000)


def lazer_vinla():
    """v5.35 laser: a low electric hum with a fast falling zap (sine + FM, no
    square wave), a thin burst of air at the start."""
    rng = np.random.default_rng(74)
    n = N(0.3)
    t = np.arange(n) / SR
    f = sweep(3400, 620, n)
    zap = sine(f + 140 * np.sin(2 * np.pi * 95 * t)) * env_adsr(n, 0.001, 0.07, 0.35, 0.1)
    hum = sine(np.full(n, 120.0) * (1 + 0.02 * np.sin(2 * np.pi * 30 * t))) * env_exp(n, 0.12)
    air = highpass_fast(rng.standard_normal(n), 3000) * env_exp(n, 0.012)
    return lowpass_fast(np.tanh((zap * 0.8 + hum * 0.5 + air * 0.35) * 1.5), 9000)


def alev_puskurtme():
    """v5.35 flamethrower: an ignition pop, then a rushing roar with a soft crackle."""
    rng = np.random.default_rng(75)
    n = N(0.4)
    t = np.arange(n) / SR
    roar = lowpass_fast(rng.standard_normal(n), 2400)
    roar = highpass_fast(roar, 180) * env_adsr(n, 0.015, 0.18, 0.55, 0.14)
    gust = 0.75 + 0.25 * np.sin(2 * np.pi * 17 * t + 1.3)
    crack = np.zeros(n)
    for _ in range(14):
        a = N(rng.uniform(0.02, 0.34))
        m = min(N(0.012), n - a)
        crack[a:a + m] += rng.standard_normal(m) * np.exp(-np.arange(m) / SR / 0.003) * rng.uniform(0.2, 0.7)
    pop = sine(sweep(120, 55, n)) * env_exp(n, 0.025)
    return roar * gust * 0.9 + highpass_fast(crack, 1500) * 0.35 + pop * 0.6


def roket_firlat():
    """v5.35 rocket launch: tube thump, ignition, a rising rush that fades
    behind (the rocket moves away) with hiss."""
    rng = np.random.default_rng(76)
    n = N(0.75)
    t = np.arange(n) / SR
    thump = sine(sweep(110, 32, n)) * env_exp(n, 0.07)
    w = rng.standard_normal(n)
    rush = lowpass_fast(w, 600) * np.minimum(t / 0.12, 1.0)
    rush += lowpass_fast(highpass_fast(w, 900), 4200) * np.minimum(t / 0.2, 1.0) * 0.8
    rush *= np.exp(-np.maximum(t - 0.1, 0) / 0.28)
    ig = highpass_fast(rng.standard_normal(n), 1200) * env_exp(n, 0.006)
    x = thump * 0.9 + rush * 1.0 + ig * 0.4
    return lowpass_fast(np.tanh(x * 1.3), 8000)


def gudumlu_atis():
    """v5.35 guided missile: a soft air-pressure 'thoomp' and a small hiss."""
    rng = np.random.default_rng(77)
    n = N(0.32)
    t = np.arange(n) / SR
    thoomp = sine(sweep(190, 70, n)) * env_exp(n, 0.04)
    w = rng.standard_normal(n)
    hiss = lowpass_fast(highpass_fast(w, 1500), 5200) * np.minimum(t / 0.05, 1.0) * np.exp(-t / 0.1)
    puff = lowpass_fast(w, 800) * env_exp(n, 0.03)
    return lowpass_fast(thoomp * 0.85 + hiss * 0.5 + puff * 0.45, 7000)


def simsek_cat():
    """v5.35 chain lightning: a dry electric arc: crackle bursts over a 100 Hz buzz."""
    rng = np.random.default_rng(78)
    n = N(0.28)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k in range(18):
        a = N(rng.uniform(0, 0.17) + k * 0.004)
        m = min(N(0.014), n - a)
        if m > 0:
            x[a:a + m] += rng.standard_normal(m) * np.exp(-np.arange(m) / SR / 0.0035) * rng.uniform(0.3, 1.0)
    x = highpass_fast(x, 2200)
    buzz = sine(np.full(n, 100.0)) * 0.6 + sine(np.full(n, 300.0)) * 0.25
    zap = highpass_fast(rng.standard_normal(n), 3500) * env_exp(n, 0.02)
    return np.tanh((x * 1.2 + buzz * np.exp(-t / 0.07) * 0.5 + zap * 0.4) * 1.5)


def sekme_atis():
    """v5.35 bouncing bomb launcher: a hollow tube 'bloop' with a faint metal ring."""
    rng = np.random.default_rng(79)
    n = N(0.34)
    t = np.arange(n) / SR
    bloop = sine(sweep(300, 78, n)) * env_exp(n, 0.06)
    air = lowpass_fast(rng.standard_normal(n), 1300) * env_exp(n, 0.015)
    ring = sum(sine(np.full(n, f)) * a for f, a in ((690.0, 0.14), (1130.0, 0.09), (1730.0, 0.05))) * env_exp(n, 0.05)
    tick = highpass_fast(rng.standard_normal(n), 2500) * env_exp(n, 0.0025)
    return lowpass_fast(np.tanh((bloop * 1.0 + air * 0.5 + ring + tick * 0.3) * 1.5), 8000)


def kovan_tingirti():
    """v5.35 a brass casing bouncing on the floor: a tiny, high, quickly dying ping."""
    rng = np.random.default_rng(80)
    n = N(0.14)
    modes = ((4300.0, 1.0, 0.030), (6900.0, 0.55, 0.022), (9300.0, 0.3, 0.014))
    x = sum(sine(np.full(n, f)) * a * env_exp(n, d) for f, a, d in modes)
    x = x + highpass_fast(rng.standard_normal(n), 3000) * env_exp(n, 0.0015) * 0.5
    return x


# --------------------------------------------- v5.32: realistic impacts ----
def _metal_ring(n, rng, taban=1.0):
    """Inharmonic metal modes (a struck plate), decaying fast."""
    x = np.zeros(n)
    for f, a, d in [(1180, 0.50, 0.055), (2630, 0.40, 0.038), (4210, 0.30, 0.022), (6100, 0.18, 0.013)]:
        f = f * taban * rng.uniform(0.96, 1.04)
        x += sine(np.full(n, f)) * env_exp(n, d) * a
    return x


def isabet_metal():
    """v5.32: a bullet hits a machine: sharp tick, a short metallic ring and a
    little body thump (realistic metal, not the chiptune zing)."""
    rng = np.random.default_rng(61)
    n = N(0.16)
    click = highpass_fast(rng.standard_normal(n), 1600) * env_exp(n, 0.0025)
    ring = _metal_ring(n, rng)
    body = sine(sweep(280, 120, n)) * env_exp(n, 0.012)
    x = click * 0.9 + ring * 0.55 + body * 0.45
    x = np.tanh(x * 2.4)    # soft clip: the tick is short, this lifts the body so it is not lost
    return lowpass_fast(x, 9000)


def isabet_organik():
    """v5.32: a bullet hits a creature / soldier: a dull, short thump (no splat,
    no blood sound) with a little muffled body noise."""
    rng = np.random.default_rng(62)
    n = N(0.15)
    thump = sine(sweep(150, 55, n)) * env_exp(n, 0.035)
    body = lowpass_fast(lowpass_fast(rng.standard_normal(n), 900), 900) * env_exp(n, 0.02) * 2.2
    tick = highpass_fast(lowpass_fast(rng.standard_normal(n), 3500), 1200) * env_exp(n, 0.002) * 0.5
    return thump * 0.9 + body * 0.6 + tick


def kalkan_sekme():
    """v5.32: a bullet glances off armour / a shield: a ricochet whine falling in
    pitch over a sharp tick, with a faint electric shimmer."""
    rng = np.random.default_rng(63)
    n = N(0.28)
    t = np.arange(n) / SR
    whine = sine(sweep(5200, 1500, n)) * env_exp(n, 0.07)
    ping = sine(np.full(n, 3300.0)) * env_exp(n, 0.05) * 0.3
    click = highpass_fast(rng.standard_normal(n), 2500) * env_exp(n, 0.003)
    shimmer = sine(np.full(n, 6200.0)) * (0.6 + 0.4 * np.sin(2 * np.pi * 38 * t)) * env_exp(n, 0.04) * 0.15
    x = np.tanh((click * 0.8 + whine * 0.6 + ping + shimmer) * 2.0)
    return lowpass_fast(x, 9000)


def olum_robot():
    """v5.32: a machine dies: three or four metal clanks falling apart with a low
    thud and a rumble, over a short electric crackle."""
    rng = np.random.default_rng(64)
    n = N(0.62)
    x = np.zeros(n)
    for sec, a, base in [(0.0, 1.0, 1.0), (0.09, 0.7, 0.8), (0.19, 0.5, 0.65), (0.31, 0.3, 0.9)]:
        k = N(0.18)
        part = _metal_ring(k, rng, base) * 0.6
        part += highpass_fast(rng.standard_normal(k), 1500) * env_exp(k, 0.003) * 0.7
        i = N(sec)
        x[i:i + k] += part * a
    for sec, a in [(0.0, 1.0), (0.2, 0.6)]:
        k = N(0.12)
        i = N(sec)
        x[i:i + k] += sine(sweep(110, 45, k)) * env_exp(k, 0.04) * a * 0.8
    x += lowpass_fast(lowpass_fast(rng.standard_normal(n), 700), 700) * env_exp(n, 0.14) * 3.0
    # electric crackle: random short bright pops over the first 0.28 s
    for _ in range(16):
        i = N(rng.uniform(0.0, 0.28))
        k = min(N(rng.uniform(0.002, 0.009)), n - i)
        pop = highpass_fast(rng.standard_normal(k), 2200) * env_exp(k, 0.003)
        x[i:i + k] += pop * rng.uniform(0.3, 0.8)
    return lowpass_fast(x, 10000)


def olum_organik():
    """v5.32: a creature / soldier falls: a heavy thud, a second softer thump and
    a scuff of dust (no gore)."""
    rng = np.random.default_rng(65)
    n = N(0.34)
    x = sine(sweep(130, 45, n)) * env_exp(n, 0.07)
    k = N(0.2)
    i = N(0.13)
    x[i:i + k] += sine(sweep(95, 40, k)) * env_exp(k, 0.05) * 0.5
    scuff = lowpass_fast(rng.standard_normal(n), 2200) * env_exp(n, 0.07)
    scuff = highpass_fast(scuff, 300)
    x += scuff * 0.7
    return lowpass_fast(x, 5000)


# ------------------------------------------------- v5.53 P7: ayak / iniş / silah
def _adim(tohum, f0, f1, uzun=0.07, parlak=1800, g_tok=1.0, g_surt=0.7):
    """Bot adımı: kısa alçak tok + zemine sürtünen bantlı gürültü. Gerçekçi, kısık."""
    rng = np.random.default_rng(tohum)
    n = N(uzun)
    tok = sine(sweep(f0, f1, n)) * env_exp(n, 0.022)
    surt = highpass_fast(lowpass_fast(lowpass_fast(rng.standard_normal(n), parlak), parlak), 300) * env_exp(n, 0.018) * 3.0
    tik = lowpass_fast(highpass_fast(rng.standard_normal(n), 900), 3500) * env_exp(n, 0.002) * 0.3
    return tok * g_tok + surt * g_surt + tik


def ayak_1():
    """v5.53: koşu adımı, 1. çeşit (game/ses.gd "step" üçünden birini seçer)."""
    return _adim(701, 105, 62, 0.07, 1700)


def ayak_2():
    return _adim(702, 118, 66, 0.065, 2100, 0.9, 0.8)


def ayak_3():
    return _adim(703, 96, 58, 0.075, 1500, 1.05, 0.65)


def _inis(tohum, f0, f1):
    """Bot iniş: adımdan ağır tok + toz sürtmesi + kemer / teçhizat şıngırtısı."""
    rng = np.random.default_rng(tohum)
    n = N(0.16)
    tok = sine(sweep(f0, f1, n)) * env_exp(n, 0.05)
    surt = highpass_fast(lowpass_fast(rng.standard_normal(n), 2200), 300) * env_exp(n, 0.035) * 1.8
    m = N(0.1)
    sing = _metal_ring(m, rng, 1.9) * env_exp(m, 0.02) * 0.12
    x = tok * 1.0 + surt * 0.7
    x[:m] += sing
    return x


def inis_bot_1():
    """v5.53: "land": zıplayıp inme (oyuncu), sandık düşmesi vb."""
    return _inis(711, 130, 55)


def inis_bot_2():
    return _inis(712, 118, 50)


def silah_degis():
    """v5.53: "weapon": silah alma / değiştirme / parça toplama: mekanik "çık-çak" (sürgü) + kısa parlak tını."""
    rng = np.random.default_rng(721)
    out = np.zeros(N(0.34))
    for t0, f, g in ((0.0, 1.0, 1.0), (0.085, 0.78, 0.85)):
        m = N(0.09)
        click = highpass_fast(rng.standard_normal(m), 1400) * env_exp(m, 0.003)
        ring = _metal_ring(m, rng, f * 1.2) * env_exp(m, 0.025) * 0.5
        body = sine(sweep(260 * f, 110 * f, m)) * env_exp(m, 0.014) * 0.7
        seg = (click * 0.9 + ring + body) * g
        i = N(t0)
        out[i:i + m] += seg
    m = N(0.2)
    t = np.arange(m) / SR
    ping = (sine(np.full(m, 1480.0)) + 0.4 * sine(np.full(m, 2960.0))) * env_exp(m, 0.07) * 0.22
    out[N(0.14):N(0.14) + m] += ping
    return out


# ------------------------------------------- v5.53 P7: katmanlı güçlendirme --
def _bant(x, lo, hi):
    return lowpass_fast(highpass_fast(x, lo), hi)


def katman(x, tohum, punch=None, govde=None, kuyruk=None, doy=1.0):
    """Mevcut sesin üstüne üç katman ekler (alçak vuruş + orta gövde + gürültü kuyruğu), hafif doygunluk.

    punch  = (f0, f1, süre, kazanç)        alçak sinüs vuruşu (alçak "yumruk")
    govde  = (lo, hi, çürüme, kazanç)      bantlı gürültü patlaması (orta gövde)
    kuyruk = (lp, çürüme, süre, kazanç)    alçak geçirgen gürültü kuyruğu (patlama / yuvarlanma)
    """
    rng = np.random.default_rng(tohum)
    n0 = len(x)
    n = n0
    if kuyruk:
        n = max(n, N(kuyruk[2]))
    y = np.zeros(n)
    y[:n0] += x
    ref = max(np.max(np.abs(x)), 1e-6)
    if punch:
        f0, f1, sure, g = punch
        m = N(sure)
        p = sine(sweep(f0, f1, m)) * env_exp(m, sure / 3.0)
        y[:m] += p * g * ref
    if govde:
        lo, hi, cur, g = govde
        m = min(n, N(cur * 5))
        b = _bant(rng.standard_normal(m), lo, hi) * env_exp(m, cur)
        b /= max(np.max(np.abs(b)), 1e-6)
        y[:m] += b * g * ref
    if kuyruk:
        lp, cur, sure, g = kuyruk
        m = N(sure)
        k = lowpass_fast(lowpass_fast(rng.standard_normal(m), lp), lp) * env_exp(m, cur)
        k /= max(np.max(np.abs(k)), 1e-6)
        y[:m] += k * g * ref
    s = np.tanh(y * doy / ref) * ref / np.tanh(doy)     # hafif doygunluk, tepeyi korur
    return s


# ---------------------------------------------- 12.25: patronların kendi sesleri --
def _rezonans(x, frekanslar, q=9.0):
    """Gürültüyü / sesi verilen frekanslarda çınlatır (gırtlak, boru, oda)."""
    n = len(x)
    F = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    k = sum(g / (1 + ((f - f0) / (f0 / q)) ** 2) for f0, g in frekanslar)
    return np.fft.irfft(F * k, n)


def biyo_nabiz():
    """Biyo-Çekirdek: ıslak kalp atışı, iki vuruş ve içine çekilen soluk."""
    def vur(f, s):
        n = N(s)
        return sine(sweep(f, f * 0.42, n)) * env_exp(n, s / 3.2)
    n = N(0.75)
    soluk = _rezonans(white(n, 21), [(420, 1.0), (900, 0.5)], 5) * np.linspace(0, 1, n) ** 2 * env_adsr(n, 0.01, 0.6, 1.0, 0.08)
    return mix(vur(105, 0.3), at(vur(88, 0.35) * 0.8, 0.2), soluk / np.max(np.abs(soluk)) * 0.45)


def lazer_dolum():
    """Yörünge Lazeri: dev kondansatörlerin dolması."""
    n = N(0.9)
    t = np.arange(n) / SR
    f = sweep(70, 620, n)
    x = saw(f) * 0.3 + saw(f * 1.007) * 0.3 + sine(f * 3.01) * 0.2 * (t / 0.9)
    return lowpass_fast(x, 5200) * env_adsr(n, 0.12, 0.5, 1.0, 0.05) * (0.8 + 0.2 * np.sin(2 * np.pi * (6 + 16 * t) * t))


def gok_vurus():
    """Yörüngeden inen ışın: çatlama, alçak gövde, sönen vınlama."""
    n = N(0.85)
    x = highpass_fast(white(n, 5), 1500) * env_exp(n, 0.02) * 0.8
    x += sine(sweep(210, 34, n)) * env_exp(n, 0.24)
    x += _rezonans(white(n, 6), [(180, 1.0), (640, 0.6), (1500, 0.3)], 4) * env_exp(n, 0.2) * 3.0
    return x + saw(sweep(900, 120, n)) * env_exp(n, 0.13) * 0.22


def tas_kapi():
    """Kaf Kapısı: taş kanadın sürtünmesi ve çınlayan gong."""
    n = N(1.2)
    surt = _rezonans(white(n, 9), [(90, 1.0), (240, 0.7), (700, 0.25)], 3)
    surt *= (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 9 * np.arange(n) / SR))) * env_adsr(n, 0.08, 0.5, 0.7, 0.3)
    gong = sum(sine(np.full(n, f)) * env_exp(n, d) * g for f, d, g in ((98, 0.7, 1.0), (163, 0.5, 0.6), (261, 0.35, 0.4), (415, 0.2, 0.25)))
    return surt / np.max(np.abs(surt)) * 0.7 + gong * 0.5


def buhar_duduk():
    """Lokomotif: iki sesli buhar düdüğü."""
    n = N(0.95)
    t = np.arange(n) / SR
    e = env_adsr(n, 0.06, 0.3, 0.85, 0.2)
    kay = 1 + 0.015 * np.sin(2 * np.pi * 5.5 * t) - 0.05 * np.exp(-t / 0.05)
    x = sum(sine(np.full(n, f) * kay) * g for f, g in ((392, 1.0), (494, 0.85), (587, 0.7), (1176, 0.18), (988, 0.2)))
    return (x * 0.4 + highpass_fast(white(n, 3), 2400) * 0.16) * e


def vrak():
    """Kurbağa Kral: kalın, boğumlu vraklama."""
    n = N(0.62)
    t = np.arange(n) / SR
    f = np.where(t < 0.3, 92 + 60 * t, 128 - 90 * (t - 0.3))
    tik = np.maximum(0, saw(np.full(n, 34.0) + 10 * t)) ** 2
    x = _rezonans(pulse(f, 0.3) * tik, [(310, 1.0), (760, 0.8), (1250, 0.35)], 5)
    return x / np.max(np.abs(x)) * env_adsr(n, 0.02, 0.4, 0.9, 0.12)


def kukreme():
    """Karakoncolos: göğüsten gelen, titreyen kükreme."""
    n = N(1.0)
    t = np.arange(n) / SR
    f = 74 * (1 + 0.32 * np.sin(np.pi * np.minimum(1, t / 0.7))) * (1 + 0.05 * np.sin(2 * np.pi * 23 * t))
    x = saw(f) + 0.7 * saw(f * 0.5) + lowpass_fast(white(n, 12), 1800) * 1.4
    x = _rezonans(x, [(190, 1.0), (430, 0.9), (980, 0.4)], 3)
    return np.tanh(x / np.max(np.abs(x)) * 2.6) * env_adsr(n, 0.07, 0.5, 0.75, 0.3)


def mayin_bip():
    """İki Ayaklı'nın mayını kuruldu: iki kısa bip."""
    n = N(0.07)
    b = (sine(np.full(n, 1760.0)) + 0.3 * sine(np.full(n, 3520.0))) * env_adsr(n, 0.003, 0.05, 0.7, 0.02)
    return mix(b, at(b, 0.12))


def jet_gecis():
    """Uçan patronların geçişi: yaklaşan ve uzaklaşan motor."""
    n = N(1.1)
    t = np.arange(n) / SR
    zarf = np.exp(-((t - 0.45) / 0.23) ** 2)
    don = 1.25 - 0.5 / (1 + np.exp(-(t - 0.45) / 0.06))
    x = _rezonans(white(n, 31), [(350, 1.0), (900, 0.6), (2200, 0.3)], 2.5)
    return (x / np.max(np.abs(x)) + saw(180 * don) * 0.25 + sine(1400 * don) * 0.1) * zarf


def su_fiskirma():
    """Yerden fışkıran su sütunu."""
    n = N(0.6)
    x = white(n, 14)
    x = lowpass_fast(x, 2600) * env_exp(n, 0.16) + highpass_fast(x, 3000) * env_adsr(n, 0.03, 0.12, 0.3, 0.3) * 0.35
    return x + sine(sweep(70, 210, n)) * env_exp(n, 0.12) * 0.6


def bocek_cir():
    """12.26 Kovan böcekleri: takırtılı, titreyen cırlama."""
    n = N(0.7)
    t = np.arange(n) / SR
    vur = np.maximum(0, np.sin(2 * np.pi * (26 + 14 * t) * t)) ** 6
    x = _rezonans(white(n, 41), [(1900, 1.0), (3100, 0.8), (720, 0.5)], 8)
    return x / np.max(np.abs(x)) * vur * env_adsr(n, 0.02, 0.4, 0.9, 0.15) + pulse(sweep(190, 130, n), 0.2) * vur * 0.3


def zihin_dalga():
    """Zihin saldırısı: içe işleyen, dalgalanan uğultu."""
    n = N(1.0)
    t = np.arange(n) / SR
    f = 210 + 150 * np.sin(2 * np.pi * 2.6 * t) * np.linspace(0.3, 1, n)
    x = sine(f) + 0.7 * sine(f * 1.503) + 0.4 * sine(f * 2.01 + 6 * np.sin(2 * np.pi * 31 * t))
    return x * env_adsr(n, 0.12, 0.6, 0.9, 0.25)


def derin_inilti():
    """Su Anası: derinden gelen, balina gibi inilti."""
    n = N(1.2)
    t = np.arange(n) / SR
    f = 88 + 64 * np.sin(np.pi * t / 1.2) ** 2 + 5 * np.sin(2 * np.pi * 6 * t)
    x = _rezonans(saw(f) + 0.5 * sine(f * 0.5), [(150, 1.0), (380, 0.7), (820, 0.25)], 4)
    return x / np.max(np.abs(x)) * env_adsr(n, 0.15, 0.7, 0.85, 0.3)


def robot_kukre():
    """Zırhlı robotlar: motor devri ve metal korna."""
    n = N(0.85)
    t = np.arange(n) / SR
    f = sweep(62, 118, n) * (1 + 0.02 * np.sin(2 * np.pi * 38 * t))
    x = pulse(f, 0.4) + 0.8 * saw(f * 1.498) + 0.5 * pulse(f * 2.99, 0.2)
    x = _rezonans(x, [(240, 1.0), (690, 0.8), (1700, 0.35)], 3)
    return np.tanh(x / np.max(np.abs(x)) * 2.2) * env_adsr(n, 0.03, 0.5, 0.8, 0.18)


def agac_gicirti():
    """Arçura: bükülen gövdenin gıcırtısı ve çatırtısı."""
    n = N(1.0)
    t = np.arange(n) / SR
    adim = np.cumsum((28 + 40 * np.abs(np.sin(2 * np.pi * 1.3 * t))) / SR) % 1.0
    x = _rezonans(np.where(adim < 0.06, 1.0, 0.0) * white(n, 17), [(410, 1.0), (980, 0.9), (2100, 0.4)], 12)
    return x / np.max(np.abs(x)) * env_adsr(n, 0.05, 0.6, 0.9, 0.2) + sine(sweep(120, 66, n)) * env_exp(n, 0.35) * 0.4


def dev_kukre():
    """Tepegöz: taştan göğüste yankılanan kalın kükreme."""
    n = N(1.15)
    t = np.arange(n) / SR
    f = 52 * (1 + 0.4 * np.sin(np.pi * np.minimum(1, t / 0.9))) * (1 + 0.04 * np.sin(2 * np.pi * 17 * t))
    x = _rezonans(saw(f) + 0.6 * white(n, 23), [(120, 1.0), (300, 0.9), (640, 0.4)], 3)
    x = np.tanh(x / np.max(np.abs(x)) * 2.8) * env_adsr(n, 0.08, 0.6, 0.8, 0.35)
    return mix(x, at(x * 0.3, 0.17))


def dalga_kabar():
    """Kabaran büyük su dalgası."""
    n = N(1.2)
    t = np.arange(n) / SR
    zarf = np.sin(np.pi * np.minimum(1, t / 1.2)) ** 1.5
    return lowpass_fast(white(n, 29), 1500) * zarf * 1.6 + highpass_fast(white(n, 30), 2600) * zarf ** 3 * 0.3 + sine(sweep(46, 84, n)) * zarf * 0.4


PATRON_SES = [biyo_nabiz, lazer_dolum, gok_vurus, tas_kapi, buhar_duduk, vrak, kukreme, mayin_bip, jet_gecis, su_fiskirma,
                bocek_cir, zihin_dalga, derin_inilti, robot_kukre, agac_gicirti, dev_kukre, dalga_kabar]

# ad -> (tohum, katman parametreleri, hedef ses düzeyi LUFS)
GUCLU = {
    'patlama': dict(punch=(78, 34, 0.30, 0.9), govde=(180, 2200, 0.11, 0.55), kuyruk=(900, 0.28, 0.7, 0.35), doy=1.5),
    'buyuk_patlama': dict(punch=(60, 26, 0.55, 1.0), govde=(150, 1800, 0.2, 0.5), kuyruk=(700, 0.5, 1.6, 0.4), doy=1.6),
    'kalkan_sekme': dict(punch=(190, 95, 0.05, 0.55), govde=(500, 3500, 0.015, 0.25), doy=1.2),
    'isabet_metal': dict(punch=(200, 90, 0.06, 0.6), govde=(700, 3200, 0.03, 0.35), kuyruk=(2500, 0.05, 0.22, 0.12), doy=1.3),
    'isabet_organik': dict(punch=(120, 55, 0.1, 0.8), govde=(180, 1300, 0.04, 0.5), kuyruk=(900, 0.06, 0.2, 0.12), doy=1.3),
    'olum_robot': dict(punch=(130, 40, 0.28, 0.8), govde=(280, 2600, 0.1, 0.45), kuyruk=(1400, 0.2, 0.8, 0.22), doy=1.4),
    'olum_organik': dict(punch=(100, 40, 0.32, 0.8), govde=(150, 1500, 0.09, 0.45), kuyruk=(1800, 0.13, 0.5, 0.2), doy=1.3),
    'hasar': dict(punch=(170, 62, 0.2, 0.9), govde=(450, 3000, 0.06, 0.45), kuyruk=(1000, 0.14, 0.4, 0.2), doy=1.5),
    'silah_al': dict(punch=(220, 110, 0.09, 0.6), govde=(2500, 9000, 0.05, 0.3), kuyruk=(6000, 0.1, 0.55, 0.12), doy=1.2),
    'gorev': dict(punch=(330, 165, 0.07, 0.5), govde=(3000, 10000, 0.05, 0.3), kuyruk=(7000, 0.12, 0.4, 0.12), doy=1.2),
    'merdiven': dict(punch=(210, 100, 0.06, 0.8), govde=(600, 3200, 0.03, 0.6), kuyruk=(2500, 0.05, 0.14, 0.2), doy=1.3),
    'zipla_d': dict(punch=(150, 70, 0.14, 0.8), govde=(300, 1600, 0.05, 0.5), kuyruk=(1500, 0.09, 0.28, 0.2), doy=1.3),
}
# ses düzeyi hedefleri (etkin LUFS, olcum.py): güçlendirilen / yeni sesler birbirine denk otursun
HEDEF_LUFS = {
    'patlama': -15.0, 'buyuk_patlama': -14.0, 'kalkan_sekme': -17.0, 'isabet_metal': -16.0, 'isabet_organik': -16.0,
    'olum_robot': -16.0, 'olum_organik': -16.0, 'hasar': -16.0, 'silah_al': -16.0, 'gorev': -16.0,
    'merdiven': -19.0, 'zipla_d': -18.0,
    # yeni, kasıtlı kısık
    'ayak_1': -27.0, 'ayak_2': -27.0, 'ayak_3': -27.0, 'inis_bot_1': -21.0, 'inis_bot_2': -21.0, 'silah_degis': -17.0,
    **dict.fromkeys((f.__name__ for f in PATRON_SES), -17.0), 'gok_vurus': -15.0, 'mayin_bip': -22.0,
}

# ---------------------------------------- 13.1 dron atışları (kısa, silahın altında kalır) ---
def dron_gozcu():
    n = N(0.09); return sine(sweep(1900, 620, n)) * env_exp(n, 0.03) + pulse(sweep(900, 300, n), 0.3) * env_exp(n, 0.02) * .3

def dron_sahin():
    n = N(0.14); return highpass_fast(noise(16000, n), 2600) * np.sin(np.linspace(0, np.pi, n)) ** 2 * .8 + sine(sweep(3400, 2500, n)) * env_exp(n, 0.05) * .35

def dron_ari():
    n = N(0.1); return saw(sweep(260, 420, n)) * np.sin(np.linspace(0, np.pi, n)) * .5 + sine(sweep(3000, 1500, n)) * env_exp(n, 0.018) * .6

def dron_kure():
    n = N(0.17); t = np.arange(n) / SR; return sine(sweep(420, 980, n)) * env_exp(n, 0.07) * (1 + .5 * np.sin(2 * np.pi * 38 * t)) * .7

def dron_ejder():
    n = N(0.2); return lowpass_fast(noise(9000, n), 1500) * env_exp(n, 0.08) * 1.2 + sine(sweep(240, 90, n)) * env_exp(n, 0.06) * .6

def dron_ufo():
    n = N(0.16); t = np.arange(n) / SR; return triangle(700 + 260 * np.sin(2 * np.pi * 26 * t)) * env_exp(n, 0.07)


EFFECTS = {
    **{f.__name__: f for f in (dron_gozcu, dron_sahin, dron_ari, dron_kure, dron_ejder, dron_ufo)},
    'ayak_1': ayak_1, 'ayak_2': ayak_2, 'ayak_3': ayak_3, 'inis_bot_1': inis_bot_1, 'inis_bot_2': inis_bot_2,
    'silah_degis': silah_degis,
    'ates_normal': ates_normal, 'ates_makineli': ates_makineli, 'ates_yayilim': ates_yayilim,
    'ates_lazer': ates_lazer, 'ates_alev': ates_alev, 'dusman_ates': dusman_ates, 'taret': taret,
    'zirh': zirh, 'vurus': vurus, 'patlama': patlama, 'buyuk_patlama': buyuk_patlama,
    'olum': olum, 'silah_al': silah_al, 'kapi': kapi, 'uyari': uyari, 'duraklat': duraklat,
    'menu': menu, 'basla': basla, 'inis': inis, 'hasar': hasar, 'kontrol': kontrol,
    'ekstra_can': ekstra_can, 'dalis': dalis, 'atil': atil, 'sarj': sarj, 'top_atis': top_atis,
    'gaz': gaz, 'yumruk': yumruk, 'tirpan': tirpan, 'parca': parca, 'asit': asit, 'yazi': yazi,
    'carpma': carpma, 'bant': bant, 'asansor': asansor, 'durak': durak, 'merdiven': merdiven,
    'zipla_d': zipla_d, 'gorev': gorev, 'asiri_isi': asiri_isi, 'isi_dalga': isi_dalga,
    'yagmur': yagmur, 'gok_gurultusu': gok_gurultusu, 'tipi': tipi, 'motor': motor, 'ates_simsek': ates_simsek, 'zincir': zincir, 'ates_sekme': ates_sekme,
    'isabet_metal': isabet_metal, 'isabet_organik': isabet_organik, 'kalkan_sekme': kalkan_sekme,
    'olum_robot': olum_robot, 'olum_organik': olum_organik,
    'tufek_atis': tufek_atis, 'makineli_atis': makineli_atis, 'pompali_atis': pompali_atis,
    'lazer_vinla': lazer_vinla, 'alev_puskurtme': alev_puskurtme, 'roket_firlat': roket_firlat,
    'gudumlu_atis': gudumlu_atis, 'simsek_cat': simsek_cat, 'sekme_atis': sekme_atis,
    'kovan_tingirti': kovan_tingirti,
    **{f.__name__: f for f in PATRON_SES},
}
# relative loudness after normalizing (0..1)
LEVEL = {'ates_normal': 0.55, 'ates_makineli': 0.5, 'ates_yayilim': 0.6, 'ates_lazer': 0.55,
         'ates_alev': 0.6, 'dusman_ates': 0.35, 'taret': 0.6, 'zirh': 0.85, 'vurus': 0.7,
         'patlama': 0.8, 'buyuk_patlama': 0.9, 'olum': 0.7, 'silah_al': 0.7, 'kapi': 0.85,
         'uyari': 0.38, 'duraklat': 0.42, 'menu': 0.5, 'basla': 0.75, 'inis': 0.4, 'hasar': 0.75, 'kontrol': 0.7, 'ekstra_can': 0.8, 'dalis': 0.5,
         'atil': 0.55, 'sarj': 0.6, 'top_atis': 0.9, 'gaz': 0.55, 'yumruk': 0.8, 'tirpan': 0.6,
         'parca': 0.6, 'asit': 0.7, 'yazi': 0.42,
         'carpma': 0.9, 'bant': 0.35, 'asansor': 0.5, 'durak': 0.55, 'merdiven': 0.4, 'zipla_d': 0.5,
         'gorev': 0.6, 'asiri_isi': 0.6, 'isi_dalga': 0.9, 'yagmur': 0.4, 'gok_gurultusu': 0.85, 'tipi': 0.5, 'motor': 0.35, 'ates_simsek': 0.5, 'zincir': 0.55, 'ates_sekme': 0.6,
         'isabet_metal': 0.6, 'isabet_organik': 0.55, 'kalkan_sekme': 0.62, 'olum_robot': 0.75, 'olum_organik': 0.65,
         'tufek_atis': 0.8, 'makineli_atis': 0.7, 'pompali_atis': 0.8, 'lazer_vinla': 0.4,
         'alev_puskurtme': 0.6, 'roket_firlat': 0.6, 'gudumlu_atis': 0.8, 'simsek_cat': 0.5,
         'sekme_atis': 0.62, 'kovan_tingirti': 0.35,
         'dron_gozcu': 0.2, 'dron_sahin': 0.2, 'dron_ari': 0.2, 'dron_kure': 0.22, 'dron_ejder': 0.26, 'dron_ufo': 0.2}


def main(only=None):
    os.makedirs(OUT, exist_ok=True)
    for name, fn in EFFECTS.items():
        if only and name not in only:
            continue
        x = fn()
        if name in GUCLU:    # v5.53: alçak vuruş + orta gövde + gürültü kuyruğu + hafif doygunluk
            x = katman(x, 5300 + sum(map(ord, name)), **GUCLU[name])
        x = highpass_fast(x, 30)
        if name in HEDEF_LUFS:    # v5.53: etkin ses düzeyini hedefe getir, tepe <= -1 dBFS (yumuşak sınır)
            x = hedefe(normalize(x, 0.5), HEDEF_LUFS[name])
        else:
            x = normalize(x, LEVEL[name])
        if name not in ('yagmur', 'tipi', 'motor'):  # loops: no fade at the seam
            x = fade_tail(x)
        write_wav(os.path.join(OUT, name + '.wav'), x)
        print('%-14s %.2f s' % (name, len(x) / SR))


if __name__ == '__main__':
    import sys
    main(sys.argv[1:] or None)   # python3 efektler.py parca  -> only that one
