## v3.0 (retro review O5): every boss has a reason to be where it is. When
## one appears, the HUD shows its intelligence card for a few seconds: whose
## side it is on, what it does there, and its weak points (the parts' names).
## Sides (also in the story and RETRO_DEGERLENDIRME.txt):
##   MAKİNE - built by Demir Zihin's factories,
##   ORDU   - General Demirtaş's army (soldiers, tanks, aircraft),
##   DENEY  - grown in the labs from the tissue found under the ice.
class_name Dosya
extends RefCounted

const TARAF_RENK := {"MAKİNE": "7fd8ff", "ORDU": "e8d070", "DENEY": "9fe07a", "KOVAN": "ff8ad8",
	"ELE GEÇMİŞ": "c8a0ff"}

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
	# v3.5, 2. aşama
	"boss_tohum_kovani": ["KOVAN", "Ormana çakılan ilk tohum; yaban arısı üretir."],
	"ara_kristal_dev": ["KOVAN", "Kovanın kristale çevirdiği bir asker."],
	"boss_yuruyen_kovan": ["KOVAN", "Ele geçirilmiş ordu yürüteci; sırtında kese."],
	"boss_kanal_yiyici": ["KOVAN", "Kanalizasyonda yüzen dev solucan."],
	"ara_kurbaga_kral": ["KOVAN", "Kurbağa adamların en yaşlısı, mercan taçlı."],
	"boss_derin_kraken": ["KOVAN", "Batık üssün havuzuna yerleşmiş kraken."],
	"boss_ana_yengec": ["KOVAN", "Mağara yengeçlerinin anası."],
	"ara_dev_salyangoz": ["KOVAN", "Yüz yıllık tükürgen salyangoz; kabuğu zırh."],
	"boss_orman_ruhu": ["KOVAN", "Kovanın ormandan yarattığı uçan varlık."],
	"boss_kadim_bekci": ["KOVAN", "Binlerce yıl önce çöle bırakılmış bekçi."],
	"ara_ele_gecmis_avci": ["ELE GEÇMİŞ", "Pilotu sporlara yenilmiş yörünge avcısı."],
	"boss_asansor_kapisi": ["KOVAN", "Uzay asansörünün sarılmış kapısı; canlı iris."],
	"ara_kovan_muhafizi": ["ELE GEÇMİŞ", "Demir Zihin'in son makinelerinden biri."],
	"boss_kovan_cekirdegi": ["KOVAN", "Ana geminin atan kalbi."],
	"boss_kovan_zihni": ["KOVAN", "Kovanın zihni... ve içindeki tanıdık bir yüz."],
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
