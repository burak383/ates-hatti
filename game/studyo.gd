## Yan kanal konumu yalnız miksajı değiştirir. Döngü süreleri ve oyun saati korunur.
extends RefCounted

const ALAN := &"HatAlan"
const MUZIK := &"HatMuzik"
const SOL := &"HatSol"
const SAG := &"HatSag"
var yanki: AudioEffectReverb
var filtre: AudioEffectLowPassFilter
var vurucu: AudioStreamPlayer
var ikaz: AudioStreamPlayer
var govde: AudioStreamWAV
var cip: AudioStreamWAV
var zon := 16
var son_ikaz := -5000
var okuyan := 0
var konusma_db := 0.0
var hazir := false

func _hat(ad: StringName, hedef: StringName = &"Master") -> int:
	var i := AudioServer.get_bus_index(ad)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, ad)
	AudioServer.set_bus_send(i,hedef)
	return i

func _ornek(tur: int) -> AudioStreamWAV:
	# Kısa analog davul, kare dalga vurgusu ve iki notalı kritik ikaz.
	var s := AudioStreamWAV.new()
	s.mix_rate = 22050
	s.format = AudioStreamWAV.FORMAT_16_BITS
	var adet := 6800 if tur == 2 else 3700
	var pcm := PackedByteArray()
	pcm.resize(adet * 2)
	var faz := 0.0
	for i in adet:
		var t := float(i) / 22050.0
		var f := 95.0 + 136.0 * exp(-t * 43.0)
		if tur == 2:
			f = 660.0 if i < 3400 else 495.0
			t = float(i % 3400) / 22050.0
		faz += TAU * f / 22050.0
		var v := sin(faz) + 0.32 * sin(faz * 2.01)
		if tur == 1:
			v = 0.62 * signf(sin(faz))
		var zarf := minf(1.0,t * 500.0) * exp(-t * 24.0) * clampf((0.154 - t) * 100,0.0,1.0)
		pcm.encode_s16(i * 2,roundi(20300.0 * zarf * v))
	s.data = pcm
	return s

func kur(kok: Node, a: AudioStreamPlayer, b: AudioStreamPlayer) -> void:
	if hazir or DisplayServer.get_name() == "headless":
		return
	var alan := _hat(ALAN)
	var muzik := _hat(MUZIK)
	yanki = AudioEffectReverb.new()
	yanki.dry = 1.0
	yanki.damping = 0.68
	yanki.wet = 0.0
	AudioServer.add_bus_effect(alan, yanki)
	filtre = AudioEffectLowPassFilter.new()
	filtre.resonance = 0.2
	filtre.cutoff_hz = 18500.0
	AudioServer.add_bus_effect(muzik,filtre)
	AudioServer.set_bus_effect_enabled(muzik,0,false)
	for ad in [SOL,SAG]:
		var pan := AudioEffectPanner.new()
		pan.pan = -0.62 if ad == SOL else 0.62
		AudioServer.add_bus_effect(_hat(ad,ALAN),pan)
	a.bus = MUZIK
	b.bus = MUZIK
	vurucu = AudioStreamPlayer.new()
	vurucu.bus = MUZIK
	kok.add_child(vurucu)
	ikaz = AudioStreamPlayer.new()
	kok.add_child(ikaz)
	govde = _ornek(0)
	cip = _ornek(1)
	ikaz.stream = _ornek(2)
	var sinir := AudioEffectHardLimiter.new()      # 12.69: müzik ve sekiz efekt üst üste binince ses kesilip çatırdardı
	sinir.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, sinir)
	hazir = true

func ortam(n: int, bit: int) -> void:
	if not hazir:
		return
	zon = bit
	var derin := n in [14,15,16,18,20,21,25,26,27]
	var kapali := n in [2,3,5,10,11,19,23]
	yanki.room_size = 0.72 if derin else 0.43
	yanki.wet = 0.19 if derin else (0.11 if kapali else 0.0)
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(ALAN),0,derin or kapali)
	filtre.cutoff_hz = 4400.0 if bit == 8 else 18500.0
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(MUZIK),0,bit == 8)
	if n == 0:
		vurucu.stop()
		ikaz.stop()

func kanal(ad: String, yon: int) -> StringName:
	if not hazir:
		return &"Master"
	if yon != 0:
		return SOL if yon < 0 else SAG
	if ad.begins_with("fire_") or ad in ["explosion","big_explosion","cannon","turret","enemy_fire","hit_metal","hit_organic","kovan"]:
		return ALAN
	return &"Master"

func vurus(sira: int, gerilim: float, evre: int, db: float) -> void:
	if not hazir or db <= -75.0 or gerilim < 0.35:
		return
	var vurgular := [2,6]
	if evre >= 2:
		vurgular = [0,2,5,6] if evre == 2 else [0,2,3,5,6,7]
	if sira not in vurgular:
		return
	vurucu.stream = cip if zon == 8 else govde
	vurucu.pitch_scale = (1.54 if zon == 8 else (0.82 if zon == 32 else 1.0)) * (1.14 if sira == 6 else 1.0)
	vurucu.volume_db = db - 18.0 + 5.0 * gerilim + float(evre)
	vurucu.play()

func kritik(db: float) -> void:
	if not hazir or db <= -75.0 or Time.get_ticks_msec() - son_ikaz < 4000:
		return
	son_ikaz = Time.get_ticks_msec()
	ikaz.volume_db = db - 7.0
	ikaz.play()

## Bu cihazın seçili dildeki okuma sesleri; yoksa boş.
func okuma_sesleri() -> PackedStringArray:
	return DisplayServer.tts_get_voices_for_language(Ayar.dil) if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) else PackedStringArray()

func oku(sahip: int, kisi: String, yazi: String) -> bool:
	if not hazir or not Ayar.telsiz_sesi or Ayar.ses_efekt <= 0:
		return false
	var sesler := okuma_sesleri()
	if sesler.is_empty() or yazi.strip_edges().is_empty():
		return false
	var karakter := kisi in ["KIZIL","MAVİ","MAVI"]
	var mavi := kisi in ["MAVİ","MAVI"]
	var secim := (1 if mavi else 0) if karakter else 2
	if Ayar.telsiz_swap and karakter:
		secim = 1 - secim
	var ton := 1.08 if mavi else (0.94 if karakter else 1.0)
	okuyan = sahip
	DisplayServer.tts_speak(yazi,sesler[secim % sesler.size()],Ayar.ses_efekt * 9,ton,1.14 if mavi else 1.07,0,true)
	return true

func kes(sahip: int) -> void:
	if sahip != 0 and okuyan == sahip:
		DisplayServer.tts_stop()
		okuyan = 0

func guncelle(dt: float) -> void:
	if not hazir or (okuyan == 0 and konusma_db == 0.0):
		return
	var okuma := okuyan != 0 and DisplayServer.tts_is_speaking()
	var hedef := -5.0 if okuma else 0.0
	var yeni := move_toward(konusma_db,hedef,dt * (34.0 if okuma else 13.0))
	if yeni != konusma_db:
		konusma_db = yeni
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(MUZIK),konusma_db)
