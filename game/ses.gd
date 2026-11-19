## Sound effects and music (autoload "Ses").
## Effects are res://assets/sfx/<name>.wav, songs res://assets/music/<name>.ogg;
## both are made by araclar/ses/*.py and can be replaced with any wav / ogg.
extends Node

## game event -> effect file
const EFEKT := {
	"fire_0": "ates_normal", "fire_1": "ates_makineli", "fire_2": "ates_yayilim",
	"fire_3": "ates_lazer", "fire_4": "ates_alev", "fire_5": "ates_makineli", "fire_6": "top_atis", "fire_7": "ates_simsek", "fire_8": "ates_sekme", "zincir": "zincir",
	"hit": "kalkan_sekme", "enemy_down": "vurus", "explosion": "patlama",
	"big_explosion": "buyuk_patlama", "player_death": "olum", "power_up": "silah_al",
	"pause": "duraklat", "turret": "taret", "warning": "uyari", "land": "",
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
}
## v5.32: her çalışta küçük rastgele perde (+-%5) ve ses düzeyi (+-1 dB) sapması
## uygulanır, böylece art arda aynı ses makine gibi tekrarlanmaz. Bu efektler
## (arayüz, müzikal, uyarı sesleri) hep aynı çalar.
const SABIT := ["menu", "basla", "duraklat", "kontrol", "ekstra_can", "silah_al", "uyari", "gorev",
	"yazi", "dogus", "asiri_isi", "isi_dalga", "sarj"]
const PERDE_SAPMA := 0.05
const DUZEY_SAPMA := 1.0
const VOICES := 8

var players: Array[AudioStreamPlayer] = []
var started: Array[int] = []
var music: AudioStreamPlayer
var current := ""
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
func play(event: String) -> void:
	if muted:
		return
	var file: String = EFEKT.get(event, event)
	if file == "":
		return
	var s := _stream("res://assets/sfx/%s.wav" % file)
	if s == null:
		return
	var now := Time.get_ticks_msec()
	# the same effect restarts on its own voice instead of piling up
	var pick := -1
	for i in VOICES:
		if players[i].playing and players[i].stream == s:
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
	players[pick].stream = s
	if file in SABIT:
		players[pick].pitch_scale = 1.0
		players[pick].volume_db = sfx_volume_db
	else:
		players[pick].pitch_scale = _perde_sec(file)
		players[pick].volume_db = sfx_volume_db + _rng.randf_range(-DUZEY_SAPMA, DUZEY_SAPMA)
	players[pick].play()
	started[pick] = now


## v5.32: aynı efektin ardışık iki çalışı en az 0.02 perde farkıyla ayrılır.
func _perde_sec(dosya: String) -> float:
	var son: float = _son_perde.get(dosya, 1.0)
	var p := 1.0
	for i in 4:
		p = 1.0 + _rng.randf_range(-PERDE_SAPMA, PERDE_SAPMA)
		if absf(p - son) >= 0.02:
			break
	_son_perde[dosya] = p
	return p


## Starts a song (loops unless `loop` is false). Same song keeps playing.
func song(name: String, loop := true) -> void:
	if muted or name == current and music.playing:
		return
	current = name
	var s := _stream("res://assets/music/%s.ogg" % name)
	if s == null:
		music.stop()
		return
	if s is AudioStreamOggVorbis:
		s.loop = loop
		var info = loops.get(name, {})
		if info is Dictionary and info.get("dongu_basi") != null:
			s.loop_offset = float(info.dongu_basi)
	_muzik_gecisi()    # çalan şarkı sönmeye bırakılır, yenisi boşalan oynatıcıda başlar
	music.stream = s
	music.volume_db = music_volume_db
	music.play()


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


func _process(delta: float) -> void:
	if _sonen != null and _sonen.playing:
		_sonen.volume_db -= 50.0 * delta / MUZIK_SONME
		if _sonen.volume_db < music_volume_db - 50.0:
			_sonen.stop()


func pause_song(on: bool) -> void:
	music.stream_paused = on


func stop_song() -> void:
	current = ""
	_muzik_gecisi()
	music.stop()


func song_playing() -> bool:
	return music.playing


## Applies the volumes chosen in the AYARLAR menu.
func ayarla() -> void:
	sfx_volume_db = Ayar.db(Ayar.ses_efekt)
	music_volume_db = Ayar.db(Ayar.ses_muzik)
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
