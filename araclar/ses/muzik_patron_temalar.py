"""v5.33: patron ve ara patron tema tanımları (motor: muzik_patron.py).

Melodi dili: derece (1-7), ' bir oktav yukarı, , aşağı, b/# ek aksan, r es, ~ bağ.
B() bir ölçü kurar: her parça 'süre:derece derece ...' biçimindedir ve ölçü tam 4
vuruş etmezse hata verir. mA/mB 8'er ölçüdür.
"""
import re

from muzik_patron import mparse, mbeats

BOSS = {}
ARA = {}


def B(*segs):
    out = []
    ln = '8'
    for s in segs:
        if re.match(r'\d+\.*:', s):
            ln, toks = s.split(':', 1)
        else:
            toks = s            # önceki parçanın süresi geçerli
        out.append(' '.join('%s:%s' % (t, ln) for t in toks.split()))
    t = ' '.join(out)
    assert abs(mbeats(mparse(t)) - 4) < 1e-9, 'olcu 4 vurus degil: %r' % (segs,)
    return t


def M(*bars):
    assert len(bars) == 8
    return ' | '.join(bars)


# --------------------------------------------------------------- 1 ZEHİR TANKI
BOSS[1] = dict(
    ad='ZEHİR TANKI', key='A', mode='hmin', bpm=148, lead='brass', lead2='pulse25', gtr='std',
    bass='tri', sting='march',
    pa='Am Am F E Am Am Dm E', pb='F Dm Am Am F Dm E E', pa2='Am Am F E Am Dm E E',
    mA=M(B('8:5', '16:5 5', "4.:1'", '8:7', '4:5'), B('4.:3', '8:5', '4:7 5'),
         B('4.:6', "8:1'", "4:3' 1'"), B("4.:2'", '8:7', '4:5 7'),
         B('8:5', '16:5 5', "4.:3'", "8:2'", "4:1'"), B('4.:7', "8:1'", "4:3' 1'"),
         B('4.:4', '8:6', "4:1' 4"), B('4:5 7', "2:2'")),
    mB=M(B('2:6', "4:1'", '4:6'), B('2:4', '4:6 4'), B("4.:1'", "8:2'", "4:3' 1'"), B('2:7', '2:5'),
         B('4:6', "4:1' 3' 1'"), B('4:4 6', "4:1' 6"), B("4.:3'", "8:2'", "4:1' 7"), B("2:1'", '2:5')),
    bass_st=('pump', 'half', 'drive'), gtr_st=('chug8', 'sus', 'gal'),
    drums=('march', 'half', 'rock'), arp_st=(None, 'pad', None),
)

# --------------------------------------------------------------- 2 ÇELİK DEV
BOSS[2] = dict(
    ad='ÇELİK DEV', key='C#', mode='phr', bpm=154, lead='stack', lead2='pluck', gtr='low',
    bass='saw', sting='synth', gtr_base=40, bass_base=33,
    pa='C#5 C#5 D5 C#5 C#5 C#5 E5 D5', pb='A5 B5 C#5 C#5 A5 B5 G#5 G#5',
    mA=M(B('16:1 1 r 1 1 1 r 1', '8:2 1', '4:7,'), B('16:1 1 r 1 1 1 r 1', '8:3 2', '4:1'),
         B('16:2 2 r 2 2 2 r 2', '8:4 3', '4:2'), B('16:1 1 r 1 1 1 r 1', '8:5 4', '4:3'),
         B('8:5', '16:5 4', '8:3 2', '4:1', '4:r'), B('8:1 3 5 3', "4:1' 7"),
         B('8:3 3 5 3', '4:7 5'), B('8:2 4 6 4', '2:2')),
    mB=M(B('4.:6', "8:1'", '4:6 5'), B('4.:7', "8:2'", '4:7 6'), B("4:1' 3' 2' 1'"), B("2:7", "2:1'"),
         B('8:6', "1' 3' 1'", "4:6 1'"), B('8:7', "2' 4' 2'", "4:7 2'"), B('4:5 7', "2' 4'"),
         B('2:5', '4:r', '16:5 5 5 5')),
    drums=('ind', 'four', 'ind'), bass_st=('off', 'pump', 'sync16'), gtr_st=('chug16', 'sus', 'riff3'),
    arp_st=(None, ((0, 2, 1, 3), '16', 0), None), arp_kind='arp25',
)

# --------------------------------------------------------------- 3 GİGA-DRAKE
BOSS[3] = dict(
    ad='GİGA-DRAKE', key='F#', mode='pdom', bpm=176, lead='dist', lead2='brass', gtr='wide',
    bass='tri', sting='metal', gtr_base=42, bass_base=30,
    pa='F#5 F#5 G5 F#5 F#5 F#5 D5 E5', pb='B5 C#5 D5 D5 B5 C#5 E5 F#5',
    mA=M(B('4.:1', '8:5', "4:1' 7"), B('4.:6', '8:5', '4:4 3'), B('4.:2', '8:6', "4:2' 1'"), B('2:7', '2:5'),
         B('4.:1', '8:5', "4:1' 7"), B("4.:2'", "8:1'", '4:7 6'), B("4:6 1' 3' 6'"), B('4.:7', '8:6', '2:5')),
    mB=M(B('2:4', '4:6 4'), B('2:5', '4:7 5'), B('4.:6', "8:1'", "4:3' 2'"), B("2:1'", '2:6'),
         B("4:4 6 1' 6"), B("4:5 7 2' 7"), B('4.:7', "8:2'", "4:4' 2'"), B("1:1'")),
    drums=('gallop', 'half2', 'fastg'), bass_st=('gallop', 'half', 'gallop'),
    gtr_st=('gal', 'sus', 'riff3'),
)

# --------------------------------------------------------------- 4 KARA AKBABA
BOSS[4] = dict(
    ad='KARA AKBABA', key='B', mode='min', bpm=168, lead='pluck', lead2='thin', gtr='bright',
    bass='tri', sting='alarm', arp_kind='arp25',
    pa='Bm Bm G A Bm Bm Em F#', pb='G A Bm Bm G A F# F#',
    mA=M(B('16:1 3 5 3 1 3 5 3', "8:1' 7", '4:5'), B('16:1 3 5 3 1 3 5 3', '8:7 5', '4:3'),
         B('16:6, 1 3 1 6, 1 3 1', '8:6 5', '4:3'), B('16:7, 2 4 2 7, 2 4 2', '8:7 6', '4:4'),
         B('16:1 3 5 3 1 3 5 3', "8:1' 7", '4:5'), B('16:5 7 2\' 7 5 7 2\' 7', "8:4' 2'", '4:7'),
         B("16:4 6 1' 6 4 6 1' 6", "8:3' 1'", '4:6'), B('8:5 #7 2\' #7', '4:5', '4:r')),
    mB=M(B('2:6', "4:1' 3'"), B('2:7', "4:2' 4'"), B("4.:5'", "8:3'", "4:1' 3'"), B("2:5'", '4:r', "4:3'"),
         B('8:6', "1' 3' 6'", "4:5' 3'"), B('8:7', "2' 4' 7'", "4:6' 4'"), B("4:5 #7 2' 5'"), B("1:5'")),
    drums=('rotor', 'half2', 'rotor'), bass_st=('drive', 'half', 'gallop'),
    gtr_st=('chug16', 'sus', 'chug16'), arp_st=(((0, 1, 2, 3, 2, 1), '16', 0), 'pad', None),
)
