"""Çevrilecek bütün metinler {Türkçe: İngilizce}: en.json, telsiz.json ve betiklerdeki iki dilli tablolar.
    python3 araclar/metin/dil_kaynak.py            -> özet ve her dilde eksik sayısı
    python3 araclar/metin/dil_kaynak.py DIL CIKTI  -> o dilde eksik metinler (json)
    python3 araclar/metin/dil_kaynak.py --al DIL DOSYA -> çeviriyi denetleyip assets/dil/<dil>.json dosyasına ekler"""
import glob, json, os, re, sys
K = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../')
S = r'"((?:[^"\\]|\\.)*)"'
DILLER = 'de fr es it pt ja ko ar ru'.split()
oku = lambda p: open(K+p, encoding='utf-8').read()
coz = lambda s: json.loads('"'+s+'"')

def liste(p, ad):
    s = oku(p); i = s.index('const '+ad+' '); return [coz(x) for x in re.findall(S, s[i:s.index('\n]', i) if '\n]' in s[i:i+3000] and s[i:].split('\n')[0].rstrip().endswith('[') else s.index('\n', i)])]

def kaynak():
    k = dict(json.loads(oku('assets/dil/en.json')))
    for tr, en in (('AD', 'EN'), ('NOT', 'INFO')): k.update(zip(liste('game/konvoy.gd', tr), liste('game/konvoy.gd', en)))
    def gez(d):
        if isinstance(d, dict): [gez(v) for v in d.values()]
        elif isinstance(d, list):
            if d and all(isinstance(x, str) for x in d):
                if len(d) == 3: k[d[1]] = d[2]
                elif len(d) == 2: k[d[0]] = d[1]
            else: [gez(v) for v in d]
    gez(json.loads(oku('assets/dil/telsiz.json')))
    for m in re.finditer(r'\["((?:[^"\\]|\\.)*)","((?:[^"\\]|\\.)*)","((?:[^"\\]|\\.)*)","((?:[^"\\]|\\.)*)"\]', oku('oyun/oyuncu/uzmanlik.gd')): a = [coz(x) for x in m.groups()]; k[a[0]] = a[1]; k[a[2]] = a[3]
    for m in re.finditer(r'"ad":'+S+r',"en":'+S, oku('oyun/dunya/yan_hat.gd')): k[coz(m[1])] = coz(m[2])
    for p in glob.glob(K+'game/**/*.gd', recursive=True)+glob.glob(K+'oyun/**/*.gd', recursive=True):
        s = open(p, encoding='utf-8').read()
        for m in re.finditer(r'(?:Dil\.iki|\b_d|\b_ikili)\('+S+r',\s*'+S+r'\)', s): k[coz(m[1])] = coz(m[2])
    for ad in ('NOTLAR', 'ADLAR'):
        s = oku('game/sahne/son_frekans.gd'); i = s.index('const '+ad)
        for m in re.finditer(r'\['+S+r',\s*'+S+r'\]', s[i:s.index('\n]', i)]): k[coz(m[1])] = coz(m[2])
    return {a: b for a, b in k.items() if a.strip() and re.search(r'[^\W\d_]', b)}

bicim = lambda s: (sorted(re.findall(r'%(?:\d*\.?\d*[dsf]|%)', s)), sorted(re.findall(r'\{[a-z_]+\}', s)), s.count('\n'))

if __name__ == '__main__':
    k = kaynak(); a = sys.argv[1:]
    var = lambda d: json.loads(oku(f'assets/dil/{d}.json')) if os.path.exists(K+f'assets/dil/{d}.json') else {}
    if not a:
        print(len(k), 'metin', sum(map(len, k.values())), 'harf'); [print(d, 'eksik', len([x for x in k if x not in var(d)])) for d in DILLER]
    elif a[0] == '--al':
        v, y, h = var(a[1]), json.load(open(a[2], encoding='utf-8')), 0
        for t, c in y.items():
            if t not in k: print('BİLİNMEYEN', repr(t)); h += 1
            elif bicim(c)[:2] != bicim(k[t])[:2] and bicim(c)[:2] != bicim(t)[:2]: print('BİÇİM', repr(k[t]), '->', repr(c)); h += 1
            elif bicim(c)[2] != bicim(k[t])[2]: print('SATIR', repr(k[t]), '->', repr(c)); h += 1
            else: v[t] = c
        json.dump(v, open(K+f'assets/dil/{a[1]}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0); print(a[1], len(v), 'metin,', h, 'hatalı')
    else: e = {t: c for t, c in k.items() if t not in var(a[0])}; json.dump(e, open(a[1], 'w', encoding='utf-8'), ensure_ascii=False, indent=0); print(len(e))
