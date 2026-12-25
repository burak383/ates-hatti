# python3 liste.py KLASOR [AD...]: çekim listesini is/liste.txt olarak yazar (KLASOR: oyunun ve CEKIM.bat'ın bilgisayardaki yeri)
import json,os,sys
K=os.path.dirname(os.path.abspath(__file__))+'/'; S=json.load(open(K+'cekimler.json')); W=sys.argv[1].rstrip('/'); os.makedirs(K+'is',exist_ok=True)
open(K+'is/liste.txt','w',newline='').write(''.join(f"{k} --resolution 852x480 --fixed-fps 480 -- --windowed --god --dil tr {S[k]['secenek']} --input {W}/girdi/{k}.txt --kalite yuksek --cozunurluk 4k --cekim {W}/cekimler.json {k} {W}/gecici/{k}\r\n" for k in sys.argv[2:] or S))
