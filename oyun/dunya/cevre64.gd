## HD çevre. Fizik haritası salt okunur. 16 sütunluk ağlar bir kez üretilir,
## rüzgâr harita saatinden örneklenir. Aynı bölümdeki her giriş aynı dokudadır.
extends Node2D

const BAHCE := ["gunbatimi","orman","yaban","karantina","dusus","kalinti"]
const SANAYI := ["demir","fabrika","neon","uzay","cekirdek","asansor","tren","anagemi","kanal","batik"]
const TON := {
	"gunbatimi":["201729","a05b3b","f8da70","64953e"],
	"orman":["142035","666848","a2e986","2c9359"],
	"yaban":["211634","624040","cbfa76","459f52"],
	"karantina":["142433","657066","b8ef88","57914e"],
	"dusus":["181b33","795557","fcad64","8c8151"],
	"kalinti":["261b38","997260","f3cb8c","788c4c"],
	"buzul":["172345","5d96c7","c1faff","84bedc"],
	"col":["321e36","b9784b","ffda8e","cd8e56"],
	"magma":["21132b","744341","ffb04c","d25636"],
	"magara":["13192e","5d436c","af86e1","71549b"],
	"kalp":["270e25","86404a","ff865b","ca344b"],
	"neon":["100f26","604778","ef8cff","563770"],
	"uzay":["12162b","67759a","88b9ff","474f71"],
	"cekirdek":["251423","79564b","ff9564","6e3d34"],
	"asansor":["0d1930","4e6797","7cedff","3f6fa5"],
	"anagemi":["140d28","64557d","de8aff","71468d"],
	"tren":["241c2c","86604d","ffc963","75504c"],
	"kanal":["112632","536961","6de69c","467664"],
	"batik":["101930","496787","5ed9f1","315476"]
}
class Ag:
	var p := PackedVector2Array()
	var uv := PackedVector2Array()
	var renk := PackedColorArray()
	var indis := PackedInt32Array()
	func nokta(a:Vector2,c:Color,u:float,t:=0.) -> void:
		p.append(a)
		uv.append(Vector2(u,t))
		renk.append(c)
	func uc(a:Vector2,b:Vector2,c:Vector2,k:Color,l:Color,w:=0.,v:=0.) -> void:
		var i := p.size()
		indis.append_array(PackedInt32Array([i,i+1,i+2]))
		nokta(a,k,v)
		nokta(b,k,v)
		nokta(c,l,w)
	func dort(x:float,sol:float,sag:float,alt:float,ds:float,dg:float,tip:float) -> void:
		var i := p.size()
		indis.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))
		nokta(Vector2(x,sol),Color.WHITE,ds,tip)
		nokta(Vector2(x+16,sag),Color.WHITE,dg,tip)
		nokta(Vector2(x+16,alt),Color.WHITE,dg+alt-sag,tip)
		nokta(Vector2(x,alt),Color.WHITE,ds+alt-sol,tip)
	func goster(ust:Node,m:ShaderMaterial) -> void:
		if p.is_empty():
			return
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_COLOR] = renk
		a[Mesh.ARRAY_INDEX] = indis
		var ag := ArrayMesh.new()
		ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		var g := MeshInstance2D.new()
		g.mesh = ag
		g.material = m
		ust.add_child(g)

var d
var hazir := {}
var zemin := ShaderMaterial.new()
var yaprak := ShaderMaterial.new()
var bitki := ShaderMaterial.new()
var palet: Array
var ot := false
var metal := false
# Tabelalar vektör, kaktüsler HD çizim olarak özgün dünya boyutlarında çizilir; ikisi de vurulunca kırılır.
class Dekor09 extends Node2D:
	var boy: Vector2
	var tur: String
	var faz := 0
	var kirik := false
	var yas := 0
	var darbe := Vector2.ZERO
	var yon := 1.

	# Yerel görsel hasar. Mermi tüketilmez, oyun RNG'si ve zemin değişmez.
	func vur(bas:Vector2, son:Vector2) -> bool:
		if kirik:
			return false
		var boyut := boy
		if tur.begins_with("kaktus"):
			boyut.x *= .72
		var alan := Rect2(Vector2(-boyut.x*.5,-boyut.y),boyut)
		var temas := son-position
		if not alan.has_point(temas):
			var q := bas-position
			if not alan.has_point(q):
				var yatay := Vector2(alan.size.x,0)
				var kose := [alan.position,alan.position+yatay,alan.end,alan.end-yatay]
				var buldu := false
				for j in 4:
					var kesim = Geometry2D.segment_intersects_segment(q,temas,kose[j],kose[(j+1)%4])
					if kesim != null:
						q = kesim
						buldu = true
						break
				if not buldu:
					return false
			temas = q
		darbe = temas
		yon = -1. if son.x < bas.x else 1.
		kirik = true
		yas = 36 if Erisim.sakin() else 0
		queue_redraw()
		return true

	func _enkaz() -> void:
		if tur.begins_with("kaktus"):
			_kaktus_enkaz()
			return
		var koyu := Color("141827")
		var acik := Color("748199")
		draw_rect(Rect2(-boy.x*.5,-boy.y,boy.x,boy.y),koyu)
		draw_rect(Rect2(-boy.x*.5,-boy.y,boy.x,boy.y),acik.darkened(.4),false,1.5)
		for j in 7:
			var q := Vector2(cos(j*2.4)*boy.x*.47,(sin(j*2.4)*.46-.5)*boy.y)
			var orta := darbe.lerp(q,.55)+Vector2(1,-1.5)
			draw_line(darbe,orta,acik,.7,true)
			draw_line(orta,q,acik.darkened(.35),.6,true)
		for i in 10:
			var t := clampf(yas/float(18+i*2),0.,1.)
			var son := Vector2(boy.x*(i*.13-.55)*yon,-1.-float(i%3))
			var p := darbe.lerp(son,t)-Vector2(0,(8.+i%5*4.)*4.*t*(1.-t))
			var a := Vector2.from_angle(i*2.4+t*7.)*(1.7+i%3)
			draw_colored_polygon(PackedVector2Array([p-a,p+a,p+a.orthogonal()*.75]),acik.darkened((i%4)*.16))
		_darbe_halkasi(Color("75e4ff"))

	func _darbe_halkasi(renk:Color) -> void:
		if yas < 10 and not Erisim.isik_kisik():
			renk.a = .7*(1.-yas/10.)
			draw_arc(darbe,2.+yas*1.3,0.,TAU,16,renk,1.2,true)

	static func bitki(ad:String) -> Texture2D:
		for k in BITKI_HD:
			if ad.begins_with(k):
				return load("res://assets/hd/dekor/%s.png" % k)
		return null

	func _kaktus() -> void:
		var t := bitki(tur)
		var b := t.get_size()*boy.y/t.get_height()
		draw_texture_rect(t,Rect2(-b.x*.5,2.-b.y,b.x,b.y),false)

	# Gövdenin dibi yerinde kalır, üstü çizimin kendi parçaları olarak savrulup yere düşer.
	func _kaktus_enkaz() -> void:
		var t := bitki(tur)
		var o := t.get_height()/boy.y
		var b := t.get_size()/o
		var dip := b.y*.14
		draw_texture_rect_region(t,Rect2(-b.x*.5,2.-dip,b.x,dip),Rect2(0,t.get_height()-dip*o,t.get_width(),dip*o))
		var kare := b.x/3.
		for i in 9:
			var yer := Vector2(i%3,i/3)*kare
			var bas := yer+Vector2(-b.x*.5+kare*.5,2.-b.y+kare*.5+b.y*.12)
			var z := clampf(yas/float(20+i*2),0.,1.)
			var son := Vector2(bas.x*1.5+yon*(8.+i*4%17),-kare*.22)
			draw_set_transform(bas.lerp(son,z)-Vector2(0,(6.+i%4*5.)*4.*z*(1.-z)),z*yon*(1.6+i%3),Vector2.ONE*(1.-.35*z))
			var kose := PackedVector2Array()
			var uv := PackedVector2Array()
			for j in 7:
				var q := Vector2.from_angle(j*TAU/7.)*kare*(.5+.08*sin(i*7.+j*2.4))
				kose.append(q)
				uv.append((yer+Vector2(kare*.5,kare*.5+b.y*.12)+q)/b)
			draw_colored_polygon(kose,Color.WHITE,uv,t)
		draw_set_transform(Vector2.ZERO)
		_darbe_halkasi(Color("cbdf86"))

	func _draw() -> void:
		if kirik:
			_enkaz()
			return
		if tur.begins_with("kaktus"):
			_kaktus()
			return
		var w := boy.x
		var h := boy.y
		draw_set_transform(Vector2(-w*.5,-h))
		var depo := tur.begins_with("depo")
		var neon := Color("79eef9") if int(position.x)%3 else Color("fb73cd")
		var koyu := Color("16162e")
		draw_rect(Rect2(Vector2.ZERO,boy),koyu)
		draw_rect(Rect2(1,1,w-2,h-2),Color("535481"),false,1.3)
		draw_rect(Rect2(3,3,w-6,h-6),Color("29264b"))
		if depo:
			for i in 8:
				var y := h*.25+i*h*.085
				draw_rect(Rect2(7,y,w-14,3),koyu)
				draw_line(Vector2(7,y),Vector2(w-7,y),Color("676495"),.9)
			for i in 3:
				draw_circle(Vector2(w-8-i*4,h*.13),1.15,neon)
		else:
			var n := maxi(3,int((w-8)/4))
			for i in n:
				var t := (.47+.24*sin(i*.58+faz*.23)+.14*cos(i*1.67))
				var u := Vector2(5.+i*(w-10)/(n-1),h*.5)
				var v := Vector2(0,(h-8)*.5*t)
				draw_line(u-v,u+v,neon.darkened(.52),3.5)
				draw_line(u-v,u+v,neon,1.2,true)
			draw_line(Vector2(4,h-3),Vector2(w-4,h-3),neon,.65)
		draw_set_transform(Vector2.ZERO)

var panolar: Array[Dekor09] = []
var kirilabilir: Array[Dekor09] = []
var kirik_suslar := {}
var parcalanan: Array[Dekor09] = []
var dogal_suslar: Array[Sprite2D] = []
var once := -1
var fidan :=  []
var sandik_alt: TileMapLayer
var kaya_tonu: ShaderMaterial
var dekor:TileMapLayer
## v12.14: HD dekor (assets/hd/dekor). Karo adı -> [doku, dünya yüksekliği]. Üst karolar yalnız gizlenir.
const DEKOR_HD := {"lamba_alt":["lamba",34.],"tabela_alt":["tabela",27.],"cit":["cit",16.],
	"varil":["varil",19.],"cali_a":["cali",13.],"cali_b":["cali",12.],"cali_c":["cali",14.],"tas":["kaya",13.]}
## v12.27: elle çizilmiş bitkiler (araclar/grafik/hd_oto/bitki.py). Uzun ad önce gelir; yalnız bölümde geçenler yüklenir.
const BITKI_HD := ["kaktus_incir","kaktus","agav","cam","kuru_agac","mercan"]
var bitki_dokulari := []
const BUZ_KAYA_HD := [preload("res://assets/hd/dekor/buz_kaya_b.png"),preload("res://assets/hd/dekor/buz_kaya_a.png")]
const MAGARA_KAYA_HD := [preload("res://assets/hd/dekor/magara_kaya.png"),preload("res://assets/hd/dekor/magara_sirt.png")]
const DEKOR_GIZLE := ["lamba_ust","tabela_ust"]
const KURU := ["col","dusus","kalinti","magma","tren","kalp"]
var dekor_maske: ShaderMaterial
var maske: ShaderMaterial
var alan: Image
var lav: TileMapLayer
var lav_malzeme := ShaderMaterial.new()
var gorsel: ImageTexture


func kur(dunya) -> void:
	d = dunya
	name = "CevreHD"
	# Yanlış temadaki eski çam karoları gösterilmez.
	var kat := d.get_node_or_null("Dekor") as TileMapLayer
	if kat and d.tema not in BAHCE and d.tema != "buzul":
		for c in kat.get_used_cells():
			var td := kat.get_cell_tile_data(c)
			if td and td.get_custom_data("ad") in ["cam_alt","cam_ust"]:
				kat.erase_cell(c)
	d.add_child(self)
	d.move_child(self,d.aktorler.get_index())
	_baslat()
	_process(0.)


## Karo katmanının HD sayfası: assets/v554/zemin/x/tiles_y.png -> assets/hd/karo/v554_zemin_x_tiles_y.webp
var _sayfalar := {}      # Tiles, Arka, Lav ve Dekor aynı sayfayı paylaşır
func _karo_sayfa(k: TileMapLayer) -> Texture2D:
	var yol: String = (k.tile_set.get_source(k.tile_set.get_source_id(0)) as TileSetAtlasSource).texture.resource_path
	if not _sayfalar.has(yol):
		_sayfalar[yol] = CizHD.doku(load("res://assets/hd/karo/%s.webp" % yol.trim_prefix("res://assets/").get_basename().replace("/", "_")))
	return _sayfalar[yol]


## Sıvının (duvarın) ortalama rengi (derin karodan); satır satır ton atlaması olmasın.
static func _sivi_tonu(k: TileMapLayer, adlar: Array) -> Color:
	var kaynak := k.tile_set.get_source(k.tile_set.get_source_id(0)) as TileSetAtlasSource
	var im := kaynak.texture.get_image()
	if im.is_compressed():
		im.decompress()
	for ad in adlar:
		for i in kaynak.get_tiles_count():
			var c := kaynak.get_tile_id(i)
			if str(kaynak.get_tile_data(c, 0).get_custom_data("ad")) == ad:
				var p := im.get_region(Rect2i(c * 16 + Vector2i(0, 4), Vector2i(16, 12)))
				p.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
				return p.get_pixel(0, 0)
	return Color(0, 0, 0, 0)


## Tek parça büyük desenle örtülen duvar karoları (atlas konumu).
const DUZ_DUVAR := {
	"demir": [Vector2i(5, 2), Vector2i(6, 2), Vector2i(7, 2), Vector2i(8, 2), Vector2i(9, 2), Vector2i(10, 2),
		Vector2i(2, 7), Vector2i(3, 7), Vector2i(4, 7), Vector2i(5, 7), Vector2i(6, 7), Vector2i(7, 7), Vector2i(8, 7),
		Vector2i(9, 7), Vector2i(10, 7), Vector2i(11, 7), Vector2i(12, 7), Vector2i(13, 7), Vector2i(14, 7), Vector2i(15, 7),
		Vector2i(0, 8), Vector2i(1, 8), Vector2i(2, 8), Vector2i(3, 8), Vector2i(4, 8), Vector2i(5, 8), Vector2i(6, 8),
		Vector2i(7, 8), Vector2i(8, 8), Vector2i(9, 8)],
	"cekirdek": [Vector2i(5, 2)]}


func _duvar() -> void:
	var arka := d.get_node_or_null("Arka") as TileMapLayer
	if arka == null:
		return
	for y in d.gh:
		for x in KENAR:
			arka.set_cell(Vector2i(-1-x,y), arka.get_cell_source_id(Vector2i(0,y)), arka.get_cell_atlas_coords(Vector2i(0,y)))
	var buyuk: Array = DUZ_DUVAR.get(d.tema, [])
	# Yokuş karosunun üst yarısı artık saydam: arkasındaki duvar boş kalmasın.
	for c in d.tiles.get_used_cells():
		var v: TileData = d.tiles.get_cell_tile_data(c)
		if v and str(v.get_custom_data("ad")).begins_with("rampa") and arka.get_cell_source_id(c) == -1 and arka.get_cell_source_id(c + Vector2i.UP) != -1:
			arka.set_cell(c, arka.get_cell_source_id(c + Vector2i.UP), arka.get_cell_atlas_coords(c + Vector2i.UP))
	var im := Image.create(d.gw, d.gh, false, Image.FORMAT_R8)
	for c in arka.get_used_cells():
		if Rect2i(0, 0, d.gw, d.gh).has_point(c):
			var v: TileData = arka.get_cell_tile_data(c)
			var kapi := v != null and str(v.get_custom_data("ad")).begins_with("kapi")
			var ad := str(v.get_custom_data("ad")) if v else ""
			im.set_pixelv(c, Color(0.5, 0, 0) if arka.get_cell_atlas_coords(c) in buyuk or (ad == "duvar" and buyuk.is_empty()) else Color(0.65, 0, 0) if ad == "duvar_izgara" else Color(0.85, 0, 0) if kapi else Color.WHITE)
	var m := ShaderMaterial.new()
	m.shader = preload("res://oyun/dunya/duvar64.gdshader")
	m.set_shader_parameter("hucreler", ImageTexture.create_from_image(im))
	m.set_shader_parameter("karo", _karo_sayfa(arka))
	var ton := _sivi_tonu(arka, ["duvar"])      # ortak taş ve sac duvar gri çizilidir, temanın kendi duvar rengine boyanır
	m.set_shader_parameter("ton", ton)
	m.set_shader_parameter("ortak", 1.0 if buyuk.is_empty() else 0.0)
	m.set_shader_parameter("doku", CizHD.doku(load("res://assets/hd/karo/%s_duvar_doku.webp" % (d.tema if not buyuk.is_empty() else ("metal" if d.tema in SANAYI else "tas")))))
	m.set_shader_parameter("izgara", CizHD.doku(preload("res://assets/hd/karo/izgara.webp")))
	m.set_shader_parameter("kayma", arka.position)
	arka.material = m


func _baslat() -> void:
	_duvar()
	maske = ShaderMaterial.new()
	maske.shader = preload("res://oyun/dunya/maske64.gdshader")
	alan = Image.create(d.gw,d.gh,false,Image.FORMAT_R8)
	gorsel = ImageTexture.create_from_image(alan)
	maske.set_shader_parameter("yenilenen",gorsel)
	maske.set_shader_parameter("karo",_karo_sayfa(d.tiles))
	maske.set_shader_parameter("sivi_tonu",_sivi_tonu(d.tiles,["su_derin","su"]))
	d.tiles.material = maske
	palet = Perde3.TON.get(d.bolum_no,TON.get(d.tema,["151626","626579","ffba6e","546580"]))
	ot = d.tema in BAHCE
	lav = d.get_node_or_null("Lav") as TileMapLayer
	lav_malzeme.shader = preload("res://oyun/dunya/lav64.gdshader")
	if lav:
		lav_malzeme.set_shader_parameter("karo",_karo_sayfa(lav))
		lav_malzeme.set_shader_parameter("sivi_tonu",_sivi_tonu(lav,["lav"]))
		lav.material = lav_malzeme
	metal = d.tema in SANAYI
	zemin.shader = preload("res://oyun/dunya/zemin64.gdshader")
	yaprak.shader = preload("res://oyun/dunya/yaprak64.gdshader")
	bitki.shader = preload("res://oyun/dunya/bitki_hd.gdshader")
	for i in 4:
		zemin.set_shader_parameter(["golge","tas","isik","dolgu"][i],Color(palet[i]))
	for malzeme in [zemin,yaprak,bitki]:
		malzeme.set_shader_parameter("ortam_tonu",Color(palet[2]))
	zemin.set_shader_parameter("buz",d.tema=="buzul")
	zemin.set_shader_parameter("ot",ot)
	sandik_alt = d.get_node_or_null("SandikAlt") as TileMapLayer
	if sandik_alt:
		sandik_alt.hide()
	for ayak in d.fizik.sandiklar:
		var kasa := Sandik14.new()
		kasa.position = ayak - Vector2(16,32)
		kasa.buz = d.tema == "buzul"
		add_child(kasa)
	dekor = d.get_node_or_null("Dekor") as TileMapLayer
	if dekor:
		dekor_maske = ShaderMaterial.new()
		dekor_maske.shader = maske.shader
		dekor_maske.set_shader_parameter("karo",_karo_sayfa(dekor))
		var eski_agac := Image.create(d.gw,d.gh,false,Image.FORMAT_R8)
		for hucre in dekor.get_used_cells():
			var td := dekor.get_cell_tile_data(hucre)
			if not td or hucre.x<0 or hucre.y<0 or hucre.x>=d.gw or hucre.y>=d.gh:
				continue
			var tur := str(td.get_custom_data("ad"))
			# Sanayi karo setlerinde aynı adlar başka çizimlerdir (ör. "tas" vana); yalnız doğa temaları.
			if _dekor_var(tur) or (tur in DEKOR_GIZLE and _dekor_var(tur.replace("_ust","_alt"))):
				eski_agac.set_pixelv(hucre,Color.WHITE)
				if DEKOR_HD.has(tur):
					_dekor_koy(tur, Vector2(hucre)*16.+dekor.position+Vector2(8,16))
			if tur in ["cam_alt","cam_ust"]:
				eski_agac.set_pixelv(hucre,Color.WHITE)
				if tur=="cam_alt":
					fidan.append(Vector2(hucre)*16.+dekor.position+Vector2(8,16))
					bitki_dokulari.append(Dekor09.bitki("cam"))
		dekor_maske.set_shader_parameter("yenilenen",ImageTexture.create_from_image(eski_agac))
		dekor_maske.set_shader_parameter("kayma",dekor.position)
		dekor.material = dekor_maske
	var sus = d.get_node_or_null("Suslar")
	if sus:
		for s in sus.get_children():
			if not (s is Sprite2D and s.visible and s.region_enabled):
				continue
			var ad := String(s.name)
			bitki_dokulari.append(Dekor09.bitki(ad))
			var kaya := ad.begins_with("buz_kaya") or ad.begins_with("kaya")
			if kaya or ad.begins_with("cam_") or ad.begins_with("kuru_agac") or ad.begins_with("agav") or ad.begins_with("mercan_"):
				s.hide()
				dogal_suslar.append(s)
			elif ad.get_slice("_",0) in ["kaktus","depo","dikey","harf","blok","hayat","kucuk","isik","ekran"]:
				s.hide()
				var nesne := Dekor09.new()
				nesne.tur = ad
				nesne.boy = s.region_rect.size/Vector2(s.hframes,s.vframes)
				nesne.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				if ad.begins_with("kaktus"):
					nesne.modulate = Color.WHITE.lerp(Color(palet[2]),.2)
				nesne.position = s.position + nesne.boy*Vector2(.5,1.)
				add_child(nesne)
				kirilabilir.append(nesne)
				kirik_suslar[s] = nesne
				if s.hframes>1:
					panolar.append(nesne)


func _physics_process(_delta:float) -> void:
	if not visible or d==null or d.duraklatildi or d.donuk or d.tamam:
		return
	for i in range(parcalanan.size()-1,-1,-1):
		var parca := parcalanan[i]
		parca.yas = 36 if Erisim.sakin() else parca.yas+1
		parca.queue_redraw()
		if parca.yas>=36:
			parcalanan.remove_at(i)
	if kirilabilir.is_empty():
		return
	for m in d.aktorler.get_children():
		if not m is Mermi or not m.visible or m.is_queued_for_deletion():
			continue
		var son:Vector2 = m.position
		for i in range(kirilabilir.size()-1,-1,-1):
			var sus := kirilabilir[i]
			if absf(sus.position.x-son.x)>sus.boy.x*.5+24.:
				continue
			if sus.vur(son-m.hiz/60.,son):
				kirilabilir.remove_at(i)
				if sus.yas<36:
					parcalanan.append(sus)


func _process(_dt:float) -> void:
	for pano in panolar:
		if pano.kirik:
			continue
		var faz := 0 if Erisim.sakin() else floori(d.frame/3.)
		if faz != pano.faz and absf(pano.position.x-d.cam.x)<640.:
			pano.faz = faz
			pano.queue_redraw()
	var k := floori(d.cam.x/256.)
	if k!=once:
		for i in range(maxi(0,k-1),mini(k+4,ceili(d.gw/16.))):
			if not hazir.has(i):
				hazir[i] = true
				_bol(i)
		gorsel.update(alan)
		once = k
	var an:float = d.frame
	if not d.duraklatildi and not d.tamam and not d.donuk:
		an += Engine.get_physics_interpolation_fraction()
	var sakin := Erisim.sakin()
	_ortam_isigi(an,sakin)
	for m in [yaprak,bitki]:
		m.set_shader_parameter("esinti",0. if sakin else 1.)
		m.set_shader_parameter("an",an/60.)
	maske.set_shader_parameter("an",0. if sakin else an/60.)
	lav_malzeme.set_shader_parameter("an",0. if sakin else an/60.)


# Unshaded araziye en kuvvetli yakın parlamayı yansıt. Yeni ışık,
# ekran kopyası veya fizik nesnesi üretilmez.
func _ortam_isigi(an:float, sakin:bool) -> void:
	var alan_isik := Vector4.ZERO
	var renk := Vector3.ZERO
	var kisik := Erisim.isik_kisik()
	var kaynak := HDIsik.aktif
	if not sakin and not kisik and Ayar.etkin_kalite()>0 and is_instance_valid(kaynak) and kaynak.level == d:
		var yakin := Rect2(Kamera.kose(d.cam)-Vector2(64,64),Vector2(Ekran.en+128,368))
		for bilgi in kaynak._anlik:
			var l:PointLight2D = bilgi[0]
			if not l.enabled or not yakin.has_point(l.position):
				continue
			var guc := minf(.44,l.energy*.32)
			if guc <= alan_isik.w:
				continue
			alan_isik = Vector4(l.position.x,l.position.y,1./clampf(l.texture_scale*64.,28.,96.),guc)
			renk = Vector3(l.color.r,l.color.g,l.color.b)
	for malzeme in [zemin,yaprak,bitki]:
		malzeme.set_shader_parameter("hareket",0. if sakin or metal else an*.003)
		malzeme.set_shader_parameter("siddet",.45 if kisik else 1.)
		malzeme.set_shader_parameter("yansima",alan_isik)
		malzeme.set_shader_parameter("parilti",renk)


static func _r(k:int) -> float:
	var n := (k*1597334677) ^ (k<<13)
	return float(((n^(n>>13))*31337)&65535)/65535.


func _cim(a:Ag,p:Vector2,dy:float,k:int) -> void:
	var alt := Color("18352c")
	var ton := Color(palet[3])
	var u := Color(palet[2])
	for t in 21:
		var x := t*16./21.
		var r := _r(k+t*73)
		var h := (1.9+2.5*r)*(1.+.21*sin((p.x+x)*.48))
		var bas := p+Vector2(x,.8+x*dy)
		var sag := bas+Vector2(.84+r*.43,dy)
		var tepe := bas+Vector2(.3+(r-.47)*2.4,-h)
		a.uc(bas,sag,tepe,alt.lerp(ton,r*.65),ton.lerp(u,r*.83),h*.105)
		if t%4==0:
			a.uc(sag,sag+Vector2(1,0),tepe+Vector2(1.65,.55),ton.darkened(.44),ton.lerp(u,.36),h*.095)


func _kaya(p:Vector2,b:Vector2,buz:bool) -> void:
	if d.tema == "buzul" and buz:
		var secim := posmod(floori(p.x/128.),BUZ_KAYA_HD.size())
		_kaya_hd(BUZ_KAYA_HD[secim],p,b)
		return
	if d.tema == "magara":
		var secim := posmod(floori(p.x/128.),MAGARA_KAYA_HD.size())
		_kaya_hd(MAGARA_KAYA_HD[secim],p,b)
		return
	if not kaya_tonu:
		kaya_tonu = ShaderMaterial.new()
		kaya_tonu.shader = load("res://oyun/dunya/kaya_tonu.gdshader")
		kaya_tonu.set_shader_parameter("dip",Vector3(.05,.12,.23) if buz else Vector3(.09,.06,.16))
		kaya_tonu.set_shader_parameter("tepe",Vector3(.83,.96,1.) if buz else Vector3(.64,.53,.78))
	var yon := -1. if int(p.x)%2==0 else 1.
	for i in 3:
		var s := Sprite2D.new()
		s.texture = load("res://assets/hd/dekor/kaya.png" if i==0 else "res://assets/hd/dekor/tas.png")
		var boy: Vector2 = b * [Vector2(.94,.87), Vector2(.48,.26), Vector2(.36,.19)][i]
		s.position = p+Vector2(yon*b.x*[0.,-.27,.29][i],-boy.y*.5+2.)
		s.scale = boy/s.texture.get_size()
		s.flip_h = (yon<0.) != (i==1)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.material = kaya_tonu
		add_child(s)
		move_child(s,0 if i==0 else 1)


func _kaya_hd(doku:Texture2D,p:Vector2,b:Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = doku
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position = p+Vector2(0.,-b.y*.5+2.)
	s.scale = b/doku.get_size()
	s.flip_h = posmod(floori(p.x/192.),2)==1
	add_child(s)
	move_child(s,0)


func _bitki(ad:String,p:Vector2,b:Vector2) -> void:
	var t := Dekor09.bitki(ad)
	var s := Sprite2D.new()
	s.texture = t
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.material = bitki
	var olcek := b.y/t.get_height()
	# Dar yer için çizilmiş çam en çok dörtte bir incelir.
	s.scale = Vector2(clampf(b.x/t.get_width(),olcek*.75,olcek*1.1),olcek)
	s.position = p+Vector2(0,2.-b.y*.5)
	s.flip_h = posmod(floori(p.x/48.),2)==1
	s.set_instance_shader_parameter("boy",b.y*(.012 if ad.begins_with("cam") else .006)/s.scale.x)
	s.set_instance_shader_parameter("kar",1. if ad.begins_with("cam") and (d.tema=="buzul" or ad.begins_with("cam_karli")) else 0.)
	s.set_instance_shader_parameter("mor",1. if ad.begins_with("mercan_mor") else 0.)
	add_child(s)
	move_child(s,0)


const KENAR := 4            # karo: (Ekran.EN_COK - 426) / 2 birimi örter

func _bol(i:int) -> void:
	var on := Ag.new()
	var tas := Ag.new()
	var kiris := Kiris.new()
	var f = d.fizik
	for s in dogal_suslar:
		var b:Vector2 = s.region_rect.size
		var p:Vector2 = s.position+Vector2(b.x*.5,b.y-2)
		if clampi(floori(p.x/256.),0,ceili(d.gw/16.)-1)==i:
			var ad := String(s.name)
			if Dekor09.bitki(ad):
				_bitki(ad,p,b)
			else:
				_kaya(p,b,ad.begins_with("buz_kaya"))
	for p in fidan:
		if floori(p.x/256.)==i:
			_bitki("cam",p,Vector2(22,32))
	for x in range(i*16 if i else -KENAR,mini((i+1)*16,d.gw)):
		var c := maxi(x,0)      # geniş ekranda bölümün solundaki görünen pay ilk sütunun devamıdır
		var derin := 0.
		var derin_sag := 0.
		for y in d.gh:
			var k:int = f.kod(c,y)
			var v0:TileData = d.tiles.get_cell_tile_data(Vector2i(c,y))
			var ad0 := str(v0.get_custom_data("ad")) if v0 else ""
			if k==0 and ad0.begins_with("rampa"):
				# Eğimin üstündeki özgün kenar pikselleri; HD yüzeyi zemin64 çizer.
				alan.set_pixel(c,y,Color.WHITE)
				derin = 0.
				derin_sag = 0.
				continue
			if ad0 in ["sandik_us","sandik_ss","sandik_as","sandik_sa"]:
				alan.set_pixel(c,y,Color.WHITE)
				derin = 0.
				derin_sag = 0.
				continue
			if _dekor_var(ad0) or (ad0 in DEKOR_GIZLE and _dekor_var(ad0.replace("_ust","_alt"))):
				# v12.14: ana karodaki dekorlar HD çizimle değişir.
				alan.set_pixel(c,y,Color.WHITE)
				if x==c and DEKOR_HD.has(ad0):
					_dekor_koy(ad0,Vector2(x*16.+8.,y*16.+16.)+d.tiles.position)
				derin = 0.
				derin_sag = 0.
				continue
			if k not in [1,2,3,4,6,7,8,9,10,11] or f.titrek.has(Vector2i(c,y)):
				derin = 0.
				derin_sag = 0.
				continue
			var veri:TileData = d.tiles.get_cell_tile_data(Vector2i(c,y))
			if not veri:
				continue
			var ad:String = str(veri.get_custom_data("ad"))
			if ad in ["su","su_derin"]:
				alan.set_pixel(c,y,Color(.25 if ad=="su" else .4,0,0))
				derin = 0.
				derin_sag = 0.
				continue
			if k==4 or ad in ["lav","lav_ust"] or ad.begins_with("sandik") or ad.begins_with("bant"):
				derin = 0.
				derin_sag = 0.
				continue
			alan.set_pixel(c,y,Color.WHITE)
			if k==1:
				kiris.yer.append(Vector2(x*16.,y*16.+FizikKurucu.YUZEY))
			var celik:bool = metal or ad.begins_with("metal") or ad.begins_with("k2_") or ad.begins_with("k3_") or k==1
			var yy:float = y*16.+FizikKurucu.YUZEY
			var sol:float = y*16.+FizikKurucu.EGIM_SOL[k-6] if k>=6 else yy
			var sag:float = sol+(-8. if k<9 else 8.) if k>=6 else yy
			var dip:float = yy+16. if k!=1 else yy+4.75
			# Yokuşta üst üste iki karo aynı yüzeyi taşır: kabuk ikisinde de yüzeyden başlar.
			var ds := 0. if k>=6 else derin
			var dg := 0. if k>=6 else derin_sag
			var alt := maxf(maxf(sol,sag)+1.,dip)
			tas.dort(x*16.,sol,sag,alt,ds,dg,1. if celik else 0.)
			if derin==0. and ot and not celik and f.kod(c,y-1)!=4:
				_cim(on,Vector2(x*16.,sol),(sag-sol)/16.,x*271+y*5)
			derin = ds+alt-sol if k!=1 else 0.
			derin_sag = dg+alt-sag if k!=1 else 0.
	if kiris.yer:
		kiris.ahsap = d.tema in ["gunbatimi","orman"]
		kiris.ton = Color(palet[1])
		add_child(kiris)
	else:
		kiris.free()
	tas.goster(self,zemin)
	on.goster(self,yaprak)


# Sanayi karo setlerinde aynı adlar başka çizimdir (ör. "tas" vana). Kar ve mağara çalıları kendi renginde kalır.
func _dekor_var(tur:String) -> bool:
	if not DEKOR_HD.has(tur) or d.tema in SANAYI:
		return false
	return not (tur.begins_with("cali") and d.tema in ["buzul","magara"])


func _dekor_adi(tur:String) -> String:
	var ad:String = DEKOR_HD[tur][0]
	if ad=="varil" and d.tema=="buzul":
		return "varil_kar"
	elif ad=="cali" and d.tema in KURU:
		return "cali_kuru"
	return "tas" if ad=="kaya" and d.tema not in BAHCE else ad


func _dekor_koy(tur:String, ayak:Vector2) -> void:
	var ad := _dekor_adi(tur)
	var s := Sprite2D.new()
	s.texture = load("res://assets/hd/dekor/%s.png" % ad)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var olcek:float = DEKOR_HD[tur][1]/s.texture.get_height()
	if ad=="tas":
		olcek *= .7
	if ad=="cit":
		olcek = 17./s.texture.get_width()
	s.scale = Vector2.ONE*olcek
	s.centered = false
	s.offset = Vector2(-s.texture.get_width()*.5, -s.texture.get_height())
	s.position = ayak + Vector2(0, 1)
	# Aynı yerde birden çok karo olsa da tek nesne.
	s.flip_h = int(ayak.x/16.)%2==1 and ad in ["cali","cali_kuru","kaya","tas"]
	add_child(s)

## İnce geçidin altı: metalde kafes kiriş, ahşapta tahta başları.
class Kiris extends Node2D:
	var yer := PackedVector2Array()
	var ahsap := false
	var ton: Color

	func _draw() -> void:
		var koyu := Color(0.05,0.045,0.08)
		var ust := Color("8a5f3a") if ahsap else ton.lerp(Color("8a8fa6"),.45)
		var alt := ust.darkened(.62)
		for p in yer:
			if ahsap:
				CizHD.levha(self,Rect2(p.x-.1,p.y+4.2,16.2,1.6),alt,alt.darkened(.4),.1,koyu,0.)
				for x in [2.2,10.2]:
					CizHD.levha(self,Rect2(p.x+x,p.y+4.4,3.6,3.2),ust,alt,.8,koyu,.4)
					draw_arc(p+Vector2(x+1.8,6.0),.75,0.,TAU,14,Color(alt,.8),.3,true)
				continue
			for x in [0.,8.]:
				var a := p+Vector2(x,4.4)
				for uc in [[a,a+Vector2(4,4.6)],[a+Vector2(4,4.6),a+Vector2(8,0)]]:
					draw_line(uc[0],uc[1],koyu,1.7,true)
					draw_line(uc[0],uc[1],ust.darkened(.25),.9,true)
			CizHD.levha(self,Rect2(p.x-.1,p.y+8.2,16.2,1.9),ust,alt,.1,koyu,0.)
			draw_line(p+Vector2(-.1,10.1),p+Vector2(16.1,10.1),koyu,.5,true)
			for x in [4.,12.]:
				CizHD.pul(self,p+Vector2(x,9.1),.6,ust.lightened(.3))


# Görsel katman, 2x2 karonun çarpışma ve yerleşim verilerine dokunmaz.
class Sandik14 extends Node2D:
	var buz := false
	var doku: Texture2D = preload("res://assets/hd/dekor/sandik.png")

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		draw_texture_rect(doku, Rect2(0,0,32,32), false)
		if buz:
			draw_line(Vector2(3,2),Vector2(29,2),Color("dff8ff",.55),.7,true)
