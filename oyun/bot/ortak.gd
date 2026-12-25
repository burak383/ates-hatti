## v5 test botu: botun dünyaya bakarken kullandığı küçük yardımcılar
## (düşmanları, mermileri, oyuncunun eski "pos"unu tek yerden okur).
class_name BotOrtak
extends RefCounted


## Eski kodun oyuncu "pos"u: gövdenin ortası, ayağın 18 px üstü.
static func op(o) -> Vector2:
	return o.global_position + Vector2(0, -18)


static func oyuncu(dunya, no: int):
	if dunya == null or not is_instance_valid(dunya) or dunya.oyuncular.is_empty():
		return null
	return dunya.oyuncular[mini(no, dunya.oyuncular.size()) - 1]


## Düşmanlar (mekanik zeminler hariç) ve düşman mermileri.
static func dusmanlar(dunya) -> Array:
	var out := []
	for e in dunya.get_tree().get_nodes_in_group("dusman"):
		if e is Dusman and not e.is_queued_for_deletion():
			out.append(e)
	return out


static func mermiler(dunya) -> Array:
	return dunya.get_tree().get_nodes_in_group("dusman_mermisi").filter(func(m): return not m.is_queued_for_deletion())


## Bir şeyin hızı, px/kare.
static func hiz(e) -> Vector2:
	if e is DusmanMermisi:
		return e.hiz / 60.0
	if e is Hamle:
		return e.v
	if e is PatronTemel:
		return e.vel
	return e.velocity / 60.0


static func patron_var(dunya) -> bool:
	var b = dunya.patron
	return b != null and is_instance_valid(b) and b.hp > 0
