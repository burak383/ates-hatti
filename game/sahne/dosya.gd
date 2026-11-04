## v3.0 (retro review O5): every boss has a reason to be where it is. When
## one appears, the HUD shows its intelligence card for a few seconds: whose
## side it is on, what it does there, and its weak points (the parts' names).
## Sides (also in the story and RETRO_DEGERLENDIRME.txt):
##   MAKİNE - built by Demir Zihin's factories,
##   ORDU   - General Demirtaş's army (soldiers, tanks, aircraft),
##   DENEY  - grown in the labs from the tissue found under the ice.
class_name Dosya
extends RefCounted

const TARAF_RENK := {"MAKİNE": "7fd8ff", "ORDU": "e8d070", "DENEY": "9fe07a"}

## script name -> [side, what it does here]
const PATRON := {
	"boss_tank": ["ORDU", "Sınır karakolunu kimyasal topla tutan tank."],
	"ara_kaya": ["DENEY", "Kaynağı bilinmeyen bir dokuyla büyütülmüş asker."],
	"boss_mech": ["MAKİNE", "Fabrikanın ilk savaş robotu, reaktörle çalışır."],
	"ara_tirpan": ["MAKİNE", "Hurda kesen fabrika robotu, silaha çevrilmiş."],
	"ara_muhafiz": ["MAKİNE", "Magma üssünün kapı bekçisi. Önü zırhlı."],
	"boss_drake": ["MAKİNE", "Reaktörü soğutan lav yılanı ve duvar topları."],
	"ara_komiser": ["MAKİNE", "Şehri kuşatan robot polislerin şefi."],
	"boss_akbaba": ["ORDU", "Röle kulesini koruyan savaş helikopteri."],
	"ara_kar_mekanigi": ["MAKİNE", "Buzul üssünün kar temizleyen nöbetçisi."],
	"boss_buzul_tanki": ["ORDU", "Pisti koruyan zincirli kar tankı."],
	"ara_iki_ayakli": ["MAKİNE", "Boru hattında devriye gezen yürüyen top."],
	"boss_kum_solucani": ["MAKİNE", "Rafinerinin kumunda petrol arayan delici."],
	"ara_bataklik_yaratigi": ["DENEY", "Laboratuvardan kaçan ilk deney canlısı."],
	"boss_biyo_cekirdek": ["DENEY", "Deney canlılarını büyüten canlı kuluçka."],
	"ara_avci_gemisi": ["ORDU", "Treni havadan koruyan avcı gemisi."],
	"boss_lokomotif": ["ORDU", "Generali fırlatma üssüne çeken zırhlı makine."],
	"ara_savas_gemisi": ["ORDU", "İstasyonun dış gövdesini kollayan savaş gemisi."],
	"boss_yorunge_lazeri": ["MAKİNE", "Şehirleri hedefleyen uydu silahı."],
	"ara_son_muhafiz": ["MAKİNE", "Çekirdeğin önündeki son nöbetçi."],
	"boss_demir_zihin": ["MAKİNE", "Orduyu ele geçiren savaş yapay zekâsı."],
}


static func bilgi(kind: String) -> Array:
	return PATRON.get(kind, [])


## The weak points: the names of the boss's parts.
static func hedefler(b) -> String:
	var ad := []
	if "parcalar" in b:
		for pp in b.parcalar:
			ad.append(pp.ad)
	return ", ".join(ad)
