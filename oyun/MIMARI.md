# Ateş Hattı v5 motoru (`oyun/`)

Eski kod (`game/`) NES oyununun kare kare mantığını taklit eder: her şey
elle çarpışma kodlarına bakar. v5 motoru aynı oyunu Godot'nun kendi
fizik motoru üzerine yeniden kurar. Bölüm sahneleri (`levels/*.tscn`),
grafikler, sesler ve ayarlar ortaktır; iki motor yan yana çalışır, yeni
motor eşitliğe ulaşınca eski kod silinir.

Deneme: `godot --path . -- --yeni-motor --bolum 1`

## Katmanlar
| klasör | içerik |
|---|---|
| `cekirdek/` | Katman (fizik katmanları), Girdi (tuşlar / bot), Can, Kutular (Area2D), DurumMakinesi |
| `dunya/` | Dunya (bölümü açar, aktörleri doğurur, sırayı tutar), FizikKurucu (karolardan StaticBody2D / Area2D), Kamera |
| `oyuncu/` | Oyuncu (CharacterBody2D, durumlar), OyuncuGorunum (kareler), Tabanca (ateş + ısı) |
| `silah/` | SilahVerisi (bir silahın sayıları), Silahlar (liste), Mermi, DusmanMermisi |
| `dusman/` | Dusman (temel), DusmanKatalogu (bölüm adları -> betikler), düşmanlar |
| `efekt/` | Patlama, UcanYazi |
| `arayuz/` | MiniHud (geçici gösterge) |

## Fizik katmanları (Katman)
1 ZEMIN, 2 PLATFORM (tek yönlü), 3 SU_ZEMIN, 4 OYUNCU, 5 DUSMAN,
6 OYUNCU_HASAR, 7 DUSMAN_HASAR, 8 OYUNCU_MERMI, 9 DUSMAN_VURUS,
10 SU, 11 MERDIVEN, 12 TOPLANIR.

* Oyuncu mermisi (8) -> düşmanın hedef kutusu (7): `vur(hasar)`
* Oyuncunun hasar kutusu (6) -> düşman gövdesi / mermisi / lav (9): `vur(sebep)`
* Oyuncunun hasar kutusu (6) -> silah kutusu (12): `al(oyuncu)`

## Birimler
Hızlar px/s, ivmeler px/s², süreler saniye (eski oyunun px/kare
değerleri x60). Oyuncunun kökü ayaklarında (görünen zemin çizgisi);
düşmanların kökü eski `pos` ile aynı (ayakta duranların ayağı +15).

## Oynanış iyileştirmeleri
* coyote time 0.1 s, zıplama tamponu 0.12 s
* değişken zıplama: erken bırakılan zıplama alçak kalır (en az 0.1 s sonra)
* eğimler gerçek çokgen: oyuncu ve askerler eğime oturur, kaymaz

## Fazlar
1. çekirdek + oyuncu + silahlar + ilk düşmanlar (bölüm 1 oynanır)
2. kalan sıradan düşmanlar
3. patronlar ve ara patronlar
4. mekanikler (asansör, bant, pres, buz, düşük yerçekimi, tren, titrek platform)
5. HUD, eğitim, ikili oyun, hikâye
6. test botu
7. geçiş, eski kodun silinmesi
