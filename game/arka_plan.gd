## Bölümün bölgeleri ("bolgeler" metası: [ad, başladığı x]). HDIsik ortam ışığını bölgeler arasında buradan geçirir;
## arka planı evren_derinlik.gd çizer.
@tool
class_name ArkaPlan
extends Node

const GECIS := 96.0      # iki bölgenin birbirine karıştığı genişlik (piksel)


## Ekranın ortası x'teyken `ad` bölgesinin payı (0..1).
static func pay(bolgeler: Array, ad: String, x: float) -> float:
	for i in bolgeler.size():
		if bolgeler[i][0] != ad:
			continue
		if i + 1 < bolgeler.size() and x >= float(bolgeler[i + 1][1]) + GECIS / 2.0:
			return 0.0
		return 1.0 if i == 0 else clampf((x - float(bolgeler[i][1])) / GECIS + 0.5, 0.0, 1.0)
	return 1.0
