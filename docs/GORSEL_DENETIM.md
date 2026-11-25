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

## 2. tur (v5.37)

Yöntem: hikaye sahneleri (23 sahne, TR+EN) her satır tam yazılmış halde (`--sahne hikaye:ad --input` ile A tuşu + `--shots`), geçiş sinematiği (`--gecis 1,3,7,10,0` = kamyon/helikopter/tekne/mekik/son; TR+EN, 1P+2P), taktik harita (2,5,11,20; TR+EN), zafer, oyun bitti (1P/2P/arcade), ad girişi, jenerik (menü + son), gizli son (TR+EN), bölüm 1-8 botla `--shot-every 40` (~1200 kare) tarandı. Görüntüler: `/tmp/claude-0/-home-claude/c5bf1095-5bb8-53fa-acbe-7ba80bd1342c/scratchpad/gorsel_denetim2/` (hik_tr, hik_en, gecis, ekran, tara, sonra; kontak: k_*.png, kt_L*.png).

| # | Ekran | Kusur | Önem | Durum | Görüntü |
|---|---|---|---|---|---|
| 13 | Hikaye resimleri (EN): cip, terminal_magma, sehir_harita, parazit, gizli_dosya, cekirdek_harita, asama2, sinyal_uzay, karantina_sehir, yedek, karargah | Resmin içine pişmiş Türkçe yazılar EN'de de Türkçe kalıyordu ("ÜRETİM EMRİ", "SİNYAL ZAYIF", "İKİNCİ AŞAMA İSTİLA", "YEDEK ÇEKİRDEK" ...) | orta | düzeltildi: aynı oyun fontuyla İngilizce `k_<ad>_en.png` üretildi, EN'de otomatik seçilir | yaz0-2.png (önce), yaz_en0-2.png, sonra_b.png (sonra) |
| 14 | Geçiş sinematiği 1P/2P | Derece harfi (S/B) "DERECE BONUSU" değerine (+10000) biniyordu | orta | düzeltildi (harf 6 px sola) | g_tr1_1.png (önce), sonra_a.png (sonra) |
| 15 | Geçiş sinematiği EN | Uzun görev satırı ("MISSION: Chase the general's boat to the waterfall.") karne panelinin altına giriyordu (TR "GÖREV: Generalin botunu şelaleye kad..." kesiliyordu) | orta | düzeltildi (kelime sarma, panelin soluna sığar; TR'de de aynı) | g_son.png (önce), sonra_a.png (sonra) |
| 16 | Gizli son (EN/TR) | 2. satır ekran genişliğini dolduruyordu (kenarlara değiyordu) | orta | düzeltildi (iki satıra bölündü, en.json'a eklendi) | gizli_tr.png (önce), sonra_a.png (sonra) |
| 17 | JENERİK menüsü (EN) | "Bosses, city backgrounds: CraftPix.net free packs" ve "Industrial zone tiles..." satırı kutu kenarına değiyordu | düşük | düzeltildi (TR kaynak metin kısaltıldı) | diger.png (önce), sonra_a.png (sonra) |
| 18 | Hikaye sahneleri 1-21, son, son2 (TR+EN) | Metin taşması / üst üste binme / panel kesilmesi yok; portre ve ad doğru | - | sorun yok | k_tr_b*.png, k_en_*.png |
| 19 | Taktik harita, zafer, oyun bitti, ad girişi, jenerik kayışı | Taşma yok; metinler TR/EN tutarlı | - | sorun yok | k_harita_tr.png, zf_tr.png, bitti_sheet.png, son_tr.png |
| 20 | Bölüm 1-8 (~1200 kare/bölüm) | Havada/gömülü nesne, z sırası hatası, dikiş, taşma bulunmadı (L5 ve L8 kare kontak sayfalarında dahil) | - | sorun yok | kt_L1..L8_*.png |
| 21 | Hikaye sahnesi EN: konuşmacı adları "MAVİ", "KIZIL" Türkçe kalıyor | karakter adı olarak bilinçli kabul edildi | düşük | öneri | sonra_b.png |
| 22 | Taktik harita (bölüm 11/20) | Çok sayıda uçuş yolu çizgisi üst üste, okunması zor (hedefe giden çizgi seçilmiyor) | düşük | öneri | k_harita_tr.png |

Kapsam sınırı: geçiş sinematiğinde araç türleri 1 (kamyon), 3 (helikopter), 7 (tekne), 10 ve 0 (mekik) örneklendi (21 bölümün hepsi değil); oyun bitti ekranı `--ekran bitti` ile (devam sayacı 0). Bölüm .txt/.tscn değişmedi.
