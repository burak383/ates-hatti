## 12.26: çevrimiçi oyuncu adlarının süzgeci (App Store 1.2: kullanıcı içeriği süzülür, bildirilir, engellenir).
class_name AdSuz

const DESTEK := "ateshattigame@gmail.com"
const YASAK := ["sikti", "sikey", "sikis", "sikik", "orospu", "oruspu", "pezevenk", "amcik", "aminak", "yarrak", "gavat", "kahpe",
	"ibne", "kaltak", "surtuk", "fuck", "shit", "bitch", "cunt", "nigg", "fagg", "porn", "penis", "vagina", "hitler", "whore", "slut"]
const DUZ := {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "@": "a", "$": "s", "!": "i",
	"ı": "i", "İ": "i", "ş": "s", "ç": "c", "ğ": "g", "ö": "o", "ü": "u"}


static func temiz(ad: String) -> bool:
	var s := ""
	for h in ad.to_lower():
		h = DUZ.get(h, h)
		if h >= "a" and h <= "z":
			s += h
	return not YASAK.any(func(y): return s.contains(y))


## Başka oyuncunun adı ekrana bundan geçerek yazılır.
static func goster(ad) -> String:
	var s := str(ad).left(16)
	return s if temiz(s) else "Oyuncu"


static func bildir(kimlik: String, ad: String) -> void:
	OS.shell_open("mailto:%s?subject=%s&body=%s" % [DESTEK, ("Ateş Hattı: oyuncu bildirimi / player report").uri_encode(),
		("Kimlik / ID: %s\nAd / Name: %s\nNeden / Reason: " % [kimlik, ad]).uri_encode()])
