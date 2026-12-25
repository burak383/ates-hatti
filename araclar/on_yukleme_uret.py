"""oyun/cekirdek/on_yukleme.json: düşman türü -> doku klasörleri, HD aileleri, iskelet kare ölçüsü.
Yeni düşman eklenince çalıştır:  python3 araclar/on_yukleme_uret.py   (--denetle: yalnız güncel mi bakar)"""
import json, os, re, sys
K = os.path.dirname(os.path.abspath(__file__)) + '/../'
KOKLER = ['assets/v57/patron/', 'assets/craftpix/', 'assets/v554/patron/', 'assets/v543/patron/']
AILE = ['ahtapot', 'balik', 'kurbaga', 'mayin', 'nehir', 'salyangoz', 'sicrayan', 'solucan', 'yengec', 'yumurta',
        'akbaba', 'drake', 'mech', 'uzayli', 'taret', 'lzr', 'ytaret']   # assets/hd/oto ve p16 dosya adlarının ilk kelimesi; burada olmayan (spor, balon...) hep yüklenir
oku = lambda y: open(K + y.replace('res://', ''), encoding='utf-8').read()
yer = {}
for kok in KOKLER:
    for ad in sorted(os.listdir(K + kok)):
        if os.path.isdir(K + kok + ad): yer.setdefault(ad, f'res://{kok}{ad}')
turler = {}
for tur, betik in re.findall(r'"(\w+)": "(res://[^"]+\.gd)"', oku('oyun/dusman/katalog.gd')):
    metin_ = oku(betik)
    while ust := re.match(r'(?:#.*\n)*extends "(res://[^"]+)"', metin_): metin_ = oku(ust[1])+metin_[ust.end():]   # uyanmış patron eskisini genişletir
    s = '\n'.join(x.split('#')[0] for x in metin_.split('\n')); v = {'klasor': [], 'aile': []}
    for ad in re.findall(r'"([\w/:.]+)"', s):
        for kok in KOKLER: ad = ad.replace('res://' + kok, '')
        ad = ad.split('/')[0].removesuffix('_hd')
        v['klasor'] += [yer[a] for a in (ad, ad + '_hd') if a in yer and yer[a] not in v['klasor']]
    if tur != 'yaratik':   # yaratığın cinsi bölümden gelir
        v['aile'] = [a for a in AILE if re.search(r'"' + a + '[_%"]', s) or a in tur]
    if m := re.search(r'IskeletSerit\.olustur\([^,]+,\s*(\w+)', s):
        v['kare'] = int(m[1]) if m[1].isdigit() else int(re.search(rf'const {m[1]}\b[^=]*=\s*(\d+)', s)[1])
    if m := re.search(r'Uyanis\.uyandir\(.*\d, "(\w+)"\)', s): v['poz'] = m[1]       # kendi çizimi: assets/hd/poz
    turler[tur] = v
metin = json.dumps({'aileler': AILE, 'turler': turler}, indent=1, ensure_ascii=False) + '\n'; hedef = K + 'oyun/cekirdek/on_yukleme.json'
if '--denetle' in sys.argv: sys.exit(0 if open(hedef, encoding='utf-8').read() == metin else 'on_yukleme.json eski: araclar/on_yukleme_uret.py çalıştır')
open(hedef, 'w', encoding='utf-8').write(metin); print(len(turler), 'tür')
