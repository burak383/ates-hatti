## v5.3 NEHİR GEÇİDİ: nehir düşmanlarının ortak yardımcıları.
class_name NehirOrtak
extends RefCounted


## Teknenin güvertesinin y'si (tekne yoksa verilen y).
static func guverte(d, varsayilan: float) -> float:
	return d.tekne.global_position.y if d.tekne else varsayilan


static func su_y(d, varsayilan: float) -> float:
	return d.nehir.y if d.nehir else varsayilan


## Bölümde bir kez gösterilen ipucu.
static func ipucu(d, anahtar: String, metin: String) -> void:
	if d.has_meta("ipucu_" + anahtar) or d.hud == null:
		return
	d.set_meta("ipucu_" + anahtar, true)
	d.hud.not_goster(metin)


## Tekne bir şeye çarptı: güvertedeki herkes sarsılır (vurulur).
static func tekneye_carpti(d, sebep: String) -> void:
	d.salla(0.4)
	for o in d.oyuncular:
		if o.canli() and o._teknede and o.is_on_floor():
			o.vur(sebep)


## Resim düğümü (assets/v53/<ad>.png), ortalanmış.
static func resim(yol: String) -> Sprite2D:
	var s := Sprite2D.new()
	doku_ver(s, yol)
	return s


## v12.19: HD görünümde assets/hd/oto/nehir_<ad>.png, diğer görünümlerde özgün resim.
static func doku_ver(s: Sprite2D, yol: String) -> void:
	var hd: Texture2D = Sprites.oto_doku("nehir_" + yol.get_file().get_basename()) if Ayar.evren == 64 else null
	s.texture = hd if hd != null else load(yol)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if hd != null else CanvasItem.TEXTURE_FILTER_PARENT_NODE
