extends RefCounted

const HD = preload("res://oyun/oyuncu/hd_komando.gd")
const PANEL_HD := "res://assets/hd/hikaye/"
static var _paneller := {}

## HD görünümde panelin 1624x576 sürümü; oyun ölçüsü (406x144) korunur. Yoksa özgün resim döner.
static func panel_doku(yol:String) -> Texture2D:
	var ad := yol.get_file().get_basename().trim_prefix("k_")
	for a in [ad, ad.trim_suffix("_en")]:
		var hd := _hd_resim(a+".jpg")
		if hd:
			return hd
	return load(yol) if ResourceLoader.exists(yol) else null

static func _hd_resim(dosya:String) -> Texture2D:
	if _paneller.has(dosya):
		return _paneller[dosya]
	if not ResourceLoader.exists(PANEL_HD+dosya):
		return null
	var t := ImageTexture.create_from_image(load(PANEL_HD+dosya))
	t.set_size_override(Vector2i(406,144))
	if _paneller.size()>7:
		_paneller.erase(_paneller.keys()[0])
	_paneller[dosya] = t
	return t

const YUZ := {"KOMUTAN":0, "ALBAY AKSOY":0, "GENERAL DEMİRTAŞ":1, "DEMİRTAŞ?":2, "DEMİR ZİHİN":3, "BİLİNMEYEN SİNYAL":4, "KOVAN":4, "KIZIL":5, "MAVİ":5, "NÖBETÇİ":5}

# Senaryo rolü sabit kalır. Seçilen kostüm ve görünen ad aynı oyuncudan gelir.
static func kim(rol:String, iki:bool) -> String:
	if rol not in ["MAVİ","KIZIL"]:
		return ""
	var bir := Gorunum.secili(1)
	var iki_id := Gorunum.secili(2) if iki else "kizil"
	var ters := bir == "kizil" or (iki and iki_id == "mavi" and bir != "mavi")
	if (rol == "KIZIL") == ters:
		return bir
	return iki_id if iki else ("mavi" if ters else "kizil")

static func ad(rol:String, iki:bool) -> String:
	var id := kim(rol,iki)
	if id.is_empty():
		return rol
	var isim := Dil.cevir(str(Gorunum.bul(id).ad))
	if iki and Gorunum.secili(1)==Gorunum.secili(2):
		var ilk := (rol=="KIZIL") == (id=="kizil")
		isim = ("1P " if ilk else "2P ")+isim
	return isim

static func doku(rol:String) -> AtlasTexture:
	if rol == "NÖBETÇİ":
		var n := AtlasTexture.new()
		n.atlas = load("res://assets/hd/portre_nobetci.png")
		return n
	if not YUZ.has(rol):
		return null
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/hd/portre13.png")
	var boy := a.atlas.get_size()/Vector2(3,2)
	var i:int = YUZ[rol]
	a.region = Rect2(Vector2(i%3,i/3)*boy+Vector2.ONE*3,boy-Vector2.ONE*6)
	a.filter_clip = true
	return a

static func goster(sp:Sprite2D, tex:Texture2D, id:String, boy:Vector2) -> void:
	sp.texture = tex
	sp.material = null
	sp.visible = tex != null
	if not tex:
		return
	sp.centered = false
	var ozel := Kahraman.portre(id)      # 12.39: kendi silüeti olan kahraman kendi portresiyle konuşur
	if ozel:
		sp.texture = ozel
	sp.scale = boy/sp.texture.get_size()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not id.is_empty() and not ozel:
		var m := ShaderMaterial.new()
		m.shader = preload("res://oyun/oyuncu/hd_komando.gdshader")
		Gorunum.giydir(m,id)
		sp.material=m

# Konuşma kutusundan ayrı, tam panel çizimlerindeki zırhların sınırları.
const MAVI := {
	"ikili":Vector4(82,10,152,130), "karakol_safak":Vector4(90,44,162,134),
	"cati_enkaz":Vector4(215,30,301,142), "lab_enkaz":Vector4(59,37,110,120),
	"kalinti_kesif":Vector4(42,61,75,129), "tohum_krater":Vector4(35,45,76,127),
	"ana_gemi":Vector4(48,92,72,132), "zihin_yuz":Vector4(8,73,65,144),
	"son_safak":Vector4(87,39,157,105), "son2_safak":Vector4(56,42,91,125)
}
const KIZIL := {
	"ikili":Vector4(147,9,206,127), "fabrika_enkaz":Vector4(59,42,101,134),
	"reaktor_sonu":Vector4(38,29,83,118), "buzul_verici":Vector4(49,19,126,132),
	"rafineri_yangin":Vector4(60,10,113,128), "roket":Vector4(51,42,95,132),
	"magara_yumurta":Vector4(78,54,121,128), "meteor_yagmuru":Vector4(23,44,64,131),
	"ana_gemi":Vector4(76,92,100,133), "zihin_yuz":Vector4(68,72,136,144),
	"son_safak":Vector4(26,40,87,103), "son2_safak":Vector4(94,42,128,127),
	"general_koltuk":Vector4(0,20,47,112), "uyuyanlar":Vector4(285,54,328,128)
}

static func panel(sp: Sprite2D, resim: String, iki: bool, konusan := "") -> void:
	sp.material = null
	var maske := _hd_resim(resim+"_m.png")
	if maske:
		var z := ShaderMaterial.new()
		z.shader = preload("res://game/sahne/zirh20.gdshader")
		z.set_shader_parameter("maske",maske)
		var tekli := not iki and (not MAVI.has(resim) or not KIZIL.has(resim))
		var degisen := false
		for rol in ["MAVİ","KIZIL"]:
			var tek_kisi := not MAVI.has(resim) or not KIZIL.has(resim)
			var konu: String = konusan if tek_kisi and konusan in ["MAVİ","KIZIL"] else rol
			var id := Gorunum.secili(1) if tekli else kim(konu,iki)
			degisen = degisen or Gorunum.renk(id) not in (["mavi","klasik"] if rol=="MAVİ" else ["kizil"])
			z.set_shader_parameter("mavi_ton" if rol=="MAVİ" else "kizil_ton",Gorunum.vurgu(id))
		if degisen:
			sp.material = z
		return
	if not MAVI.has(resim) and not KIZIL.has(resim):
		return
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/sahne/zirh13.gdshader")
	var tek := not iki and (not MAVI.has(resim) or not KIZIL.has(resim))
	for rol in ["MAVİ","KIZIL"]:
		var on := "mavi" if rol=="MAVİ" else "kizil"
		var bolge: Dictionary = MAVI if rol=="MAVİ" else KIZIL
		var tek_resim := not MAVI.has(resim) or not KIZIL.has(resim)
		var ses: String = konusan if tek_resim and konusan in ["MAVİ","KIZIL"] else rol
		var id := Gorunum.secili(1) if tek else kim(ses,iki)
		m.set_shader_parameter(on+"_alan",bolge.get(resim,Vector4.ZERO))
		m.set_shader_parameter(on+"_ton",Gorunum.vurgu(id))
	sp.material = m
