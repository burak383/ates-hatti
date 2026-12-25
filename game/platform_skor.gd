## 12.47: Game Center (iOS) ve Play Games (Android) köprüsü. Eklenti pakette yoksa sessizce boş durur.
## Hangi eklenti, hangi kimlikler ve mağaza ayarları: docs/PLATFORM_SKOR.md
class_name PlatformSkor

const TABLO := "gunun_kosusu"
const IOS_ON_EK := "ates_hatti."                 # App Store Connect kimliği: ates_hatti.<başarım>
## Google Play'in verdiği kimlikler (Play Console > Play Games Services). Boş olan gönderilmez.
const ANDROID := {}                              # "ilk_kan": "CgkI…", "gunun_kosusu": "CgkI…"
static var _e: Object = null
static var _giris := false


## Oyuncu girişi ilk gönderimde istenir; bir dakika içinde giriş yapılmazsa gönderilmez.
static func _hazir() -> bool:
	if _e == null:
		if Engine.has_singleton("GameCenter"):
			_e = Engine.get_singleton("GameCenter")
			_e.call("authenticate")
		elif not ANDROID.is_empty() and Engine.has_singleton("GodotPlayGameServices"):
			_e = Engine.get_singleton("GodotPlayGameServices")
			_e.connect("userAuthenticated", func(v): _giris = bool(v))
			_e.call("initialize")
			_e.call("isAuthenticated")
		else:
			return false
	for i in 30:
		if _giris or OS.get_name() == "iOS" and _e.call("is_authenticated"):
			return true
		await Engine.get_main_loop().create_timer(2.0).timeout
	return false


static func basarim(id: String) -> void:
	if not await _hazir():
		return
	if OS.get_name() == "iOS":
		_e.call("award_achievement", {"name": IOS_ON_EK + id, "progress": 100.0, "show_completion_banner": false})
	elif ANDROID.get(id, "") != "":
		_e.call("unlockAchievement", ANDROID.get(id))


static func puan(n: int) -> void:
	if not await _hazir():
		return
	if OS.get_name() == "iOS":
		_e.call("post_score", {"score": n, "category": IOS_ON_EK + TABLO})
	elif ANDROID.get(TABLO, "") != "":
		_e.call("submitScore", ANDROID.get(TABLO), n)
