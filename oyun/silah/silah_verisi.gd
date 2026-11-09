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
