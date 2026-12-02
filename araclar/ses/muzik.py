"""The game's songs, composed for Ateş Hattı. Each song is a set of MML
tracks (see sentez.parse); bass, harmony and drums are generated from the
chord list so the melodies are easy to rewrite.

    python3 muzik.py            -> ../../assets/music/*.ogg + dongu.json
    python3 muzik.py bolum1     -> only that song
"""
import json
import os
import re
import sys

import numpy as np

from sentez import Inst, DistInst, normalize, song, write_ogg, write_wav

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'music')

PC = {'C': 0, 'C#': 1, 'Db': 1, 'D': 2, 'D#': 3, 'Eb': 3, 'E': 4, 'F': 5, 'F#': 6, 'Gb': 6,
      'G': 7, 'G#': 8, 'Ab': 8, 'A': 9, 'A#': 10, 'Bb': 10, 'B': 11}
NAMES = ['c', 'c+', 'd', 'd+', 'e', 'f', 'f+', 'g', 'g+', 'a', 'a+', 'b']


def chord(name):
    """'Em' -> (root pitch class, [intervals])."""
    q = 'm' if name.endswith('m') else 'M'
    root = name[:-1] if q == 'm' else name
    third = 3 if q == 'm' else 4
    return PC[root], [0, third, 7]


def n(midi, length=''):
    o = midi // 12 - 1
    return 'o%d%s%s ' % (o, NAMES[midi % 12], length)


def bass_bar(name, style='drive', base=36):
    """One 4/4 bar of bass (triangle) in eighths, lowest root near `base`."""
    r, iv = chord(name)
    root = base + ((r - base) % 12)
    if root > base + 7:
        root -= 12
    fifth = root + 7
    if style == 'drive':
        seq = [root, root, root + 12, root, fifth, root, root + 12, fifth]
        return ''.join(n(m, '8') for m in seq)
    if style == 'gallop':   # 16ths: x . x x pattern
        out = ''
        for m in [root, root + 12, fifth, root + 12]:
            out += n(m, '8') + n(m, '16') + n(m, '16')
        return out
    if style == 'half':
        return n(root, '2') + n(fifth - 12 if fifth - 12 >= base - 5 else fifth, '4') + n(root, '4')
    if style == 'whole':
        return n(root, '1')
    raise KeyError(style)


def arp_bar(name, base=60, pattern=(0, 1, 2, 3, 2, 1)):
    """16th-note broken chord around `base`."""
    r, iv = chord(name)
    root = base + ((r - base) % 12)
    if root > base + 5:
        root -= 12
    tones = [root + iv[0], root + iv[1], root + iv[2], root + 12]
    seq = [tones[pattern[i % len(pattern)]] for i in range(16)]
    return ''.join(n(m, '16') for m in seq)


def pad_bar(name, base=60, length='1'):
    """A held chord played as a fast arpeggio (A command)."""
    r, iv = chord(name)
    root = base + ((r - base) % 12)
    if root > base + 5:
        root -= 12
    return 'A0,%d,%d %s A0 ' % (iv[1], iv[2], n(root, length).strip())


def power_bar(name, base=50, count=8):
    """Chugging power chords (root, fifth, octave as a fast arpeggio) in 8ths."""
    r, iv = chord(name)
    root = base + ((r - base) % 12)
    if root > base + 5:
        root -= 12
    return 'A0,7,12 ' + n(root, '8') * count + 'A0 '


ROCK = 'k8 h8 s8 h8 k8 k8 s8 h8 '
ROCK2 = 'k8 h8 s8 k8 h8 k8 s8 o8 '
HALF = 'k4 h8 h8 s4 h8 h8 '
FILL = 's16 s16 s16 s16 t16 t16 t16 t16 u16 u16 u16 u16 s8 x8 '
FILL2 = 'k8 s16 s16 s8 s16 s16 t16 t16 t16 t16 u8 x8 '
GALLOP = 'k16 h16 h16 k16 s16 h16 h16 k16 k16 h16 k16 h16 s16 h16 s16 s16 '

# --------------------------------------------------------------- instruments
LEAD = [Inst('pulse', 0.25, a=0.004, d=0.18, s=0.62, r=0.06, gate=0.95, vib=(0.18, 5.5, 0.18), vol=0.9),
        Inst('pulse', 0.5, a=0.004, d=0.12, s=0.5, r=0.05, gate=0.9, vib=(0.12, 5.5, 0.12), vol=0.75),
        Inst('pulse', 0.125, a=0.002, d=0.08, s=0.35, r=0.03, gate=0.7, vol=0.8)]
HARM = [Inst('pulse', 0.125, a=0.002, d=0.06, s=0.4, r=0.02, gate=0.8, vol=0.5),
        Inst('pulse', 0.25, a=0.01, d=0.3, s=0.6, r=0.1, gate=0.98, vol=0.45, arp_rate=1 / 30),
        Inst('pulse', 0.5, a=0.01, d=0.2, s=0.7, r=0.1, gate=0.98, vol=0.4)]
BASS = [Inst('tri', a=0.002, d=0.2, s=0.9, r=0.02, gate=0.85, vol=1.0),
        Inst('tri', a=0.002, d=0.4, s=0.95, r=0.08, gate=0.98, vol=1.0)]


# ----------------------------------------------------------------- songs ---
def bolum1():
    """Level 1: driving E minor march, 152 bpm. Intro 2 bars, then A A' B (loop)."""
    A = ['Em', 'Em', 'C', 'D', 'Em', 'Em', 'C', 'B']
    A2 = ['Em', 'Em', 'C', 'D', 'C', 'D', 'B', 'B']
    B = ['C', 'D', 'Bm', 'Em', 'C', 'D', 'B', 'B']
    lead = """
    v13 @0 l8
    ; intro
    r1 r1
    ; A
    o5 e4. o4 b o5 e f+ g4 | o5 f+ e d e o4 b4 r4 |
    o5 c4. o4 g o5 c d e4 | o5 d c o4 b a b4 o5 d4 |
    o5 e4. o4 b o5 e f+ g4 | o5 a g f+ g a4 b4 |
    o6 c4 o5 b a g4 e4 | o5 f+2 d+4 f+4 |
    ; A'
    o5 e4. o4 b o5 e f+ g4 | o5 b4 a g f+4 e4 |
    o5 g4. e g a b4 | o5 a4. f+ d4 f+4 |
    o5 e4 g e o6 c4 o5 b4 | o5 a4 f+ d a4 o6 d4 |
    o5 b4. a g4 f+4 | o5 f+2 @1 o5 d+8 f+8 b8 o6 d+8 @0 |
    ; B
    o5 g2 e4 g4 | o5 a2 f+4 a4 | o5 b4. a g4 f+4 | o5 g2 e2 |
    o5 e g o6 c4 o5 b o6 c e4 | o6 d4. c o5 b4 a4 | o5 b2 a4 f+4 | o5 d+2 f+4 b4 |
    """
    bass = 'v15 @0 ' + bass_bar('Em') * 2 + ''.join(bass_bar(c) for c in A + A2 + B)
    harm = 'v11 @0 ' + 'r1 r1 ' + ''.join(arp_bar(c) for c in A + A2) + \
        '@1 v12 ' + ''.join(pad_bar(c, 64) for c in B)
    drums = 'v12 ' + 'k4 k4 k4 k8 k8 ' + 'k8 k8 k8 k8 s16 s16 s16 s16 x8 s8 ' + \
        (ROCK * 7 + FILL) + (ROCK2 * 7 + FILL2) + (ROCK * 3 + FILL2 + ROCK2 * 3 + FILL)
    tracks = [(lead, LEAD, 0.6), (harm, HARM, 0.5), (bass, BASS, 0.6), (drums, 'drums', 0.5)]
    return song(tracks, 152, loop_beat=8)


def bolum2():
    """Level 2: A minor factory groove, 160 bpm. Intro 2 bars, then 16 (loop)."""
    A = ['Am', 'Am', 'F', 'G', 'Am', 'Am', 'F', 'E']
    B = ['Dm', 'Dm', 'Am', 'Am', 'F', 'G', 'E', 'E']
    lead = """
    v13 @1 l8
    r1 r1
    o5 a4 e a o6 c4 o5 b a | o5 g a e4 r4 e g | o5 a4 f a o6 c4 d c | o5 b4. g d4 g4 |
    o5 a4 e a o6 c4 e d | o6 c o5 b a g a4 e4 | o5 f a o6 c f e4 d4 | o5 g+2 b4 o6 e4 |
    @0 o5 d4. f a4 d4 | o5 f e d f a4 o6 d4 | o6 c4. o5 b a4 e4 | o5 a b o6 c d e2 |
    o6 f4 e d c4 o5 a4 | o5 b4 o6 d c o5 b4 g4 | o5 g+4. b o6 e4 g+4 | o6 b2 @2 o6 e d c o5 b @1 |
    """
    bass = 'v15 @0 ' + bass_bar('Am', 'gallop', 33) * 2 + \
        ''.join(bass_bar(c, 'gallop', 33) for c in A) + ''.join(bass_bar(c, 'drive', 33) for c in B)
    harm = 'v11 @0 ' + 'r1 r1 ' + ''.join(arp_bar(c, 57, (0, 2, 1, 3, 2, 1)) for c in A) + \
        '@1 v12 ' + ''.join(pad_bar(c, 60) for c in B)
    drums = 'v12 ' + 'k8 h8 k8 h8 k8 h8 s16 s16 s16 s16 ' + 'k8 h8 k8 h8 s16 s16 t16 t16 u8 x8 ' + \
        (ROCK2 * 3 + FILL2 + ROCK2 * 3 + FILL) + (GALLOP * 3 + FILL + GALLOP * 3 + FILL2)
    # v3.7: a third 8-bar section, the loop was only 27 s
    C = ['F', 'G', 'Am', 'Am', 'F', 'G', 'E', 'E']
    lead += """
    @2 o5 a16 o6 c16 f16 a16 f16 c16 o5 a16 o6 c16 f4 e4 | o5 b16 o6 d16 g16 b16 g16 d16 o5 b16 o6 d16 g4 f4 |
    o6 e4 c o5 a o6 c4 e4 | o6 a2 e4 c4 |
    @0 o6 c4. o5 a f4 a4 | o5 b4. g d4 g4 | o5 g+4 b o6 e g+4 e4 | o6 e2 o5 b2 @1 |
    """
    bass += ''.join(bass_bar(c, 'drive', 33) for c in C)
    harm += '@0 v11 ' + ''.join(arp_bar(c, 57, (0, 2, 1, 3, 2, 1)) for c in C)
    drums += ROCK * 3 + FILL2 + ROCK2 * 3 + FILL
    tracks = [(lead, LEAD, 0.6), (harm, HARM, 0.5), (bass, BASS, 0.6), (drums, 'drums', 0.5)]
    return song(tracks, 160, loop_beat=8)


def boss():
    """Boss: tense D minor, 168 bpm, gallop bass. 8-bar loop + variation."""
    P = ['Dm', 'Dm', 'Bb', 'A', 'Dm', 'Dm', 'Gm', 'A']
    lead = """
    v13 @0 l8
    o5 d d16 d16 f d a4 g f | o5 e f e d c+4 o4 a4 |
    o5 d d16 d16 f d o6 c4 o5 a+ a | o5 a4 g f e2 |
    o5 a a16 a16 o6 c o5 a o6 e4 d c | o6 d c o5 a+ a g4 a4 |
    o5 a+4 a g f4 g4 | o5 a2 o6 c+4 e4 |
    @2 o5 d16 d16 r16 d16 f16 f16 r16 f16 a16 a16 r16 a16 g16 f16 e16 d16 |
    o5 c+16 c+16 r16 c+16 e16 e16 r16 e16 a4 r4 |
    @0 o5 f4. e d4 c4 | o5 c+2 e2 |
    """
    lead_full = lead
    bass = 'v15 @0 ' + ''.join(bass_bar(c, 'gallop', 38) for c in P + ['Dm', 'A', 'Bb', 'A'])
    harm = 'v11 @1 ' + ''.join(pad_bar(c, 62, '2') + pad_bar(c, 62, '2') for c in P + ['Dm', 'A', 'Bb', 'A'])
    drums = 'v12 ' + (GALLOP * 3 + FILL) * 3
    # v3.7: one more 8-bar section, the loop was only 17 s
    Q = ['Gm', 'Gm', 'Dm', 'Dm', 'A#', 'C', 'A', 'A']
    lead_full += """
    @1 o5 a+4. a g4 d4 | o5 g4 a a+ o6 c4 d4 | o6 d4. c o5 a4 f4 | o5 a4 g f e4 d4 |
    o5 f4 a+ o6 d f4 d4 | o6 e4 c o5 g o6 c4 e4 | o6 e4 c+ o5 a o6 c+4 e4 | o6 e2 c+2 @0 |
    """
    bass += ''.join(bass_bar(c, 'gallop', 38) for c in Q)
    harm += '@0 ' + ''.join(arp_bar(c, 62) for c in Q) + '@1 '
    drums += ROCK2 * 3 + FILL2 + GALLOP * 3 + FILL
    tracks = [(lead_full, LEAD, 0.6), (harm, HARM, 0.45), (bass, BASS, 0.62), (drums, 'drums', 0.5)]
    return song(tracks, 168, loop_beat=0)


def boss2():
    """Second boss: heavy C minor, 176 bpm, 16-bar loop."""
    P = ['Cm', 'Cm', 'Ab', 'Bb', 'Cm', 'Cm', 'Fm', 'G', 'Ab', 'Bb', 'Cm', 'Cm', 'Ab', 'Bb', 'G', 'G']
    lead = """
    v13 @0 l8
    o5 c4 g c o6 d+4 d c | o5 a+ g a+ o6 c o5 g2 | o5 g+4 d+ g+ o6 c4 o5 a+ g+ | o5 a+4. f d4 f4 |
    o6 c c16 c16 o5 g g o6 d+ d+16 d+16 d c | o6 g4 f d+ d4 c4 | o6 c4 o5 g+ f g+4 o6 c4 | o5 b2 o6 d4 f4 |
    @1 o6 d+2 c4 o5 g+4 | o6 d2 o5 a+4 f4 | o6 c4. o5 g o6 d+4 g4 | o6 f d+ d c o5 g2 |
    o6 c o5 g+ o6 c d+ g+4 g4 | o6 f d o5 a+ o6 d f4 d+4 | o6 d4. o5 b g4 b4 | o6 d2 @2 o6 g f d+ d @0 |
    """
    bass = 'v15 @0 ' + ''.join(bass_bar(c, 'gallop' if i < 8 else 'drive', 36) for i, c in enumerate(P))
    harm = 'v11 @1 ' + ''.join(pad_bar(c, 60, '2') + pad_bar(c, 60, '2') for c in P[:8]) + \
        '@0 ' + ''.join(arp_bar(c, 60, (0, 1, 2, 3, 2, 1)) for c in P[8:])
    drums = 'v12 ' + (GALLOP * 3 + FILL2) + (ROCK2 * 3 + FILL) + (GALLOP * 3 + FILL) + (ROCK2 * 2 + FILL2 + FILL)
    # v3.7: one more 8-bar section, the loop was only 22 s
    E = ['Fm', 'Fm', 'Cm', 'Cm', 'G#', 'A#', 'G', 'G']
    lead += """
    @1 o5 g+4. g f4 c4 | o5 f4 g g+ a+4 o6 c4 | o6 d+4. d c4 o5 g4 | o5 g4 a+ o6 c d+4 g4 |
    o6 g+4 g f d+4 c4 | o6 d4 o5 a+ f a+4 o6 d4 | o6 d4 o5 b g b4 o6 d4 | o6 g2 d2 @0 |
    """
    bass += ''.join(bass_bar(c, 'gallop', 36) for c in E)
    harm += ''.join(power_bar(c, 50) for c in E)
    drums += GALLOP * 3 + FILL + ROCK2 * 3 + FILL2
    tracks = [(lead, LEAD, 0.6), (harm, HARM, 0.45), (bass, BASS, 0.62), (drums, 'drums', 0.5)]
    return song(tracks, 176, loop_beat=0)


def bolum3():
    """Level 3 "Proje Magma": F# minor synth rock, 168 bpm - gallop bass and
    chugging power chords. Intro 2 bars, then A A' B (24 bars, loop)."""
    A = ['F#m', 'F#m', 'D', 'E', 'F#m', 'F#m', 'D', 'C#']
    A2 = ['Bm', 'D', 'F#m', 'E', 'D', 'E', 'C#', 'C#']
    B = ['D', 'E', 'F#m', 'F#m', 'Bm', 'C#', 'F#m', 'C#']
    lead = """
    v13 @0 l8
    r1 r1
    o5 f+4. c+ f+ g+ a4 | o5 g+ f+ e f+ c+4 r4 | o5 d4. o4 a o5 d e f+4 | o5 e d c+ d o4 b4 o5 e4 |
    o5 f+4. c+ f+ g+ a4 | o5 b a g+ a b4 o6 c+4 | o6 d4 c+ o5 b a4 f+4 | o5 g+2 f4 g+4 |
    o5 b4. f+ b o6 c+ d4 | o6 c+ o5 b a b f+4 r4 | o5 a4. f+ a b o6 c+4 | o5 b a g+ a e4 g+4 |
    o5 f+ a o6 d4 c+ d f+4 | o6 e4. d c+4 o5 b4 | o5 g+ f g+ b o6 c+4 o5 g+4 | o5 g+2 @2 o5 c+8 f8 g+8 o6 c+8 @0 |
    @1 o5 a2 f+4 a4 | o5 b2 g+4 b4 | o6 c+4. o5 b a4 g+4 | o5 f+2 c+2 |
    o5 d f+ b4 a b o6 d4 | o6 c+4. o5 b g+4 f4 | o5 f+ a o6 c+4 o5 b a f+4 | o5 g+2 b4 o6 c+4 @0 |
    """
    bass = 'v15 @0 ' + bass_bar('F#m', 'drive', 33) * 2 + \
        ''.join(bass_bar(c, 'gallop', 33) for c in A) + ''.join(bass_bar(c, 'drive', 33) for c in A2) + \
        ''.join(bass_bar(c, 'gallop', 33) for c in B)
    harm = 'v11 @0 ' + 'r1 ' + power_bar('F#m') + ''.join(power_bar(c) for c in A) + \
        ''.join(arp_bar(c, 57, (0, 2, 1, 3, 2, 1)) for c in A2) + ''.join(power_bar(c) for c in B)
    drums = 'v12 ' + 'k8 k8 k8 k8 s8 s8 s8 s8 ' + 's16 s16 s16 s16 t16 t16 t16 t16 u16 u16 u16 u16 s8 x8 ' + \
        (GALLOP * 3 + FILL2 + GALLOP * 3 + FILL) + (ROCK2 * 3 + FILL + ROCK2 * 3 + FILL2) + \
        (GALLOP * 3 + FILL + GALLOP * 2 + FILL2 + FILL)
    tracks = [(lead, LEAD, 0.6), (harm, HARM, 0.5), (bass, BASS, 0.62), (drums, 'drums', 0.52)]
    return song(tracks, 168, loop_beat=8)


def boss3():
    """Level 3 boss GİGA-DRAKE: industrial E phrygian, 184 bpm. A siren
    (tritone wail) over chugging chords, then a 16th riff while the drums get
    denser and denser. 24-bar loop."""
    P1 = ['Em', 'Em', 'F', 'Em', 'Em', 'Em', 'F', 'G']
    P2 = ['Em', 'Em', 'F', 'Em', 'C', 'B', 'Em', 'B']
    P3 = ['Em', 'F', 'Em', 'F', 'C', 'D', 'B', 'B']
    lead = """
    v13 @1 l8
    o5 e1 | o5 a+1 | o5 e1 | o5 a+1 | o5 e2 g2 | o5 f2 e2 | o5 a2 b2 | o6 c2 o5 b2 |
    @2 o5 e16 e16 f16 e16 g16 e16 f16 e16 b8 a8 g8 f8 | o5 e16 e16 f16 e16 g16 e16 f16 e16 o6 c8 o5 b8 a8 b8 |
    o5 f16 f16 g16 f16 a16 f16 g16 f16 o6 c8 o5 a8 g8 a8 | o5 g8 f8 e8 d8 e4 r4 |
    o5 c16 e16 g16 o6 c16 o5 g16 e16 c16 e16 g8 a8 b8 o6 c8 | o5 b16 o6 d+16 f+16 b16 f+16 d+16 o5 b16 o6 d+16 f+8 e8 d+8 o5 b8 |
    o6 e8 d8 o5 b8 g8 a8 b8 o6 c8 d8 | o5 b2 @0 o6 d+4 f+4 |
    @0 o6 e4. d o5 b4 g4 | o6 f4. e c4 o5 a4 | o6 e4 g f e d4 | o6 f2 e4 d4 |
    o6 c4. o5 b g4 e4 | o6 d4. c o5 a4 f+4 | o5 b4 o6 d+ f+ b4 a4 | o6 g4 f+ e d+2 |
    """
    siren = 'v10 @2 ' + 'o4 a+2 o5 e2 ' * 8 + 'r1 ' * 8 + 'o4 a+2 o5 e2 ' * 8
    bass = 'v15 @0 ' + ''.join(bass_bar(c, 'drive', 36) for c in P1) + \
        ''.join(bass_bar(c, 'gallop', 36) for c in P2 + P3)
    harm = 'v11 @0 ' + ''.join(power_bar(c, 52) for c in P1 + P2 + P3)
    drums = 'v12 ' + (ROCK2 * 3 + FILL2 + ROCK2 * 3 + FILL) + (GALLOP * 3 + FILL + GALLOP * 3 + FILL2) + \
        (GALLOP * 2 + FILL + GALLOP + FILL2 + GALLOP + FILL + FILL2)
    tracks = [(lead, LEAD, 0.58), (siren, HARM, 0.32), (harm, HARM, 0.42), (bass, BASS, 0.62),
              (drums, 'drums', 0.54)]
    return song(tracks, 184, loop_beat=0)


def boss4():
    """Level 4 boss KARA AKBABA: night-drive B minor, 180 bpm. Octave bass
    and power chords, a 16th-note riff in the middle part, a long lead to
    close. 24-bar loop."""
    P1 = ['Bm', 'Bm', 'G', 'A', 'Bm', 'Bm', 'G', 'F#']
    P2 = ['Em', 'G', 'Bm', 'A', 'G', 'A', 'F#', 'F#']
    P3 = ['Bm', 'D', 'A', 'G', 'Em', 'F#', 'Bm', 'F#']
    lead = """
    v13 @0 l8
    o5 b4 f+ b o6 d4 c+ o5 b | o5 a b a f+ e4 f+4 | o5 g4 d g b4 a g | o5 a2 c+4 e4 |
    o5 b4 f+ b o6 d4 e f+ | o6 e d c+ o5 b a4 b4 | o6 d4 c+ o5 b g4 b4 | o5 a+2 c+4 f+4 |
    @2 o5 e16 e16 g16 e16 b16 e16 g16 e16 o6 c+8 o5 b8 a8 g8 | o5 g16 g16 b16 g16 o6 d16 o5 g16 b16 g16 o6 e8 d8 o5 b8 a8 |
    o5 f+16 f+16 b16 f+16 o6 d16 o5 f+16 b16 f+16 o6 f+8 e8 d8 c+8 | o5 a16 a16 o6 c+16 o5 a16 o6 e16 o5 a16 o6 c+16 o5 a16 o6 e8 d8 c+8 o5 a8 |
    o5 g8 b8 o6 d8 g8 f+8 e8 d8 o5 b8 | o5 a8 o6 c+8 e8 a8 g8 f+8 e8 c+8 | o6 f+4. e d4 c+4 | o5 a+2 @0 o6 c+4 f+4 |
    @0 o6 f+4. e d4 o5 b4 | o6 d4. e f+4 a4 | o6 e4 c+ o5 a o6 c+4 e4 | o6 d4 o5 b g b4 o6 d4 |
    o5 b4 g e g4 b4 | o5 a+4 c+ f+ a+4 o6 c+4 | o6 d2 o5 b4 o6 d4 | o6 c+2 o5 a+4 f+4 |
    """
    bass = 'v15 @0 ' + ''.join(bass_bar(c, 'drive', 35) for c in P1) + \
        ''.join(bass_bar(c, 'gallop', 35) for c in P2) + ''.join(bass_bar(c, 'drive', 35) for c in P3)
    harm = 'v11 @0 ' + ''.join(power_bar(c, 52) for c in P1) + \
        ''.join(arp_bar(c, 59, (0, 2, 1, 3, 2, 1)) for c in P2) + ''.join(power_bar(c, 52) for c in P3)
    drums = 'v12 ' + (ROCK2 * 3 + FILL2 + ROCK2 * 3 + FILL) + (GALLOP * 3 + FILL + GALLOP * 3 + FILL2) + \
        (GALLOP * 2 + FILL + GALLOP + FILL2 + GALLOP + FILL + FILL2)
    tracks = [(lead, LEAD, 0.58), (harm, HARM, 0.42), (bass, BASS, 0.62), (drums, 'drums', 0.54)]
    return song(tracks, 180, loop_beat=0)


def baslik_eski():
    """v5.32: eski sakin başlık teması (SONGS'ta yok, yedek). Slow, wide E minor, 112 bpm."""
    P = ['Em', 'C', 'G', 'D', 'Em', 'C', 'Am', 'B']
    P2 = ['C', 'D', 'Bm', 'Em', 'C', 'D', 'B', 'B']
    lead = """
    v13 @1 l8
    r1 r1
    o5 e2. f+ g | o5 g4 e4 c2 | o5 d2. g4 | o5 f+2 a2 |
    o5 b2. a g | o5 g4 a4 e2 | o5 c4 e4 a4 g4 | o5 f+1 |
    @0 o5 g2 a4 b4 | o6 c2 o5 b4 a4 | o5 b2 f+2 | o5 g2. e4 |
    o5 e4 g4 o6 c4 e4 | o6 d4. c o5 b4 a4 | o5 b2 o6 d+2 | o5 b1 |
    """
    bass = 'v15 @1 ' + bass_bar('Em', 'half') * 2 + ''.join(bass_bar(c, 'half') for c in P + P2)
    harm = 'v11 @0 ' + ''.join(arp_bar('Em', 64, (0, 1, 2, 3))) * 2 + \
        ''.join(arp_bar(c, 64, (0, 1, 2, 3)) for c in P + P2)
    drums = 'v10 ' + 'u2 t4 t4 ' + 'u4 t4 t8 t8 x4 ' + (HALF * 7 + FILL) * 2
    tracks = [(lead, LEAD, 0.6), (harm, HARM, 0.45), (bass, BASS, 0.45), (drums, 'drums', 0.45)]
    return song(tracks, 112, loop_beat=8)


# ---------------------------------------------------------- v5.32: yeni başlık
GTR = [DistInst(chord=(0, 7, 12), drive=4.5, a=0.003, d=0.22, s=0.55, r=0.03, gate=0.55, vol=0.5),
       DistInst(chord=(0, 7, 12), drive=4.0, a=0.01, d=0.6, s=0.8, r=0.08, gate=0.97, vol=0.5),
       DistInst(chord=(0, 12), drive=2.5, a=0.02, d=0.5, s=0.85, r=0.1, gate=0.98, vol=0.38,
                vib=(0.12, 5.0, 0.3))]


def gtr_bar(name, kind, base=45):
    """v5.32: bir ölçü güç akoru gitar. kind: 0/1 sekizlik riff, 3 dörtlük dörtnala, 2 uzun akor."""
    r, iv = chord(name)
    root = base + ((r - base) % 12)
    if root > base + 5:
        root -= 12
    if kind == 2:
        return '@1 ' + n(root, '4.') + n(root, '8') + n(root, '2')
    if kind == 3:
        return '@0 ' + (n(root, '8') + n(root, '16') * 2) * 4
    seq = [[0, 0, 0, 0, 0, 0, 5, 7], [0, 0, 0, 12, 0, 0, 7, 5]][kind]
    return '@0 ' + ''.join(n(root + o, '8') for o in seq)


def drum_x(p):
    """Bölüm başı: ilk vuruş yerine crash + hemen ardından kick."""
    return 'x16 k16 ' + p.split(' ', 2)[2]


DRV = 'k16 h16 h16 h16 s16 h16 h16 h16 k16 h16 k16 h16 s16 h16 h16 h16 '
DRV2 = 'k16 h16 o16 h16 s16 h16 h16 h16 k16 h16 k16 o16 s16 h16 s16 h16 '
FLL = 's16 s16 s16 s16 t16 t16 t16 t16 u16 u16 u16 u16 k16 k16 s16 s16 '
FLL2 = 'k16 h16 s16 s16 t16 t16 s16 s16 t16 t16 u16 u16 u16 u16 s8 '


def baslik():
    """v5.32: gaza getiren başlık teması. A minör, 156 bpm. Giriş 4 ölçü (davul + riff),
    sonra A (riff) / B (ana melodi) / C (nakarat: oktav yukarı + karşı melodi) /
    A' (kanca bir oktav yukarı) / C'. 44 ölçü, döngü girişten sonra (ölçü 5)."""
    INTRO = ['Am'] * 4
    A = ['Am', 'Am', 'F', 'G', 'Am', 'Am', 'F', 'E']
    B = ['Am', 'F', 'C', 'G', 'Am', 'F', 'Dm', 'E']
    C = ['F', 'G', 'Am', 'C', 'F', 'G', 'Am', 'E']
    lead_a = """
    o5 a4 o6 c4 e4 d8 c8 | o5 b4 a4 e2 | o5 a4 o6 c4 f4 e8 d8 | o5 b4 o6 d4 g2 |
    o6 e4 c4 o5 a4 o6 c8 d8 | o6 e2 a2 | o6 f4 e4 c4 o5 a4 | o5 g+4 b4 o6 e2 |
    """
    lead_a2 = re.sub(r'o(\d)', lambda m: 'o%d' % (int(m.group(1)) + 1), lead_a)
    lead_b = """
    o5 a4. e a4 o6 c4 | o6 c4. o5 a o6 c4 f4 | o6 e4. c o5 g4 o6 c4 | o5 b4. g b4 o6 d4 |
    o6 c4 e4 a4 g4 | o6 f4. e d4 c o5 a | o5 a4 o6 d4 f4 a4 | o5 g+4 b4 o6 e2 |
    """
    lead_c = """
    o6 a4. f a4 o7 c4 | o7 d4. o6 b g4 b4 | o7 c4. o6 a o7 c4 e4 | o7 e4. d c4 o6 g4 |
    o6 a4. f a4 o7 c4 | o7 d4 g4 f4 d4 | o7 e4. c o6 a4 o7 c4 | o7 e4 d4 o6 b4 g+4 |
    """
    counter = """
    o5 f2 a2 | o5 g2 b2 | o5 a2 o6 c2 | o5 e2 g2 | o5 a2 o6 c2 | o5 b2 o6 d2 | o5 a2 o6 e2 | o5 g+2 b2 |
    """
    lead = 'v13 @0 l8 ' + 'r1 r1 r1 o5 a8 o6 c8 e4 a2 ' + lead_a + lead_b + lead_c + \
        ' @0 v13 ' + lead_a2 + lead_c
    ctr = 'v10 @2 l8 ' + 'r1 ' * 20 + counter + 'r1 ' * 8 + counter
    gtr = 'v13 ' + ''.join(gtr_bar(c, k) for c, k in zip(INTRO, [0, 0, 1, 3])) + \
        ''.join(gtr_bar(c, k) for c, k in zip(A, [0, 1, 0, 1, 0, 1, 0, 3])) + \
        ''.join(gtr_bar(c, 2) for c in B) + \
        ''.join(gtr_bar(c, k) for c, k in zip(C, [0, 1, 0, 1, 0, 1, 0, 3])) + \
        ''.join(gtr_bar(c, k) for c, k in zip(A, [1, 0, 1, 0, 1, 0, 1, 3])) + \
        ''.join(gtr_bar(c, k) for c, k in zip(C, [0, 1, 0, 1, 0, 1, 0, 3]))
    bass = 'v15 @0 ' + ''.join(bass_bar(c, 'drive', 33) for c in INTRO + A + B + C + A + C)
    harm = 'v9 @0 ' + 'r1 ' * 12 + ''.join(arp_bar(c, 64, (0, 1, 2, 3, 2, 1)) for c in B + C) + \
        'r1 ' * 8 + ''.join(arp_bar(c, 64, (0, 1, 2, 3, 2, 1)) for c in C)
    d4 = 'k8 h8 k8 h8 k8 h8 k8 h8 '
    drums = 'v12 ' + d4 * 2 + DRV + FLL + \
        drum_x(DRV) + DRV * 6 + FLL + \
        drum_x(DRV) + DRV * 6 + FLL2 + \
        drum_x(DRV2) + DRV2 * 6 + FLL + \
        drum_x(DRV) + DRV * 6 + FLL2 + \
        drum_x(DRV2) + DRV2 * 6 + FLL
    tracks = [(lead, LEAD, 0.5), (ctr, GTR, 0.7), (gtr, GTR, 0.85), (harm, HARM, 0.34),
              (bass, BASS, 0.55), (drums, 'drums', 0.6)]
    x, loop_s, length = song(tracks, 156, loop_beat=16)
    # v5.32: ogg kodlayıcı aşımına karşı yumuşak tepe sınırlama + pay bırak
    x = 0.5 * np.tanh(x / 0.5)
    return normalize(x, 0.6), loop_s, length


def bolum_sonu():
    """Level clear fanfare (no loop)."""
    lead = """
    v14 @1 l8
    o5 g g g o6 d4 o5 b o6 d4 | o6 c c c e4 d c4 |
    o5 b o6 d g f+4 e d4 | o6 g1 |
    """
    harm = """
    v11 @2 l8
    o5 d d d g4 g g4 | o5 g g g o6 c4 o5 b a4 |
    o5 g b o6 d d4 c o5 b4 | o6 d1 |
    """
    bass = 'v15 @1 ' + bass_bar('G', 'half') + bass_bar('C', 'half') + bass_bar('D', 'half') + \
        'o2 g1 '
    drums = 'v12 ' + 'k8 s8 k8 s8 k8 s8 k8 s8 ' * 2 + FILL + 'x1 '
    tracks = [(lead, LEAD, 0.6), (harm, HARM, 0.5), (bass, BASS, 0.5), (drums, 'drums', 0.45)]
    return song(tracks, 140)


def oyun_bitti():
    """Game over: slow descent."""
    lead = """
    v13 @1 l4
    o5 b a g e | o5 f+ d+ o4 b2 | o5 c4. o4 b8 a4 f+4 | o4 e1 |
    """
    harm = 'v10 @1 ' + pad_bar('Em', 59, '1') + pad_bar('B', 59, '1') + pad_bar('Am', 57, '1') + \
        pad_bar('Em', 55, '1')
    bass = 'v15 @1 ' + bass_bar('Em', 'whole') + bass_bar('B', 'whole') + bass_bar('Am', 'whole') + \
        bass_bar('Em', 'whole')
    tracks = [(lead, LEAD, 0.6), (harm, HARM, 0.5), (bass, BASS, 0.5)]
    return song(tracks, 84)


def hikaye():
    """Story screens (v2.0): slow and tense, D minor, 84 bpm."""
    P = ['Dm', 'Bb', 'Gm', 'A', 'Dm', 'F', 'C', 'A']
    lead = """
    v12 @1 l4
    r1 r1
    o5 d2 f4 e4 | o5 d2. c4 | o4 a+2 o5 d4 c4 | o4 a1 |
    o5 d2 f4 a4 | o5 g2. f4 | o5 e4 g4 f4 e4 | o5 c+1 |
    """
    harm = 'v10 @1 ' + pad_bar('Dm', 57, '1') * 2 + ''.join(pad_bar(c, 57, '1') for c in P)
    bass = 'v14 @1 ' + bass_bar('Dm', 'whole') * 2 + ''.join(bass_bar(c, 'half') for c in P)
    drums = 'v8 ' + 'k2 r2 ' * 2 + ('k4 r4 s4 r4 ' * 3 + 'k4 r4 s8 s8 s4 ') * 2
    tracks = [(lead, LEAD, 0.55), (harm, HARM, 0.5), (bass, BASS, 0.5), (drums, 'drums', 0.35)]
    return song(tracks, 84, loop_beat=8)


def harita():
    """World map (v2.0): a march with snare rolls, G minor, 108 bpm."""
    P = ['Gm', 'Eb', 'Bb', 'F', 'Gm', 'Eb', 'Cm', 'D']
    lead = """
    v13 @0 l8
    r1 r1
    o5 g4. g a+4 a g | o5 f2 d+4 d4 | o5 d4. d f4 g a | o5 a+2 a2 |
    o5 g4. g a+4 o6 c d | o6 d+2 d4 c4 | o5 a+4 a g4 f+ g | o5 a1 |
    """
    harm = 'v10 @2 ' + ''.join(arp_bar('Gm', 62, (0, 1, 2, 1))) * 2 + \
        ''.join(arp_bar(c, 62, (0, 1, 2, 1)) for c in P)
    bass = 'v15 @1 ' + bass_bar('Gm', 'drive') * 2 + ''.join(bass_bar(c, 'drive') for c in P)
    march = 's8 s16 s16 s8 k8 s8 s16 s16 k8 s8 '
    drums = 'v11 ' + march * 2 + (march * 7 + FILL) * 1
    tracks = [(lead, LEAD, 0.6), (harm, HARM, 0.45), (bass, BASS, 0.5), (drums, 'drums', 0.45)]
    return song(tracks, 108, loop_beat=8)


def bolum10():
    """Level 10 "Makine Çekirdeği" (v2.0): inside the machine, C minor,
    150 bpm. A pulsing 16th arpeggio like a heartbeat of circuits, a cold
    lead that climbs, then the riff of the whole game's last stretch.
    24-bar loop after a 2-bar intro."""
    P1 = ['Cm', 'Cm', 'Ab', 'Ab', 'Fm', 'Fm', 'G', 'G']
    P2 = ['Cm', 'Bb', 'Ab', 'G', 'Fm', 'Ab', 'Bb', 'G']
    P3 = ['Ab', 'Bb', 'Cm', 'Cm', 'Ab', 'Bb', 'G', 'G']
    lead = """
    v13 @1 l8
    r1 r1
    o5 c4. d+ g4 f d+ | o5 d2 c4 o4 g4 | o4 g+4. o5 c d+4 d c | o4 a+2 g+4 g4 |
    o5 f4. g g+4 g f | o5 d+2 d4 c4 | o5 d4 d+ f g4 f d | o4 b2 o5 d4 g4 |
    @2 o5 c16 d+16 g16 o6 c16 o5 g16 d+16 c16 d+16 g8 g+8 g8 f8 | o5 d16 f16 a+16 o6 d16 o5 a+16 f16 d16 f16 a+8 o6 c8 o5 a+8 g+8 |
    o5 c16 d+16 g+16 o6 c16 o5 g+16 d+16 c16 d+16 g+8 g8 f8 d+8 | o5 d8 f8 g8 b8 o6 d4 o5 b4 |
    o5 c4 f g+ o6 c4 o5 a+4 | o5 g+4 f d+ c4 d4 | o5 d+4 g a+ o6 d4 c4 | o5 b2 @0 o6 d4 g4 |
    @0 o6 c4. o5 a+ g+4 g4 | o5 a+4. g+ g4 f4 | o6 c4 d d+ f4 d+4 | o6 d2 o5 b4 g4 |
    o5 g+4 o6 c d+ g+4 g4 | o6 f4 d+ d c4 d4 | o5 b4 o6 d f g4 f4 | o6 d2 o5 b2 |
    """
    pulse = 'v10 @0 ' + arp_bar('Cm', 60, (0, 2, 1, 3)) * 2 + \
        ''.join(arp_bar(c, 60, (0, 2, 1, 3)) for c in P1 + P2) + ''.join(power_bar(c, 50) for c in P3)
    bass = 'v15 @0 ' + bass_bar('Cm', 'half', 36) * 2 + ''.join(bass_bar(c, 'drive', 36) for c in P1) + \
        ''.join(bass_bar(c, 'gallop', 36) for c in P2 + P3)
    drums = 'v11 ' + HALF * 2 + (ROCK * 3 + FILL2 + ROCK * 3 + FILL) + (GALLOP * 3 + FILL + GALLOP * 3 + FILL2) + \
        (GALLOP * 3 + FILL + GALLOP * 2 + FILL2 + FILL)
    tracks = [(lead, LEAD, 0.56), (pulse, HARM, 0.4), (bass, BASS, 0.62), (drums, 'drums', 0.5)]
    return song(tracks, 150, loop_beat=8)


def boss_son():
    """The last boss, DEMİR ZİHİN (v2.0): A phrygian at 196 bpm, everything
    at once - siren, gallop bass, 16th riff, a lead that will not let go.
    24-bar loop."""
    P1 = ['Am', 'Am', 'A#', 'Am', 'Am', 'Am', 'A#', 'C']
    P2 = ['Am', 'F', 'G', 'Am', 'F', 'G', 'E', 'E']
    P3 = ['Dm', 'A#', 'C', 'Am', 'Dm', 'A#', 'E', 'E']
    lead = """
    v13 @2 l16
    o5 a a o6 c o5 a o6 e o5 a o6 c o5 a o6 f8 e8 d8 c8 | o5 a a o6 c o5 a o6 e o5 a o6 c o5 a o6 g8 f8 e8 d8 |
    o5 a+ a+ o6 d o5 a+ o6 f o5 a+ o6 d o5 a+ o6 a8 g8 f8 d8 | o6 e8 d8 c8 o5 b8 a4 r4 |
    o5 a a o6 c o5 a o6 e o5 a o6 c o5 a o6 f8 e8 d8 c8 | o5 a a o6 c o5 a o6 e o5 a o6 c o5 a o6 a8 g8 e8 c8 |
    o5 a+ a+ o6 d o5 a+ o6 f o5 a+ o6 d o5 a+ o6 a+8 a8 g8 f8 | o6 e4 g4 o7 c4 o6 b4 |
    @0 l8 o6 a4. g f4 e4 | o6 f4. e d4 c4 | o6 d4 e f g4 a4 | o6 e2 c4 o5 a4 |
    o6 c4. d e4 f4 | o6 d4 e f g4 e4 | o6 e4 f+ g+ b4 a4 | o6 g+2 e2 |
    @1 o6 f4. e d4 a4 | o6 a+4 a g f4 d4 | o6 e4 f g a4 g4 | o6 e2 c4 e4 |
    o6 f4 a o7 c d4 c4 | o6 a+4 a g f4 d4 | o6 e4 g+ b o7 e4 d4 | o6 b2 g+2 |
    """
    siren = 'v10 @2 ' + 'o5 a2 o6 d+2 ' * 8 + 'r1 ' * 8 + 'o5 a2 o6 d+2 ' * 8
    bass = 'v15 @0 ' + ''.join(bass_bar(c, 'gallop', 33) for c in P1 + P2 + P3)
    harm = 'v11 @0 ' + ''.join(power_bar(c, 52) for c in P1) + \
        ''.join(arp_bar(c, 57, (0, 1, 2, 3, 2, 1)) for c in P2) + ''.join(power_bar(c, 52) for c in P3)
    drums = 'v12 ' + (GALLOP * 3 + FILL) * 2 + (GALLOP * 3 + FILL2) * 2 + (GALLOP * 2 + FILL + FILL2) * 2
    tracks = [(lead, LEAD, 0.56), (siren, HARM, 0.28), (harm, HARM, 0.42), (bass, BASS, 0.62),
              (drums, 'drums', 0.55)]
    return song(tracks, 196, loop_beat=0)


def istila():
    """2. aşama "İstila" (v3.5): E minor, 138 bpm. An uneasy arpeggio like
    something breathing in the walls, a lead that keeps asking a question
    and the march of the hunt. 24-bar loop after a 2-bar intro."""
    P1 = ['Em', 'Em', 'C', 'C', 'Am', 'Am', 'B', 'B']
    P2 = ['Em', 'D', 'C', 'B', 'Am', 'C', 'D', 'B']
    P3 = ['C', 'D', 'Em', 'Em', 'C', 'D', 'B', 'B']
    lead = """
    v13 @1 l8
    r1 r1
    o5 e4. f+ g4 b4 | o5 a2 g4 f+4 | o5 e4. g c4 e4 | o5 d2 c4 o4 b4 |
    o4 a4. o5 c e4 a4 | o5 g2 f+4 e4 | o5 d+4 f+ a b4 a4 | o5 f+2 d+4 o4 b4 |
    @2 o5 e16 g16 b16 o6 e16 o5 b16 g16 e16 g16 b8 o6 c8 o5 b8 a8 | o5 d16 f+16 a16 o6 d16 o5 a16 f+16 d16 f+16 a8 b8 a8 g8 |
    o5 c16 e16 g16 o6 c16 o5 g16 e16 c16 e16 g8 a8 g8 f+8 | o5 d+8 f+8 b8 o6 d+8 f+4 d+4 |
    o5 a4 b o6 c e4 d4 | o6 c4 o5 b a g4 f+4 | o5 e4 f+ g a4 b4 | o5 b2 @0 o6 d+4 f+4 |
    @0 o6 e4. d c4 o5 b4 | o6 c4. o5 b a4 g4 | o5 f+4 g a b4 o6 c4 | o5 b2 g4 e4 |
    o6 c4 e g e4 c4 | o6 d4 f+ a f+4 d4 | o6 e4 d c o5 b4 a4 | o5 b2 o6 d+2 |
    """
    pulse = 'v10 @0 ' + arp_bar('Em', 60, (0, 1, 2, 1)) * 2 + \
        ''.join(arp_bar(c, 60, (0, 1, 2, 1)) for c in P1 + P2) + ''.join(power_bar(c, 50) for c in P3)
    bass = 'v15 @0 ' + bass_bar('Em', 'half', 36) * 2 + ''.join(bass_bar(c, 'drive', 36) for c in P1) + \
        ''.join(bass_bar(c, 'gallop', 36) for c in P2 + P3)
    drums = 'v11 ' + HALF * 2 + (ROCK * 3 + FILL2 + ROCK * 3 + FILL) + (GALLOP * 3 + FILL + GALLOP * 3 + FILL2) + \
        (GALLOP * 3 + FILL + GALLOP * 2 + FILL2 + FILL)
    tracks = [(lead, LEAD, 0.55), (pulse, HARM, 0.4), (bass, BASS, 0.62), (drums, 'drums', 0.5)]
    return song(tracks, 138, loop_beat=8)


def boss_kovan():
    """The hive's bosses (v3.5): D minor at 184 bpm, a heartbeat bass and a
    lead that screams in half-steps. 24-bar loop."""
    P1 = ['Dm', 'Dm', 'D#', 'Dm', 'Dm', 'Dm', 'D#', 'F']
    P2 = ['Dm', 'A#', 'C', 'Dm', 'A#', 'C', 'A', 'A']
    P3 = ['Gm', 'D#', 'F', 'Dm', 'Gm', 'D#', 'A', 'A']
    lead = """
    v13 @2 l16
    o5 d d f d a d f d a+8 a8 g8 f8 | o5 d d f d a d f d o6 c8 o5 a+8 a8 g8 |
    o5 d+ d+ g d+ a+ d+ g d+ o6 d8 c8 o5 a+8 g8 | o5 a8 g8 f8 e8 d4 r4 |
    o5 d d f d a d f d a+8 a8 g8 f8 | o5 d d f d a d f d o6 d8 c8 o5 a8 f8 |
    o5 d+ d+ g d+ a+ d+ g d+ o6 d+8 d8 c8 o5 a+8 | o5 a4 o6 c4 f4 e4 |
    @0 l8 o6 d4. c o5 a+4 a4 | o5 a+4. a g4 f4 | o5 g4 a a+ o6 c4 d4 | o5 a2 f4 d4 |
    o5 f4. g a4 a+4 | o5 g4 a a+ o6 c4 o5 a4 | o5 a4 b o6 c+ e4 d4 | o6 c+2 o5 a2 |
    @1 o5 a+4. a g4 o6 d4 | o6 d+4 d c o5 a+4 g4 | o5 a4 a+ o6 c d4 c4 | o5 a2 f4 a4 |
    o5 a+4 o6 d f g4 f4 | o6 d+4 d c o5 a+4 g4 | o5 a4 o6 c+ e a4 g4 | o6 e2 c+2 |
    """
    beat = 'v10 @2 ' + 'o4 d4 r4 o4 d8 d8 r4 ' * 8 + 'r1 ' * 8 + 'o4 d4 r4 o4 d8 d8 r4 ' * 8
    bass = 'v15 @0 ' + ''.join(bass_bar(c, 'gallop', 38) for c in P1 + P2 + P3)
    harm = 'v11 @0 ' + ''.join(power_bar(c, 50) for c in P1) + \
        ''.join(arp_bar(c, 57, (0, 1, 2, 3, 2, 1)) for c in P2) + ''.join(power_bar(c, 50) for c in P3)
    drums = 'v12 ' + (GALLOP * 3 + FILL) * 2 + (GALLOP * 3 + FILL2) * 2 + (GALLOP * 2 + FILL + FILL2) * 2
    tracks = [(lead, LEAD, 0.55), (beat, HARM, 0.25), (harm, HARM, 0.42), (bass, BASS, 0.62),
              (drums, 'drums', 0.55)]
    return song(tracks, 184, loop_beat=0)


# ---------------------------------------------------- v3.7: 2. aşama ------
def kanal():
    """Level 13 "Kanallar" (v3.7): D minor, 144 bpm - dripping arpeggios over
    a walking bass, the lead echoing down the tunnels. 2-bar intro + 24."""
    A = ['Dm', 'Dm', 'A#', 'C', 'Dm', 'Dm', 'Gm', 'A']
    B = ['F', 'C', 'Dm', 'A#', 'Gm', 'A#', 'A', 'A']
    C = ['Dm', 'F', 'C', 'Gm', 'A#', 'C', 'A', 'A']
    lead = """
    v13 @0 l8
    r1 r1
    o5 d4 f a g4 f e | o5 d2 r4 a4 | o5 a+4 a g f4 d4 | o5 e2. r4 |
    o5 d4 f a o6 d4 c o5 a | o5 a+4. a g4 f4 | o5 g4 a+ a g4 f4 | o5 c+2 e2 |
    @1 o5 f4. a o6 c4 o5 a4 | o5 g4. e c4 e4 | o5 f4 e d a2 | o5 a+4 a g f2 |
    o5 g4 a+ o6 d d4 c4 | o6 d4 c o5 a+ a4 f4 | o5 e4 f g a2 | o5 a2 c+4 e4 |
    @2 o5 d16 f16 a16 o6 d16 o5 a16 f16 d16 f16 a4 g4 | o5 f16 a16 o6 c16 f16 c16 o5 a16 f16 a16 o6 c4 o5 a4 |
    o5 c16 e16 g16 o6 c16 o5 g16 e16 c16 e16 g4 e4 | o5 g16 a+16 o6 d16 g16 d16 o5 a+16 g16 a+16 o6 d4 o5 a+4 |
    @0 o5 a+4. a g4 f4 | o5 e4. f g4 c4 | o5 a4 g f e4 c+4 | o5 d2 @1 o4 a4 o5 c+4 @0 |
    """
    harm = 'v10 @0 ' + 'r1 r1 ' + ''.join(arp_bar(c, 62, (0, 1, 2, 1)) for c in A + B) + \
        '@1 v11 ' + ''.join(pad_bar(c, 62) for c in C)
    bass = 'v15 @0 ' + bass_bar('Dm', 'half', 38) * 2 + ''.join(bass_bar(c, 'drive', 38) for c in A) + \
        ''.join(bass_bar(c, 'gallop', 38) for c in B + C)
    drums = 'v11 ' + HALF * 2 + (ROCK * 7 + FILL) + (ROCK2 * 7 + FILL2) + (GALLOP * 7 + FILL)
    tracks = [(lead, LEAD, 0.58), (harm, HARM, 0.42), (bass, BASS, 0.62), (drums, 'drums', 0.5)]
    return song(tracks, 144, loop_beat=8)


def magara():
    """Level 15 "Kovan Mağarası" (v3.7): B minor, 132 bpm - heavy and slow,
    the hive's walls breathing; picks up into a chugging chorus."""
    A = ['Bm', 'Bm', 'G', 'G', 'Em', 'Em', 'F#', 'F#']
    B = ['Bm', 'A', 'G', 'F#', 'Em', 'G', 'F#', 'F#']
    C = ['G', 'A', 'Bm', 'Bm', 'G', 'A', 'F#', 'F#']
    lead = """
    v13 @0 l8
    r1 r1
    o5 b2 f+4 d4 | o5 e4. f+ g2 | o5 g4 f+ e d4 o4 b4 | o5 d2. r4 |
    o5 e4 g b o6 e4 d4 | o6 c+4. o5 b a4 g4 | o5 f+4 e f+ a+4 o6 c+4 | o5 f+2. r4 |
    o5 b4 o6 d f+ e4 d4 | o6 c+4 o5 a b o6 c+4 o5 a4 | o5 b4. a g4 b4 | o5 a+2 f+4 a+4 |
    o5 g4 b o6 e d4 c+4 | o5 b4 o6 d g f+4 e4 | o6 c+4. o5 b a+4 f+4 | o5 f+2 @2 o5 f+8 a+8 o6 c+8 e8 @0 |
    @1 o6 d4. c+ o5 b4 g4 | o5 a4. b o6 c+4 e4 | o6 d4 c+ o5 b f+4 d4 | o5 b2 o6 d4 f+4 |
    o6 g4. f+ e4 d4 | o6 e4 d c+ o5 a4 o6 c+4 | o6 d4 c+ o5 b a+4 f+4 | o5 f+2 a+2 @0 |
    """
    harm = 'v11 @1 ' + 'r1 r1 ' + ''.join(pad_bar(c, 59) for c in A) + \
        '@0 v10 ' + ''.join(arp_bar(c, 59, (0, 1, 2, 3, 2, 1)) for c in B) + ''.join(power_bar(c, 47) for c in C)
    bass = 'v15 @0 ' + bass_bar('Bm', 'half', 35) * 2 + ''.join(bass_bar(c, 'half', 35) for c in A) + \
        ''.join(bass_bar(c, 'drive', 35) for c in B) + ''.join(bass_bar(c, 'gallop', 35) for c in C)
    drums = 'v12 ' + HALF * 2 + (HALF * 7 + FILL2) + (ROCK * 7 + FILL) + (GALLOP * 3 + FILL + GALLOP * 3 + FILL2)
    tracks = [(lead, LEAD, 0.58), (harm, HARM, 0.45), (bass, BASS, 0.64), (drums, 'drums', 0.5)]
    return song(tracks, 132, loop_beat=8)


def kalinti():
    """Level 17 "Kadim Kalıntı" (v3.7): A minor with a flat second (Bb) and a
    raised seventh - an old, dry desert tune at 150 bpm."""
    A = ['Am', 'A#', 'Am', 'A#', 'Am', 'G', 'F', 'E']
    B = ['Dm', 'Dm', 'Am', 'Am', 'A#', 'C', 'E', 'E']
    C = ['F', 'G', 'Am', 'Am', 'F', 'G', 'E', 'E']
    lead = """
    v13 @0 l8
    r1 r1
    o5 a4 a+ a g+4 a4 | o5 a+4. a g4 f4 | o5 e4 a o6 c e4 d4 | o6 d4 c o5 a+ a2 |
    o5 a4 o6 c e a4 g+4 | o6 g4. f e4 d4 | o6 c4 o5 a+ a f4 a4 | o5 g+2 e2 |
    o5 d4 f a o6 d4 c4 | o6 d4. c o5 a4 f4 | o5 e4 a o6 c e4 c4 | o5 a2 r4 e4 |
    o5 f4 a+ o6 d f4 d4 | o6 e4 c o5 g o6 c4 e4 | o6 e4 d c o5 b4 g+4 | o5 e2 @2 o5 e8 g+8 b8 o6 d8 @0 |
    @1 o6 c4. o5 a f4 a4 | o5 b4. g d4 g4 | o5 a4 o6 c e a4 g+4 | o6 a2 e2 |
    o6 f4 e d c4 o5 a4 | o5 b4 o6 d e f4 d4 | o6 e4 d c o5 b4 g+4 | o5 a2 g+2 @0 |
    """
    harm = 'v10 @0 ' + 'r1 r1 ' + ''.join(arp_bar(c, 57, (0, 1, 2, 3, 2, 1)) for c in A) + \
        '@1 v11 ' + ''.join(pad_bar(c, 60) for c in B) + '@0 ' + ''.join(power_bar(c, 50) for c in C)
    bass = 'v15 @0 ' + bass_bar('Am', 'half', 33) * 2 + ''.join(bass_bar(c, 'drive', 33) for c in A) + \
        ''.join(bass_bar(c, 'gallop', 33) for c in B + C)
    drums = 'v12 ' + HALF * 2 + (ROCK2 * 7 + FILL) + (GALLOP * 7 + FILL2) + (ROCK * 3 + FILL2 + GALLOP * 3 + FILL)
    tracks = [(lead, LEAD, 0.58), (harm, HARM, 0.45), (bass, BASS, 0.62), (drums, 'drums', 0.5)]
    return song(tracks, 150, loop_beat=8)


def ana_gemi():
    """Level 19 "Ana Gemi" (v3.7): F minor, 160 bpm - the mothership's march,
    cold power chords under a lead that climbs toward the end."""
    A = ['Fm', 'Fm', 'C#', 'D#', 'Fm', 'Fm', 'A#m', 'C']
    B = ['C#', 'D#', 'Fm', 'Fm', 'C#', 'D#', 'C', 'C']
    C = ['A#m', 'A#m', 'Fm', 'Fm', 'C#', 'D#', 'C', 'C']
    lead = """
    v13 @0 l8
    r1 r1
    o5 f4 g+ o6 c f4 d+4 | o6 c+4. c o5 a+4 g+4 | o5 a+4 g+ g f4 c+4 | o5 d+2 g4 a+4 |
    o5 f4 g+ o6 c f4 g4 | o6 g+4. g f4 c4 | o6 c+4 c o5 a+ o6 c+4 f4 | o6 e2 c2 |
    o6 c+4 o5 g+ f g+4 o6 c+4 | o6 c4 o5 a+ g a+4 o6 d+4 | o6 c4 o5 g+ f g+4 o6 c4 | o6 f2 d+4 c4 |
    o6 c+4. c o5 a+4 g+4 | o5 a+4 g d+ g4 a+4 | o6 c4 o5 a+ g+ g4 e4 | o5 c2 @2 o5 c8 e8 g8 a+8 @0 |
    @1 o5 a+4 o6 c+ f a+4 g+4 | o6 f4. d+ c+4 o5 a+4 | o6 c4 f g+ o7 c4 o6 a+4 | o6 g+2 f2 |
    o6 f4 d+ c+ c4 o5 g+4 | o5 a+4 o6 c c+ d+4 g4 | o6 g4. f e4 c4 | o6 c2 o5 g2 @0 |
    """
    harm = 'v11 @0 ' + 'r1 r1 ' + ''.join(power_bar(c, 50) for c in A) + \
        ''.join(arp_bar(c, 60, (0, 1, 2, 3, 2, 1)) for c in B) + '@1 ' + ''.join(pad_bar(c, 60) for c in C)
    bass = 'v15 @0 ' + bass_bar('Fm', 'half', 36) * 2 + ''.join(bass_bar(c, 'gallop', 36) for c in A) + \
        ''.join(bass_bar(c, 'drive', 36) for c in B) + ''.join(bass_bar(c, 'gallop', 36) for c in C)
    drums = 'v12 ' + HALF * 2 + (GALLOP * 7 + FILL) + (ROCK2 * 7 + FILL2) + (GALLOP * 3 + FILL + GALLOP * 3 + FILL2)
    tracks = [(lead, LEAD, 0.58), (harm, HARM, 0.42), (bass, BASS, 0.62), (drums, 'drums', 0.52)]
    return song(tracks, 160, loop_beat=8)


def boss_yaratik():
    """Creature bosses of the second stage (v3.7): G minor, 180 bpm - a
    frantic 16th-note lead, then a wide melody, then both together. 24 bars."""
    P1 = ['Gm', 'Gm', 'D#', 'D', 'Gm', 'Gm', 'Cm', 'D']
    P2 = ['D#', 'F', 'Gm', 'Gm', 'D#', 'F', 'D', 'D']
    P3 = ['Cm', 'D', 'Gm', 'D#', 'Cm', 'D', 'D', 'D']
    lead = """
    v13 @2 l16
    o5 g g a+ g o6 d o5 g a+ g o6 d+8 d8 c8 o5 a+8 | o5 g g a+ g o6 d o5 g a+ g o6 f8 d+8 d8 c8 |
    o5 d+ d+ g d+ a+ d+ g d+ o6 d+8 d8 c8 o5 a+8 | o5 a8 f+8 d8 f+8 a4 r4 |
    o5 g g a+ g o6 d o5 g a+ g o6 d+8 d8 c8 o5 a+8 | o5 g g a+ g o6 d o5 g a+ g o6 g8 f8 d+8 d8 |
    o5 c c d+ c g c d+ c o6 c8 o5 a+8 g8 d+8 | o5 f+4 a4 o6 c4 d4 |
    @0 l8 o6 d+4. d c4 o5 a+4 | o6 c4. o5 a+ a4 f4 | o5 g4 a a+ o6 c4 d4 | o6 d2 o5 a+4 g4 |
    o6 d+4. f g4 d+4 | o6 f4. d+ d4 c4 | o6 d4 c o5 a+ a4 f+4 | o5 a2 o6 d2 |
    @1 o6 c4. d d+4 g4 | o6 f+4. d o5 a4 o6 d4 | o6 g4 f d+ d4 o5 a+4 | o6 d+4. d c4 o5 g4 |
    o6 c4 d+ g o7 c4 o6 a+4 | o6 a4 f+ d a4 o7 d4 | o7 c4 o6 a+ a f+4 d4 | o6 d2 f+2 |
    """
    bass = 'v15 @0 ' + ''.join(bass_bar(c, 'gallop', 31) for c in P1) + \
        ''.join(bass_bar(c, 'drive', 31) for c in P2) + ''.join(bass_bar(c, 'gallop', 31) for c in P3)
    harm = 'v11 @0 ' + ''.join(power_bar(c, 50) for c in P1) + '@1 ' + ''.join(pad_bar(c, 62) for c in P2) + \
        '@0 ' + ''.join(arp_bar(c, 62, (0, 1, 2, 3, 2, 1)) for c in P3)
    drums = 'v12 ' + (GALLOP * 3 + FILL) * 2 + (ROCK2 * 3 + FILL2) * 2 + (GALLOP * 3 + FILL) + (GALLOP * 2 + FILL2 + FILL)
    tracks = [(lead, LEAD, 0.56), (harm, HARM, 0.42), (bass, BASS, 0.62), (drums, 'drums', 0.55)]
    return song(tracks, 180, loop_beat=0)


def boss_derin():
    """Bosses of the deep (v3.7, the sunken base and the orbital lift):
    C# minor, 172 bpm - a dark rolling gallop. 24 bars."""
    P1 = ['C#m', 'C#m', 'A', 'B', 'C#m', 'C#m', 'F#m', 'G#']
    P2 = ['A', 'B', 'C#m', 'C#m', 'A', 'B', 'G#', 'G#']
    P3 = ['F#m', 'G#', 'C#m', 'A', 'F#m', 'B', 'G#', 'G#']
    lead = """
    v13 @0 l8
    o5 c+4 e g+ o6 c+4 o5 b4 | o5 g+4. e c+4 e4 | o5 a4 g+ f+ e4 c+4 | o5 d+2 f+4 b4 |
    o5 c+4 e g+ o6 c+4 e4 | o6 d+4. c+ o5 b4 g+4 | o5 a4 g+ f+ a4 o6 c+4 | o5 g+2 o6 c4 d+4 |
    @1 o6 c+4. o5 b a4 e4 | o5 f+4. g+ a4 b4 | o6 c+4 o5 b o6 c+ e4 g+4 | o6 g+2 e4 c+4 |
    o6 c+4 e a o7 c+4 o6 a4 | o6 b4 a g+ f+4 d+4 | o6 d+4 c o5 g+ o6 c4 d+4 | o6 g+2 @2 o6 g+8 f+8 e8 d+8 @1 |
    @0 o5 a4 o6 c+ f+ a4 f+4 | o6 g+4. f+ d+4 c4 | o6 c+4 e g+ o7 c+4 o6 b4 | o6 a2 e2 |
    o6 f+4 e d+ c+4 o5 a4 | o5 b4 o6 d+ f+ b4 a4 | o6 g+4 f+ d+ c4 o5 g+4 | o5 g+2 o6 c2 |
    """
    bass = 'v15 @0 ' + ''.join(bass_bar(c, 'gallop', 37) for c in P1) + \
        ''.join(bass_bar(c, 'drive', 37) for c in P2) + ''.join(bass_bar(c, 'gallop', 37) for c in P3)
    harm = 'v11 @1 ' + ''.join(pad_bar(c, 61, '2') + pad_bar(c, 61, '2') for c in P1) + \
        '@0 ' + ''.join(arp_bar(c, 61, (0, 2, 1, 3, 2, 1)) for c in P2) + ''.join(power_bar(c, 49) for c in P3)
    drums = 'v12 ' + (GALLOP * 3 + FILL2) * 2 + (ROCK * 3 + FILL) * 2 + (GALLOP * 3 + FILL) + (GALLOP * 2 + FILL + FILL2)
    tracks = [(lead, LEAD, 0.56), (harm, HARM, 0.44), (bass, BASS, 0.64), (drums, 'drums', 0.55)]
    return song(tracks, 172, loop_beat=0)


# ------------------------------------------------ v5.33: bölüm geçiş temaları
def gecis1():
    """v5.33: 1. perde geçişi (helikopter yolculuğu): zafer + yolculuk, D majör,
    128 bpm. Giriş 2 ölçü (davul + riff), sonra A (fanfar) / B (yükselen nakarat),
    18 ölçü ~34 sn, döngü girişten sonra."""
    INTRO = ['D', 'D']
    A = ['D', 'A', 'Bm', 'G', 'D', 'A', 'G', 'A']
    B = ['Bm', 'G', 'D', 'A', 'Bm', 'G', 'A', 'A']
    lead_a = """
    o5 d4 f+4 a4 o6 d4 | o6 e4. d8 c+4 o5 a4 | o5 b4 o6 d4 f+2 | o6 e4 d4 o5 b4 g4 |
    o5 a4 o6 d4 f+4 a4 | o6 e4 c+4 o5 a4 e4 | o5 b4 o6 d4 g4 f+4 | o6 c+4 e4 a2 |
    """
    lead_b = """
    o6 f+4. e8 d4 o5 b4 | o6 d4. e8 g4 f+4 | o6 f+4. e8 d4 o5 a4 | o5 a4 o6 c+4 e2 |
    o6 f+4. e8 d4 o5 b4 | o6 g4. f+8 e4 d4 | o6 c+4 e4 a4 e4 | o6 a1 |
    """
    lead = 'v13 @0 l8 ' + 'r1 r1 ' + lead_a + lead_b
    ctr = 'v10 @2 l8 ' + 'r1 ' * 10 + ''.join(
        'o5 %s2 %s2 | ' % t for t in [('f+', 'a'), ('d', 'f+'), ('b', 'o6 d'), ('g', 'b'),
                                       ('f+', 'a'), ('e', 'g'), ('d', 'f+'), ('e', 'a')])
    gtr = 'v13 ' + ''.join(gtr_bar(c, k) for c, k in zip(INTRO, [0, 3])) + \
        ''.join(gtr_bar(c, k) for c, k in zip(A, [0, 1, 0, 1, 0, 1, 0, 3])) + \
        ''.join(gtr_bar(c, 2) for c in B)
    bass = 'v15 @0 ' + ''.join(bass_bar(c, 'drive', 33) for c in INTRO + A + B)
    harm = 'v9 @0 ' + 'r1 ' * 2 + ''.join(arp_bar(c, 66, (0, 1, 2, 3, 2, 1)) for c in A + B)
    d4 = 'k8 h8 k8 h8 k8 h8 k8 h8 '
    drums = 'v12 ' + d4 + FLL + drum_x(DRV) + DRV * 6 + FLL + drum_x(DRV2) + DRV2 * 6 + FLL2
    tracks = [(lead, LEAD, 0.5), (ctr, GTR, 0.5), (gtr, GTR, 0.8), (harm, HARM, 0.34),
              (bass, BASS, 0.55), (drums, 'drums', 0.55)]
    x, loop_s, length = song(tracks, 128, loop_beat=8)
    x = 0.5 * np.tanh(x / 0.5)
    return normalize(x, 0.6), loop_s, length


def gecis2():
    """v5.33: 2. perde geçişi (istila, yörünge yolculuğu): koyu ama umutlu, F minör,
    120 bpm. Giriş 2 ölçü, A (yükselen) / B (uzay nakaratı), 18 ölçü ~36 sn."""
    INTRO = ['Fm', 'Fm']
    A = ['Fm', 'Db', 'Ab', 'Eb', 'Fm', 'Db', 'Cm', 'C']
    B = ['Db', 'Ab', 'Eb', 'Fm', 'Db', 'Ab', 'C', 'C']
    lead_a = """
    o5 f2. g+4 | o6 c+2. o5 a+4 | o6 c4 d+4 c4 o5 g+4 | o5 a+2 g4 d+4 |
    o5 f4 g+4 o6 c4 f4 | o6 d+4. c+8 o5 a+4 g+4 | o5 g4 a+4 o6 d+4 g4 | o6 e2 d4 c4 |
    """
    lead_b = """
    o6 f2. c+4 | o6 g+2 f4 c4 | o6 d+2 g4 f4 | o6 c+4 c4 o5 g+4 f4 |
    o6 f2. c+4 | o6 g+4 a+4 o7 c4 d+4 | o7 e4 d4 c2 | o6 g1 |
    """
    lead = 'v13 @1 l8 ' + 'r1 r1 ' + lead_a + lead_b
    ctr = 'v10 @2 l8 ' + 'r1 ' * 10 + ''.join(
        'o5 %s2 %s2 | ' % t for t in [('c+', 'f'), ('g+', 'c'), ('d+', 'g'), ('f', 'g+'),
                                       ('c+', 'f'), ('c', 'd+'), ('d+', 'g'), ('e', 'g')])
    gtr = 'v13 ' + ''.join(gtr_bar(c, k) for c, k in zip(INTRO, [2, 3])) + \
        ''.join(gtr_bar(c, k) for c, k in zip(A, [0, 1, 0, 1, 0, 1, 0, 3])) + \
        ''.join(gtr_bar(c, 2) for c in B)
    bass = 'v15 @0 ' + ''.join(bass_bar(c, 'drive', 29) for c in INTRO + A) + \
        ''.join(bass_bar(c, 'gallop', 29) for c in B)
    harm = 'v10 @1 ' + ''.join(pad_bar(c, 61, '1') for c in INTRO) + \
        ''.join(arp_bar(c, 64, (0, 1, 2, 3, 2, 1)) for c in A + B)
    d4 = 'k8 h8 k8 h8 k8 h8 k8 h8 '
    drums = 'v12 ' + d4 + FLL + drum_x(DRV) + DRV * 6 + FLL2 + drum_x(DRV2) + DRV2 * 6 + FLL
    tracks = [(lead, LEAD, 0.5), (ctr, GTR, 0.45), (gtr, GTR, 0.75), (harm, HARM, 0.36),
              (bass, BASS, 0.55), (drums, 'drums', 0.55)]
    x, loop_s, length = song(tracks, 120, loop_beat=8)
    x = 0.5 * np.tanh(x / 0.5)
    return normalize(x, 0.6), loop_s, length


SONGS = {'istila': istila, 'boss_kovan': boss_kovan, 'hikaye': hikaye, 'harita': harita, 'bolum1': bolum1, 'bolum2': bolum2, 'boss': boss, 'boss2': boss2, 'baslik': baslik, 'bolum_sonu': bolum_sonu,
         'oyun_bitti': oyun_bitti, 'bolum3': bolum3, 'boss3': boss3, 'boss4': boss4,
         'bolum10': bolum10, 'boss_son': boss_son,
         'kanal': kanal, 'magara': magara, 'kalinti': kalinti, 'ana_gemi': ana_gemi,
         'boss_yaratik': boss_yaratik, 'boss_derin': boss_derin}
SONGS['gecis1'] = gecis1    # v5.33: geçiş sinematiği, 1. perde
SONGS['gecis2'] = gecis2    # v5.33: geçiş sinematiği, 2. perde

# v5.33: patron ve ara patron temaları (muzik_patron*.py): patron01..21(+_ofke), ara_*
from muzik_patron_kayit import PATRON_SONGS, QUALITY as PATRON_KALITE, EXTRA as PATRON_EK
SONGS.update(PATRON_SONGS)

# v5.53 P7: 2. perde bölüm şarkıları (muzik_v553.py)
import muzik_v553
SONGS.update(muzik_v553.kur(globals()))


def main(names):
    os.makedirs(OUT, exist_ok=True)
    meta_path = os.path.join(OUT, 'dongu.json')
    meta = {}
    if os.path.exists(meta_path):
        meta = json.load(open(meta_path))
    for name in names:
        x, loop_s, length = SONGS[name]()
        write_ogg(os.path.join(OUT, name + '.ogg'), x, PATRON_KALITE.get(name, 5))
        if '--wav' in sys.argv:
            write_wav(os.path.join(OUT, name + '.wav'), x)
        meta[name] = {'dongu_basi': round(loop_s, 4) if loop_s is not None else None,
                      'sure': round(length, 3)}
        meta[name].update(PATRON_EK.get(name, {}))     # v5.33: olcu (ölçü süresi, sn)
        print('%-12s %.1f s  döngü %s' % (name, length, meta[name]['dongu_basi']))
    json.dump(meta, open(meta_path, 'w'), indent=1)


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    main(args or list(SONGS))
