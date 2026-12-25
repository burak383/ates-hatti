"""Japonca ve Korece yazı: Noto Sans CJK Bold (SIL OFL, assets/yazi/NotoSansCJK-OFL.txt) çeviride geçen harflere kısaltılır.
    python3 araclar/grafik/yazi_cjk.py KLASOR   (KLASOR: NotoSansJP-Bold.otf, NotoSansKR-Bold.otf; github.com/notofonts/noto-cjk Sans/SubsetOTF)
assets/dil/ja.json ya da ko.json değişince yeniden çalıştır. Oyuncu adı gibi listede olmayan harfi sistem yazısı çizer."""
import json, os, subprocess, sys
K = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/')
KANA = ''.join(map(chr, list(range(0x3000, 0x3100))+list(range(0xFF01, 0xFF5F))))
for d, f in (('ja', 'NotoSansJP-Bold.otf'), ('ko', 'NotoSansKR-Bold.otf')):
    h = set('日本語한국어'+KANA+''.join(json.load(open(K+f'dil/{d}.json', encoding='utf-8')).values()))
    open('/tmp/cjk.txt', 'w', encoding='utf-8').write(''.join(sorted(c for c in h if ord(c) > 0x2000)))
    subprocess.run(['pyftsubset', os.path.join(sys.argv[1], f), '--text-file=/tmp/cjk.txt', f'--output-file={K}yazi/cjk_{d}.otf', '--layout-features=', '--no-hinting', '--desubroutinize'], check=True)
    print(d, len(h), os.path.getsize(K+f'yazi/cjk_{d}.otf')//1024, 'KB')
