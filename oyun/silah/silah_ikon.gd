## v5.4: silahların resim simgeleri (harf yerine). HUD rozeti ve yerdeki
## silah modülü aynı simgeyi çizer. Her simge 9x9'luk bir desen.
class_name SilahIkon
extends RefCounted

## simge anahtarı -> 9 satırlık desen ("#" dolu, "+" parlak)
const DESEN := {
	"normal": [
		".........",
		".........",
		"...##....",
		"..####+..",
		".#######+",
		"..####+..",
		"...##....",
		".........",
		"........."],
	"hizli": [
		".........",
		"#...#....",
		".#...#...",
		"..#+..#+.",
		"...#+..#+",
		"..#+..#+.",
		".#...#...",
		"#...#....",
		"........."],
	"yayilim": [
		"......+#.",
		".....#...",
		"...+#..+#",
		"..#..##..",
		"####++###",
		"..#..##..",
		"...+#..+#",
		".....#...",
		"......+#."],
	"lazer": [
		".........",
		"..##.....",
		".#..#....",
		"#.++.####",
		"#.++.++++",
		"#.++.####",
		".#..#....",
		"..##.....",
		"........."],
	"alev": [
		"....+....",
		"...+#....",
		"...##+...",
		"..+###...",
		"..##+##..",
		".##+++##.",
		".#++#++#.",
		".##+++##.",
		"..#####.."],
	"gudumlu": [
		"......##.",
		".....#++#",
		"....#.#.#",
		"...#..#..",
		"..#......",
		".#.......",
		"#........",
		"#........",
		"........."],
	"roket": [
		".........",
		".........",
		"#..####..",
		"##+####+.",
		"######++#",
		"##+####+.",
		"#..####..",
		".........",
		"........."],
	"simsek": [
		".....+##.",
		"....+##..",
		"...+##...",
		"..+#####.",
		".....##..",
		"....##...",
		"...##....",
		"..#+.....",
		".#......."],
	"sekme": [
		".........",
		"......##.",
		".....#++#",
		"#....#++#",
		".#....##.",
		"..#..#...",
		"...##....",
		"#.#..#.#.",
		"........."],
	"hizli_ates": [
		"....#....",
		"...###...",
		"..#+#+#..",
		"....#....",
		"...###...",
		"..#+#+#..",
		"....#....",
		"....#....",
		"........."],
	"kalkan": [
		".#######.",
		"#+++++++#",
		"#+#####+#",
		"#+#####+#",
		".#+###+#.",
		".#+###+#.",
		"..#+#+#..",
		"...#+#...",
		"....#...."],
	"sahin": [
		"#...#...#",
		".#..#..#.",
		"..#+++#..",
		"..+###+..",
		"####+####",
		"..+###+..",
		"..#+++#..",
		".#..#..#.",
		"#...#...#"],
	"dron": [
		"#.......#",
		".#.....#.",
		"..#####..",
		".##+++##.",
		".#+###+#.",
		".##+++##.",
		"..#####..",
		"...#.#...",
		"........."],
}

## silah numarası (Silahlar) -> simge
const SILAH := ["normal", "hizli", "yayilim", "lazer", "alev", "gudumlu", "roket", "simsek", "sekme"]
## silah kutusu türü (attrs) -> [simge, renk]
const KUTU := {
	0: ["hizli", Color("ff9a3a")], 1: ["yayilim", Color("ff4a5a")], 2: ["lazer", Color("4ad8ff")],
	3: ["alev", Color("ffc030")], 4: ["hizli_ates", Color("ffe060")], 5: ["kalkan", Color("8ad0ff")],
	6: ["sahin", Color("ffffff")], 7: ["gudumlu", Color("6ae06a")], 8: ["roket", Color("c070ff")],
	9: ["dron", Color("8ae0ff")], 10: ["simsek", Color("8af0ff")], 11: ["sekme", Color("ffd860")],
}


## `ad` simgesini `p` (sol üst) noktasına, `olcek` piksel büyüklüğünde çizer.
static func ciz(ci: CanvasItem, ad: String, p: Vector2, renk: Color, olcek := 1.0, golge := true) -> void:
	if Ayar.evren == 64 and (ad in SILAH or ad in HD_BONUS):
		hd_ciz(ci,ad,Rect2(p,Vector2.ONE*9.0*olcek))
		return
	var d: Array = DESEN.get(ad, DESEN.normal)
	var parlak := renk.lightened(0.55)
	if golge:
		for y in d.size():
			var row: String = d[y]
			for x in row.length():
				if row[x] != ".":
					ci.draw_rect(Rect2(p + Vector2(x + 1, y + 1) * olcek, Vector2.ONE * olcek), Color(0, 0, 0, 0.55))
	for y in d.size():
		var row: String = d[y]
		for x in row.length():
			var ch := row[x]
			if ch == ".":
				continue
			ci.draw_rect(Rect2(p + Vector2(x, y) * olcek, Vector2.ONE * olcek), parlak if ch == "+" else renk)


## v5.42: kullanıcının silah resimleri (assets/v543/silah/<simge>.png, araclar/grafik/v543/ikon_anamenu.py).
## Yalnızca eşleşen silahların resmi var (normal, hizli, yayilim, lazer, alev, gudumlu, roket);
## diğerleri (simsek, sekme, özellikler) eski 9x9 desenle çizilir.
const RESIM_DIR := "res://assets/v543/silah/"
static var _resim := {}


static func resim_var(ad: String) -> bool:
	return resim(ad) != null


static func resim(ad: String) -> Texture2D:
	if not _resim.has(ad):
		var yol := RESIM_DIR + ad + ".png"
		_resim[ad] = load(yol) if ResourceLoader.exists(yol) else null
	return _resim[ad]

const HD_BONUS := ["kalkan", "dron", "sahin", "hizli_ates"]
static var _bonus_atlas := {}
static var _atlas_hd: Texture2D

static func hd_ciz(ci: CanvasItem, ad: String, alan: Rect2) -> void:
	if ad == "kalkan":
		SilahKapsul.parca(ci, alan, Rect2(275,275,200,200))
		return
	if ad in HD_BONUS:
		var yol := "res://assets/hd/mekanik.png" if ad == "dron" else "res://assets/hd/efekt06.png"
		if not _bonus_atlas.has(yol):
			_bonus_atlas[yol] = load(yol)
		var atlas: Texture2D = _bonus_atlas[yol]
		var kare := atlas.get_size() / 4.0
		# Dron, Şahin patlaması ve hızlı ateşin namlu parlaması.
		var hucre_no := 0 if ad == "dron" else (3 if ad == "sahin" else 10)
		var r := Rect2(Vector2(hucre_no % 4, hucre_no / 4) * kare, kare)
		ci.draw_texture_rect_region(atlas, alan, r.grow(-1.0))
		return
	var i := SILAH.find(ad)
	if i < 0:
		return
	if not _atlas_hd:
		_atlas_hd = load("res://assets/hd/efekt06_silah.png")
	var hucre := _atlas_hd.get_size()/3.0
	var kaynak := Rect2(Vector2(i%3,i/3)*hucre,hucre)
	kaynak.position.y += hucre.y*0.13
	kaynak.size.y *= 0.78
	kaynak = kaynak.grow(-1.0)
	var boy := kaynak.size * minf(alan.size.x/kaynak.size.x,alan.size.y/kaynak.size.y)
	ci.draw_texture_rect_region(_atlas_hd,Rect2(alan.get_center()-boy*0.5,boy),kaynak)
