extends SceneTree

const Y := preload("res://oyun/dunya/dusman_yerlesimi.gd")

func say(fizik, yerler: Array) -> Vector3i:
	var once := []
	for p in fizik.sandiklar:
		once.append({"t":Y.SANDIK,"p":p})
	var sayac := Vector3i.ZERO
	for m in yerler:
		if not Y.kara(m.tur,m.attrs) and m.tur != Y.SANDIK:
			continue
		var p := Y.ayak(fizik,m)
		for s in once:
			if m.tur == Y.SANDIK and s.t == Y.SANDIK:
				continue
			if Y.yakin(p,m.tur,[s]):
				if Y.SANDIK in [s.t,m.tur]:
					sayac.x += 1
					if Y.BOMBACI in [s.t,m.tur]:
						sayac.y += 1
				else:
					sayac.z += 1
		once.append({"t":m.tur,"p":p})
	return sayac

func _initialize() -> void:
	var ilk := Vector3i.ZERO
	var ahsap := 0
	var son := Vector3i.ZERO
	var toplam := Vector2i.ZERO
	var f := FileAccess.open(OS.get_cmdline_user_args()[-1], FileAccess.WRITE)
	for n in range(1,22):
		var s = load("res://levels/bolum%d.tscn"%n).instantiate()
		var fizik := FizikKurucu.new()
		fizik.oku(s.get_node("Tiles"),s.get_node_or_null("Lav"),s.get_meta("tirmanma",[]))
		var yerler := []
		for m in s.get_node("Enemies").get_children():
			if m.enemy_type != "kontrol":
				yerler.append({"tur":str(m.enemy_type),"attrs":int(m.attrs),"pos":m.position,"oldu":false})
		ahsap += fizik.sandiklar.size()
		var a := say(fizik,yerler)
		var r := Y.kur(fizik,yerler)
		var b := say(fizik,yerler)
		print(n," önce ",a," sonra ",b," taşınan ",r.tasinan," seyreltilen ",r.seyrek)
		ilk += a
		son += b
		toplam += Vector2i(r.tasinan,r.seyrek)
		for m in yerler:
			var y := fizik.zemin_y(m.pos.x,m.pos.y if m.tur=="flying_capsule" else m.pos.y-9.0)
			var alt: float = y if y < INF and y-m.pos.y < (220 if m.tur=="flying_capsule" else 95) else m.pos.y+15
			f.store_line("%s,%s,%s,%d,%d,%d" % [n,m.tur,m.attrs,m.pos.x,m.pos.y,alt])
		s.free()
	f.close()
	print("Sabit sandık sayısı ",ahsap)
	print("TOPLAM sandık / bombacı / düşman çifti ",ilk," -> ",son," taşınan / seyreltilen ",toplam)
	quit(0 if son == Vector3i.ZERO else 1)
