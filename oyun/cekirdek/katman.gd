## v5 motoru: çarpışma katmanları (Godot fizik katmanları, 1'den başlar).
## Her şeyin hangi katmanda durduğu ve neye çarptığı burada.
class_name Katman
extends RefCounted

const ZEMIN := 1            # katı zemin, duvar, eğim (StaticBody2D)
const PLATFORM := 2         # altından geçilen ince platform (tek yönlü)
const SU_ZEMIN := 3         # suyun içindeki taban (oyuncu belinden suya gömülür)
const OYUNCU := 4           # oyuncunun gövdesi (CharacterBody2D)
const DUSMAN := 5           # yürüyen düşmanların gövdesi
const OYUNCU_HASAR := 6     # oyuncunun vurulduğu kutu (Area2D)
const DUSMAN_HASAR := 7     # düşmanın vurulduğu kutu (Area2D)
const OYUNCU_MERMI := 8     # oyuncunun mermileri
const DUSMAN_VURUS := 9     # oyuncuya değince can alan şeyler: mermi, gövde, lav
const SU := 10              # su bölgesi (Area2D)
const MERDIVEN := 11        # merdiven / ip hücreleri (Area2D)
const TOPLANIR := 12        # silah kutuları


## Katman numarasından bit maskesi.
static func bit(n: int) -> int:
	return 1 << (n - 1)


static func maske(liste: Array) -> int:
	var m := 0
	for n in liste:
		m |= bit(n)
	return m
