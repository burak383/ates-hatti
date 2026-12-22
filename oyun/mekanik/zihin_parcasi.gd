## v5.26: ZİHİN PARÇASI — Demir Zihin'in çekirdeğinden kopmuş beş parça 2,
## 6, 10, 14 ve 18. bölümlere saklıdır (Dunya.PARCA_BOLUM; bölüm dosyaları
## değişmedi). Yerden yüksekte süzülür, yalnız oyuncu yakınındayken (GORUNME
## px) görünür; uzaktayken arada bir kıvılcım atar ki aranınca bulunsun.
## Dokunan alır: 5000 puan, parça kalıcı olarak Ayar.parcalar'a yazılır
## (o bölümde bir daha çıkmaz). Beşi de alınmışsa oyun sonunda GİZLİ SON
## gösterilir. Çizim kodla yapılır (_draw), resim dosyası yoktur.
class_name ZihinParcasi
extends Node2D

const GORUNME := 84.0    # bu uzaklıktan (px) yakınsa belirir
const PUAN := 5000

var dunya
var _t := 0.0
var _alindi := false


func _physics_process(delta: float) -> void:
	_t += delta
	if _alindi:
		return
	# En yakın canlı oyuncuya uzaklık; kutuya girene alır.
	var yakin := 1000000000.0
	for o in dunya.oyuncular:
		if not o.canli():
			continue
		var fark: Vector2 = o.global_position + Vector2(0, -18) - global_position
		yakin = minf(yakin, fark.length())
		if absf(fark.x) < 13.0 and absf(fark.y) < 22.0:
			_al(o)
			return
	# Yaklaşınca görünür, uzaklaşınca söner; uzaktayken ipucu kıvılcımı.
	modulate.a = move_toward(modulate.a, 1.0 if yakin < GORUNME else 0.0, delta * 3.0)
	if yakin >= GORUNME and int(_t * 60.0) % 150 == 0 and dunya.ekranda(global_position, 0.0):
		Parcacik.kivilcim(global_position, Vector2.UP, 3, Color(0.5, 0.95, 1.0))
	queue_redraw()


func _al(o) -> void:
	_alindi = true
	visible = false
	# Kalıcı kayıt yalnız yeni parçada, puanlı oyunda ve mağaza-etkin (meydan
	# okuma / bot dışı) koşuda yapılır.
	var yeni: bool = not dunya.bolum_no in Ayar.parcalar
	if yeni and Skor.etkin and Magaza.etkin:
		Ayar.parcalar.append(dunya.bolum_no)
		Ayar.kaydet()
	Skor.olay("parca", Ayar.parcalar.size())
	dunya.puan_ekle(PUAN)
	dunya.ses("weapon")
	dunya.ses("charge")
	dunya.salla(0.15)
	dunya.yazi("ZİHİN PARÇASI %d / %d" % [Ayar.parcalar.size(), Dunya.PARCA_BOLUM.size()],
		o.global_position + Vector2(0, -52), Color("8ff0ff"))
	HDIsik.parla(global_position, Color(0.5, 0.9, 1.0), 2.0, 40, 0.7)
	Parcacik.kivilcim(global_position, Vector2.UP, 16, Color(0.6, 0.95, 1.0))
	queue_free()


# Elmas biçimli kristal: koyu kenar, solda açık / sağda orta mavi yüz, ortada
# parlak çekirdek; yavaşça aşağı yukarı süzülür, çekirdek nabız gibi atar.
func _draw() -> void:
	var y0 := roundf(sin(_t * 2.4) * 2.0)
	var nabiz := 0.5 + 0.5 * sin(_t * 6.0)
	draw_circle(Vector2(0.5, y0 + 0.5), 9.0, Color(0.4, 0.85, 1.0, 0.1 + 0.08 * nabiz))
	if Ayar.evren == 64:
		var o := Vector2(0, y0)
		CizHD.bulut(self, o, 13.0, Color(0.45, 0.88, 1.0, 0.35 + 0.2 * nabiz))
		CizHD.cokgen(self, PackedVector2Array([o + Vector2(0, -6), o + Vector2(3.8, -1), o + Vector2(0, 6), o + Vector2(-3.8, -1)]), Color("d2faff"), Color("2f8fd0"), Color("123a6a"), 0.6)
		draw_colored_polygon(PackedVector2Array([o + Vector2(0, -5), o + Vector2(0, 5), o + Vector2(-2.9, -1)]), Color(1, 1, 1, 0.45))
		draw_circle(o + Vector2(0, -0.6), 1.1, Color(1, 1, 1, 0.6 + 0.4 * nabiz), true, -1.0, true)
		return
	for dy in range(-5, 6):
		var yari := 3 - int(absf(dy) * 0.6)
		for dx in range(-yari, yari + 1):
			var kenar := absi(dx) == yari or absi(dy) == 5
			var c := Color("123a6a") if kenar else (Color("bff6ff") if dx < 0 else Color("4fc4f0"))
			draw_rect(Rect2(dx, y0 + dy, 1, 1), c)
	draw_rect(Rect2(-1, y0 - 1, 2, 2), Color(1, 1, 1, 0.6 + 0.4 * nabiz))
