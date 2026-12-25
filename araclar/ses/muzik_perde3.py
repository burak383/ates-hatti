"""12.51: 3. perdenin müzikleri. patron22..27 (öfke sürümüyle), patron27_son, altı ara patron ve altı bölüm şarkısı.
python3 muzik.py AD ... ile üretilir (SONGS'a muzik_patron_kayit.py ekler)."""
from muzik_patron_temalar import B, M

BOSS3 = {
 22: dict(ad='AYAZ TEPEGÖZ', key='F#', mode='phr', bpm=126, lead='brass', lead2='bell', gtr='low', bass='fuzz', sting='march',
    pa='F#5 F#5 G E5 F#5 F#5 D E5', pb='Bm Bm D D Bm A G C#5',
    mA=M(B('2:1', '4:2 1'), B('4.:3', '8:2', '2:1'), B('4.:4', '8:6', '4:5 4'), B('2:3', '4:2 7,'), B('2:1', '4:3 5'), B('4.:6', '8:5', '2:3'), B('4:4 6 5 3'), B('2:2', '2:1')),
    mB=M(B("4.:1'", '8:7', '4:6 5'), B('2:6', '4:5 3'), B('4:4 5 6 7'), B("2:1'", '2:r'), B("8:1' 7 6 5 6 5 4 3"), B('4:4 3 2 3'), B('4.:5', '8:4', '2:3'), B('2:2', '2:5')),
    drums=('stomp2', 'half', 'stomp'), bass_st=('half', 'step', 'drive'), gtr_st=('sus', 'sus2', 'chug8')),
 23: dict(ad='KUŞATMA YÜRÜTECİ', key='A', mode='hmin', bpm=154, lead='saw', lead2='wob', gtr='std', bass='saw', sting='siren',
    pa='Am Am F E Am Am Dm E', pb='F G Am Am F G E E',
    mA=M(B('8:1 1 3 1 5 1 3 1'), B('8:1 1 3 1 6 5 3 1'), B("4:6 1' 6 4"), B('4:5 #7 5 3'), B('8:1 1 3 1 5 1 3 1'), B("4:1' 7 5 3"), B("4.:4", "8:6", "4:1' 6"), B('2:5', "2:7")),
    mB=M(B("2:1'", "4:3' 1'"), B("4.:2'", "8:1'", "4:7 5"), B("4:1' 5 3 5"), B('2:1\'', '2:r'), B("8:6 1' 3' 1' 6 1' 3' 1'"), B("8:7 2' 4' 2' 7 2' 4' 2'"), B("4:3' 2' 1' 7"), B('2:5', '2:7')),
    drums=('march', 'rock2', 'gallop'), bass_st=('step', 'pump', 'gallop'), gtr_st=('chug8', 'sus', 'riff1')),
 24: dict(ad='YILDIRIM TOPU', key='E', mode='dor', bpm=172, lead='dist', lead2='pluck', gtr='bright', bass='tri', sting='siren', arp_kind='arp25',
    pa='Em Em A D Em Em G A', pb='C D Em Em C D B5 B5',
    mA=M(B("16:1 3 5 1' 5 3 1 3", '4:5 7'), B("16:1 3 5 1' 5 3 1 3", '4:6 5'), B("4:4 6 1' 6"), B("4.:7", "8:5", '2:4'), B("8:1' 7 5 3 1 3 5 7"), B("4:1' 3' 2' 7"), B("8:3' 2' 1' 7 1' 7 5 3"), B('2:4', '2:5')),
    mB=M(B("2:6", "4:1' 3'"), B("2:7", "4:2' 4'"), B("4:5' 3' 1' 5"), B("2:1'", '2:r'), B("8:6 6 1' 6 3' 1' 6 1'"), B("8:7 7 2' 7 4' 2' 7 2'"), B('4:5 7 2\' 4\''), B("1:5")),
    drums=('gallop', 'four', 'fastg'), bass_st=('gallop', 'pump', 'gallop'), gtr_st=('gal', 'sus', 'chug16'), arp_st=(None, 'arp', None)),
 25: dict(ad='KASIRGA ARÇURA', key='D', mode='hijaz', bpm=142, lead='flute', lead2='stack', gtr='wide', bass='tri', sting='choir', arp_kind='choir',
    pa='D D Eb D D Gm Eb A5', pb='Gm Gm D D Gm Cm Eb A5',
    mA=M(B('4.:1', '8:2', '4:3 2'), B('4.:3', '8:4', '4:5 3'), B('8:4 3 2 1 2 3 4 5'), B('2:3', '2:1'), B('4.:5', '8:6', '4:5 4'), B("4:4 6 1' 6"), B('8:4 5 6 5 4 3 2 3'), B('2:2', '2:5')),
    mB=M(B("2:1'", '4:7 6'), B('4.:6', '8:5', '2:4'), B("4:3 5 1' 5"), B('2:3', '2:r'), B("8:1' 7 6 5 6 5 4 3"), B('4:4 3 4 6'), B('4.:2', '8:4', '4:6 4'), B('2:5', '2:7')),
    drums=('tribal', 'tribal2', 'brk'), bass_st=('step', 'walk', 'step'), gtr_st=('rest', 'sus', 'riff1'), arp_st=('pad', 'pad', None)),
 26: dict(ad='KARANLIK ANASI', key='C', mode='dmin', bpm=112, lead='organ', lead2='bell', gtr='low', bass='sub', sting='growl', arp_kind='choir',
    pa='Cm Cm Ab G Cm Cm Fm G', pb='Ab Ab Cm Cm Fm Ab G G',
    mA=M(B('2:1', '4:3 #4'), B('2:5', '4:4 3'), B('4.:6', '8:5', '4:4 3'), B('2:2', '2:7,'), B('2:1', '4:5 6'), B('4.:5', '8:4', '2:3'), B('4:4 3 2 1'), B('2:7,', '2:2')),
    mB=M(B("2:1'", '4:6 5'), B('2:6', '2:4'), B('4:3 4 5 3'), B('1:1'), B("4:4 6 1' 6"), B("2:1'", '4:7 6'), B('4:5 4 2 7,'), B('1:5')),
    drums=('heart', 'half', 'half2'), bass_st=('heart', 'half', 'step'), gtr_st=('rest', 'sus', 'chug8'), arp_st=('pad', 'pad', 'pad')),
 27: dict(ad='İLK ZİHİN', key='B', mode='min', bpm=160, lead='stack', lead2='brass', gtr='wide', bass='saw', sting='march',
    pa='Bm Bm G A Bm Bm Em F#5', pb='G A Bm Bm Em G A F#5',
    mA=M(B('4.:1', '8:5', "4:1' 7"), B('4.:5', '8:3', '4:5 6'), B("4.:6", "8:1'", "4:3' 1'"), B("2:2'", '4:7 5'), B("4.:1'", '8:7', '4:5 3'), B('4:1 3 5 7'), B("4:6 1' 6 4"), B('2:5', "2:2'")),
    mB=M(B("2:3'", "4:2' 1'"), B("4.:2'", "8:1'", '4:7 5'), B("4:3' 1' 5 1'"), B("2:1'", '2:r'), B("8:4 6 1' 6 4 6 1' 6"), B("8:6 1' 3' 1' 6 1' 3' 1'"), B("4:7 2' 4' 2'"), B("1:5")),
    drums=('rock2', 'march2', 'double'), bass_st=('drive', 'step', 'gallop'), gtr_st=('chug8', 'sus', 'gal')),
 'patron27_son': dict(ad='BİRLEŞEN ZİHİN', key='C#', mode='hmin', bpm=186, lead='dist', lead2='stack', gtr='wide', bass='fuzz', sting='choir', arp_kind='arp',
    pa='C#m C#m A G# C#m C#m F#m G#', pb='F#m G# A E F#m A G# G#',
    mA=M(B("4.:1'", "8:2'", "4:3' 1'"), B("4:5 1' 3' 5'"), B("4.:6'", "8:5'", "4:3' 1'"), B("4:7 2' 4' 2'"), B("8:1' 5 3' 5 1' 5 3' 5"), B("4:5' 4' 3' 1'"), B("8:4 6 1' 4' 1' 6 4 6"), B("2:5", "2:7")),
    mB=M(B("2:4'", "4:6' 4'"), B("2:2'", "4:4' 2'"), B("4:3' 1' 6 1'"), B("2:5", "2:1'"), B("8:4' 3' 1' 6 4 6 1' 3'"), B("8:3' 1' 6 1' 3' 5' 3' 1'"), B("4:7 2' 4' 7'"), B("1:5'")),
    drums=('fastg', 'double', 'fastg'), bass_st=('gallop', 'trem', 'gallop'), gtr_st=('gal', 'chug16', 'riff3'), arp_st=(None, 'arp', None))}


def _ek(ad, key, mode, bpm, lead, lead2, gtr, bass, pa, pb, mA, dr, bs, gt, **k):
    return dict(ad=ad, key=key, mode=mode, bpm=bpm, lead=lead, lead2=lead2, gtr=gtr, bass=bass, pa=pa, pb=pb, mA=M(*mA), drums=dr, bass_st=bs, gtr_st=gt, **k)


EK3 = {
 'ara_uy_avci': _ek('AYAZ AVCISI', 'G#', 'dor', 160, 'pluck', 'bell', 'bright', 'saw', 'G#m G#m F# F# G#m G#m C# D#5', 'E F# G#m G#m E F# D#5 D#5',
    [B('8:1 5 3 5 1 5 3 5'), B("8:1 5 3 5 7 5 3 5"), B("8:7, 4 2 4 7, 4 2 4"), B('4:2 4 7 4'), B('8:1 5 3 5 1 5 3 5'), B("4:1' 7 5 3"), B("4:4 6 1' 6"), B('2:5', '2:7')], ('rotor', 'rotor2', 'rotor'), ('drive', 'pump', 'gallop'), ('chug16', 'off', 'chug8')),
 'ara_uy_kapici': _ek('KAPI MUHAFIZI', 'D', 'phr', 148, 'wob', 'thin', 'std', 'tri', 'Dm Dm Eb Dm Dm Dm C Eb', 'Gm Gm Dm Dm Gm C A5 A5',
    [B('4.:1', '8:1', '4:2 1'), B('4.:3', '8:2', '2:1'), B('4.:2', '8:4', '4:6 4'), B('2:3', '4:2 1'), B('4.:1', '8:3', '4:5 3'), B("4:1' 7 5 3"), B('4:7, 2 4 2'), B('2:2', '2:1')], ('four', 'four16', 'rock'), ('pump', 'off', 'drive'), ('off', 'sus', 'chug8')),
 'ara_uy_firtina': _ek('FIRTINA GEMİSİ', 'A', 'min', 164, 'saw', 'brass', 'std', 'tri', 'Am Am G F Am Am Dm E5', 'F G Am Am F G E5 E5',
    [B("4.:5", "8:1'", "4:7 5"), B('4.:3', '8:5', "4:1' 5"), B("4.:4'", "8:2'", '4:7 5'), B("4:6 1' 3' 1'"), B("4.:5", "8:1'", "4:3' 1'"), B('8:5 3 1 3 5 3 1 3'), B("4:4 6 1' 6"), B('2:5', "2:2'")], ('gallop', 'rock2', 'gallop'), ('gallop', 'drive', 'gallop'), ('gal', 'sus', 'chug8')),
 'ara_uy_gok': _ek('GÖK KARAKONCOLOS', 'E', 'lyd', 134, 'bell', 'dist', 'low', 'fuzz', 'E5 E5 F#5 E5 E5 E5 C#m B', 'A5 B E5 E5 A5 B F#5 F#5',
    [B('4:1 5 #4 3'), B('2:5', '4:3 1'), B('4:2 4 6 4'), B('2:3', '2:1'), B("4:1' 5 3 5"), B("4.:1'", '8:7', '2:5'), B('4:6 5 3 1'), B('2:2', '2:5')], ('stomp', 'half', 'stomp2'), ('half', 'step', 'half'), ('rest', 'sus', 'chug8')),
 'ara_uy_salyangoz': _ek('KÖR SALYANGOZ', 'Bb', 'loc', 118, 'organ', 'wob', 'low', 'fuzz', 'Bbd Bbd B Bbd Bbd Bbd B Bbd', 'Ebm Ebm Bbd Bbd Gb Ebm B B',
    [B('4:1', '8:r 3', '4:2 1'), B('2:5', '4:4 3'), B('4:2', '8:r 4', '4:2 1'), B('2:7,', '2:1'), B('4:1', '8:r 3', '4:5 3'), B('4:6 5 4 3'), B('4:2 4 2 1'), B('1:1')], ('heart', 'half2', 'half'), ('heart', 'half', 'half'), ('rest', 'sus', 'chug8')),
 'ara_uy_taht': _ek('TAHT MUHAFIZI', 'F', 'hmin', 168, 'stack', 'brass', 'wide', 'fuzz', 'Fm Fm Db C Fm Fm Bbm C', 'Db C Fm Fm Db Eb C C',
    [B('8:1 5 1 6 1 5 1 3'), B("8:1 5 1 1' 7 5 3 1"), B("4:6 1' 3' 1'"), B("4:5 7 2' 7"), B('8:1 5 1 6 1 5 1 3'), B("4:3' 1' 5 3"), B("4:4 6 1' 6"), B('2:5', '2:7')], ('double', 'fastg', 'double'), ('gallop', 'trem', 'gallop'), ('gal', 'chug16', 'riff3')),
 'ufuk22': _ek('KIRIK UFUK', 'D', 'min', 138, 'bell', 'stack', 'bright', 'tri', 'Dm Dm Bb C Dm Dm F C', 'Gm Bb Dm C Gm Bb A5 A5',
    [B('4.:1', '8:5', '4:3 5'), B("2:1'", '4:7 5'), B("4.:6", "8:1'", '4:6 5'), B('2:4', "4:7 2'"), B("4.:1'", '8:7', '4:5 3'), B('4:4 3 1 3'), B('4:5 7 5 3'), B('2:4', '2:2')], ('rock', 'gallop', 'rock2'), ('drive', 'gallop', 'pump'), ('sus', 'chug8', 'gal'), arp_st=('arp', None, 'arp'), arp_kind='arp25'),
 'sehir23': _ek('TERS ŞEHİR', 'F#', 'phr', 124, 'pulse25', 'saw', 'std', 'saw', 'F#m F#m G F#m F#m F#m E G', 'Bm Bm F#m F#m Bm A G C#5',
    [B('8:1 r 5 1', '4:3 2'), B('8:1 r 5 1', '4:6 5'), B('8:2 r 6 2', '4:4 2'), B('2:3', '4:2 1'), B('8:1 r 5 1', "4:1' 7"), B('4:5 4 3 1'), B('8:7, 2 4 2 7, 2 4 7'), B('2:6', '2:4')], ('four', 'four16', 'four'), ('off', 'pump', 'sync16'), ('off', 'rest', 'chug8'), arp_st=('arp', 'arp', None), arp_kind='arp'),
 'firtina24': _ek('FIRTINA HATTI', 'G', 'dor', 166, 'brass', 'pluck', 'std', 'tri', 'Gm Gm F C Gm Gm Bb C', 'Eb F Gm Gm Eb F D5 D5',
    [B('8:1 1 3 5', "4:1' 5"), B('8:3 3 5 7', "4:5 3"), B('4:7, 2 4 2'), B("4:4 6 1' 6"), B('8:1 1 3 5', "4:1' 7"), B("4:3' 1' 7 5"), B('4:3 5 7 5'), B('2:4', '2:6')], ('gallop', 'fastg', 'gallop'), ('gallop', 'gallop', 'pump'), ('gal', 'sus', 'chug16')),
 'adalar25': _ek('ASILI ADALAR', 'A', 'lyd', 108, 'flute', 'bell', 'bright', 'triL', 'A B A B F#m E D5 E', 'D5 E F#m F#m D5 E B B',
    [B('2:5', '4:3 #4'), B('2:6', '4:5 2'), B("4.:1'", '8:7', '4:5 3'), B('2:4', '2:6'), B('4:6 5 3 1'), B('2:5', '4:7 5'), B('4:4 6 1\' 6'), B('2:5', '2:2')], ('half', 'tribal', 'half2'), ('half', 'walk', 'step'), ('rest', 'sus', 'rest'), arp_st=('pad', 'arp', 'pad'), arp_kind='choir'),
 'kuyu26': _ek('IŞIKSIZ KUYU', 'C#', 'loc', 96, 'bell', 'organ', 'low', 'sub', 'C#d C#d D C#d C#d C#d D C#d', 'F#m F#m C#d C#d A F#m D D',
    [B('2:1', '2:5'), B('4:r', '4:3', '2:2'), B('2:4', '2:2'), B('1:1'), B('2:1', '4:3 5'), B('2:6', '2:5'), B('4:4 2 1 2'), B('1:1')], ('heart', 'heart', 'half2'), ('whole', 'heart', 'half'), ('rest', 'rest', 'sus'), arp_st=('pad', 'pad', 'pad'), arp_kind='choir'),
 'sifir27': _ek('SIFIR NOKTASI', 'E', 'hmin', 150, 'stack', 'brass', 'wide', 'fuzz', 'Em Em C D Em Em Am B', 'C D Em Em Am C B B',
    [B('4.:1', '8:3', "4:5 1'"), B('4.:7', '8:5', '2:3'), B("4.:6", "8:1'", "4:3' 1'"), B("4:7 2' 7 4"), B("4.:1'", "8:2'", "4:3' 1'"), B('4:5 3 1 3'), B("4:4 6 1' 6"), B('2:5', '2:7')], ('march', 'rock2', 'double'), ('step', 'drive', 'gallop'), ('chug8', 'sus', 'gal'))}
