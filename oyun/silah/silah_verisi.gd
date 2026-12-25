## v5 motoru: bir silahın bütün sayıları (kodda değil veride). Silahlar.tum()
## hepsini verir; yeni bir silah eklemek yeni bir SilahVerisi demektir.
class_name SilahVerisi
extends Resource

@export var kimlik := "normal"
@export var harf := ""                 # HUD rozetindeki harf
@export var renk := Color.WHITE        # rozet ve mermi ışığı
@export var tur := "duz"               # duz, lazer, alev, gudumlu, roket, simsek, sekme
@export var aralik := 0.1              # otomatik ateşte iki atış arası (s)
@export var surekli := false           # basılı tutunca kendiliğinden ateşler
@export var sinir := 4                 # ekranda en çok bu kadar mermi
@export var adet := 1                  # bir atıştaki mermi
@export var yayilim := 0.0             # mermiler arası açı (derece)
@export var hiz := 252.0               # px/s
@export var hasar := 1
@export var isi := 1.6                 # bir atışın ısıttığı (%)
@export var parlak := "oyuncu_normal"  # assets/mermi/<ad>.png
@export var ses := "fire_0"
## v5.4 silah seviyesi (aynı silahı yeniden alınca 1 -> 2 -> 3); Silahlar.seviyeli
@export var seviye := 1
@export var olcek := 1.0               # mermi resminin büyüklüğü
@export var delici := false            # lazer 3: düşmanları delip geçer
@export var zincir := 3                # şimşek: kaç düşmana sıçrar
@export var sekme := 3                 # bomba: kaç kez seker
@export var alan := 0.0                # roket / bomba patlama yarıçapı (0 = varsayılan)
@export var omur := 0.0                # 12.41 saçma: mermi bu süre sonra söner (s; 0: sınırsız)
@export var dusus := 0.0               # 12.40 perçin: mermi yay çizer (px/s²)
@export var parcala := false           # bomba 3: patlayınca 3 küçük patlama
