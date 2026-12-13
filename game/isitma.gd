## v5.62: ISITMA. Oyunda ilk kez kullanılan şeyler (ses dosyası, mermi dokusu, namlu alevi / kovan
## düğümleri, ışık havuzu, dokunmatik düğme dokuları) o an yüklenince telefonda tek karelik takılma
## yapar (hızlı art arda atışta her yeni tür için). Burada bölüm başında bir kez, bölüm yüklenirken
## önceden yüklenir; oyun mantığı ve görüntü değişmez.
class_name Isitma
extends RefCounted

static var _yapildi := false

const SESLER := ["fire_0", "fire_1", "fire_2", "fire_3", "fire_4", "fire_5", "fire_6", "fire_7", "fire_8",
	"kovan", "hit", "hit_metal", "hit_organic", "enemy_down", "enemy_down_metal", "enemy_down_organic",
	"explosion", "big_explosion", "player_hurt", "land", "step", "dash", "weapon", "power_up"]


static func yap(d) -> void:
	var t := Time.get_ticks_usec()
	if not _yapildi:
		_yapildi = true
		Ses.onyukle(SESLER)
		for v in Silahlar.tum():
			Parlak.doku(v.parlak)
	# bölüm başına: namlu alevi + kovan düğümleri hazır olsun (ilk atışta yaratılmasın)
	if d != null and d.efektler != null:
		if d.efektler.get_node_or_null("NamluAlevi") == null:
			var n := NamluAlevi.new()
			n.name = "NamluAlevi"
			d.efektler.add_child(n)
		if d.efektler.get_node_or_null("Kovan") == null:
			var k := Kovan.new()
			k.name = "Kovan"
			k._dunya = d
			d.efektler.add_child(k)
	Olcum.bitir("isitma", t, 0.5)
