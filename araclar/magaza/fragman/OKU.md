# Dikey fragman (Shorts)

1. Windows hata ayıklama paketi + `cekim.gd`, `cekimler.json`, `CEKIM.bat` aynı klasöre konur; yanına `override.cfg`: `[autoload]` altında `Cekim="*KLASOR/cekim.gd"`.
2. `python3 liste.py KLASOR` çekim listesini yazar, `is/` klasörüne konur. `CEKIM.bat` sahneleri oynatıp `cikis/liste.tar` üretir. `DURDUR.txt` kuyruğu kapatır.
3. Paket buradaki `son/` klasörüne açılır: `python3 ses.py -3`, sonra `python3 kurgu.py yap` -> `fragman.mp4`.

`cekimler.json`: `bas`/`son` fizik karesi, `hiz` ağır çekim, `kam` kadraj (hedef `o` oyuncu, `s` sabit nokta, `d:tür` düşman). Sıra, süre ve yazılar `edl.py` içinde. Önizleme: `--on 1` dikey, `--on 2` bütün ekran.
