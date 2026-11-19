"""v5.33: ara patron temaları (24 ölçü, sting ve öfke sürümü yok). Anahtar: ara patronun
`tur` adı (oyun/dusman/patron/ara_*.gd); şarkı adı `ara_<tur>` -> ara_kaya gibi...
Anahtar zaten "ara_" ile başlar, şarkı adı da aynıdır.

mB yoksa mA iki basamak yukarı kaydırılarak (dizilim) kurulur.
"""
from muzik_patron_temalar import B, M

ARA = {}

ARA['ara_kaya'] = dict(
    ad='KAYA', key='E', mode='min', bpm=138, lead='brass', lead2='pulse25', gtr='std', bass='tri',
    pa='Em Em C D Em Em Am B5', pb='C D Em Em C D B5 B5',
    mA=M(B('4.:1', '8:3', '4:5 3'), B('4:5', '8:6 5', '4:3 1'), B('4.:6', "8:1'", "4:3' 1'"),
         B('4.:7', '8:5', "4:2' 7"), B('4.:1', '8:3', '4:5 6'), B('4:5 6 5 3'),
         B('4.:4', '8:6', "4:1' 6"), B('4:5', '8:#7 5', '2:r')),
    drums=('stomp', 'rock', 'stomp2'), bass_st=('step', 'drive', 'pump'), gtr_st=('chug8', 'sus', 'gal'),
)

ARA['ara_tirpan'] = dict(
    ad='TIRPAN', key='B', mode='phr', bpm=160, lead='pluck', lead2='thin', gtr='bright', bass='saw',
    pa='B5 B5 C B5 B5 B5 D C', pb='E5 F#5 B5 B5 E5 F#5 G A5', arp_kind='arp25',
    mA=M(B('8:1 r 1 r 2 r 3 r'), B('8:1 r 1 r 2 r 3 5'), B('8:2 r 2 r 3 r 4 r'), B('8:1 r 3 r 5 r 7 r'),
         B('8:1 r 1 r 2 r 3 r'), B('8:5 r 5 r 4 r 3 r'), B('8:3 r 3 r 4 r 5 r'), B('4:2 3', '2:1')),
    drums=('brk', 'brk2', 'brk'), bass_st=('off', 'pump', 'sync16'), gtr_st=('chug16', 'off', 'gal'),
    arp_st=(None, ((0, 2, 1, 3), '16', 0), None),
)

ARA['ara_muhafiz'] = dict(
    ad='AĞIR MUHAFIZ', key='G', mode='dor', bpm=132, lead='saw', lead2='pulse50', gtr='low', bass='fuzz',
    pa='Gm Gm C C Gm Gm Am D5', pb='Am C Gm Gm Am C D5 D5',
    mA=M(B('4:1 1', '4.:3', '8:1'), B('4:5 5', '4.:3', '8:1'), B('4.:4', '8:6', "4:1' 6"),
         B('2:4', '4:6 4'), B('4:1 1', '4.:3', '8:1'), B('4:5 5', '4.:7', '8:5'),
         B('4.:2', '8:4', '4:6 4'), B('4:5 #7', "2:2'")),
    drums=('march', 'march2', 'march'), bass_st=('step', 'half', 'drive'), gtr_st=('chug8', 'sus', 'chug8'),
)

ARA['ara_komiser'] = dict(
    ad='DEMİR KOMİSER', key='C', mode='dor', bpm=150, lead='wob', lead2='pulse50', gtr='std', bass='tri',
    pa='Cm Cm Bb Bb Cm Cm Fm G5', pb='Eb Bb Fm Fm Eb Bb G5 G5',
    mA=M(B('2:5', "4:1' 5"), B('2:7', '4:6 5'), B('2:2\'', "4:1' 7"), B('2:6', '4:5 3'),
         B('2:5', "4:1' 3'"), B("4:3' 2' 1' 7"), B("2:4'", '4:6 4'), B('4:5 #7', "2:2'")),
    drums=('four', 'four16', 'rock'), bass_st=('pump', 'off', 'drive'), gtr_st=('off', 'sus', 'chug8'),
    arp_st=(None, 'arp', None), arp_kind='arp25',
)

ARA['ara_kar_mekanigi'] = dict(
    ad='KAR MEKANİĞİ', key='D', mode='min', bpm=128, lead='bell', lead2='flute', gtr='bright', bass='sub',
    pa='Dm Dm Bb C Dm Dm Gm A5', pb='Bb C Dm Dm Bb C A5 A5', arp_kind='choir',
    mA=M(B('2:1', '4:3 5'), B('2:5', '4:3 1'), B('2:6', "4:1' 6"), B('2:7', '4:5 4'), B('4:1 3 5 3'),
         B("2:1'", '4:5 3'), B('4:4 6', "2:1'"), B('4:5 #7', "2:2'")),
    drums=('half', 'half2', 'rock'), bass_st=('half', 'whole', 'drive'), gtr_st=('rest', 'sus', 'chug8'),
    arp_st=('pad', 'pad', None),
)

ARA['ara_iki_ayakli'] = dict(
    ad='İKİ AYAKLI', key='F', mode='hijaz', bpm=144, lead='flute', lead2='thin', gtr='low', bass='tri',
    pa='F Gb F F F Gb F C5', pb='Bb5 F Bb5 F Gb F C5 C5',
    mA=M(B('8:1 3 5 3 1 3 5 6'), B('8:5 3 5 6 5 3 2 1'), B('4.:1', '8:2', '4:3 5'), B('2:5', '4:3 2'),
         B('8:1 3 5 3 1 3 5 6'), B('8:2 4 6 4 2 4 6 4'), B("4:1' 7 6 5"), B('2:3', '2:1')),
    drums=('tribal', 'tribal2', 'tribal'), bass_st=('step', 'walk', 'step'), gtr_st=('rest', 'sus', 'riff1'),
)

ARA['ara_bataklik_yaratigi'] = dict(
    ad='BATAKLIK YARATIĞI', key='A#', mode='loc', bpm=128, lead='wob', lead2='organ', gtr='low', bass='fuzz',
    pa='A#d A#d B A#d A#d A#d B A#d', pb='F# G#m A#d A#d F# G#m B B',
    mA=M(B('4:1', '8:r 1', '4:2 1'), B('2:3', '4:2 1'), B('4:1', '8:r 1', '4:2 3'), B('2:5', '4:3 2'),
         B('4:1', '8:r 1', '4:2 1'), B('2:7,', '4:1 2'), B('2:2', '4:4 2'), B('1:1')),
    drums=('half2', 'heart', 'half'), bass_st=('half', 'heart', 'half'), gtr_st=('rest', 'sus', 'chug8'),
)

ARA['ara_avci_gemisi'] = dict(
    ad='AVCI GEMİSİ', key='E', mode='dor', bpm=166, lead='stack', lead2='pluck', gtr='bright', bass='saw',
    pa='Em Em D D Em Em A B5', pb='G A Em Em G A B5 B5', arp_kind='arp25',
    mA=M(B('16:1 3 5 3 1 3 5 3', "8:1' 5", '4:3'), B('16:5 3 1 3 5 3 1 3', '8:7, 1', '4:5'),
         B("16:7 2' 4' 2' 7 2' 4' 2'", '8:7 5', '4:4'), B("16:7 2' 4' 2' 7 2' 4' 2'", "8:4' 2'", '4:7'),
         B('16:1 3 5 3 1 3 5 3', "8:1' 5", '4:3'), B('16:2 4 6 4 2 4 6 4', '8:6 4', '4:2'),
         B("16:4 6 1' 6 4 6 1' 6", "8:3' 1'", '4:6'), B("4:5 #7 2' 5'")),
    drums=('rotor', 'rotor', 'rotor2'), bass_st=('drive', 'pump', 'gallop'), gtr_st=('chug16', 'off', 'chug16'),
    arp_st=(None, ((0, 1, 2, 3, 2, 1), '16', 0), None),
)

ARA['ara_savas_gemisi'] = dict(
    ad='SAVAŞ GEMİSİ', key='F#', mode='min', bpm=152, lead='saw', lead2='brass', gtr='std', bass='tri',
    pa='F#m F#m D E F#m F#m Bm C#5', pb='D E F#m F#m D E C#5 C#5',
    mA=M(B('2:5', '4.:3', '8:1'), B('2:5', '4.:6', '8:5'), B('2:6', "4.:1'", '8:6'), B('2:7', "4.:2'", '8:7'),
         B('2:5', '4.:3', '8:1'), B("2:1'", '4.:7', '8:5'), B('4.:4', '8:6', "4:1' 6"), B('4:5 #7', "2:2'")),
    drums=('gallop', 'rock2', 'gallop'), bass_st=('gallop', 'drive', 'gallop'), gtr_st=('gal', 'sus', 'chug8'),
)

ARA['ara_son_muhafiz'] = dict(
    ad='SON MUHAFIZ', key='C#', mode='hmin', bpm=170, lead='dist', lead2='stack', gtr='wide', bass='fuzz',
    pa='C#m C#m A G# C#m C#m F#m G#', pb='A G# C#m C#m A G# F#m G#',
    mA=M(B('8:1 1 5 1 6 1 5 1'), B('8:1 1 5 1 7 1 5 1'), B("8:6 6 1' 6 3' 6 1' 6"), B("8:5 5 7 5 2' 5 7 5"),
         B('8:1 1 5 1 6 1 5 1'), B('4:3 5 7 5'), B("8:4 6 1' 6 4' 6 1' 6"), B("4:5 7 2' 7")),
    drums=('double', 'fastg', 'double'), bass_st=('gallop', 'trem', 'gallop'), gtr_st=('gal', 'chug16', 'riff3'),
)

ARA['ara_kristal_dev'] = dict(
    ad='KARAKONCOLOS', key='G#', mode='min', bpm=128, lead='bell', lead2='dist', gtr='low', bass='fuzz',
    pa='G#m G#m E F#5 G#m G#m C#m D#', pb='E B G#m G#m E B D#5 D#5', arp_kind='choir',
    mA=M(B('2:5', '4:3', '4:1'), B('4.:5', '8:6', '2:5'), B('2:6', '4:5 3'), B('2:7', '4:5 2'),
         B('2:5', '4:3', '4:1'), B("4:1' 7 6 5"), B('4:4 6', "4:1' 6"), B('4:5 #7', "2:2'")),
    drums=('stomp', 'half', 'stomp2'), bass_st=('half', 'step', 'half'), gtr_st=('rest', 'sus', 'chug8'),
    arp_st=('pad', 'pad', None),
)

ARA['ara_kurbaga_kral'] = dict(
    ad='KURBAĞA KRAL', key='Eb', mode='mix', bpm=156, lead='pluck', lead2='pulse25', gtr='bright', bass='tri',
    pa='Eb Eb Db Ab Eb Eb Ab Bb', pb='Cm Bb Ab Ab Cm Bb Db Eb',
    mA=M(B('8:1 r 3 r 5 r 3 r'), B("8:1 3 5 3 1' r 5 r"), B("8:7 r 2' r 4' r 2' r"), B("8:4 r 6 r 1' r 6 r"),
         B('8:1 r 3 r 5 r 3 r'), B('8:5 3 1 3 5 3 1 r'), B("8:4 6 1' 6 4 6 1' r"), B("8:5 7 2' 7", '4:5', '4:r')),
    drums=('shuf', 'rock2', 'shuf'), bass_st=('off', 'walk', 'pump'), gtr_st=('off', 'sus', 'stab'),
)

ARA['ara_dev_salyangoz'] = dict(
    ad='DEV SALYANGOZ', key='A', mode='dor', bpm=128, lead='organ', lead2='flute', gtr='low', bass='sub',
    pa='Am Am G G Am Am D E5', pb='D E5 Am Am D E5 G G',
    mA=M(B('1:1'), B('2:5', '2:3'), B('2:7,', '2:2'), B('1:7,'), B('2:1', '2:3'), B('2:5', '4:3 1'),
         B("2:4", "4:6 1'"), B('2:5', '2:r')),
    drums=('stomp', 'half', 'stomp2'), bass_st=('half', 'whole', 'step'), gtr_st=('rest', 'sus', 'sus2'),
)

ARA['ara_ele_gecmis_avci'] = dict(
    ad='ELE GEÇMİŞ AVCI', key='D', mode='phr', bpm=160, lead='saw', lead2='pluck', gtr='std', bass='saw',
    pa='D5 D5 Eb D5 D5 D5 Bb C', pb='G5 A5 D5 D5 G5 A5 Eb D5',
    mA=M(B('4.:1', '8:2', '4:1', '4:7,'), B('4.:1', '8:3', '2:5'), B('4.:2', '8:3', '4:2', '4:1'),
         B('4.:1', '8:7,', '2:r'), B('4.:1', '8:2', '4:1', '4:7,'), B('4.:5', '8:6', '2:5'),
         B("4:6 1' 3' 1'"), B("4:7 2' 4' 2'")),
    drums=('brk2', 'brk', 'brk2'), bass_st=('drive', 'off', 'gallop'), gtr_st=('chug8', 'off', 'gal'),
)

ARA['ara_kovan_muhafizi'] = dict(
    ad='KOVAN MUHAFIZI', key='C', mode='pdom', bpm=168, lead='stack', lead2='wob', gtr='wide', bass='tri',
    pa='C5 C5 Db5 C5 C5 C5 Ab Bb5', pb='F5 G5 C5 C5 F5 G5 Ab Bb5',
    mA=M(B('8:1 1 2 1 3 1 2 1'), B('8:1 1 2 1 5 4 3 2'), B('8:2 2 3 2 4 2 3 2'), B('8:1 1 2 1 3 2 1 7,'),
         B('8:1 1 2 1 3 1 2 1'), B('8:5 5 6 5 7 5 6 5'), B("8:6 6 1' 6 3' 6 1' 6"), B('4:7 5 7', "4:2'")),
    drums=('gallop', 'fastg', 'gallop'), bass_st=('gallop', 'drive', 'gallop'), gtr_st=('gal', 'chug16', 'riff3'),
)
