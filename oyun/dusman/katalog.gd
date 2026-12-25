## v5 motoru: bölüm dosyalarındaki düşman adları -> yeni motordaki betikler.
## Bölüm dosyaları eski adları kullanmaya devam eder (soldier, turret...);
## henüz yazılmamış bir tür sessizce atlanır (Dunya bir kez yazar).
class_name DusmanKatalogu
extends RefCounted

const YOLLAR := {
	"asansor": "res://oyun/mekanik/asansor.gd",
	"yatay_platform": "res://oyun/mekanik/yatay_platform.gd",
	"bant": "res://oyun/mekanik/bant.gd",
	"pres": "res://oyun/mekanik/pres.gd",
	"soldier": "res://oyun/dusman/asker.gd",
	"soldier_generator": "res://oyun/dusman/asker_kapisi.gd",
	"sniper": "res://oyun/dusman/keskin_nisanci.gd",
	"sandbag_sniper": "res://oyun/dusman/siper.gd",
	"turret": "res://oyun/dusman/taret.gd",
	"drone": "res://oyun/dusman/dron.gd",
	"flying_capsule": "res://oyun/dusman/ikmal_sandigi.gd",   # v5.4: uçan kapsül yerine ikmal sandığı
	"weapon_item": "res://oyun/dusman/silah_kutusu.gd",
	"grenade": "res://oyun/dusman/bomba.gd",
	"grenade_thrower": "res://oyun/dusman/bombaci.gd",
	"grenade_generator": "res://oyun/dusman/bomba_firlatici.gd",
	"orumcek_bot": "res://oyun/dusman/orumcek.gd",
	"lazer_taret": "res://oyun/dusman/lazer_taret.gd",
	"zehir_gazi": "res://oyun/dusman/zehir_gazi.gd",
	"gaz_bacasi": "res://oyun/dusman/gaz_bacasi.gd",
	"elektrik_zemin": "res://oyun/dusman/elektrik_zemin.gd",
	"dusen": "res://oyun/dusman/dusen.gd",
	"kiris": "res://oyun/dusman/kiris.gd",
	"alev_jeti": "res://oyun/dusman/alev_jeti.gd",
	"yumurta_taret": "res://oyun/dusman/yumurta_taret.gd",
	"uzayli": "res://oyun/dusman/uzayli.gd",
	"yaratik": "res://oyun/dusman/yaratik.gd",
	"ara_avci_gemisi": "res://oyun/dusman/patron/ara_avci_gemisi.gd",
	"ara_bataklik_yaratigi": "res://oyun/dusman/patron/ara_bataklik_yaratigi.gd",
	"ara_dev_salyangoz": "res://oyun/dusman/patron/ara_dev_salyangoz.gd",
	"ara_ele_gecmis_avci": "res://oyun/dusman/patron/ara_ele_gecmis_avci.gd",
	"ara_iki_ayakli": "res://oyun/dusman/patron/ara_iki_ayakli.gd",
	"ara_kar_mekanigi": "res://oyun/dusman/patron/ara_kar_mekanigi.gd",
	"ara_kaya": "res://oyun/dusman/patron/ara_kaya.gd",
	"ara_komiser": "res://oyun/dusman/patron/ara_komiser.gd",
	"ara_kovan_muhafizi": "res://oyun/dusman/patron/ara_kovan_muhafizi.gd",
	"ara_kristal_dev": "res://oyun/dusman/patron/ara_kristal_dev.gd",
	"ara_kurbaga_kral": "res://oyun/dusman/patron/ara_kurbaga_kral.gd",
	"ara_muhafiz": "res://oyun/dusman/patron/ara_muhafiz.gd",
	"ara_savas_gemisi": "res://oyun/dusman/patron/ara_savas_gemisi.gd",
	"ara_son_muhafiz": "res://oyun/dusman/patron/ara_son_muhafiz.gd",
	"ara_tirpan": "res://oyun/dusman/patron/ara_tirpan.gd",
	"boss_akbaba": "res://oyun/dusman/patron/boss_akbaba.gd",
	"boss_ana_yengec": "res://oyun/dusman/patron/boss_ana_yengec.gd",
	"boss_asansor_kapisi": "res://oyun/dusman/patron/boss_asansor_kapisi.gd",
	"boss_biyo_cekirdek": "res://oyun/dusman/patron/boss_biyo_cekirdek.gd",
	"boss_buzul_tanki": "res://oyun/dusman/patron/boss_buzul_tanki.gd",
	"boss_demir_zihin": "res://oyun/dusman/patron/boss_demir_zihin.gd",
	"boss_derin_kraken": "res://oyun/dusman/patron/boss_derin_kraken.gd",
	"boss_drake": "res://oyun/dusman/patron/boss_drake.gd",
	"boss_gun": "res://oyun/dusman/patron/boss_gun.gd",
	"boss_kadim_bekci": "res://oyun/dusman/patron/boss_kadim_bekci.gd",
	"boss_kanal_yiyici": "res://oyun/dusman/patron/boss_kanal_yiyici.gd",
	"boss_kovan_cekirdegi": "res://oyun/dusman/patron/boss_kovan_cekirdegi.gd",
	"boss_kovan_zihni": "res://oyun/dusman/patron/boss_kovan_zihni.gd",
	"boss_kum_solucani": "res://oyun/dusman/patron/boss_kum_solucani.gd",
	"boss_lokomotif": "res://oyun/dusman/patron/boss_lokomotif.gd",
	"boss_mech": "res://oyun/dusman/patron/boss_mech.gd",
	"boss_orman_ruhu": "res://oyun/dusman/patron/boss_orman_ruhu.gd",
	"boss_tank": "res://oyun/dusman/patron/boss_tank.gd",
	"boss_tohum_kovani": "res://oyun/dusman/patron/boss_tohum_kovani.gd",
	"boss_yorunge_lazeri": "res://oyun/dusman/patron/boss_yorunge_lazeri.gd",
	"boss_yuruyen_kovan": "res://oyun/dusman/patron/boss_yuruyen_kovan.gd",
	# 12.51: 3. perdenin uyanmış patronları (oyun/dusman/patron/uyanis.gd)
	"ara_uy_avci": "res://oyun/dusman/patron/ara_uy_avci.gd",
	"ara_uy_kapici": "res://oyun/dusman/patron/ara_uy_kapici.gd",
	"ara_uy_firtina": "res://oyun/dusman/patron/ara_uy_firtina.gd",
	"ara_uy_gok": "res://oyun/dusman/patron/ara_uy_gok.gd",
	"ara_uy_salyangoz": "res://oyun/dusman/patron/ara_uy_salyangoz.gd",
	"ara_uy_taht": "res://oyun/dusman/patron/ara_uy_taht.gd",
	"boss_uy_tepegoz": "res://oyun/dusman/patron/boss_uy_tepegoz.gd",
	"boss_uy_yurutec": "res://oyun/dusman/patron/boss_uy_yurutec.gd",
	"boss_uy_yildirim": "res://oyun/dusman/patron/boss_uy_yildirim.gd",
	"boss_uy_arcura": "res://oyun/dusman/patron/boss_uy_arcura.gd",
	"boss_uy_karanlik": "res://oyun/dusman/patron/boss_uy_karanlik.gd",
	"boss_uy_zihin": "res://oyun/dusman/patron/boss_uy_zihin.gd",
	"boss_uy_birlesen": "res://oyun/dusman/patron/boss_uy_birlesen.gd",
	"kaya_tasi": "res://oyun/dusman/patron/kaya_tasi.gd",
	"shockwave": "res://oyun/dusman/patron/sok_dalgasi.gd",
	"tank_mermisi": "res://oyun/dusman/patron/top_mermisi.gd",
	"akbaba_fuze": "res://oyun/dusman/patron/akbaba_fuze.gd",
	"patron_hamle": "res://oyun/dusman/patron/hamle.gd",
	# v5.3 NEHİR GEÇİDİ
	"kutuk": "res://oyun/dusman/nehir/kutuk.gd",
	"dal": "res://oyun/dusman/nehir/dal.gd",
	"nehir_mayini": "res://oyun/dusman/nehir/nehir_mayini.gd",
	"dusman_botu": "res://oyun/dusman/nehir/dusman_botu.gd",
	"kulube": "res://oyun/dusman/nehir/kulube.gd",
	"boss_hucumbotu": "res://oyun/dusman/patron/boss_hucumbotu.gd",
}

static var _onbellek := {}


static func betik(tur: String):
	if _onbellek.has(tur):
		return _onbellek[tur]
	var b = null
	if YOLLAR.has(tur) and ResourceLoader.exists(YOLLAR[tur]):
		var t:= Olcum.basla()
		b = load(YOLLAR[tur])
		Olcum.bitir("betik yukle " + tur, t, 0.5)
	_onbellek[tur] = b
	return b
