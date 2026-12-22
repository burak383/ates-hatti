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
var palet: Array
var ot := false
var metal := false
# Tabelalar ve çöl bitkileri özgün dünya boyutlarında vektör olarak çizilir.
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
		var bitki := tur.begins_with("kaktus")
		var koyu := Color("233634") if bitki else Color("141827")
		var acik := Color("88ac65") if bitki else Color("748199")
		if bitki:
			_govde(Vector2.ZERO,Vector2(0,-8),11.)
			draw_line(Vector2(-5,-9),Vector2(5,-7),acik,2.)
		else:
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
		if yas < 10 and not Erisim.isik_kisik():
			var renk := Color("cbdf86") if bitki else Color("75e4ff")
			renk.a = .7*(1.-yas/10.)
			draw_arc(darbe,2.+yas*1.3,0.,TAU,16,renk,1.2,true)

	func _govde(kok:Vector2, uc:Vector2, cap:float) -> void:
		var yan := (uc-kok).normalized().orthogonal()
		for j in 9:
			var t := j/8.
			var q := yan*cap*t*.28
			var ton := Color("142232").lerp(Color("72a66b"),sqrt(t))
			draw_line(kok+q,uc+q,ton,cap*(1.-t*.88),true)
		for j in range(-2,3):
			var q := yan*j*cap*.16
			draw_line(kok+q,uc+q,Color("243e38"),.52,true)
			for i in int(kok.distance_to(uc)/5.):
				var m := (kok+q).move_toward(uc+q,2.+5.*i+absf(j)*.5)
				draw_line(m,m+Vector2(.65,-1.25),Color("ccbc7d"),.47,true)

	func _kaktus() -> void:
		var h := boy.y
		if tur.begins_with("kaktus_incir"):
			for i in 5:
				var dir := Vector2.UP.rotated((i-2)*.39)
				var taban := Vector2(0,-3)
				for j in (3 if i==2 else 2):
					var merkez := taban+dir*10.
					draw_set_transform(merkez,dir.angle()+PI*.5,Vector2(.68,1.))
					draw_circle(Vector2.ZERO,11.,Color("152a32"))
					draw_circle(Vector2(-.7,-.5),9.8,Color("477b58"))
					draw_arc(Vector2.ZERO,9.4,PI,PI*1.7,14,Color("b4be68"),1.,true)
					for k in 12:
						draw_circle(Vector2.from_angle(k*2.4)*sqrt(float(k))*2.3,.58,Color("d3cb80"))
					draw_set_transform(Vector2.ZERO)
					taban += dir*17.4
				draw_circle(taban+dir*4.,2.3,Color("be4157"))
				draw_circle(taban+dir*5.,1.,Color("ff985d"))
			return
		for j in [-1,1]:
			var v := Vector2(0,-h*(.3 if j<0 else .48))
			var c := v+Vector2(j*boy.x*.36,-5)
			_govde(v,c,8.)
			_govde(c,c-Vector2(0,h*.29),8.)
		_govde(Vector2.ZERO,Vector2(0,7.-h),13.)
		for j in 5:
			draw_circle(Vector2(3.-j*1.6,4.+absf(j-2)-h),1.8,Color("cc5266"))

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
var eski_suslar := []
var once := -1
var fidan :=  []
var sandik_alt: TileMapLayer
var alt_gorunur := false
var kaya_tonu: ShaderMaterial
var dekor:TileMapLayer
## v12.14: HD dekor (assets/hd/dekor). Karo adı -> [doku, dünya yüksekliği]. Üst karolar yalnız gizlenir.
const DEKOR_HD := {"lamba_alt":["lamba",34.],"tabela_alt":["tabela",27.],"cit":["cit",16.],
	"varil":["varil",19.],"cali_a":["cali",13.],"cali_b":["cali",12.],"cali_c":["cali",14.],"tas":["kaya",13.]}
const BUZ_KAYA_HD := [preload("res://assets/hd/dekor/buz_kaya_b.png"),preload("res://assets/hd/dekor/buz_kaya_a.png")]
const MAGARA_KAYA_HD := [preload("res://assets/hd/dekor/magara_kaya.png"),preload("res://assets/hd/dekor/magara_sirt.png")]
const DEKOR_GIZLE := ["lamba_ust","tabela_ust"]
const KURU := ["col","dusus","kalinti","magma","tren","kalp"]
var onceki_dekor: Material
var dekor_maske: ShaderMaterial
var eski: Material
var maske: ShaderMaterial
var alan: Image
var lav: TileMapLayer
var lav_malzeme := ShaderMaterial.new()
var gorsel: ImageTexture


func kur(dunya) -> void:
	d = dunya
	name = "CevreHD"
	# Yanlış temadaki eski çam karolarını retro geçişlerinde de gösterme.
	var kat := d.get_node_or_null("Dekor") as TileMapLayer
	if kat and d.tema not in BAHCE and d.tema != "buzul":
		for c in kat.get_used_cells():
			var td := kat.get_cell_tile_data(c)
			if td and td.get_custom_data("ad") in ["cam_alt","cam_ust"]:
				kat.erase_cell(c)
	d.add_child(self)
	d.move_child(self,d.aktorler.get_index())
	visible = false
	_process(0.)


## Karo katmanının HD sayfası: assets/v554/zemin/x/tiles_y.png -> assets/hd/karo/v554_zemin_x_tiles_y.webp
var _sayfalar := {}      # Tiles, Arka, Lav ve Dekor aynı sayfayı paylaşır
func _karo_sayfa(k: TileMapLayer) -> Texture2D:
	var yol: String = (k.tile_set.get_source(k.tile_set.get_source_id(0)) as TileSetAtlasSource).texture.resource_path
	if not _sayfalar.has(yol):
		_sayfalar[yol] = CizHD.doku(load("res://assets/hd/karo/%s.webp" % yol.trim_prefix("res://assets/").get_basename().replace("/", "_")))
	return _sayfalar[yol]


## Sıvının ortalama rengi (derin karodan); satır satır ton atlaması olmasın.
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


func _duvar() -> void:
	var arka := d.get_node_or_null("Arka") as TileMapLayer
	if arka == null:
		return
	var buyuk: Array = ArkaDoku.DUZ.get(d.tema, [])
	if ArkaDoku.OZEL_KORU.get(d.tema, true) == false:
		buyuk = buyuk + ArkaDoku.OZEL[d.tema]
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
			im.set_pixelv(c, Color(0.5, 0, 0) if arka.get_cell_atlas_coords(c) in buyuk else (Color(0.85, 0, 0) if kapi else Color.WHITE))
	var m := ShaderMaterial.new()
	m.shader = preload("res://oyun/dunya/duvar64.gdshader")
	m.set_shader_parameter("hucreler", ImageTexture.create_from_image(im))
	m.set_shader_parameter("karo", _karo_sayfa(arka))
	if not buyuk.is_empty():
		m.set_shader_parameter("doku", ImageTexture.create_from_image(load("res://assets/hd/karo/%s_duvar_doku.webp" % d.tema)))
	m.set_shader_parameter("kayma", arka.position)
	arka.material = m


func _baslat() -> void:
	_duvar()
	eski = d.tiles.material
	maske = ShaderMaterial.new()
	maske.shader = preload("res://oyun/dunya/maske64.gdshader")
	alan = Image.create(d.gw,d.gh,false,Image.FORMAT_R8)
	gorsel = ImageTexture.create_from_image(alan)
	maske.set_shader_parameter("yenilenen",gorsel)
	maske.set_shader_parameter("karo",_karo_sayfa(d.tiles))
	maske.set_shader_parameter("sivi_tonu",_sivi_tonu(d.tiles,["su_derin","su"]))
	palet = TON.get(d.tema,["151626","626579","ffba6e","546580"])
	ot = d.tema in BAHCE
	lav = d.get_node_or_null("Lav") as TileMapLayer
	lav_malzeme.shader = preload("res://oyun/dunya/lav64.gdshader")
	if lav:
		lav_malzeme.set_shader_parameter("karo",_karo_sayfa(lav))
		lav_malzeme.set_shader_parameter("sivi_tonu",_sivi_tonu(lav,["lav"]))
	metal = d.tema in SANAYI
	zemin.shader = preload("res://oyun/dunya/zemin64.gdshader")
	yaprak.shader = preload("res://oyun/dunya/yaprak64.gdshader")
	for i in 4:
		zemin.set_shader_parameter(["golge","tas","isik","dolgu"][i],Color(palet[i]))
	for malzeme in [zemin,yaprak]:
		malzeme.set_shader_parameter("ortam_tonu",Color(palet[2]))
	zemin.set_shader_parameter("buz",d.tema=="buzul")
	zemin.set_shader_parameter("ot",ot)
	sandik_alt = d.get_node_or_null("SandikAlt") as TileMapLayer
	if sandik_alt:
		alt_gorunur = sandik_alt.visible
	for ayak in d.fizik.sandiklar:
		var kasa := Sandik14.new()
		kasa.position = ayak - Vector2(16,32)
		kasa.buz = d.tema == "buzul"
		add_child(kasa)
	dekor = d.get_node_or_null("Dekor") as TileMapLayer
	if dekor:
		onceki_dekor = dekor.material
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
		dekor_maske.set_shader_parameter("yenilenen",ImageTexture.create_from_image(eski_agac))
		dekor_maske.set_shader_parameter("kayma",dekor.position)
	var sus = d.get_node_or_null("Suslar")
	if sus:
		for s in sus.get_children():
			if not (s is Sprite2D and s.visible and s.region_enabled):
				continue
			var ad := String(s.name)
			var kaya := ad.begins_with("buz_kaya") or ad.begins_with("kaya")
			if kaya or ad.begins_with("cam_") or ad.begins_with("kuru_agac") or ad.begins_with("agav") or ad.begins_with("mercan_"):
				eski_suslar.append(s)
				dogal_suslar.append(s)
			elif ad.get_slice("_",0) in ["kaktus","depo","dikey","harf","blok","hayat","kucuk","isik","ekran"]:
				eski_suslar.append(s)
				var nesne := Dekor09.new()
				nesne.tur = ad
				nesne.boy = s.region_rect.size/Vector2(s.hframes,s.vframes)
				nesne.position = s.position + nesne.boy*Vector2(.5,1.)
				add_child(nesne)
				kirilabilir.append(nesne)
				kirik_suslar[s] = nesne
				if s.hframes>1:
					panolar.append(nesne)


func _physics_process(_delta:float) -> void:
	if not visible or Ayar.evren!=64 or d==null or d.duraklatildi or d.donuk or d.tamam:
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
	var etkin := Ayar.evren==64
	if visible!=etkin:
		if etkin and zemin.shader==null:
			_baslat()
		for s in eski_suslar:
			if is_instance_valid(s):
				s.visible = not etkin and not (kirik_suslar.has(s) and kirik_suslar[s].kirik)
		if sandik_alt:
			sandik_alt.visible = alt_gorunur and not etkin
		d.tiles.material = maske if etkin else eski
		if lav:
			lav.material = lav_malzeme if etkin else null
		if dekor and dekor_maske:
			dekor.material = dekor_maske if etkin else onceki_dekor
		visible = etkin
		once = -1
	if not etkin:
		return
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
	yaprak.set_shader_parameter("esinti",0. if sakin else 1.)
	_ortam_isigi(an,sakin)
	yaprak.set_shader_parameter("an",an/60.)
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
		var yakin := Rect2(d.cam-Vector2(64,64),Level.VIEW+Vector2(128,128))
		for bilgi in kaynak._anlik:
			var l:PointLight2D = bilgi[0]
			if not l.enabled or not yakin.has_point(l.position):
				continue
			var guc := minf(.44,l.energy*.32)
			if guc <= alan_isik.w:
				continue
			alan_isik = Vector4(l.position.x,l.position.y,1./clampf(l.texture_scale*64.,28.,96.),guc)
			renk = Vector3(l.color.r,l.color.g,l.color.b)
	for malzeme in [zemin,yaprak]:
		malzeme.set_shader_parameter("hareket",0. if sakin or metal else an*.003)
		malzeme.set_shader_parameter("siddet",.45 if kisik else 1.)
		malzeme.set_shader_parameter("yansima",alan_isik)
		malzeme.set_shader_parameter("parilti",renk)


static func _r(k:int) -> float:
	var n := (k*1597334677) ^ (k<<13)
	return float(((n^(n>>13))*31337)&65535)/65535.


func _cam(a:Ag,p:Vector2,b:Vector2,k:int,kar:bool) -> void:
	var koyu := Color("102437")
	var orta := Color("1a4d47") if not kar else Color("2c5063")
	var uc := Color("73aa69") if not kar else Color("def4fc")
	var h := b.y
	var w := b.x*.48
	var g := minf(1.,h/106.)
	a.uc(p-Vector2(4*g,0),p+Vector2(4*g,0),p-Vector2(0,h),Color("2a1824"),Color("634938"),.72)
	a.uc(p+Vector2(.6*g,0),p+Vector2(2.9*g,0),p-Vector2(0,h*.81),Color("805c45"),Color("2b1a30"),.61)
	for kat in 10:
		var f := kat*.1
		var u := p-Vector2(0,h*(.31+.074*kat))
		var gen := w*(1.-f*.88)*(.85+.18*_r(k+kat*3))
		var es := .17+.56*f
		for taraf in [-1,1]:
			var renk := orta.lerp(uc,(.16 if taraf>0 else .02)+.13*f)
			var dal := Vector2(gen*taraf,h*(.176-f*.095))
			var son := u+dal
			a.uc(u+Vector2(0,dal.y),son,u,koyu,renk,es,es)
			for i in range(14,-1,-1):
				var r := _r(k+kat*133+i*3+taraf)
				var t := i/15.
				var q := u+dal*t
				var doku := (.65+r*.55)*(1.-t*.37)
				var filiz := Vector2(taraf*(.12+r*.16)*gen,h*(.05+.13*r))*doku
				var ton := renk.lerp(uc,.16+r*.32)
				var dip := q+filiz
				a.uc(q+Vector2(-taraf*gen*.14,filiz.y*.63),dip,q,orta.darkened(.38),ton,es,es)
				for j in (6 if h>40 else 2):
					var v := _r(k+i*87+j*43+kat*29)
					var s := q.lerp(dip,j/7.)
					var yon := Vector2(taraf*(v+.3),.14+v*.86)
					var uzun := h*.051*doku*(1.2-j*.06)
					a.uc(s,s+Vector2(-taraf*1.4*g,2*g),s+uzun*yon,ton.darkened(.45),ton.lerp(uc,v*.25),es,es)
					a.uc(s,s+Vector2(taraf*1.2*g,1.4*g),s+uzun*Vector2(-yon.x*.8,1.08),koyu,renk,es,es)
				a.uc(q,q+Vector2(taraf*1.,.74),dip,ton,uc.lerp(ton,r),es,es)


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
		var shader := Shader.new()
		shader.code = """
shader_type canvas_item;
uniform vec3 dip;
uniform vec3 tepe;
void fragment(){
	float l = dot(COLOR.rgb,vec3(.28,.57,.15));
	float maske = smoothstep(.03,.95,l);
	vec3 c = mix(dip,tepe,maske);
	c += tepe * smoothstep(.64,.96,l) * (1.-UV.y)*.36;
	COLOR.rgb = c*(1.-.36*smoothstep(.58,1.,UV.y));
}
"""
		kaya_tonu.shader = shader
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


func _bitki(a:Ag,p:Vector2,b:Vector2,agav:bool) -> void:
	var dip := Color("162336") if agav else Color("201829")
	var uc := Color("8fb884") if agav else Color("946051")
	if not agav:
		a.uc(p-Vector2(4,0),p+Vector2(5,0),p-Vector2(0,b.y),dip,uc)
	for j in 17:
		var t := j/16.
		var r := _r(int(p.x)*87+j)
		var kok := p if agav else p-Vector2(0,b.y*(.27+.48*r))
		var yon := Vector2(b.x*(t-.5),-b.y*(.22+sin(t*PI)*.74))
		if not agav:
			yon.y *= .24
		var orta := kok+yon*.56
		var k := yon.orthogonal().normalized()*(b.x*.047 if agav else 1.25)
		var renk := dip.lerp(uc,.38+.45*r)
		a.uc(kok,orta+k,kok+yon,dip,renk)
		a.uc(kok,orta-k,kok+yon,renk,uc)
		if not agav:
			a.uc(orta,orta+k,orta+Vector2(yon.x*.23,-b.y*.18),dip,uc)


func _mercan(a:Ag,p:Vector2,b:Vector2,kirmizi:bool) -> void:
	var kok := Color("291d43")
	var renk := Color("dd535a") if kirmizi else Color("a350c4")
	var isik := Color("ffa775") if kirmizi else Color("eb94fd")
	for j in 9:
		var r := _r(int(p.x)+j*51)
		var yon := Vector2.UP.rotated((j-4)*.245)
		var tepe := p+yon*b*(.48+r*.45)
		var yan := yon.orthogonal()
		a.uc(p-yan*3.,p+yan*3.,tepe,kok,renk,.55)
		for i in range(2,8):
			var t := i/8.
			var q := p.lerp(tepe,t)
			var uc := q+(yon+yan*(1 if i%2 else -1))*b.y*.104
			a.uc(q-yan*1.6,q+yan*1.6,uc,renk.darkened(.25),isik,.55*t,.55*t)
			a.uc(uc-Vector2(.8,0),uc+Vector2(.8,0),uc+yon*2.,renk,isik,.55*t,.55*t)


func _bol(i:int) -> void:
	var arka := Ag.new()
	var on := Ag.new()
	var tas := Ag.new()
	var f = d.fizik
	for s in dogal_suslar:
		var b:Vector2 = s.region_rect.size
		var p:Vector2 = s.position+Vector2(b.x*.5,b.y-2)
		if clampi(floori(p.x/256.),0,ceili(d.gw/16.)-1)==i:
			var ad := String(s.name)
			if ad.begins_with("cam_"):
				_cam(arka,p,b,int(p.x),d.tema=="buzul" or ad.begins_with("cam_karli"))
			elif ad.begins_with("kuru_agac") or ad.begins_with("agav"):
				_bitki(arka,p,b,ad.begins_with("agav"))
			elif ad.begins_with("mercan_"):
				_mercan(arka,p,b,ad.begins_with("mercan_kirmizi"))
			else:
				_kaya(p,b,ad.begins_with("buz_kaya"))
	for p in fidan:
		if floori(p.x/256.)==i:
			_cam(arka,p,Vector2(17,32),int(p.x),d.tema=="buzul")
	for x in range(i*16,mini((i+1)*16,d.gw)):
		var derin := 0.
		var derin_sag := 0.
		for y in d.gh:
			var k:int = f.kod(x,y)
			var v0:TileData = d.tiles.get_cell_tile_data(Vector2i(x,y))
			var ad0 := str(v0.get_custom_data("ad")) if v0 else ""
			if k==0 and ad0.begins_with("rampa"):
				# Eğimin üstündeki özgün kenar pikselleri; HD yüzeyi zemin64 çizer.
				alan.set_pixel(x,y,Color.WHITE)
				derin = 0.
				derin_sag = 0.
				continue
			if ad0 in ["sandik_us","sandik_ss","sandik_as","sandik_sa"]:
				alan.set_pixel(x,y,Color.WHITE)
				derin = 0.
				derin_sag = 0.
				continue
			if _dekor_var(ad0) or (ad0 in DEKOR_GIZLE and _dekor_var(ad0.replace("_ust","_alt"))):
				# v12.14: ana karodaki dekorlar HD çizimle değişir.
				alan.set_pixel(x,y,Color.WHITE)
				if DEKOR_HD.has(ad0):
					_dekor_koy(ad0,Vector2(x*16.+8.,y*16.+16.)+d.tiles.position)
				derin = 0.
				derin_sag = 0.
				continue
			if k not in [1,2,3,4,6,7,8,9,10,11] or f.titrek.has(Vector2i(x,y)):
				derin = 0.
				derin_sag = 0.
				continue
			var veri:TileData = d.tiles.get_cell_tile_data(Vector2i(x,y))
			if not veri:
				continue
			var ad:String = str(veri.get_custom_data("ad"))
			if ad in ["su","su_derin"]:
				alan.set_pixel(x,y,Color(.25 if ad=="su" else .4,0,0))
				derin = 0.
				derin_sag = 0.
				continue
			if k==4 or ad in ["lav","lav_ust"] or ad.begins_with("sandik") or ad.begins_with("bant"):
				derin = 0.
				derin_sag = 0.
				continue
			if k!=1:
				alan.set_pixel(x,y,Color.WHITE)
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
			if derin==0. and ot and not celik and f.kod(x,y-1)!=4:
				_cim(on,Vector2(x*16.,sol),(sag-sol)/16.,x*271+y*5)
			derin = ds+alt-sol if k!=1 else 0.
			derin_sag = dg+alt-sag if k!=1 else 0.
	arka.goster(self,yaprak)
	tas.goster(self,zemin)
	on.goster(self,yaprak)


# Sanayi karo setlerinde aynı adlar başka çizimdir (ör. "tas" vana). Kar ve mağara çalıları kendi renginde kalır.
func _dekor_var(tur:String) -> bool:
	if not DEKOR_HD.has(tur) or d.tema in SANAYI:
		return false
	return not (tur.begins_with("cali") and d.tema in ["buzul","magara"])


func _dekor_koy(tur:String, ayak:Vector2) -> void:
	var ad:String = DEKOR_HD[tur][0]
	if ad=="varil" and d.tema=="buzul":
		ad = "varil_kar"
	elif ad=="cali" and d.tema in KURU:
		ad = "cali_kuru"
	elif ad=="kaya" and d.tema not in BAHCE:
		ad = "tas"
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
