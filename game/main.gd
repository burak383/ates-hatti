## Boot and game flow: title screen -> levels in order -> ending.
##
## Levels are res://levels/bolum1.tscn, bolum2.tscn, ... A text level
## (bolumN.txt, see levels/OKU_BENI.txt) placed in a "bolumler" folder next
## to the game is built at start-up and replaces / adds level N, so new
## levels can be made with nothing but a text editor.
##
## Options (after "--"): --bolum N (start at level N), --god, --sessiz,
## --windowed, --bolum-yap (rebuild levels/*.tscn from the .txt files and quit)
## Test options: --input FILE (lines "FRAME A+RIGHT", "-" releases),
## --frames N (quit), --shots DIR --shot-every N, --trace FILE, --x PX
## (start further in) with --y ROW (standing on that row),
## --ekran bitti|son (show the game-over / ending screen), --konum X,Y[,CAMX]
## (the player starts at that world point).
## Test bot (v1.9.3): --test-botu plays all the levels by itself and writes a
## report of the bugs it finds (game/bot/). Options: --bolumler 1,3 (only
## these), --hiz N (N times faster), --gercek (lives count; default: the bot
## cannot run out of lives), --rapor DIR, --bot-sure MINUTES (per level),
## --acma (do not open the report at the end).
## v5.21-v5.30 test seçenekleri: --arcade (ARCADE modu), --meydan ID (bir
## MEYDAN OKUMA görevi), --gizli-son (gizli sonu göster), --yedek HARF (yedek
## silah), --dron 0|1|2 (dron cinsi), --olcum DOSYA (kare süreleri),
## --dusman-denet DOSYA (düşman denetim raporu).
## v5.43: --dusme-test (düşen eşya ihtimalleri çok yüksek; ekran görüntüsü için).
## v5.33: --gecis N (N. bölümden N+1'e geçiş sinematiğini sahte karne ile oynatır;
## --iki-oyuncu ile 2 oyunculu, N=0: son bölüm), --eski-gecis (karne + harita ekranları).
## v5.20: sahneler arası geçişler Perde ile kararıp açılır (_karart).
## Oyun modları (oyun_modu): "hikaye" (bölüm bölüm, karne), "arcade" (21
## bölüm arka arkaya, puan çarpanı, devam yok), "meydan" (tek görev), "kosu" (RASTGELE KOŞU, oyun/kosu/kosu.gd).
extends Node

const ACTIONS := {
	"right": Girdi.SAG, "left": Girdi.SOL, "down": Girdi.ASAGI, "up": Girdi.YUKARI,
	"start": Girdi.START, "select": Girdi.SELECT, "fire": Girdi.ATES, "jump": Girdi.ZIPLA,
	"dash": Girdi.ATIL, "turbo": Girdi.TURBO | Girdi.ATES,
}
const Sefer := preload("res://oyun/dunya/sefer.gd")
const YanHat := preload("res://oyun/dunya/yan_hat.gd")
const BuilderScript := preload("res://addons/bolum_araci/bolum_yapici.gd")
const SURUM := "v13.9"
# v5.33: bölüm geçişi tek sinematik sahne (GecisSinematik); true: eski karne + harita ekranları
const ESKI_GECIS := false
var yerel
var gun_kosu: GununKosusu      # 12.43: günün koşusu sürerken
var ilk_baslik := true        # v3.6: the START page only on the first title screen
const W := Level.VIEW.x
const ORTA := Level.VIEW.x / 2

var levels: Array = []          # [{"n": 1, "scene": PackedScene or "txt": path}]
var level_i := 0
var carry := {}
var resume := {}               # last checkpoint: {"level": index, "x": flag x}
var continues := 3
# v5.21: "hikaye", "arcade" ya da "meydan" (başlık menüsünden seçilir)
var oyun_modu := "hikaye"
var kosu: Kosu               # RASTGELE KOŞU sürüyorsa
var seri_kare := 0
var meydan_g := { }          # meydan okumada seçili görev (Meydan.LISTE girdisi)
var duzen: DuzenOturum       # 12.52: bölüm düzenleyici (oyun/duzen)
var _mod_yazi: Yazi          # ekranın altındaki mod yazısı (arcade çarpanı / görev süresi)
var devam_kullanildi := false   # v5.5: "TEK SOLUKTA" başarımı için
var bildirim: BasarimBildirimi
var screen: Node = null         # title / game over / ending screen
var args := {}
var script_steps: Array = []
var script_next := 0
var script_held := 0
var prev_input := 0
var frames_limit := -1
var shot_dir := ""
var shot_every := 0
var _son_shot := -99999      # son ekran görüntüsünün karesi (--shot-every için)
var frame := 0
var trace_file: FileAccess
var pilot: PatronPilotu
var hit_log: FileAccess
var donma_log: FileAccess    # v5.35: --donma-log
var bot                       # --test-botu (oyun/bot/bot.gd)
var bot2                      # v3.6 co-op: the second player's bot (--iki-oyuncu)
var denetci                   # Denetci5 (test botu raporu)
var bot_bolumler: Array = []   # level numbers the bot plays, in order
var bot_gercek := false
var _gecis_oynandi := false    # v5.33: sinematik oynandı; sonraki bölümün harita ekranı atlanır
var _bolum_basarim: Array = []  # v5.33: bu bölümde açılan başarımlar (sinematiğin rozetleri)


func _ready() -> void:
	# v5.20: bütün geçişlerde kullanılan siyah perde (en üst katman).
	perde = Perde.new()
	add_child(perde)
	args = _parse_args()
	# v5.5: açılan başarımlar sağ üstte görünür
	bildirim = BasarimBildirimi.new()
	add_child(bildirim)
	Skor.basarim_acildi.connect(bildirim.ekle)
	Skor.basarim_acildi.connect(func(t: Dictionary) -> void: _bolum_basarim.append(t))
	if not OS.has_feature("editor") and not OS.has_feature("mobile") and not args.has("windowed") and not args.has("input") and Ayar.tam_ekran:
		get_window().mode = Window.MODE_FULLSCREEN
	if args.has("bolum-yap"):
		print(BuilderScript.build_all())
		get_tree().quit()
		return
	# 4.8: Betikler sırayla, sesler arka planda yüklenir.
	add_child(OnYukleyici.new())
	# v5.19: fizik ara değerlemesi açıksa sonradan eklenen her düğümün ara
	# değerlemesi sıfırlanır; yeni düğüm (0,0)'dan kayarak gelmesin.
	if ProjectSettings.get_setting("physics/common/physics_interpolation", false):
		get_tree().node_added.connect(_ara_deger_sifirla_sonra)
	_find_levels()
	if args.has("kosu-dogrula"):
		GununKosusu.dogrula(self, str(args["kosu-dogrula"]))
		return
	continues = int(Ayar.d("devam"))
	if args.has("arcade"):
		oyun_modu = "arcade"
		continues = 0    # arcade'de devam hakkı yok
	if args.has("test-botu"):
		_bot_kur()
		return
	if args.has("kontrol-ekrani"):
		# test option (v3.6): show the controls screen (--kontrol-ekrani 1 / 2)
		Ayar.oyuncu_sayisi = clampi(int(args["kontrol-ekrani"]), 1, 2)
		_kontrol_goster.call_deferred()
		return
	if args.has("sahne"):
		_sahne_testi(str(args.sahne))
		return
	if args.has("gecis"):
		_gecis_testi(int(args.gecis))
		return
	if args.has("hikaye-test"):
		# v5.45: --hikaye-test N: brifing_N'in yalnız ALBAY AKSOY konuşan panellerini açar
		var an: Array = []
		for k in Hikaye.SAHNE.get("brifing_%d" % int(args["hikaye-test"]), []):
			for sat in k.satirlar:
				if sat[0] == "ALBAY AKSOY":
					an.append(k)
					break
		await _hikaye_goster(an)
		get_tree().quit()
		return
	if args.has("satin-magaza"):
		# v5.59 test: --satin-magaza 1  doğrudan MAĞAZA ekranı
		await _satin_ekrani_ac("magaza", 0)
		_show_title()
		return
	if args.has("satin-ekrani"):
		# v5.58 test: --satin-ekrani N  N. bölüme menüden gidiyormuş gibi (kilit ekranı)
		_bolume_git(clampi(int(args["satin-ekrani"]) - 1, 0, levels.size() - 1))
		return
	if args.has("ekran"):
		# test option: --ekran bitti|son shows the game-over or ending screen
		if args.ekran == "son":
			_ending()
		else:
			_game_over()
	elif args.has("gizli-son"):
		# Test: beş parça alınmış gibi gizli sonu doğrudan göster.
		Ayar.parcalar = Dunya.PARCA_BOLUM.keys()
		await _gizli_son()
		_ending()
	elif args.has("kosu"):
		_kosu_baslat(int(args.kosu))
	elif args.has("meydan"):
		# Test: --meydan ID görevin bölümünü açıp görevi başlatır.
		if str(args.meydan) in ["tur","savun"]:
			oyun_modu = "meydan"
			meydan_g = Sefer.gorev(str(args.meydan))
			level_i = 0
		for i in YanHat.HATLAR.size():
			if YanHat.HATLAR[i].id==str(args.meydan):
				oyun_modu = "meydan"
				meydan_g = YanHat.gorev(i)
				level_i = 0
		for g in Meydan.LISTE:
			if g.id == str(args.meydan):
				oyun_modu = "meydan"
				meydan_g = Meydan.sec(Meydan.LISTE.find(g))
				for i in levels.size():
					if levels[i].n == int(g.bolum):
						level_i = i
		_start_level()
	elif args.has("bolum"):
		level_i = clampi(int(args.bolum) - 1, 0, max(levels.size() - 1, 0))
		_start_level()
	else:
		_show_title()


func _parse_args() -> Dictionary:
	var out := {}
	# v5.52: mobilde (iOS) test bayrakları kapalı
	if OS.has_feature("mobile"):
		return out
	var a := Kayit.arglar()      # v5.53: release'te hile bayrakları ayıklanır, bot bayrakları kalır
	var i := 0
	while i < a.size():
		var k := a[i].trim_prefix("--").replace("ş", "s")
		if k in ["kosu-dogrula", "kosu", "kosu-oda", "kosu-guc", "kosu-tur", "kosu-kesit", "baslik-sayfa", "kontrol-ekrani", "input", "frames", "shots", "shot-every", "trace", "bolum", "meydan", "yedek", "dron", "x", "otopilot", "silah", "seviye", "vurulma-log", "donma-log", "beceri", "pencere-resmi", "ekran", "y", "karakter", "konum",
				"vur-kare", "ol-kare", "bolumler", "hiz", "rapor", "bot-sure", "tohum", "zorluk", "sahne", "hikaye-test", "grafik", "olcum", "bellek-rapor", "dusman-denet", "gecis", "hemen-bitir", "denge-rapor", "satin-ekrani", "satin-magaza", "magaza-goruntu", "magaza-ad", "magaza-kare", "kalite", "cozunurluk"] and i + 1 < a.size():
			out[k] = a[i + 1]
			i += 1
		else:
			out[k] = true
		i += 1
	if out.has("magaza-goruntu"):
		# v5.61: mağaza ekran görüntüsü kipi (bkz. Ekran._magaza_goruntusu): temiz görünüm, YÜKSEK kalite
		Ayar.grafik_hd = true
		if not out.has("kalite"):
			Ayar.kalite = 2
	if out.has("input"):
		_load_script(out.input)
	if out.has("trace"):
		trace_file = FileAccess.open(out.trace, FileAccess.WRITE)
		trace_file.store_line("frame,px,py,camx,camy,yuzey,yerde,durum")
	if out.has("frames"):
		frames_limit = int(out.frames)
	if out.has("otopilot"):
		pilot = PatronPilotu.new(int(out.otopilot), float(out.get("beceri", "0.5")))
		pilot.dash_use = not out.has("atilsiz")
	if out.has("vurulma-log"):
		hit_log = FileAccess.open(out["vurulma-log"], FileAccess.WRITE)
	if out.has("donma-log"):
		donma_log = FileAccess.open(out["donma-log"], FileAccess.WRITE)    # v5.35: her donma: fizik karesi,kare,neden
	if out.has("olcum"):
		_olcum_dosya = out.olcum
	if out.has("bellek-rapor"):
		Olcum.bellek_ac(str(out["bellek-rapor"]))    # v5.53: bölüm başı / ortası / patron bellek satırları
	# --dusman-denet: DusmanDenet düğümü düşmanları koşu boyunca denetler
	# (rapor _olcum_yaz içinde yazılır).
	if out.has("dusman-denet"):
		dusman_denet = DusmanDenet.new()
		dusman_denet.ana = self
		dusman_denet.dosya = out["dusman-denet"]
		add_child.call_deferred(dusman_denet)
	if out.has("shots"):
		shot_dir = out.shots
		shot_every = int(out.get("shot-every", "60"))
		DirAccess.make_dir_recursive_absolute(shot_dir)
	return out


# ------------------------------------------------------------- levels ----

func _level_number(file: String) -> int:
	return int(file.get_basename().trim_prefix("bolum"))


func _find_levels() -> void:
	var by_n := {}
	for f in ResourceLoader.list_directory("res://levels"):
		f = f.trim_suffix(".remap")
		if f.begins_with("bolum") and f.get_extension() == "tscn":
			by_n[_level_number(f)] = {"scene": "res://levels/" + f}
	var ext := OS.get_executable_path().get_base_dir().path_join("bolumler")
	if not OS.has_feature("editor") and DirAccess.dir_exists_absolute(ext):
		for f in DirAccess.get_files_at(ext):
			if f.begins_with("bolum") and f.get_extension() == "txt":
				by_n[_level_number(f)] = {"txt": ext.path_join(f)}
	var keys := by_n.keys()
	keys.sort()
	for n in keys:
		if n > 0:
			var d: Dictionary = by_n[n]
			d["n"] = n
			levels.append(d)


func _make_level() -> Node:
	if oyun_modu=="meydan" and meydan_g.get("id")=="savun":
		return Sefer.arena()
	if oyun_modu=="meydan" and meydan_g.has("hat"):
		return YanHat.bolum(meydan_g.hat)
	if oyun_modu == "egitim":
		return EgitimGorevleri.alan()
	if oyun_modu == "kosu":
		return kosu.sahne()
	if oyun_modu=="duzen":
		return duzen.sahne()
	var d: Dictionary = levels[level_i]
	if d.has("txt"):
		var b = BuilderScript.new()
		var root = b.make(d.txt)
		if root == null:
			push_error("bölüm okunamadı: %s" % ", ".join(b.errors))
			return null
		return root
	return (load(d.scene) as PackedScene).instantiate()


func _kosu_baslat(tohum := 0) -> void:
	oyun_modu = "kosu"
	kosu = Kosu.new()
	kosu.ana = self
	add_child(kosu)
	kosu.basla(tohum)


func _start_level() -> void:
	_bolum_basarim.clear()
	_yer_yaz(level_i, resume.x if resume.get("level", -1) == level_i else -1.0, carry)
	_yeni_motor()


## 12.63: DEVAM ET yalnız tek başına oynanan hikâyede (aynı ekranda iki kişi de olur).
func _yer_tutulur() -> bool:
	return oyun_modu == "hikaye" and bot == null and not (yerel and yerel.acik)


func _yer_yaz(i: int, x: float, tasinan: Dictionary) -> void:
	if _yer_tutulur() and i < levels.size():
		Surdur.yaz({"n": levels[i].n, "x": x, "tasinan": tasinan.duplicate(true), "haklar": continues, "devamli": devam_kullanildi,
			"zorluk": Ayar.zorluk, "kisi": Ayar.oyuncu_sayisi, "tek_vurus": Ayar.tek_vurus})


## Bölümden çıkılıyor, uygulama kapanıyor ya da arka plana geçiyor.
func yer_birak() -> void:
	if _yer_tutulur() and is_instance_valid(dunya) and not dunya.oyuncular.is_empty():
		Surdur.ayril(dunya.sonraki_icin())


func _yer_ac() -> void:
	var d := Surdur.al()
	var i := levels.find_custom(func(b: Dictionary) -> bool: return b.n == d.get("n"))
	if i < 0:
		_show_title()
		return
	oyun_modu = "hikaye"
	level_i = i
	carry = d.tasinan.duplicate(true)
	continues = d.haklar
	devam_kullanildi = d.devamli
	Ayar.zorluk = d.zorluk
	Ayar.oyuncu_sayisi = d.kisi
	Ayar.tek_vurus = d.tek_vurus
	Ayar.kaydet()
	await _kontrol_goster()
	if d.x < 0.0:
		_bolume_git(i)
	elif not await _kilit_ac(d.n):
		_show_title()
	else:
		resume = {"level": i, "x": d.x}
		await _karart()
		_start_level()


# --------------------------------------------------- bölümü açmak ----

var dunya: Dunya = null
var perde: Perde
const BEKLEME_US := 12000000


## v5 motoru: bölümü yeniden yazılan motorda (oyun/) açar. Taşınan can /
## silah / puan, kontrol noktasından devam, eğitim ve ipucu eski bölümle aynı.
var _olum_bolum := 0
var _olum_yerleri := []

func _yeni_motor() -> void:
	_clear_screen()
	_bolumu_kapat()
	if levels.is_empty():
		_message_screen("BÖLÜM BULUNAMADI", "levels/bolum1.tscn yok")
		return
	var d: Dictionary = levels[level_i]
	if args.has("egitim"):
		args.erase("egitim")
		oyun_modu = "egitim"
	var sahne = _make_level()
	if sahne == null:
		_message_screen("BÖLÜM %d OKUNAMADI" % d.n, "bolum dosyasini kontrol et")
		return
	if Kayit.ag_aktif:
		# Eşli oyun ve günün koşusu boş bir fizik dünyasında başlar: önceki bölümlerin izi çarpışma sırasını değiştirmesin.
		get_viewport().world_2d = World2D.new()
	# Mağaza yetenekleri ve zırhlı araç meydan okumada / test botunda kapalıdır.
	Magaza.deneme = str(meydan_g.get("urun", "")) if oyun_modu == "meydan" else ""
	Magaza.etkin = not oyun_modu in ["meydan", "kosu", "egitim"] and bot == null and not (yerel and yerel.acik)
	Dunya.arac_etkin = bot == null
	DusenEsya.etkin = bot == null          # v5.43: test botunda eşya düşmez (bot bozulmasın)
	DusenEsya.test_modu = args.has("dusme-test")
	DusenEsya.sim_modu = bot != null and args.has("dusme-sim")    # v5.53: yalnız say, doğurma
	Bot.yengec_kapali = args.has("yengec-kapali")
	DusenEsya.sim_say = {"kredi": 0, "saglik": 0, "kask": 0}
	dunya = Dunya.new()
	dunya.bolum_no = d.n
	Olcum.bolum = d.n
	if TelefonOlcum.ornek:
		TelefonOlcum.ornek.bolum_basla(d.n, oyun_modu)
	dunya.tasinan = carry
	if oyun_modu == "hikaye" and bot == null:
		if _olum_bolum != d.n or yerel and yerel.acik:      # ağ oyununda iki taraf aynı sayıyla başlar
			_olum_bolum = d.n
			_olum_yerleri = []
		dunya.olum_yerleri = _olum_yerleri
	if oyun_modu == "arcade":
		# Çarpan bölümler arasında taşınır.
		dunya.carpan_acik = true
		dunya.carpan = float(carry.get("carpan", 1.0))
	elif oyun_modu == "meydan":
		# Görev hep sıfırdan başlar (taşınan can / silah yok).
		dunya.tasinan = { }
		dunya.meydan = meydan_g.duplicate(true)
		dunya.meydan["gecen"] = seri_kare
	elif oyun_modu == "egitim":
		dunya.egitim = true
		dunya.tasinan = {}
		dunya.meydan = {"id": "egitim", "bas": 0, "hedef": "", "sure": [9999, 9999, 9999]}
	elif oyun_modu == "kosu":
		kosu.hazirla(dunya)
	elif oyun_modu == "duzen":
		duzen.hazirla(dunya)
	if args.has("x"):
		dunya.test_x = float(args.x)
		args.erase("x")
	elif resume.get("level", -1) == level_i and oyun_modu != "meydan":
		dunya.test_x = float(resume.x) - 72.0
	Gosterge.Mola12.yeniden = oyun_modu == "meydan" and not meydan_g.has("adet") and meydan_g.id != "dene" and not (yerel and yerel.acik)
	Gosterge.Mola12.egitim = oyun_modu == "egitim"
	dunya.kur(sahne, _iki_oyuncu(), [_read_input, _read_input2])
	if DusenEsya.test_modu and bot == null:
		DusenEsya.test_yerlestir(dunya)
	dunya.kontrol_noktasi.connect(func(x):
		resume = {"level": level_i, "x": x}
		_yer_yaz(level_i, x, dunya.burasi_icin()))
	if not dunya.egitim and not resume.has("x"):
		if d.n == 1:
			dunya.ipucu = "KAÇIŞ: C / LB-RB" + (" / AŞAĞI+ZIPLA" if Ayar.asagi_zipla_atil else "") + " = ATIL"
			if Dil.dokunmatik and Ayar.hedefleme > 0:
				dunya.ipucu = "ATEŞİ SÜRÜKLE • KOŞARKEN NİŞAN AL"
		elif d.n == 2:
			dunya.ipucu = "MERMİYE ATIL • SEKTİR VE GÜÇLEN"
		elif d.n == 5:
			dunya.ipucu = "SİLAH + ATIL • ÖZEL SALVO" if Dil.dokunmatik else "SELECT + ATIL • ÖZEL SALVO"
		elif d.n == 6:
			dunya.ipucu = "SİLAH DEĞİŞTİR • 1,3 SN İÇİNDE ATEŞ ET"
		elif d.n == 7:
			dunya.ipucu = "TAKİP • ARACA 3 KEZ İSABET ET"
		elif d.n == 4:
			dunya.ipucu = "SİPERE 3 ATIŞ • KİLİDİ KIR"
		elif d.n == 3:
			dunya.ipucu = "LAZER IŞINI: YERE YAT, ALTINDAN GEÇER"
	# Arcade ve meydan okumada eğitim görevleri ve ipuçları gösterilmez.
	if oyun_modu != "hikaye" or args.has("magaza-goruntu") or (yerel and yerel.acik):
		dunya.ipucu = ""
	dunya.bitti.connect(_on_finished)
	dunya.ayar_istendi.connect(mola_ayar)
	if hit_log:
		hit_log.store_line("#bolum,%d" % d.n)
		dunya.hit_log = hit_log
	if donma_log:
		donma_log.store_line("#bolum,%d" % d.n)
		dunya.donma_log = donma_log
	if bot:
		dunya.god_mode = not bot_gercek
		dunya.ipucu = ""
	add_child(dunya)
	if DisplayServer.get_name() != "headless":
		var renk_kati := CanvasLayer.new()
		renk_kati.layer = 3
		renk_kati.name = "Evren"
		var kopya := BackBufferCopy.new()
		kopya.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		renk_kati.add_child(kopya)
		var perde := ColorRect.new()
		perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
		perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var palet := ShaderMaterial.new()
		palet.shader = preload("res://game/evren.gdshader")
		perde.material = palet
		renk_kati.add_child(perde)
		dunya.add_child(renk_kati)
	if DisplayServer.get_name() != "headless":
		var uzak := CanvasLayer.new()
		uzak.layer = -8
		var iz := preload("res://game/evren_derinlik.gd").new()
		iz.d = dunya
		iz.palet = dunya.get_node("Evren").get_child(1).material
		uzak.add_child(iz)
		dunya.add_child(uzak)
	if not bot:
		dunya.paylasim = preload("res://game/ortak_paylasim.gd").new()
		dunya.paylasim.kur(dunya)
	_mod_yazi = null
	# REFAKATÇİ DRON (mağaza): her bölüme dronla başla.
	if Magaza.var_mi("dron") or Magaza.denenen().any(func(u: String) -> bool: return u.left(2) in ["d_", "v_"]):
		for o in dunya.oyuncular:
			if o.dron == null:
				o.dron_al.call_deferred()
	# Ekranın altına mod yazısı (arcade çarpanı / meydan süresi) ve meydan
	# okumada görevin sabit silahı verilir.
	if oyun_modu in ["arcade", "meydan"] and not bot:
		var kat := CanvasLayer.new()
		kat.layer = 12
		dunya.add_child(kat)
		_mod_yazi = _text(kat, "", Vector2(ORTA, 227), Color("fff2a0"))
		if oyun_modu == "meydan":
			var hf := str(meydan_g.get("silah", ""))
			for i in Silahlar.tum().size():
				if hf != "" and Silahlar.al(i).harf == hf:
					for o in dunya.oyuncular:
						o.silah_no = i
						o.silah_seviye = int(meydan_g.get("seviye", 1))
			if dunya.hud:
				dunya.hud.not_goster("%s, %s" % [str(meydan_g.ad), Meydan.kural_yazi(meydan_g)])
	_hazir_olunca_ac()
	if _telsiz_acik() and not (resume.get("level", -1) == level_i and resume.has("x")):
		_telsiz_giris(d.n)
	if bot:
		denetci.bolum_basladi(dunya, d.n, _level_adi(level_i, false))
	if args.has("silah"):
		var harf := str(args.silah).to_upper()
		for i in Silahlar.tum().size():
			if Silahlar.al(i).harf == harf or (harf == "M" and i == Silahlar.HIZLI) or (harf == "S" and i == Silahlar.YAYILIM) or (harf == "F" and i == Silahlar.ALEV):
				for o in dunya.oyuncular:
					o.silah_no = i
					# test: --seviye 2 / 3
					o.silah_seviye = clampi(int(args.get("seviye", 1)), 1, 3)
		# Test: --yedek HARF yedek silah yuvasını doldurur.
		if args.has("yedek"):
			for i in Silahlar.tum().size():
				if Silahlar.al(i).harf == str(args.yedek).to_upper():
					for o in dunya.oyuncular:
						o.yedek_silah = i
		# Test: --dron 0|1|2 dronun cinsi (saldırı / kalkan / avcı).
		if args.has("dron"):
			for o in dunya.oyuncular:
				o.dron_al()
				o.dron.cins = clampi(int(args.dron), 0, 2)
		if str(args.silah).to_upper() == "D":
			for o in dunya.oyuncular:
				o.dron_al.call_deferred()
		args.erase("silah")
	if args.has("konum"):
		# test seçeneği: --konum X,Y oyuncuyu (ayağını) bu noktaya koyar
		var k := str(args.konum).split(",")
		dunya.isinla(Vector2(float(k[0]), float(k[1])))
		args.erase("konum")


## v5.44: bölüm girişi telsiz konuşması (CanvasLayer, dunya altında; bölümle birlikte kalkar).
## 12.79: bölümün dokuları yüklenip gölgelendiricileri derlenene kadar oyun perdenin arkasında durur, yoksa
## telefonda ilk saniyelerde takılıyordu. Eşli oyun, bot ve kare sayan testler beklemez.
func _hazir_olunca_ac() -> void:
	if Kayit.ag_aktif or bot or pilot or not script_steps.is_empty() or args.has("magaza-goruntu") or DisplayServer.get_name() == "headless":
		perde.ac()
		return
	var bas := Time.get_ticks_usec()
	perde.tut()
	get_tree().paused = true
	var kare := 0
	Isit.hizli = true
	while kare < 8 or not (OnYukleyici.bitti and Isit.bitti) and Time.get_ticks_usec() - bas < BEKLEME_US:
		await get_tree().process_frame
		kare += 1
	Isit.hizli = false
	Olcum.bitir("bolum hazir", bas)
	get_tree().paused = false
	perde.ac()


## Oyun sırasında ekrana dokunuş: açık telsiz konuşmasını ilerletir ya da geçer.
func telsiz_tikla(p: Vector2) -> bool:
	var k = dunya.hud.get_node_or_null("Telsiz") if is_instance_valid(dunya) and dunya.hud else null
	return k != null and k.tikla(p)


func _telsiz_giris(bolum: int) -> void:
	var l := TelsizKutusu.bolum_satirlari(bolum, "giris", _iki_oyuncu())
	if l.is_empty():
		return
	var k := TelsizKutusu.new()
	k.dunya = dunya
	k.baslama_gecikmesi = 92
	k.atla_cb = func() -> bool:
		if not is_instance_valid(dunya) or dunya.is_queued_for_deletion():
			return false
		for o in dunya.oyuncular:
			if o.girdi.yeni_basildi(Girdi.ATES):
				return not Dil.dokunmatik      # telefonda ateş edince okunmadan geçmesin, kutuya dokunulur
		return false
	k.kur(l)
	k.name = "Telsiz"
	dunya.hud.add_child(k)
	dunya.hud.move_child(k, 0)


## Açık bölümü (hangi motorda olursa) kapatır.
func _bolumu_kapat() -> void:
	if dunya and is_instance_valid(dunya):
		if TelefonOlcum.ornek:
			TelefonOlcum.ornek.bolum_bitti("bitti" if dunya.tamam else "bırakıldı")
		dunya.process_mode = Node.PROCESS_MODE_DISABLED
		dunya.queue_free()
	dunya = null
	OnYukleyici.birak()    # v5.53: bölümün dokuları bırakılır


func _on_finished(result: String) -> void:
	if yerel and (yerel.evde() or yerel.konuk()):
		yerel.call_deferred("sonuc",result)
		return
	if is_instance_valid(gun_kosu):
		gun_kosu.sonuc(result)
		return
	if oyun_modu == "kosu":
		kosu.oda_bitti(result)
		return
	if bot:
		_bot_bolum_bitti(result)
		return
	if oyun_modu == "duzen":
		duzen.bitti(result)
		return
	if oyun_modu == "egitim":
		oyun_modu = "hikaye"
		if result == "menu":
			_show_title()
			return
		Ayar.egitim_bitti = true       # tamamlandı ya da mola menüsünden atlandı
		Ayar.kaydet()
		if result == "clear":
			await _wait_frames(100)
		await _karart()
		_bolumu_kapat()
		_bolume_git(level_i)
		return
	if result == "menu":
		yer_birak()
		_show_title()
		return
	if result == "yeniden":
		await _karart()
		_start_level()
		return
	# Meydan okuma: karne yok, görev sonuç ekranı.
	if oyun_modu == "meydan" and meydan_g.id == "dene":
		await _wait_frames(40)
		await _karart()
		_show_title("urun")
		return
	if oyun_modu == "meydan":
		if result=="clear" and meydan_g.get("adet",1)>meydan_g.bolum:
			seri_kare += dunya.frame
			await _wait_frames(66)
			await _karart()
			var sira:int = meydan_g.bolum+1
			if not await _kilit_ac(sira):
				_show_title()
				return
			meydan_g.bolum = sira
			if meydan_g.id in ["arti","arti27","tur"]:
				meydan_g.silah = ["Y","L","R"][(sira-1)%3]
			for k in levels.size():
				if levels[k].n==sira:
					level_i = k
					_start_level()
					return
			_show_title()
			return
		await _meydan_sonuc(result == "clear", "CANIN BİTTİ" if result == "game_over" else dunya.meydan_neden)
		return
	# Arcade: karne ve harita yok; kredi verilir, çarpan taşınır, bir sonraki
	# bölüme geçilir; son bölümden sonra rekor, gizli son ve jenerik.
	if oyun_modu == "arcade" and result == "clear":
		var an: int = levels[level_i].n
		var c: float = dunya.carpan
		_kredi_ver(Magaza.bolum_kredisi(int(dunya.istatistik().puan)))
		if not bot and Skor.etkin:
			Sezon.olay("bolum")
		_sezon()
		carry = dunya.sonraki_icin()
		carry["carpan"] = c
		await _wait_frames(136)
		await _karart()
		level_i += 1
		if level_i >= levels.size():
			await _rekor(int(carry.get("score", 0)), an)
			await _gizli_son()
			_ending()
		elif not await _kilit_ac(int(levels[level_i].n)):
			_show_title()
		else:
			_start_level()
		return
	if result == "clear":
		var n: int = levels[level_i].n
		var ist: Dictionary = dunya.istatistik()
		var perde_sonu: bool = n in [Hikaye.perde_son(2), Hikaye.SON]      # jenerikle biten perdeler
		var ucuncu_hat: bool = n == Hikaye.perde_son(2) and SonFrekans.kilit_acik(dunya)
		carry = dunya.sonraki_icin()
		# v5.4: the grade's bonus goes into the score; the best grade is kept
		# v5.22: bölümde toplanan puanın binde ikisi kadar kredi verilir (v5.37: eskiden yüzde biri).
		var kredi := Magaza.bolum_kredisi(int(ist.puan))
		_kredi_ver(kredi)
		var harf := ZaferEkrani.derece_hesap(ist)
		carry["score"] = int(carry.get("score", 0)) + int(ZaferEkrani.BONUS[harf])
		var rozetler: Array = []
		if not bot:
			# v5.33: sinematiğin rozetleri (kayıttan önce karşılaştırılır)
			if Ayar.bolum_rekoru_kaydet(n, int(ist.puan)):
				rozetler.append({"tur": "rekor"})
			if not Ayar.dereceler.has(n) or "CBAS".find(harf) > "CBAS".find(str(Ayar.dereceler[n])):
				rozetler.append({"tur": "derece"})
			Ayar.derece_kaydet(n, harf)
			Skor.olay("bolum", {"n": n, "ist": ist, "derece": harf, "iki": dunya.oyuncular.size() > 1,
				"zorluk": Ayar.zorluk, "nehir": dunya.nehre_dusme, "patron_hasarsiz": dunya.patron_hasarsiz(), "son_patron_hasarsiz": dunya.son_patron_hasarsiz(),
				"puan": int(carry.get("score", 0)), "tek_vurus": Ayar.tek_vurus,
				"gorunumler": dunya.oyuncular.map(func(o): return Gorunum.secili(o.no))})
			_sezon()
			for t in _bolum_basarim:
				rozetler.append({"tur": "basarim", "ad": str(t.get("ad", ""))})
		resume = {}
		if level_i + 1 < levels.size():
			Ayar.bolum_acildi(levels[level_i + 1].n)
			_yer_yaz(level_i + 1, -1.0, carry)
		else:
			Surdur.sil()
		Yedek.oto()        # 12.47: çevrimiçi hesabı olan oyuncunun yedeği
		await _wait_frames(136 if not _sahnesiz() else 300)
		if not _sahnesiz():
			await _karart()    # v5.20: bölüm sonu perdeyle kararır
			_bolumu_kapat()
			# v2.0: the numbers, then (after the last level) the end of the story
			# v5.33: karne + harita tek sinematikte (helikopter / mekik uçuşu)
			if ESKI_GECIS or args.has("eski-gecis"):
				await _zafer_goster(n, ist, int(carry.get("score", 0)))
			else:
				var sonraki: int = 0 if perde_sonu or level_i + 1 >= levels.size() else levels[level_i + 1].n
				await _gecis_goster(n, sonraki, ist, int(carry.get("score", 0)), kredi, rozetler)
				_gecis_oynandi = sonraki > 0
				if not bot:
					Satin.puan_iste(n)
			if n == 11:
				await _hikaye_goster(Hikaye.SAHNE.get("son", []))
			elif n == Hikaye.perde_son(2):
				await _final_sec(ucuncu_hat,true)
			else:      # 12.51: 3. perdenin ara sahneleri ve sonu
				await _hikaye_goster(Hikaye.SAHNE.get("son3" if n == Hikaye.SON else "sonra_%d" % n, []))
		level_i += 1
		if perde_sonu or level_i >= levels.size():
			# v5.5: oyun bitti: başarımlar, sonra (rekorsa) ad girişi
			var son_puan := int(carry.get("score", 0))
			if not bot:
				# v5.41: oyun bitince MOR MUHAFIZ, ZOR'da ayrıca KIZIL MUHAFIZ açılır
				if perde_sonu:
					for yid in Gorunum.bitirme_acilisi(Ayar.zorluk):
						bildirim.ekle({"ust": "YENİ KARAKTER", "ad": str(Gorunum.bul(str(yid)).ad)})
				Skor.olay("oyun_sonu", {"puan": son_puan, "final": true, "devamsiz": not devam_kullanildi,
					"zorluk": Ayar.zorluk, "hikaye": oyun_modu == "hikaye"})
				await _rekor(son_puan, n)
				if n != Hikaye.SON:
					await _gizli_son()    # v5.26: beş zihin parçası varsa jenerikten önce
			# 12.51: 2. perdenin jeneriğinden sonra hikâye 3. perdeyle sürer (can, silah ve puan taşınır)
			await _ending(level_i < levels.size())
			if level_i < levels.size() and screen is Jenerik:
				await _hikaye_goster(Hikaye.SAHNE["perde3"])
				_bolume_git(level_i)
		else:
			_bolume_git(level_i)
	else:
		await _wait_frames(150)
		_game_over()


# ----------------------------------------------- story and map (v2.0) ----

func _sahnesiz() -> bool:
	return bot != null or args.has("sahnesiz")


## Before a level (from the menu, or after the one before): its part of the
## story, the map with the way there, then the level.
func _bolume_git(i: int) -> void:
	level_i = i
	var n: int = levels[i].n
	# v5.58: 5. bölümden sonrası tam sürüm (Android)
	if not await _kilit_ac(n):
		_show_title()
		return
	# 12.79: ilk oyunda bölümden önce kısa eğitim alanı; bitince _on_finished yine buraya gelir.
	if oyun_modu == "hikaye" and Ayar.egitim and not Ayar.egitim_bitti and not _sahnesiz() and not pilot \
			and script_steps.is_empty() and not args.has("magaza-goruntu") and not (yerel and yerel.acik):
		oyun_modu = "egitim"
		await _karart()
		_yeni_motor()
		return
	if not _sahnesiz():
		CizHD.ufuk_hazirla(n)
		await _hikaye_goster(Hikaye.brifing(n))
		# v5.33: sinematik hedefi zaten gösterdi; harita yalnız menüden / devamdan gelince
		if not _gecis_oynandi:
			await _harita_goster(n)
		await _karart()
	_gecis_oynandi = false
	_start_level()


## A story / map / clear screen, in its own layer above a level (whose
## camera would move it).
func _sahne_ekle(node: Node) -> void:
	_clear_screen()
	var cl := DokunKatman.new()
	cl.layer = 15
	cl.add_child(node)
	screen = cl
	add_child(cl)
	perde.ac()    # yeni sahne siyahtan açılır


const SonFrekans := preload("res://game/sahne/son_frekans.gd")

func _final_sec(kopru: bool, sakla: bool) -> void:
	await _karart()
	var secici := SonFrekans.new()
	secici.kopru = kopru
	secici.input_source = _read_input
	_sahne_ekle(secici)
	await secici.bitti
	var son_no := secici.secim
	await _hikaye_goster(SonFrekans.son(son_no))
	if sakla:
		Ayar.finaller |= 1 << son_no
		Ayar.kaydet()

func _hikaye_goster(sahne: Array) -> void:
	if sahne.is_empty():
		return
	await _karart()
	var h := HikayeEkrani.new()
	h.sahne = sahne
	h.iki = _iki_oyuncu()
	h.input_source = _read_input
	_sahne_ekle(h)
	await h.bitti


func _harita_goster(n: int) -> void:
	if not HaritaEkrani.yer_tablosu(Hikaye.perde(n)).has(n):
		return
	await _karart()
	var h := HaritaEkrani.new()
	h.hedef = n
	h.input_source = _read_input
	_sahne_ekle(h)
	await h.bitti


func _zafer_goster(n: int, ist: Dictionary, toplam: int) -> void:
	await _karart()
	var z := ZaferEkrani.new()
	z.bolum = n
	z.ist = ist
	z.toplam = toplam
	z.karakter = Ayar.karakter
	z.input_source = _read_input
	_sahne_ekle(z)
	await z.bitti


## v5.33: bölüm geçişi sinematiği (karne + uçuş). `hedef` 0: son bölüm.
func _gecis_goster(n: int, hedef: int, ist: Dictionary, toplam: int, kredi: int, rozetler: Array) -> void:
	await _karart()
	var g := GecisSinematik.new()
	g.bolum = n
	g.hedef = hedef
	g.ist = ist
	g.toplam = toplam
	g.kredi = kredi
	g.rozetler = rozetler
	g.karakter = Ayar.karakter
	g.iki = _iki_oyuncu()
	g.input_source = _read_input
	if _telsiz_acik():
		g.telsiz = TelsizKutusu.bolum_satirlari(n, "cikis", _iki_oyuncu())
	_sahne_ekle(g)
	await g.bitti


## Test seçeneği --gecis N: sahte karne ve rozetlerle N -> N+1 geçişi (N=0: son bölüm, 21).
func _gecis_testi(n: int) -> void:
	var son := n <= 0
	if son:
		n = 21
	var oy := {1: {"atis": 220, "isabet": 150, "oldurulen": 31, "vurulma": 1, "olum": 0},
		2: {"atis": 200, "isabet": 90, "oldurulen": 26, "vurulma": 3, "olum": 1}}
	var ist := {"puan": 24300, "sure": 9000, "olum": 1, "oldurulen": 57, "atis": 420, "isabet": 240, "vurulma": 4,
		"dogan": 62, "hedef": 10800, "oyuncular": oy}
	if not _iki_oyuncu():
		ist = {"puan": 24300, "sure": 9000, "olum": 0, "oldurulen": 57, "atis": 420, "isabet": 260, "vurulma": 0,
			"dogan": 62, "hedef": 10800}
	var rozetler := [{"tur": "rekor"}, {"tur": "derece"}, {"tur": "basarim", "ad": "TEK KİŞİLİK ORDU"}]
	await _gecis_goster(n, 0 if son else n + 1, ist, 128400, 243, rozetler)
	get_tree().quit()


## Test option --sahne hikaye:brifing_5 | harita:5 | zafer:3 | son
func _sahne_testi(s: String) -> void:
	var p := s.split(":")
	match p[0]:
		"final":
			if p.size() > 1:
				await _hikaye_goster(SonFrekans.son(clampi(int(p[1]),0,2)))
			else:
				await _final_sec(true,false)
		"hikaye":
			await _hikaye_goster(Hikaye.SAHNE.get(p[1], []))
		"harita":
			await _harita_goster(int(p[1]))
		"zafer":
			await _zafer_goster(int(p[1]), {"puan": 24300, "sure": 9000, "olum": 0, "oldurulen": 57,
				"atis": 420, "isabet": 260, "vurulma": 0, "dogan": 62, "hedef": 10800}, 128400)
		"son":
			_ending()
			return
		"rekor":
			await _rekor(int(p[1]) if p.size() > 1 else 99999, 9)
	get_tree().quit()


# v5.20: ekranlar ve bölümler arası geçiş: perdeyi karartır ve tam kararınca
# döner. Sahnesiz (bot) koşuda ya da karartılacak bir şey yokken (ekran da
# bölüm de yok) hemen döner.
func _karart() -> void:
	if _sahnesiz() or perde == null:
		return
	if screen == null and not (dunya and is_instance_valid(dunya)):
		return
	perde.kapat()
	await perde.kapandi


func _wait_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


# ------------------------------------------------------------ screens ----

func _clear_screen() -> void:
	if screen:
		screen.queue_free()
		screen = null


func _text(parent: Node, t: String, pos: Vector2, color := Color.WHITE, buyuk := false) -> Yazi:
	var y := Yazi.new()
	y.text = t
	y.position = pos
	y.color = color
	y.boyut = Yazi.BUYUK if buyuk else Yazi.KUCUK
	y.hiza = Yazi.Hiza.ORTA
	parent.add_child(y)
	return y


## "2. BÖLÜM: DEMİR FABRİKA" for the level at index i (title screen).
func _level_adi(i: int, derece := true) -> String:
	var d: Dictionary = levels[i]
	var ad := "BÖLÜM %d" % d.n
	var alt := ""
	if d.has("txt"):
		for line in FileAccess.get_file_as_string(d.txt).split("\n"):
			var l := line.strip_edges()
			if l.begins_with("ad:"):
				ad = l.substr(3).strip_edges()
			elif l.begins_with("alt_baslik:"):
				alt = l.substr(11).strip_edges()
	elif ResourceLoader.exists(d.scene):
		var st := (load(d.scene) as PackedScene).get_state()
		for k in st.get_node_property_count(0):
			match st.get_node_property_name(0, k):
				"bolum_adi": ad = str(st.get_node_property_value(0, k))
				"alt_baslik": alt = str(st.get_node_property_value(0, k))
	var adi := ad + (": " + alt if alt != "" else "")
	# v5.58: tam sürüm kilidi
	if Satin.kilitli(int(d.n)):
		adi += "  [TAM SÜRÜM]"
	# v5.4: the best grade so far
	elif derece and Ayar.dereceler.has(int(d.n)):
		adi += "  [%s]" % Ayar.dereceler[int(d.n)]
	return adi


## Sezon yolunun ve etkinliğin hak edilen ödülleri (menüde ve bölüm sonunda).
func _sezon() -> void:
	if bot or not Skor.etkin or Kayit.ag_aktif:
		return
	if Sezon.duyur():
		bildirim.ekle({"ust": Dil.cevir("ETKİNLİK"), "ad": Dil.cevir(Sezon.etkinlik().ad)})
		Ayar.kaydet()
	var l := Sezon.isle()
	for o: Array in l:
		bildirim.ekle({"ust": o[0], "ad": o[1]})
	if not l.is_empty():
		Ayar.kaydet()


func _show_title(sayfa := "") -> void:
	Magaza.deneme = ""
	_sezon()
	_clear_screen()
	_bolumu_kapat()
	carry = {}
	resume = {}
	# levels that can be picked: up to the highest one reached
	var pickable := 0
	for i in levels.size():
		if levels[i].n <= Ayar.acik_bolum:
			pickable = i
	level_i = pickable if ilk_baslik else clampi(level_i, 0, pickable)
	var b := BaslikEkrani.new()
	b.input_source = _read_input
	b.pickable = pickable
	b.level_i = level_i
	b.surum = SURUM
	b.acilis_sayfa = sayfa
	b.giris_atla = args.has("menu") or not ilk_baslik
	# v5.32: ilk açılışta ışığa duyarlılık uyarısı (bir kez; test / bot koşularında yok)
	b.uyari_goster = ilk_baslik and not Ayar.isik_uyarisi_goruldu and not _test_kosusu()
	ilk_baslik = false
	for i in pickable + 1:
		b.level_adlari.append(_level_adi(i))
	b.secim.connect(_baslik_secim.bind(b))
	screen = b
	add_child(b)
	perde.ac()
	Ses.song("baslik")


## v5.32: bot / test seçenekleriyle başlatıldıysa true (ilk açılış uyarısı gösterilmez).
func _test_kosusu() -> bool:
	for k in ["test-botu", "bolum", "shots", "input", "frames", "ekran", "sahne", "kontrol-ekrani", "meydan",
			"gizli-son", "baslik-sayfa", "otopilot", "olcum", "bellek-rapor", "dusman-denet", "denge-rapor", "arcade", "menu", "trace", "konum"]:
		if args.has(k):
			return true
	return false


const Gunluk1160 := preload("res://game/gunluk.gd")

func _gunluk_sayfa() -> void:
	_show_title("modlar")
	if screen is BaslikEkrani:
		screen.gunluk_ac()

func _baslik_secim(ne: String, b: BaslikEkrani) -> void:
	if ne=="gunluk" and not b.gunluk_secim.is_empty():
		oyun_modu = "meydan"
		seri_kare = 0
		meydan_g = b.gunluk_secim.duplicate(true)
		level_i = 0
		if not await _kilit_ac(1):
			_show_title("modlar")
			return
		carry = {}
		Ayar.kaydet()
		await _kontrol_goster()
		await _karart()
		_start_level()
		return
	if ne=="gunkosu":
		GununKosusu.menuden(self, b.gun_kosu_secim)
		return
	if ne == "devam":
		_yer_ac()
		return
	if ne=="konvoy":
		_clear_screen()
		var filo := preload("res://game/konvoy.gd").new()
		filo.ana = self
		filo.don.connect(_show_title.bind("modlar"))
		screen = filo
		add_child(filo)
		return
	if ne=="duzen":
		DuzenOturum.ac(self)
		return
	if ne in ["lan","arkadas"] and yerel:
		yerel.ac(ne=="arkadas")
		return
	if ne in ["kayit","promo"] and yerel:
		yerel.get(ne).ac()
		return
	if ne == "cikis":
		Ses.guvenli_cikis()
		return
	if ne == "testbotu":
		Ayar.kaydet()
		_bot_kur()
		return
	if ne == "premium":
		# v5.59: Google Play MAĞAZASI; kapanınca menüde geldiği sayfaya dönülür
		var donus := b.sayfa
		await _satin_ekrani_ac("magaza", 0)
		_show_title(donus)
		return
	# Başlık menüsünden mod seçimi: hikaye (varsayılan), arcade, meydan.
	oyun_modu = "hikaye"
	if ne == "arcade":
		oyun_modu = "arcade"
		Ayar.kaydet()
		level_i = 0
		continues = 0
		carry = { }
		await _kontrol_goster()
		await _karart()
		_start_level()
		return
	if ne == "kosu":
		Ayar.kaydet()
		carry = {}
		await _kontrol_goster()
		await _karart()
		_kosu_baslat()
		return
	if ne in ["hat","meydan","tur","savun","dene","idman"]:
		oyun_modu = "meydan"
		seri_kare = 0
		if ne in ["tur","savun"]:
			meydan_g = Sefer.gorev(ne)
		else:
			meydan_g = DusmanDosyasi.idman_gorevi(b.idman_g) if ne == "idman" else YanHat.gorev(b.hat_i) if ne=="hat" else (Meydan.deneme(b.urun) if ne=="dene" else Meydan.sec(b.meydan_i))
		Ayar.kaydet()
		for i in levels.size():
			if levels[i].n == int(meydan_g.bolum):
				level_i = i
		if not await _kilit_ac(int(meydan_g.bolum)):
			_show_title()
			return
		carry = { }
		if not ne in ["dene", "idman"]:
			await _kontrol_goster()
		await _karart()
		_start_level()
		return
	level_i = b.level_i
	Ayar.kaydet()
	continues = int(Ayar.d("devam"))
	devam_kullanildi = level_i > 0
	# v3.6: which button does what, while the level loads; START goes on
	await _kontrol_goster()
	_bolume_git(level_i)


## v5.58: bölüm kilitliyse TAM SÜRÜM ekranını gösterir; açılırsa (ya da kilit yoksa) true.
func _kilit_ac(n: int) -> bool:
	if not Satin.kilitli(n):
		return true
	var acildi: bool = await _satin_ekrani_ac("kilit", n)
	return acildi and not Satin.kilitli(n)


## v5.58-5.59: satın alma ekranı ("kilit": bölüm kilidi, "magaza": MAĞAZA). Kapanınca true = tam sürüm açık.
func _satin_ekrani_ac(mod: String, n: int) -> bool:
	await _karart()
	_bolumu_kapat()
	_clear_screen()
	var root := Node2D.new()
	root.add_child(CizHD.fon(1, Color(0.5, 0.48, 0.6)))
	var k := SatinEkrani.new()
	k.input_source = _read_input
	k.mod = mod
	k.bolum_no = n
	root.add_child(k)
	screen = root
	_satin_ekrani = k
	add_child(root)
	perde.ac()
	var acildi: bool = await k.bitti
	_satin_ekrani = null
	await _karart()
	_clear_screen()
	return acildi


var _satin_ekrani: SatinEkrani = null


## v3.6: the controls / loading screen before a game.
func _kontrol_goster() -> void:
	await _karart()
	var k := KontrolEkrani.new()
	k.iki = Ayar.oyuncu_sayisi == 2
	k.input_source = _read_input
	k.yukle_yolu = str(levels[level_i].get("scene", "")) if level_i < levels.size() else ""
	_sahne_ekle(k)
	await k.bitti


## Esc from ekran.gd: menus use it as "back". True when handled.
func esc() -> bool:
	if is_instance_valid(screen) and screen.has_meta("konvoy_menu"):
		return screen.call("esc")
	if bot:
		_bot_durdur()
		return true
	return geri()


## 12.80: mola menüsündeki AYARLAR: başlık ekranının ayar sayfası bölümün üstünde açılır, GERİ molaya döner.
func mola_ayar() -> void:
	var kat := CanvasLayer.new()      # bölümün kamerası kaydırmasın
	kat.layer = 90
	var b := BaslikEkrani.new()
	b.molada = true
	b.input_source = _read_input
	b.surum = SURUM
	b.giris_atla = true
	b.acilis_sayfa = "ayar"
	b.secim.connect(func(_ne: String) -> void:
		Ayar.kaydet()
		screen = null
		kat.queue_free()
		for g in dunya.girdiler:      # GERİ tuşu molayı da kapatmasın
			g.simdi |= Girdi.START | Girdi.SELECT | Girdi.ZIPLA
		dunya.ayarda = false
		dunya.hud.show())
	dunya.ayarda = true
	dunya.hud.hide()
	screen = b
	kat.add_child(b)
	add_child(kat)


func mola_tusu(tus: int) -> bool:
	if not is_instance_valid(dunya) or not dunya.duraklatildi or dunya.tamam or not dunya.hud or screen is BaslikEkrani:
		return false
	var menu = dunya.hud.durak
	if tus in [KEY_UP,KEY_DOWN]:
		menu.sec(menu.satir + (1 if tus == KEY_DOWN else -1))
	else:
		# Enter aynı zamanda START, A aynı zamanda ZIPLA. Menü seçimini sonraki fizik adımında tekrar işleme.
		for g in dunya.girdiler:
			g.simdi |= Girdi.START | Girdi.ZIPLA
		dunya.mola_sec(menu.dugmeler[menu.satir][0])
	return true


## v5.57: Android geri tuşu. Bölümde duraklat / devam, menülerde geri. Hep true:
## geri tuşu uygulamayı kapatmaz (project.godot: quit_on_go_back=false).
func geri() -> bool:
	if is_instance_valid(screen) and screen.has_meta("konvoy_menu"):
		return screen.call("esc")
	if bot:
		return true
	if screen is BaslikEkrani:
		screen.esc()
		return true
	if _satin_ekrani and is_instance_valid(_satin_ekrani):
		return _satin_ekrani.geri()
	if dunya and is_instance_valid(dunya) and not dunya.tamam:
		dunya.duraklat(not dunya.duraklatildi)
	return true


## v5.57: uygulama arka plana geçince (telefon) bölüm kendiliğinden duraklar.
func arka_plana_gecti() -> void:
	if is_instance_valid(screen) and screen.has_meta("konvoy_menu"):
		screen.call("mola")
		return
	if bot or dunya == null or not is_instance_valid(dunya):
		return
	if yerel and (yerel.evde() or yerel.konuk()) and yerel.yalniz<0:
		return             # eşli oyun tek tarafta durmaz; dönünce bağlantı kaldığı adımdan sürer
	if not dunya.tamam:
		yer_birak()
	if not dunya.tamam and not dunya.duraklatildi:
		dunya.duraklat(true)


## v5.52: dokunma / fare tıklaması (oyun resmi koordinatında) -> açık ekran (başlık menüsü).
func menu_tikla(p: Vector2) -> bool:
	if is_instance_valid(dunya) and dunya.duraklatildi and not dunya.tamam and dunya.hud and not screen is BaslikEkrani:
		var secilen: String = dunya.hud.durak.bul(p)
		if secilen != "":
			dunya.mola_sec(secilen)
		return true
	if is_instance_valid(screen) and screen.has_meta("konvoy_menu"):
		return screen.call("tikla",p)
	if bot:
		return false
	if screen is BaslikEkrani:
		return screen.tikla(p)
	if _satin_ekrani and is_instance_valid(_satin_ekrani):
		return _satin_ekrani.tikla(p)
	return false


## Son düşüren düşman ve ondan kaçmanın yolu.
func _dusuren_yaz(kok: Node, y: float) -> void:
	if is_instance_valid(dunya) and not dunya.dusuren.is_empty():
		_text(kok, "DÜŞÜREN: %s" % Dil.cevir(dunya.dusuren[0]), Vector2(ORTA, y), Color("ffb48a"))
		_text(kok, dunya.dusuren[1], Vector2(ORTA, y + 14), Color("d6cdee"))


## Sonuç ekranı açılınca bölümün göstergesi ve telsiz kutusu düğmelerin üstünde kalmasın.
func _gosterge_gizle() -> void:
	if not is_instance_valid(dunya):
		return
	dunya.hud.hide()
	var k = dunya.find_child("Telsiz", true, false)
	if k:
		k.queue_free()


func _game_over() -> void:
	var root := Node2D.new()
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.85)
	dim.position = Ekran.TAM.position
	dim.size = Ekran.TAM.size
	root.add_child(dim)
	var layer := DokunKatman.new()
	layer.layer = 20
	layer.add_child(root)
	var score: int = dunya.puan if dunya and is_instance_valid(dunya) else int(carry.get("score", 0))
	if _yer_tutulur():      # bu ekranda çıkan oyuncu da bir devam hakkı harcamış olur
		if continues == 0:
			Surdur.sil()
		else:
			_yer_yaz(level_i, resume.x if resume.get("level", -1) == level_i else -1.0, {})
			Surdur.al().merge({"haklar": maxi(continues - 1, -1), "devamli": true}, true)
			Surdur.yaz(Surdur.al())
	# v5.5: puan en iyiler listesine giriyorsa önce adını yaz (devam edince puan sıfırlanır)
	var ulasilan: int = levels[level_i].n if level_i < levels.size() else 1
	if not bot:
		Skor.olay("oyun_sonu", {"puan": score, "final": false})
	_gosterge_gizle()
	if Skor.siraya_girer(score, _mod()):
		await _rekor(score, ulasilan)
	_text(root, "OYUN BİTTİ", Vector2(ORTA, 78), Color("ff6a5a"), true)
	_text(root, "PUAN %d" % score, Vector2(ORTA, 112), Color("fff2a0"))
	_dusuren_yaz(root, 162)
	var hint: Yazi
	var dokun: Array = [[Rect2(ORTA - 134, 188, 130, 30), "DEVAM", Girdi.START, true], [Rect2(ORTA + 4, 188, 130, 30), "ANA MENÜ", Girdi.SELECT, false]] if continues != 0 \
			else [[Rect2(ORTA - 65, 188, 130, 30), "ANA MENÜ", Girdi.SELECT, true]]
	var dugmeli := layer.kur(root, dokun)
	if dugmeli:
		hint = _text(root, Dil.cevir("%d HAKKIN VAR") % continues if continues > 0 else "", Vector2(ORTA, 140))
	elif continues < 0:
		hint = _text(root, "START: DEVAM", Vector2(ORTA, 140))
	elif continues > 0:
		hint = _text(root, "START: DEVAM (%d HAKKIN VAR)" % continues, Vector2(ORTA, 140))
	else:
		hint = _text(root, "START: BAŞLIK EKRANI", Vector2(ORTA, 140))
	screen = layer
	add_child(layer)
	await _wait_frames(30)
	while true:
		await get_tree().physics_frame
		if screen != layer:
			return
		hint.visible = dugmeli or (frame >> 4) & 1 == 0
		var basilan: Variant = layer.al()
		if _pressed_start() or basilan != null:
			if continues != 0 and basilan != Girdi.SELECT:
				devam_kullanildi = true
				if continues > 0:
					continues -= 1
				carry = {}
				await _karart()
				_start_level()
			else:
				await _karart()
				_show_title()
			return


# v5.26: GİZLİ SON. Beş zihin parçasının hepsi alınmışsa oyun (hikaye ya da
# arcade) bitince jenerikten önce gösterilen kısa metin ekranı: satırlar sırayla
# belirir, START hepsini hızla açar, ikinci START çıkar. Yoksa hemen döner.
func _gizli_son() -> void:
	if bot or Ayar.parcalar.size() < Dunya.PARCA_BOLUM.size():
		return
	_bolumu_kapat()
	var root := Node2D.new()
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.08)
	dim.position = Ekran.TAM.position
	dim.size = Ekran.TAM.size
	root.add_child(dim)
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.add_child(root)
	_text(root, "GİZLİ SON", Vector2(ORTA, 30), Color("8ff0ff"), true)
	# v5.44: kullanıcının metni (assets/dil/telsiz.json "gizli"): konuşmalar + sahne tarifi.
	var blok_zaman: Array = []     # her yazı satırının belireceği kare
	var yazilar: Array = []
	var yy := 52.0
	var blok := 0
	for sat in TelsizKutusu.gizli_satirlari(_iki_oyuncu()):
		var on := ""
		if str(sat.kim) != "":
			on = Dil.cevir(str(sat.ad)) + ": "
		var renk: Color = TelsizKutusu.RENK_KONUSAN.get(str(sat.kim), Color("b9b4d6")).lerp(Color.WHITE, 0.35)
		for r in Yazi.sar(on + str(sat.metin), 380):
			var y := _text(root, r, Vector2(ORTA, yy), renk)
			y.egik = 0.28 if sat.egik else 0.0
			y.modulate.a = 0.0
			yazilar.append(y)
			blok_zaman.append(40 + blok * 110)
			yy += 13.0
		yy += 6.0
		blok += 1
	var bitis_kare := 40 + blok * 110
	var hint := _text(root, "{start}", Vector2(ORTA, 214))
	hint.visible = false
	screen = layer
	add_child(layer)
	perde.ac()
	Ses.song("zafer", false)
	var t := 0
	while true:
		await get_tree().physics_frame
		if screen != layer:
			return
		t += 1
		for i in yazilar.size():
			if t > blok_zaman[i]:
				yazilar[i].modulate.a = minf(1.0, yazilar[i].modulate.a + 0.03)
		var bitti_mi := t > bitis_kare
		hint.visible = bitti_mi and (frame >> 4) & 1 == 0
		_read_input()
		if _pressed_start() and (bitti_mi or t > 120):
			if not bitti_mi:
				t = bitis_kare
				for y in yazilar:
					y.modulate.a = 1.0
				continue
			Skor.olay("gizli_son")
			await _karart()
			return


# v5.22: bölüm sonu kredisi (bot ve puansız oyunda verilmez); kalıcı kaydedilir.
func _kredi_ver(n: int) -> void:
	if bot or not Skor.etkin or n <= 0:
		return
	Ayar.kredi += n
	Ayar.kaydet()
	if dunya and is_instance_valid(dunya):
		dunya.yazi("+%d KREDİ" % n, dunya.oyuncular[0].global_position + Vector2(0, -58), Color("8fe0ff"))


# Sıralama sayfası anahtarı: arcade ayrı sayfada ("A1P", "A2P") tutulur.
func _mod() -> String:
	return ("A" if oyun_modu == "arcade" else "") + ("2P" if Ayar.oyuncu_sayisi == 2 else "1P")


# Tarihli görevin kredisi telefonda sunucu saatiyle doğrulanır (cihazın saatini ilerletip ödül toplanmasın).
# Kimlik bilgisi gönderilmez; bilgisayarda gerçek para mağazası olmadığından bakılmaz.
func _odul_gecerli(id: String) -> bool:
	if not Kayit.imza_zorunlu or not id.get_slice("_", 0) in ["gun", "hafta", "yerel"]:
		return true
	var h := HTTPRequest.new()
	h.timeout = 4.0
	add_child(h)
	var cevap := []
	if h.request("https://ates-hatti.ateshatti-58578.workers.dev/", [], HTTPClient.METHOD_HEAD) == OK:
		cevap = await h.request_completed
	h.queue_free()
	return not cevap.is_empty() and Kayit.gunu_tutar(id, cevap[2])


# v5.21: meydan okuma bitti. Başarıda madalya, süre ve (yeni rekorsa) kredi
# gösterilir; başarısızlıkta nedeni. START yeniden dener, SELECT menüye döner.
func _meydan_sonuc(basari: bool, neden: String) -> void:
	var kare: int = dunya.frame if dunya and is_instance_valid(dunya) else 0
	kare += seri_kare
	await _wait_frames(110 if basari else 70)
	_gosterge_gizle()
	var root := Node2D.new()
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.85)
	dim.position = Ekran.TAM.position
	dim.size = Ekran.TAM.size
	root.add_child(dim)
	var layer := DokunKatman.new()
	layer.layer = 90
	layer.add_child(root)
	dim.color.a = 0.93
	_text(root, str(meydan_g.ad), Vector2(ORTA, 62), Color("d6cdee"))
	if basari and meydan_g.id == "idman":      # madalya ve kredi yok
		_text(root, "PATRON YENİLDİ", Vector2(ORTA, 78), Color("8cf0a0"), true)
		_text(root, Dil.cevir("SÜRE %s   VURULMA %d") % [Meydan.sure_yazi(kare), dunya.vurulma], Vector2(ORTA, 112), Color("fff2a0"))
		if DusmanDosyasi.idman_kaydet(meydan_g, kare, dunya.vurulma):
			_text(root, "YENİ REKOR!", Vector2(ORTA, 128), Color("ffb060"))
	elif basari:
		if meydan_g.has("yerel_gun"):
			var sonuc_gun := Gunluk1160.kaydet(meydan_g,kare,dunya.puan,dunya.vurulma)
			_text(root,sonuc_gun,Vector2(ORTA,35),Color("77e6ec"))
		var harf := Meydan.madalya(meydan_g, kare)
		# Kredi yalnız madalya yükselince ve aradaki fark kadar verilir (aynı görevden tekrar tekrar kredi alınamaz).
		var eski := str(Ayar.madalyalar.get(str(meydan_g.id), {}).get("m", ""))
		var kr := maxi(0, Magaza.madalya_kredisi(harf) - Magaza.madalya_kredisi(eski))
		var gecerli := kr == 0 or await _odul_gecerli(str(meydan_g.id))
		var yeni := gecerli and Ayar.madalya_kaydet(str(meydan_g.id), harf, kare)
		Skor.olay("madalya")
		_text(root, "GÖREV TAMAM", Vector2(ORTA, 78), Color("8cf0a0"), true)
		_text(root, "%s MADALYA" % Meydan.MADALYA_AD[harf], Vector2(ORTA, 108), Meydan.MADALYA_RENK[harf])
		_text(root, "SÜRE %s" % Meydan.sure_yazi(kare), Vector2(ORTA, 124), Color("fff2a0"))
		if not gecerli:
			_text(root, "KREDİ İÇİN İNTERNET GEREKİR", Vector2(ORTA, 138), Color("ffb060"))
		elif yeni:
			_text(root, "YENİ REKOR!", Vector2(ORTA, 138), Color("ffb060"))
			if kr > 0:
				Ayar.kredi += kr
				Ayar.kaydet()
				_text(root, "+%d KREDİ" % kr, Vector2(ORTA, 149), Color("8fe0ff"))
		elif harf != "A":
			_text(root, "ALTIN İÇİN %s" % Meydan.sure_yazi(int(meydan_g.sure[0]) * 60), Vector2(ORTA, 138), Color("d6cdee"))
	else:
		_text(root, "GÖREV BAŞARISIZ", Vector2(ORTA, 78), Color("ff6a5a"), true)
		_text(root, neden, Vector2(ORTA, 112), Color("fff2a0"))
		_dusuren_yaz(root, 128)
	var dugmeli := layer.kur(root, [[Rect2(ORTA - 134, 188, 130, 30), "YENİDEN DENE", Girdi.START, true], [Rect2(ORTA + 4, 188, 130, 30), "ANA MENÜ", Girdi.SELECT, false]])
	var hint := _text(root, "" if dugmeli else "START: YENİDEN DENE    SELECT: MENÜ", Vector2(ORTA, 160))
	screen = layer
	add_child(layer)
	await _wait_frames(30)
	while true:
		await get_tree().physics_frame
		if screen != layer:
			return
		hint.visible = (frame >> 4) & 1 == 0
		var basilan: Variant = layer.al()
		var now: int = _read_input() | (basilan if basilan != null else 0)
		if _pressed_start() or basilan == Girdi.START:
			await _karart()
			if meydan_g.has("yerel_gun") and meydan_g.yerel_gun!=Gunluk1160.bugun():
				_gunluk_sayfa()
				return
			if str(meydan_g.id).begins_with("gun_") or str(meydan_g.id).begins_with("hafta_"):
				meydan_g = Meydan.sec(Meydan.LISTE.size()-(7 if str(meydan_g.id).begins_with("gun_") else 6))
			if meydan_g.has("adet"):
				seri_kare = 0
				meydan_g.bolum = 1
				meydan_g.silah = "Y"
				level_i = 0
			_start_level()
			return
		if now & Girdi.SELECT:
			await _karart()
			if meydan_g.has("yerel_gun"):
				_gunluk_sayfa()
			else:
				_show_title("idman" if meydan_g.id == "idman" else "")
			return


## v5.5: puan en iyiler listesine giriyorsa ad girişi ekranı.
func _rekor(puan: int, bolum: int) -> void:
	if not Skor.siraya_girer(puan, _mod()):
		return
	var g := AdGirisi.new()
	g.puan = puan
	g.bolum = bolum
	g.mod = _mod()
	g.input_source = _read_input
	_sahne_ekle(g)
	var ad: String = await g.bitti
	Skor.kaydet(ad, puan, bolum, _mod())
	_clear_screen()


func _ending(surer := false) -> void:
	_bolumu_kapat()
	# v2.0: the credits roll (game/sahne/jenerik.gd)
	var j := Jenerik.new()
	j.puan = int(carry.get("score", 0))
	j.perde = Hikaye.perde(levels[clampi(level_i - 1, 0, levels.size() - 1)].n)
	j.input_source = _read_input
	screen = j
	add_child(j)
	perde.ac()
	await j.bitti
	if screen == j and not surer:
		_show_title()


func _message_screen(title: String, sub: String) -> void:
	var root := Node2D.new()
	_text(root, title, Vector2(ORTA, 100), Color("ff6a5a"))
	_text(root, sub, Vector2(ORTA, 120))
	screen = root
	add_child(root)


func _pressed_start() -> bool:
	return (_read_input() & Girdi.START) != 0 and (prev_input & Girdi.START) == 0


# -------------------------------------------------------------- input ----

## v5.44: telsiz konuşmaları yalnız hikâye modunda (test bayrağı --telsiz-test botta / arcade'de de açar).
func _telsiz_acik() -> bool:
	if args.has("magaza-goruntu"):
		return false
	if args.has("telsiz-test"):
		return true
	return Ayar.telsiz and oyun_modu == "hikaye" and bot == null


func _iki_oyuncu() -> bool:
	if yerel and (yerel.evde() or yerel.konuk()):
		return true
	if bot:
		return bot2 != null
	return Ayar.oyuncu_sayisi == 2 or args.has("iki-oyuncu")


## İki kişi oynarken bir oyuncunun tuşları: 1P klavyede kendi tuşları (Tuslar) ve ilk kol, 2P aşağıdaki tuşlar ve ikinci kol.
const TUSLAR_2P := {"right": [KEY_L], "left": [KEY_J], "down": [KEY_K], "up": [KEY_I], "jump": [KEY_U], "fire": [KEY_O],
	"dash": [KEY_P], "turbo": [KEY_Y], "start": [KEY_7], "select": [KEY_8]}


func _oyuncu_tuslari(i: int) -> int:
	var bits := 0
	var tablo: Dictionary = TUSLAR_2P if i == 1 else Tuslar.klavye
	for action in tablo:
		for k in tablo[action]:
			if Input.is_physical_key_pressed(k):
				bits |= ACTIONS[action]
	if i == 0:
		bits |= Dokunmatik.bitler      # v5.52: dokunmatik düğmeler yalnız 1. oyuncuyu sürer
	var pads := Input.get_connected_joypads()
	if i < pads.size():
		var dev: int = pads[i]
		for action in Tuslar.kol:
			for b in Tuslar.kol[action]:
				if Input.is_joy_button_pressed(dev, b):
					bits |= ACTIONS[action]
		var dp := {JOY_BUTTON_DPAD_RIGHT: Girdi.SAG, JOY_BUTTON_DPAD_LEFT: Girdi.SOL,
			JOY_BUTTON_DPAD_DOWN: Girdi.ASAGI, JOY_BUTTON_DPAD_UP: Girdi.YUKARI}
		for b in dp:
			if Input.is_joy_button_pressed(dev, b):
				bits |= dp[b]
		var ax := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
		var ay := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
		if ax > 0.5:
			bits |= Girdi.SAG
		elif ax < -0.5:
			bits |= Girdi.SOL
		if ay > 0.5:
			bits |= Girdi.ASAGI
		elif ay < -0.5:
			bits |= Girdi.YUKARI
		if Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) > 0.5 or Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT) > 0.5:
			bits |= Girdi.ATIL
	if bits & Girdi.SOL and bits & Girdi.SAG:
		bits &= ~(Girdi.SOL | Girdi.SAG)
	if bits & Girdi.YUKARI and bits & Girdi.ASAGI:
		bits &= ~(Girdi.YUKARI | Girdi.ASAGI)
	return bits


func _read_input2() -> int:
	if yerel and (yerel.evde() or yerel.konuk()):
		if dunya and dunya.girdiler.size()>1:
			dunya.girdiler[1].hedef = yerel.nisan
		return yerel.tuslar
	if bot2:
		var t2 := Olcum.basla()
		var b2: int = bot2.input(_aktif_bolum())
		Olcum.bitir("BOT girdi", t2, 0.0)
		return b2
	if bot or pilot or not script_steps.is_empty():
		return 0
	return _oyuncu_tuslari(1)


func _read_input() -> int:
	if yerel and (yerel.evde() or yerel.konuk()):
		return yerel.bir
	if is_instance_valid(gun_kosu) and gun_kosu.surer():
		return gun_kosu.bir
	if bot:
		var t1 := Olcum.basla()
		var b1: int = bot.input(_aktif_bolum())
		Olcum.bitir("BOT girdi", t1, 0.0)
		return b1
	if pilot:
		return pilot.input(_aktif_bolum())
	if not script_steps.is_empty():
		return script_held
	if dunya and is_instance_valid(dunya) and dunya.oyuncular.size() > 1 and not dunya.tamam:
		return _oyuncu_tuslari(0)
	var bits := 0
	for action in ACTIONS:
		if Input.is_action_pressed(action):
			bits |= ACTIONS[action]
	if bits & Girdi.SOL and bits & Girdi.SAG:
		bits &= ~(Girdi.SOL | Girdi.SAG)
	if bits & Girdi.YUKARI and bits & Girdi.ASAGI:
		bits &= ~(Girdi.YUKARI | Girdi.ASAGI)
	return bits


# ----------------------------------------------------------- test bot ----

## Oynanan bölüm (eski Level ya da v5 Dunya), yoksa null.
func _aktif_bolum():
	if dunya and is_instance_valid(dunya):
		return dunya
	return null


func _bot_kur() -> void:
	bot = Bot.new(int(args.get("tohum", "1")))
	if args.has("iki-oyuncu") or Ayar.oyuncu_sayisi == 2:
		# v3.6 co-op: a second bot plays player 2 at the same time
		bot2 = Bot.new(int(args.get("tohum", "1")) + 7)
		bot2.no = 2
	bot_gercek = args.has("gercek")
	var hiz := clampi(int(args.get("hiz", "1")), 1, 16)
	Engine.physics_ticks_per_second = 60 * hiz
	Engine.max_physics_steps_per_frame = maxi(8, hiz * 2)
	# v5 motoru süreyle (delta) çalışır: hızlandırmak için zaman ölçeği
	# (bir fizik karesi yine 1/60 s olsun)
	Engine.time_scale = hiz
	var kok := ""
	if args.has("rapor"):
		kok = str(args.rapor)
	elif not OS.has_feature("editor"):
		kok = OS.get_executable_path().get_base_dir().path_join("test_raporu")
	else:
		kok = ProjectSettings.globalize_path("user://test_raporu")
	var ad := Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	var klasor := kok.path_join(ad)
	if DirAccess.make_dir_recursive_absolute(klasor) != OK:
		klasor = ProjectSettings.globalize_path("user://test_raporu").path_join(ad)
	denetci = Denetci5.new(klasor, SURUM)
	denetci.bot = bot
	denetci.hiz = hiz
	denetci.mod = "gerçek (canlar sayılır)" if bot_gercek else "ölümsüz"
	if args.has("bot-sure"):
		denetci.sure_siniri = int(float(args["bot-sure"]) * 3600)
	bot.denetci = denetci
	if bot2:
		bot2.denetci = denetci
		denetci.mod += ", 2 oyuncu (iki bot)"
	for i in levels.size():
		bot_bolumler.append(levels[i].n)
	if args.has("bolumler"):
		bot_bolumler = []
		for n in str(args.bolumler).split(",", false):
			bot_bolumler.append(int(n))
	print("TEST BOTU: bölümler %s, hız %dx, rapor %s" % [str(bot_bolumler), hiz, klasor])
	if args.has("kosu"):
		_kosu_baslat(int(args.kosu))
	elif not _bot_bolume_gec(0):
		_bot_bitir()


## Starts the first level in bot_bolumler from position `sira` on that
## exists. False when there is none left.
func _bot_bolume_gec(sira: int) -> bool:
	for j in range(sira, bot_bolumler.size()):
		for i in levels.size():
			if levels[i].n == bot_bolumler[j]:
				# Aynı tohumla ilgili bölümü tek başına da karşılaştırabilmek için
				# dünyanın rastgele seçimlerini ve iki pilotu birlikte başlat.
				if args.has("tohum"):
					var taban := int(args.tohum)
					seed(taban + 1009 * int(levels[i].n))
					bot = Bot.new(taban)
					bot.denetci = denetci
					denetci.bot = bot
					if bot2:
						bot2 = Bot.new(taban + 7)
						bot2.no = 2
						bot2.denetci = denetci
				level_i = i
				_start_level()
				return true
	return false


func _bot_bolum_bitti(result: String) -> void:
	var lv = _aktif_bolum()
	# v5.37: --denge-rapor DOSYA: bölüm başına bir JSON satırı (araclar/denge/olc.sh)
	if args.has("denge-rapor") and lv != null and not denetci.b.is_empty():
		var f := FileAccess.open(str(args["denge-rapor"]), FileAccess.READ_WRITE if FileAccess.file_exists(str(args["denge-rapor"])) else FileAccess.WRITE)
		if f:
			f.seek_end()
			f.store_line(JSON.stringify(denetci.denge_satiri(lv, result)))
			f.close()
	denetci.bolum_bitti(lv, result)
	carry = lv.sonraki_icin() if result == "clear" and lv else {}
	resume = {}
	var n: int = levels[level_i].n
	await _wait_frames(90)
	var sira := bot_bolumler.find(n) + 1
	if _bot_bitti:
		return
	if not _bot_bolume_gec(sira):
		_bot_bitir()


var _bot_bitti := false


## Esc / Select while the bot plays: stop and write the report so far.
func _bot_durdur() -> void:
	if _bot_bitti:
		return
	var lv = _aktif_bolum()
	if lv and not lv.tamam:
		lv.tamam = true
		denetci.bolum_bitti(lv, "durduruldu")
	_bot_bitir()


func _bot_bitir() -> void:
	if _bot_bitti:
		return
	_bot_bitti = true
	_bolumu_kapat()
	var yol: String = denetci.rapor_yaz()
	var tam := ProjectSettings.globalize_path(yol)
	print("TEST BOTU RAPORU: " + tam)
	var root := Node2D.new()
	root.add_child(CizHD.fon(1, Color(0.5, 0.48, 0.6)))
	_text(root, "TEST BOTU BİTTİ", Vector2(ORTA, 70), Color("fff2a0"), true)
	_text(root, "RAPOR TARAYICIDA AÇILIYOR", Vector2(ORTA, 110))
	_text(root, "test_raporu klasöründe index.html", Vector2(ORTA, 130), Color("a890d0"))
	screen = root
	add_child(root)
	if DisplayServer.get_name() != "headless" and not args.has("acma"):
		OS.shell_open(tam)
		await _wait_frames(240)
	_olcum_yaz()
	get_tree().quit()


# ------------------------------------------------------------ testing ----

func _load_script(path: String) -> void:
	var names := {"A": Girdi.ZIPLA, "B": Girdi.ATES, "SELECT": Girdi.SELECT, "START": Girdi.START, "C": Girdi.ATIL,
		"UP": Girdi.YUKARI, "DOWN": Girdi.ASAGI, "LEFT": Girdi.SOL, "RIGHT": Girdi.SAG, "T": Girdi.TURBO | Girdi.ATES}
	for line in FileAccess.get_file_as_string(path).split("\n"):
		line = line.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts := line.split(" ", false)
		var bits := 0
		if parts.size() > 1 and parts[1] != "-":
			for n in parts[1].split("+"):
				bits |= names.get(n.to_upper(), 0)
		script_steps.append([int(parts[0]), bits])
	if script_steps.is_empty():
		script_steps.append([0, 0])


# v5.19: ağaca giren her CanvasItem'ın fizik ara değerlemesi, düğüm yerine
# yerleştirildikten sonra (call_deferred) sıfırlanır; (0,0)'dan kaymasın.
func _ara_deger_sifirla_sonra(n: Node) -> void:
	if n is CanvasItem:
		_ara_deger_sifirla.call_deferred(n)
	# Eşli oyunda ve günün koşusunda durdurulan cisim fizik uzayından çıkıp yeniden girmesin: çarpışma sırası değişirdi.
	if Kayit.ag_aktif and n is CollisionObject2D:
		n.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE


func _ara_deger_sifirla(n) -> void:
	if is_instance_valid(n) and n.is_inside_tree():
		n.reset_physics_interpolation()


# --olcum DOSYA: her fizik karesi için [kare, ms, 0, düğüm sayısı, düşman
# sayısı] satırı, DOSYA.olay'a Olcum'un eşik üstü olayları yazılır.
var _olcum: Array = []
var _olcum_dosya := ""
var _olcum_son := 0
var dusman_denet: DusmanDenet


# Koşu bitince hem --dusman-denet raporunu hem --olcum dosyalarını yazar.
func _olcum_yaz() -> void:
	if dusman_denet:
		dusman_denet.yaz()
	if _olcum_dosya == "":
		return
	var f := FileAccess.open(_olcum_dosya, FileAccess.WRITE)
	for r in _olcum:
		f.store_line("%d,%.3f,%.3f,%d,%d" % r)
	f.close()
	var g := FileAccess.open(_olcum_dosya + ".olay", FileAccess.WRITE)
	for o in Olcum.olaylar:
		g.store_line("%d,%.2f,%s" % o)
	g.close()


func _physics_process(_delta: float) -> void:
	# v5.33 test: --hemen-bitir F: F. karede açık bölümü bitirir (geçiş akışını denemek için)
	if args.has("hemen-bitir") and frame == int(args["hemen-bitir"]) and dunya != null and is_instance_valid(dunya):
		dunya.bolum_bitti()
	# --olcum: kare süresi kaydı (Olcum'u açar).
	if _olcum_dosya != "":
		Olcum.acik = true
		Olcum.kare = frame
		if OS.is_stdout_verbose():
			print("@@KARE ", frame)
		var simdi := Time.get_ticks_usec()
		_olcum.append([frame, (simdi - _olcum_son) / 1000.0, 0.0,
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			get_tree().get_nodes_in_group("dusman").size()])
		_olcum_son = simdi
	# Ekranın altındaki mod yazısı: arcade'de puan çarpanı (sarıdan turuncuya),
	# meydan okumada geçen süre ve o anki madalya (son 10 sn kırmızı yanıp söner).
	if _mod_yazi and is_instance_valid(_mod_yazi) and dunya and is_instance_valid(dunya):
		if oyun_modu == "arcade":
			_mod_yazi.text = "x%.1f" % dunya.carpan
			_mod_yazi.color = Color("fff2a0").lerp(Color("ff7040"), (dunya.carpan - 1.0) / 4.0)
		elif not dunya.tamam and dunya.mevzi:
			_mod_yazi.text = dunya.mevzi.durum()
			_mod_yazi.color = Color("a6ffea") if dunya.mevzi.mola>0 else Color("ffdb82")
		elif is_instance_valid(gun_kosu):
			_mod_yazi.text = gun_kosu.yazi()
		elif not dunya.tamam:
			var kalan: int = int(meydan_g.sure[2]) * 60 - dunya.frame - seri_kare
			var m := Meydan.madalya(meydan_g, dunya.frame+seri_kare)
			_mod_yazi.text = "%s  %s" % [Meydan.sure_yazi(dunya.frame+seri_kare), Dil.cevir(Meydan.MADALYA_AD[m])]
			if meydan_g.id=="tur":
				_mod_yazi.text = "%d/%d   "%[meydan_g.bolum,meydan_g.adet] + _mod_yazi.text
			elif meydan_g.id == "idman":
				_mod_yazi.text = Meydan.sure_yazi(dunya.frame)
			elif meydan_g.id=="dene":
				_mod_yazi.text = "DENEME: %d SN" % ceili(kalan / 60.0)
			_mod_yazi.color = Color("ff6a5a") if kalan < 600 and Erisim.bit(frame, 3) else Meydan.MADALYA_RENK[m]
	prev_input = _read_input() if frame > 0 else 0
	while script_next < script_steps.size() and script_steps[script_next][0] <= frame:
		script_held = script_steps[script_next][1]
		script_next += 1
	# v5.41 test: --vur-kare N (N. karede ölümcül olmayan vuruş), --ol-kare N (N. karede ölümcül vuruş)
	if dunya and is_instance_valid(dunya) and not dunya.oyuncular.is_empty():
		if args.has("vur-kare") and frame == int(args["vur-kare"]):
			dunya.oyuncular[0].koruma = 0.0
			dunya.oyuncular[0].vur("test")
		if args.has("ol-kare") and frame == int(args["ol-kare"]):
			dunya.oyuncular[0].koruma = 0.0
			dunya.oyuncular[0].can.kalan = 1
			dunya.oyuncular[0].vur("test")
	if bot and Input.is_action_just_pressed("select"):
		_bot_durdur()
	if bot and dunya and is_instance_valid(dunya) and not dunya.tamam:
		var t_d := Olcum.basla()
		denetci.kare(dunya)
		Olcum.bitir("BOT girdi", t_d, 0.0)
		if denetci.sure_doldu(dunya):
			denetci.bulgu(dunya, "BÖLÜM SÜRE İÇİNDE BİTMEDİ", Denetci5.HATA,
				"Bot bölümü %d dakikada bitiremedi; sıradaki bölüme geçiliyor." % (denetci.sure_siniri / 3600),
				dunya.oyuncular[0].global_position)
			dunya.tamam = true
			_on_finished("sure")
	if trace_file and dunya and is_instance_valid(dunya) and not dunya.oyuncular.is_empty():
		var p = dunya.oyuncular[0]
		trace_file.store_line("%d,%.3f,%.3f,%.1f,%.1f,%d,%d,%s" % [frame, p.global_position.x, p.global_position.y,
			dunya.cam.x, dunya.cam.y, p.yuzey, int(p.is_on_floor()), p.dm.ad])
	frame += 1


var _butce1180 := preload("res://game/goruntu_butcesi.gd").new()
func _process(_delta: float) -> void:
	_butce1180.izle(is_instance_valid(dunya) and not dunya.duraklatildi and not dunya.tamam and not bot)
	if shot_dir != "" and shot_every > 0 and frame - _son_shot >= shot_every and frame > 0:
		# v5.20: görüntü adına bölüm numarası eklenir; pencerenin tamamı (gösterge dahil) çekilir.
		_son_shot = frame
		var ad := "b%02d_f_%05d.png" % [level_i + 1, frame]
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_png(shot_dir.path_join(ad))
	if frames_limit >= 0 and frame >= frames_limit:
		_olcum_yaz()
		if dunya and is_instance_valid(dunya):
			var o = dunya.oyuncular[0]
			print("RESULT frame=%d level=%d player=(%.2f,%.2f) state=%s lives=%d cam=(%.0f,%.0f) deaths=%d score=%d silah=%d done=%s" % [
				frame, dunya.bolum_no, o.global_position.x, o.global_position.y, o.dm.ad, o.canlar,
				dunya.cam.x, dunya.cam.y, dunya.olum, dunya.puan, o.silah_no, str(dunya.tamam)])
		get_tree().quit()
