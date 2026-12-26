## v3.0 (retro review O5): every boss has a reason to be where it is. When
## one appears, the HUD shows its intelligence card for a few seconds: whose
## side it is on, what it does there, and its weak points (the parts' names).
## Sides (also in the story and RETRO_DEGERLENDIRME.txt):
##   MAKİNE - built by Demir Zihin's factories,
##   ORDU   - General Demirtaş's army (soldiers, tanks, aircraft),
##   DENEY  - grown in the labs from the tissue found under the ice.
##   EFSANE - (v4.0) the creatures of the old Anatolian tales the hive's
##            spores woke under the land.
class_name Dosya
extends RefCounted

const TARAF_RENK := {"MAKİNE": "7fd8ff", "ORDU": "e8d070", "DENEY": "9fe07a", "KOVAN": "ff8ad8",
	"ELE GEÇMİŞ": "c8a0ff", "EFSANE": "ffb84a"}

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
	"ara_kristal_dev": ["EFSANE", "Kış gecelerinin kıllı gezgini Karakoncolos."],
	"boss_yuruyen_kovan": ["KOVAN", "Ele geçirilmiş ordu yürüteci; sırtında kese."],
	"boss_kanal_yiyici": ["EFSANE", "Yılanların şahı; eski hamamların altında uyurdu."],
	"ara_kurbaga_kral": ["KOVAN", "Kurbağa adamların en yaşlısı, mercan taçlı."],
	"boss_derin_kraken": ["EFSANE", "Denizcilerin korktuğu Su Anası, sporla uyandı."],
	"boss_ana_yengec": ["KOVAN", "Mağara yengeçlerinin anası."],
	"ara_dev_salyangoz": ["KOVAN", "Yüz yıllık tükürgen salyangoz; kabuğu zırh."],
	"boss_orman_ruhu": ["EFSANE", "Ormanın sahibi Arçura; dalları kovana bağlı."],
	"boss_kadim_bekci": ["EFSANE", "Dede Korkut'un tek gözlü devi; kuleleri bekler."],
	"ara_ele_gecmis_avci": ["ELE GEÇMİŞ", "Pilotu sporlara yenilmiş yörünge avcısı."],
	"boss_asansor_kapisi": ["EFSANE", "Kaf Dağı'nın kapısı; üstünde Zümrüdüanka."],
	"ara_kovan_muhafizi": ["ELE GEÇMİŞ", "Demir Zihin'in son makinelerinden biri."],
	"boss_kovan_cekirdegi": ["KOVAN", "Ana geminin atan kalbi."],
	"boss_kovan_zihni": ["KOVAN", "Kovanın zihni... ve içindeki tanıdık bir yüz."],
	# 12.51, 3. perde: Öteki Dünya'nın uyanmış patronları
	"ara_uy_avci": ["MAKİNE", "Yarıktan geçen ilk gemi. Diktiği yer buz tutar."],
	"boss_uy_tepegoz": ["EFSANE", "Öteki Dünya'nın Tepegöz'ü. Onu kimse uyutmadı."],
	"ara_uy_kapici": ["MAKİNE", "Ters Şehir'in kapılarını kilitleyen nöbetçi."],
	"boss_uy_yurutec": ["KOVAN", "Caddeleri kesen kuşatma makinesi; sırtı kese dolu."],
	"ara_uy_firtina": ["MAKİNE", "Fırtınada saklanır, rayları yıldırımla döver."],
	"boss_uy_yildirim": ["MAKİNE", "Raya bindirilmiş uydu topu. Üç dünyayı da vurabilir."],
	"ara_uy_gok": ["EFSANE", "Asılı adaların Karakoncolosu. Gökten iner."],
	"boss_uy_arcura": ["EFSANE", "Ormanı koparılan Arçura. Rüzgârı artık öfkesi."],
	"ara_uy_salyangoz": ["DENEY", "Kuyuda ışıksız büyüdü. Sesi duyar, ışığa tükürür."],
	"boss_uy_karanlik": ["EFSANE", "Kuyunun dibindeki Su Anası. Işığı içine çeker."],
	"ara_uy_taht": ["MAKİNE", "İlk Zihin'in kapısındaki son muhafız."],
	"boss_uy_zihin": ["MAKİNE", "Hiç yenilmemiş Demir Zihin. Bizimki onun yankısıydı."],
	"boss_uy_birlesen": ["MAKİNE", "Kovan'ın bedeniyle uyanan zihin. Sonuncusu bu."],
}


## v4.0: the ones that are someone else when met in the 2nd stage
const ASAMA2 := {
	"ara_bataklik_yaratigi": ["EFSANE", "Bataklıkların cadısı Albastı, kanalda uyandı."],
	"ara_avci_gemisi": ["ELE GEÇMİŞ", "Kovan'ın ele geçirdiği avcı gemisi."],
}


static func bilgi(kind: String, asama2 := false) -> Array:
	if asama2 and ASAMA2.has(kind):
		return ASAMA2[kind]
	return PATRON.get(kind, [])


## The weak points: the names of the boss's parts.
static func hedefler(b) -> String:
	var ad := []
	if "parcalar" in b:
		for pp in b.parcalar:
			ad.append(pp.ad)
	return ", ".join(ad)
