## v5 motoru: can bileşeni. Bir oyuncuya ya da düşmana eklenir; hasar
## alınca ve bitince sinyal verir. `zirhli` iken vuruşlar çınlar ama
## can gitmez (kalkanlı taretler, kapalı kapaklar).
class_name Can
extends Node

signal hasar_aldi(miktar: int, kaynak: Node)
signal bitti(kaynak: Node)

@export var en_cok := 1
var kalan := 1
var zirhli := false
var olu := false


func _ready() -> void:
	kalan = en_cok


func kur(n: int) -> void:
	en_cok = maxi(1, n)
	kalan = en_cok
	olu = false


func vur(miktar: int, kaynak: Node = null) -> bool:
	if olu:
		return false
	if zirhli:
		hasar_aldi.emit(0, kaynak)
		return true
	kalan = maxi(0, kalan - miktar)
	hasar_aldi.emit(miktar, kaynak)
	if kalan == 0:
		olu = true
		bitti.emit(kaynak)
	return true


func oran() -> float:
	return float(kalan) / float(maxi(1, en_cok))
