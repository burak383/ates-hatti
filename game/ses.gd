## Sound effects and music (autoload "Ses").
## Effects are res://assets/sfx/<name>.wav, songs res://assets/music/<name>.ogg;
## both are made by araclar/ses/*.py and can be replaced with any wav / ogg.
extends Node

## game event -> effect file
const EFEKT := {
	# v5.35: her silahın kendi gerçekçi atış sesi (araclar/ses/efektler.py). Eski
	# ates_* dosyaları yerinde duruyor (eski adlarla çağıran olursa diye).
	"fire_0": "tufek_atis", "fire_1": "makineli_atis", "fire_2": "pompali_atis",
	"fire_3": "lazer_vinla", "fire_4": "alev_puskurtme", "fire_5": "gudumlu_atis", "fire_6": "roket_firlat",
	"fire_7": "simsek_cat", "fire_8": "sekme_atis", "kovan": "kovan_tingirti", "zincir": "zincir",
	"hit": "kalkan_sekme", "enemy_down": "vurus", "explosion": "patlama",
	"big_explosion": "buyuk_patlama", "player_death": "olum", "power_up": "silah_al",
	"pause": "duraklat", "turret": "taret", "warning": "uyari", "land": "inis_bot_1", "weapon": "silah_degis", "step": "ayak_1",
	"menu": "menu", "start": "basla", "door": "kapi", "enemy_fire": "dusman_ates", "player_hurt": "hasar", "checkpoint": "kontrol",
	"extra_life": "ekstra_can", "dive": "dalis", "dash": "atil", "charge": "sarj",
	"cannon": "top_atis", "gas": "gaz", "punch": "yumruk", "scythe": "tirpan", "part_hit": "parca", "acid": "asit", "yazi": "yazi",
	# v3.7
	"slam": "carpma", "belt": "bant", "lift": "asansor", "lift_stop": "durak", "ladder": "merdiven",
	"creature_jump": "zipla_d", "task": "gorev",
	# v4.0
	"overheat": "asiri_isi", "vent": "isi_dalga",
	# v5.20: ışık sütunuyla doğuş (Oyuncu / asker kapısı ışınlanması)
	"dogus": "dogus",
	# v5.32: gerçekçi isabet / ölüm sesleri (araclar/ses/efektler.py). "hit" artık
	# zırhtan / kalkandan sekme; hasar sesi yüzeye göre (Isabet.ses_hasar / ses_olum).
	"hit_metal": "isabet_metal", "hit_organic": "isabet_organik",
	"enemy_down_metal": "olum_robot", "enemy_down_organic": "olum_organik",
	# 12.25: patronların kendi sesleri
	"biyo_nabiz": "biyo_nabiz", "lazer_dolum": "lazer_dolum", "gok_vurus": "gok_vurus", "tas_kapi": "tas_kapi",
	"buhar_duduk": "buhar_duduk", "vrak": "vrak", "kukreme": "kukreme", "bip_kur": "mayin_bip",
	"jet_gecis": "jet_gecis", "su_fiskirma": "su_fiskirma",
	"bocek_cir": "bocek_cir", "zihin_dalga": "zihin_dalga", "derin_inilti": "derin_inilti", "robot_kukre": "robot_kukre",
	# 13.1: dron atışları
	"dron_gozcu": "dron_gozcu", "dron_sahin": "dron_sahin", "dron_ari": "dron_ari", "dron_kure": "dron_kure", "dron_ejder": "dron_ejder", "dron_ufo": "dron_ufo",
	"agac_gicirti": "agac_gicirti", "dev_kukre": "dev_kukre", "dalga_kabar": "dalga_kabar",
}
## v5.32: her çalışta küçük rastgele perde (+-%5) ve ses düzeyi (+-1 dB) sapması
## uygulanır, böylece art arda aynı ses makine gibi tekrarlanmaz. Bu efektler
## (arayüz, müzikal, uyarı sesleri) hep aynı çalar.
## v5.53: bir olay birden çok dosyaya bağlıysa her çalışta farklı olan seçilir (art arda aynısı gelmez).
const CESIT := {"step": ["ayak_1", "ayak_2", "ayak_3"], "land": ["inis_bot_1", "inis_bot_2"]}
const SABIT := ["menu", "basla", "duraklat", "kontrol", "ekstra_can", "silah_al", "uyari", "gorev",
	"yazi", "dogus", "asiri_isi", "isi_dalga", "sarj"]
const PERDE_SAPMA := 0.05
## v5.35: bazı efektlerde perde sapması daha geniş (kovan tıngırtısı her seferinde
## başka bir kovan gibi ses versin).
const PERDE_OZEL := {"kovan_tingirti": 0.22, "makineli_atis": 0.04}
const DUZEY_SAPMA := 1.0
const VOICES := 8

var players: Array[AudioStreamPlayer] = []
var started: Array[int] = []
var music: AudioStreamPlayer
signal yerel_efekt(ad:String)
var current := ""
var studyo := preload("res://game/studyo.gd").new()
var patron_evre := 0
var cache := {}
var muted := false
var sfx_volume_db := -4.0
var music_volume_db := -8.0


var loops := {}
# v5.32: ses sapması için ayrı üreteç: oyunun tohumlu rastgeleliğini (test botu) etkilemesin
var _rng := RandomNumberGenerator.new()
var _son_perde := {}    # efekt dosyası -> son çalışın perdesi


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	muted = OS.get_cmdline_user_args().has("--sessiz")
	# volumes: kontroller.cfg [ses] or the AYARLAR menu (see Ayar)
	sfx_volume_db = Ayar.db(Ayar.ses_efekt)
	music_volume_db = Ayar.db(Ayar.ses_muzik)
	if FileAccess.file_exists("res://assets/music/dongu.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/music/dongu.json"))
		if d is Dictionary:
			loops = d
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = sfx_volume_db
		add_child(p)
		players.append(p)
		started.append(0)
	music = AudioStreamPlayer.new()
	music.volume_db = music_volume_db
	add_child(music)
	_sonen = AudioStreamPlayer.new()    # v5.20: şarkı geçişinde sönen oynatıcı
	add_child(_sonen)
	if not muted:
		studyo.kur(self,music,_sonen)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _stream(path: String) -> AudioStream:
	if cache.has(path):
		return cache[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		var t := Olcum.basla()    # v5.19: yavaş yüklemeler --olcum ile yakalanır
		s = load(path)
		Olcum.bitir("ses yukle " + path.get_file(), t, 0.5)
	cache[path] = s
	return s


## Plays a game event's effect (see EFEKT) or an effect file by name.
## `perde` > 0: sabit perde çarpanı (ör. kısa "madeni para" tınısı için görev sesi yükseltilir).
func play(event: String, perde := 0.0, yon := 0) -> void:
	yerel_efekt.emit(event)
	if muted:
		return
	var file: String = EFEKT.get(event, event)
	if file == "":
		return
	if CESIT.has(event):
		file = _cesit_sec(event)
	var s := _stream("res://assets/sfx/%s.wav" % file)
	if s == null:
		return
	var now := Time.get_ticks_msec()
	var kanal := studyo.kanal(event,yon)
	# the same effect restarts on its own voice instead of piling up
	var pick := -1
	for i in VOICES:
		if players[i].playing and players[i].stream == s and players[i].bus == kanal:
			if now - started[i] < 30:
				return
			pick = i
			break
	if pick < 0:
		var oldest := 0
		for i in VOICES:
			if not players[i].playing:
				pick = i
				break
			if started[i] < started[oldest]:
				oldest = i
		if pick < 0:
			pick = oldest
	players[pick].bus = kanal
	players[pick].stream = s
	if file in SABIT:
		players[pick].pitch_scale = 1.0
		players[pick].volume_db = sfx_volume_db
	else:
		players[pick].pitch_scale = _perde_sec(file)
		players[pick].volume_db = sfx_volume_db + _rng.randf_range(-DUZEY_SAPMA, DUZEY_SAPMA)
	if perde > 0.0:
		players[pick].pitch_scale = perde * (_rng.randf_range(0.977,1.023) if event.begins_with("fire_") else 1.0)
	players[pick].play()
	started[pick] = now


var _son_cesit := {}


## v5.62: ilk çalışta yükleme takılması olmasın diye efektleri önceden önbelleğe alır.
func onyukle(olaylar: Array) -> void:
	for o in olaylar:
		var f: String = EFEKT.get(o, o)
		if CESIT.has(o):
			for g in CESIT[o]:
				_stream("res://assets/sfx/%s.wav" % g)
		elif f != "":
			_stream("res://assets/sfx/%s.wav" % f)



func _cesit_sec(olay: String) -> String:
	var l: Array = CESIT[olay]
	var son: int = _son_cesit.get(olay, -1)
	var i := _rng.randi() % l.size()
	if i == son:
		i = (i + 1) % l.size()
	_son_cesit[olay] = i
	return l[i]


## v5.32: aynı efektin ardışık iki çalışı en az 0.02 perde farkıyla ayrılır.
func _perde_sec(dosya: String) -> float:
	var son: float = _son_perde.get(dosya, 1.0)
	var p := 1.0
	var sapma: float = PERDE_OZEL.get(dosya, PERDE_SAPMA)
	for i in 4:
		p = 1.0 + _rng.randf_range(-sapma, sapma)
		if absf(p - son) >= 0.02:
			break
	_son_perde[dosya] = p
	return p


## 13.8: bölümde çalabilecek bütün şarkılar; patron çıkınca diskten okumak oyunu 50-250 ms durduruyordu.
func bolum_sarkilari(turler: Array, muzik: String, patron: String) -> Array[String]:
	var l: Array[String] = []
	if not muted:
		for ad: String in turler + [muzik, patron, patron + OFKE_EK, patron + "_son", "bolum_sonu", "oyun_bitti"]:
			var y := "res://assets/music/%s.ogg" % ad
			if ResourceLoader.exists(y) and not y in l:
				l.append(y)
	return l


## Starts a song (loops unless `loop` is false). Same song keeps playing.
## v5.33: `from_pos` (sn) şarkıyı o konumdan başlatır (ara patrondan dönüş).
func song(name: String, loop := true, from_pos := 0.0) -> void:
	if muted or name == current and music.playing:
		return
	current = name
	_son_vurgu = -1
	patron_evre = 0
	_ofke_bekle = false
	_gir_sure = 0.0
	print("V5 SES sarki %s konum=%.2f" % [name, from_pos])     # v5.33: test izi
	var s := _stream("res://assets/music/%s.ogg" % name)
	if s == null:
		music.stop()
		return
	_dongu_ayarla(s, name, loop)
	_muzik_gecisi()    # çalan şarkı sönmeye bırakılır, yenisi boşalan oynatıcıda başlar
	music.stream = s
	music.volume_db = music_volume_db
	music.play(from_pos)


# v5.33: şarkının döngü noktasını dongu.json'dan uygular (song / ofke geçişi ortak).
func _dongu_ayarla(s: AudioStream, name: String, loop: bool) -> void:
	if s is AudioStreamOggVorbis:
		s.loop = loop
		var info = loops.get(name, {})
		if info is Dictionary and info.get("dongu_basi") != null:
			s.loop_offset = float(info.dongu_basi)


# v5.20: müzik bıçak gibi kesilmez. Çalan şarkı `_sonen` oynatıcısına devredilir
# ve MUZIK_SONME saniyede (_process'te) -50 dB sönerken `music` yeni şarkıyı
# çalar. Duraklatılmış / çalmayan müzikte devredilecek bir şey yoktur.
const MUZIK_SONME := 0.45
var _sonen: AudioStreamPlayer    # sönmekte olan eski şarkının oynatıcısı


# İki oynatıcının rolünü değiştirir (music <-> _sonen).
func _muzik_gecisi() -> void:
	if not music.playing or music.stream_paused:
		return
	_sonen.stop()
	var t := music
	music = _sonen
	_sonen = t


var _ritim: AudioStreamPlayer
var _bas: AudioStreamWAV
var _zil: AudioStreamWAV
var _son_vurgu := -1
var _yogun := 0.0

func _vurmali(zil:bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var dizi := PackedByteArray()
	var adet := 1850 if zil else 4500
	dizi.resize(adet*2)
	var faz := 0.0
	for i in adet:
		var t := i/22050.0
		faz += TAU*(51.0+104*exp(-t*42))/22050.0
		var dalga := sin(faz)
		if zil:
			dalga = (sin(t*26701)+sin(t*29451)+sin(t*16218))*0.24
		dizi.encode_s16(i*2,roundi(dalga*exp(-t*(75 if zil else 24))*22400))
	wav.data = dizi
	return wav

func vurgu(aktif:bool) -> void:
	if muted or not music.playing or music.stream_paused or not loops.has(current):
		return
	if _ritim==null:
		_ritim = AudioStreamPlayer.new()
		add_child(_ritim)
		if studyo.hazir:
			_ritim.bus = studyo.MUZIK
		_bas = _vurmali(false)
		_zil = _vurmali(true)
	_yogun = move_toward(_yogun,1.0 if aktif else 0.0,0.03 if aktif else 0.012)
	var bilgi: Dictionary = loops[current]
	if bilgi.get("dongu_basi")==null:
		return
	var baslangic := float(bilgi.dongu_basi)
	var olcu := float(bilgi.get("olcu",baslangic/2.0))
	if olcu<=0 or music.get_playback_position()<baslangic:
		return
	var sira := int(fposmod(music.get_playback_position()-baslangic,olcu)*8.0/olcu)
	if _son_vurgu==sira:
		return
	_son_vurgu = sira
	studyo.vurus(sira,_yogun,patron_evre,music_volume_db)
	if _yogun<0.15 or (sira%2==1 and _yogun<0.8):
		return
	# Tehlike yükselirken senkoplu bas ve açık/kapalı zil ayrımı.
	var guclu := sira%4==0 or (_yogun>0.82 and sira in [3,6])
	_ritim.pitch_scale = (0.87 if sira==6 else 1.0) if guclu else (1.18 if sira%2 else 0.94)
	_ritim.stream = _bas if guclu else _zil
	_ritim.volume_db = music_volume_db - 20 + 11*_yogun
	_ritim.play()


func _process(delta: float) -> void:
	studyo.guncelle(delta)
	if _sonen != null and _sonen.playing:
		_sonen.volume_db -= 50.0 * delta / MUZIK_SONME
		if _sonen.volume_db < music_volume_db - 50.0:
			_sonen.stop()
	if _gir_sure > 0.0 and not music.stream_paused:    # v5.33: öfke sürümü yumuşak girer
		_gir_t += delta
		var k := clampf(_gir_t / _gir_sure, 0.0, 1.0)
		music.volume_db = music_volume_db - 14.0 * (1.0 - k)
		if k >= 1.0:
			_gir_sure = 0.0
	if _ofke_bekle:
		_ofke_yokla()


# ------------------------------------------- v5.33: patron ve ara patron müziği ----
# Patron şarkısı patronNN = [1 ölçülük giriş vuruşu (sting)] + 24 ölçülük döngü;
# dongu.json'daki dongu_basi sting'in süresidir, bu yüzden song() sting'i bir kez
# çalar, ardından temayı döngüler. `patronNN_ofke` aynı uzunlukta ve tempoda,
# yoğunlaştırılmış sürümdür: PatronTemel canı %30'un altına inince ofke_gecisi()
# çağırır, çalan şarkıdan AYNI KONUMDA, bir sonraki ölçü başında geçilir
# (MUZIK_SONME ile çapraz geçiş; yeni sürüm 0.3 sn'de yükselir).
const OFKE_EK := "_ofke"
var _ofke_bekle := false      # geçiş bir sonraki ölçü başını bekliyor
var _ofke_onceki := 0.0       # önceki karedeki ölçü içi oran (0-1)
var _gir_sure := 0.0          # yeni şarkının yumuşak giriş süresi (sn); 0 = kapalı
var _gir_t := 0.0
var _ara_donus := ""          # ara patron bitince dönülecek şarkı
var _ara_konum := 0.0         # ... ve onun kaldığı konum (sn)


## Şu an çalan patron şarkısının öfke sürümüne geç (yoksa hiçbir şey yapma).
func ofke_gecisi() -> void:
	if muted or _ofke_bekle or current == "" or current.ends_with(OFKE_EK) or not music.playing:
		return
	if not ResourceLoader.exists("res://assets/music/%s%s.ogg" % [current, OFKE_EK]):
		return
	print("V5 SES ofke istendi: %s" % current)     # v5.33: test izi
	var info = loops.get(current, {})
	if info is Dictionary and info.get("olcu") != null:
		_ofke_bekle = true                 # ölçü başını bekle (_process -> _ofke_yokla)
		_ofke_onceki = _olcu_orani()
	else:
		_ofke_gec(music.get_playback_position())


# Çalan şarkıda ölçü içindeki konum oranı (0-1). Sting de bir ölçüdür.
func _olcu_orani() -> float:
	var info = loops.get(current, {})
	var olcu := float(info.get("olcu", 1.0))
	var bas := float(info.get("dongu_basi", 0.0))
	return fposmod(music.get_playback_position() - bas, olcu) / olcu


func _ofke_yokla() -> void:
	if not music.playing:
		_ofke_bekle = false
		return
	if music.stream_paused:
		return
	var f := _olcu_orani()
	if f < _ofke_onceki - 0.5:             # oran 1'den 0'a sardı: ölçü başı
		_ofke_bekle = false
		_ofke_gec(music.get_playback_position())
	_ofke_onceki = f


func _ofke_gec(konum: float) -> void:
	var yeni := current + OFKE_EK
	var s := _stream("res://assets/music/%s.ogg" % yeni)
	if s == null:
		return
	print("V5 SES %s -> %s konum=%.2f" % [current, yeni, konum])
	current = yeni
	_dongu_ayarla(s, yeni, true)
	_muzik_gecisi()
	music.stream = s
	_gir_sure = 0.3
	_gir_t = 0.0
	music.volume_db = music_volume_db - 14.0
	music.play(konum)


## Ara patron savaşı başladı: bölüm şarkısının konumu saklanır, ara patronun teması
## (`ara_<tur>`, ör. ara_kaya) çalar. Teması yoksa çalan şarkı sürer.
func ara_baslat(tur: String) -> void:
	if muted or not ResourceLoader.exists("res://assets/music/%s.ogg" % tur):
		return
	if not current.begins_with("ara_"):
		_ara_donus = current
		_ara_konum = music.get_playback_position() if music.playing else 0.0
	song(tur)


## Ara patron yenildi: `sarki` (bölüm şarkısı) kaldığı yerden geri gelir.
func ara_bitir(sarki: String) -> void:
	var konum := 0.0
	if _ara_donus == sarki:
		konum = _ara_konum
	_ara_donus = ""
	song(sarki, true, konum)


func pause_song(on: bool) -> void:
	music.stream_paused = on
	_sonen.stream_paused = on
	if studyo.hazir:
		studyo.vurucu.stream_paused = on
		studyo.ikaz.stream_paused = on
	if _ritim:
		_ritim.stream_paused = on


var kapaniyor := false

func guvenli_cikis() -> void:
	if kapaniyor:
		return
	kapaniyor = true
	studyo.kes(studyo.okuyan)
	var sessiz := muted
	muted = true
	set_process(false)
	for kanal in get_children():
		if kanal is AudioStreamPlayer:
			kanal.stream_paused = false
			kanal.stop()
			kanal.stream = null
	if not sessiz:
		get_tree().paused = true
		# --fixed-fps fizik saatini hızlandırsa da ses sürücüsü gerçek zamanda kapanır.
		var bitis := Time.get_ticks_msec()+420
		while Time.get_ticks_msec()<bitis:
			await get_tree().process_frame
	get_tree().quit()


func stop_song() -> void:
	if studyo.hazir:
		studyo.vurucu.stop()
	if _ritim:
		_ritim.stop()
	_yogun = 0.0
	current = ""
	_muzik_gecisi()
	music.stop()


## Applies the volumes chosen in the AYARLAR menu.
func ayarla() -> void:
	sfx_volume_db = Ayar.db(Ayar.ses_efekt)
	music_volume_db = Ayar.db(Ayar.ses_muzik)
	if studyo.hazir:
		if Ayar.ses_efekt == 0:
			studyo.ikaz.stop()
		if Ayar.ses_muzik == 0:
			studyo.vurucu.stop()
			_sonen.stop()
			if _ritim:
				_ritim.stop()
	if not Ayar.telsiz_sesi or Ayar.ses_efekt == 0:
		studyo.kes(studyo.okuyan)
	for p in players:
		p.volume_db = sfx_volume_db
	music.volume_db = music_volume_db
	for ad in _ortam:
		_ortam[ad][0].volume_db = sfx_volume_db + _ortam[ad][1]


# ------------------------------------------- v5.1: ortam sesleri (döngü) ----

var _ortam := {}                 # ad -> [AudioStreamPlayer, kendi düzeyi (dB)]


## Sürekli çalan bir ortam sesi (yağmur...): assets/sfx/<ad>.wav döngüde.
## `duzey`: efekt sesine göre (dB); ortam_duzey ile değişir.
func ortam(ad: String, duzey := 0.0) -> void:
	if muted or _ortam.has(ad):
		return
	var s := _stream("res://assets/sfx/%s.wav" % ad)
	if s == null:
		return
	if s is AudioStreamWAV:
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		var kanal := 2 if s.stereo else 1
		var bayt := 2 if s.format == AudioStreamWAV.FORMAT_16_BITS else 1
		s.loop_end = s.data.size() / (kanal * bayt)
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = sfx_volume_db + duzey
	add_child(p)
	p.play()
	_ortam[ad] = [p, duzey]


func ortam_duzey(ad: String, duzey: float) -> void:
	if not _ortam.has(ad):
		return
	_ortam[ad][1] = duzey
	_ortam[ad][0].volume_db = sfx_volume_db + duzey


func ortam_dur(ad: String) -> void:
	if not _ortam.has(ad):
		return
	_ortam[ad][0].queue_free()
	_ortam.erase(ad)
