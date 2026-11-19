# Görsel denetim (v5.37)

Yöntem: 21 bölüm botla gerçek pencerede (852x480, `--shots --shot-every 100`) tarandı, bölüm başına 3x3/4x3 kontak sayfaları incelendi; ayrıca `--dusman-denet` ile 21 bölümde otomatik ayak/gömülü denetimi; siyah alan oranı betiği; ana menü ve alt sayfalar TR+EN yakalandı.
Ekran görüntüleri: `/tmp/claude-0/-home-claude/c5bf1095-5bb8-53fa-acbe-7ba80bd1342c/scratchpad/gorsel_denetim/` (s/ tarama, sh3/ kontak, ui/ önce, sonra/ + onsonra/ sonra).

| # | Bölüm / ekran | Kusur | Önem | Durum | Görüntü |
|---|---|---|---|---|---|
| 1 | Patron girişi (L4, L9, L19 ...) | "DİKKAT!" yazısı İSTİHBARAT kartının altına biniyordu | orta | düzeltildi (y 90 -> 104) | s/b09_f_*, sh3/L09_02.png |
| 2 | Patron HUD (L10 ORBITAL LASER, L19 UPPER/LOWER TURRET) | İkinci sıra parça adları harf harf iç içe | orta | düzeltildi (8 -> 10 px) | onsonra/L10_bar_once.png |
| 3 | L11, L16, L19, L20, L21 | "VENT BLAST!" / "ROCKET LAUNCHER" uçan yazıları üst üste; kenarda "VENT BLA" kesilmesi | orta | düzeltildi (çakışmada 10 px yukarı, x görüş alanına sıkıştırıldı) | sh3/L11_01, L19_00, L20_03 |
| 4 | L13 ve siper olan bölümler | KirilirSiper (mavi ok paneli) z 1'de olduğundan oyuncuyu gövdesinden örtüyordu | orta | düzeltildi (arkada çizilir) | onsonra/L13_siper.png (önce solda, sonra sağda) |
| 5 | Ana menü TR/EN | Slogan menü kutusuna biniyor, ÇIKIŞ/QUIT kutu kenarına taşıyor | orta | düzeltildi | ui/tr_ana.png -> sonra/tr_ana2.png, sonra/en_ana.png |
| 6 | EN İYİLER sayfası | Kutu alttaki ipucu satırını örtüyor; sekme başlığına değiyor | orta | düzeltildi | ui/tr_enler.png -> sonra/tr_enler.png |
| 7 | KONTROLLER (EN) | Son satır kutudan taşıyor | orta | düzeltildi (en.json kısaltıldı) | ui/en_kontrol.png -> sonra/en_kontrol.png |
| 8 | Ayar sayfaları | Logo ş çengeli sayfa başlık sekmesine değiyor | düşük | öneri | ui/tr_ayar.png |
| 9 | L11/L13/L15/L18 iç duvar panelleri | Koyu tuğla iç mekan dikdörtgeni dış arka plana sert kenarla bitiyor | düşük | öneri | sh3/L13_00.png |
| 10 | Otomatik: nişancı ayak farkı +4..+7 px (L6, L9, L10, L12, L13, L19) | Yerinde ölçüldü (L13): ayak zeminde, yürüme/geri tepme karesi kaynaklı yanlış alarm | - | kusur değil | t_sniper13.png |
| 11 | Otomatik: "gömülü" dusen (L5), orumcek_bot/drone (L3), yaratik-sandık (L15 x63) | Düşen/yürüyen hareket anı; sabit kusur kanıtlanamadı | düşük | öneri (bakılmadı) | denet.csv |
| 12 | L10 x=1971 | Bilinen bot takılması | - | bilinen | - |

Kapsam ve sınırlar: 21 bölümün hepsi her ~1,7 sn'de bir kareyle tarandı ve bakıldı, ancak kontak sayfalarının hepsi tek tek incelenmedi (başlangıçlar, patron arenaları ve ilk yarılar öncelikliydi). Hikaye sahneleri (yalnız ilk kare, tuş bekliyor), harita, zafer/sonuç ekranı, geçiş sinematiği ve oyun bitti ekranları İNCELENMEDİ. Bölüm .txt/.tscn dosyalarına dokunulmadı.
