## Bölüm patronunun görsel imzası. ArenaKatmani kameraya kilitlidir.
## Desen, ton, diş sayısı ve dönme yönü aynı bölümde daima aynıdır.
extends Node2D

enum { PALET, KANAT, BOBIN, TOHUM, PENCE, DALGA }
const KIMLIK := {
	"boss_tank":            [PALET,"ffac58",6,1],
	"boss_mech":            [PALET,"77dcea",8,-1],
	"boss_drake":           [KANAT,"ff7650",5,1],
	"boss_akbaba":          [KANAT,"fff292",4,-1],
	"boss_buzul_tanki":     [BOBIN,"94eaff",6,1],
	"boss_kum_solucani":    [DALGA,"ffc274",7,-1],
	"boss_biyo_cekirdek":   [TOHUM,"b0f876",5,-1],
	"boss_hucumbotu":       [DALGA,"64d9ef",4,1],
	"boss_lokomotif":       [PALET,"ff9371",9,1],
	"boss_yorunge_lazeri":  [BOBIN,"87b6ff",4,-1],
	"boss_demir_zihin":     [BOBIN,"fb805d",8,1],
	"boss_tohum_kovani":    [TOHUM,"ffbe6d",7,1],
	"boss_yuruyen_kovan":   [PENCE,"d7fd6c",4,-1],
	"boss_kanal_yiyici":    [DALGA,"78dc8e",6,1],
	"boss_derin_kraken":    [DALGA,"83cefa",8,-1],
	"boss_ana_yengec":      [PENCE,"ff9077",6,1],
	"boss_orman_ruhu":      [TOHUM,"81ee98",9,-1],
	"boss_kadim_bekci":     [BOBIN,"ffdb83",3,1],
	"boss_asansor_kapisi":  [KANAT,"66edfa",8,-1],
	"boss_kovan_cekirdegi": [PENCE,"bc9cff",8,1],
	"boss_kovan_zihni":     [TOHUM,"ff779f",12,1],
	"boss_uy_tepegoz":      [BOBIN,"9fe8ff",3,-1],
	"boss_uy_yurutec":      [PENCE,"ff7a5c",6,-1],
	"boss_uy_yildirim":     [KANAT,"c3a6ff",5,1],
	"boss_uy_arcura":       [TOHUM,"ffb8f0",7,1],
	"boss_uy_karanlik":     [DALGA,"5ce6f5",9,1],
	"boss_uy_zihin":        [BOBIN,"ffdf7a",10,-1],
	"boss_uy_birlesen":     [TOHUM,"fff0b0",14,-1]
}
const LACIVERT := Color("111934")
var patron
var aile: int
var ton: Color
var dis: int
var yon: int
var an := 0
var evre := -1
var asama := 0
var gecis := 0
var odak := Vector2.ZERO
var kilit := Vector2.INF
var nisan := Vector2.INF
var plaka_bas := Vector2.ZERO
var plaka_son := Vector2.ZERO
var plaka_can := 0
var plaka_t := -1
var sekme := 0


func kur(b) -> void:
	patron = b
	var stil: Array = KIMLIK.get(b.tur,[PALET,"85fff9",6,1])
	aile = stil[0]
	ton = Color(stil[1])
	dis = stil[2]
	yon = stil[3]
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


# Kaf Kapısı'nın üst tareti kırılınca çıkan parça kalıcı duvar oluşturmaz.
# Oyuncu iki yöne de geçer. Plaka üç mermiden veya sekiz saniyeden sonra dağılır.
func plaka_dus(p:Vector2) -> void:
	var d = patron.dunya
	for x in [124,156,96,188]:
		var xx:float = d.cam.x+x
		var y:float = d.fizik.zemin_y(xx,d.cam.y+72)
		if is_finite(y) and y>d.cam.y+98 and y<d.cam.y+236 and d.fizik.kod_px(Vector2(xx,y-24))==0:
			plaka_bas = p
			plaka_son = Vector2(xx,y)
			plaka_can = 3
			plaka_t = 0
			break


func tutar(p:Vector2) -> bool:
	if evre!=1 or plaka_t<26 or plaka_t>506 or plaka_can<=0:
		return false
	if not Rect2(plaka_son-Vector2(11,37),Vector2(22,39)).has_point(p):
		return false
	plaka_can -= 1
	sekme = 7
	patron.dunya.ses("vent")
	return true


func adim() -> void:
	var d = patron.dunya
	if evre!=patron.evre:
		evre = patron.evre
		an = 0
		if evre==2:
			odak = patron._vurus_govde().get_center()-d.cam
			odak.x = clampf(odak.x,34,392)
			odak.y = clampf(odak.y,48,212)
	an += 1
	if evre==1:
		if plaka_t>=0:
			plaka_t += 1
		sekme = maxi(0,sekme-1)
		var yeni := 3 if patron.ofke_evresi() else (2 if patron.phase2() else 1)
		if yeni>asama:
			gecis = 44 if asama>0 else 0
			asama = yeni
		if gecis>0:
			gecis -= 1
		kilit = Vector2.INF
		if gecis>0 and patron.has_method("hedef_nokta"):
			kilit = patron.hedef_nokta()-d.cam
		nisan = Vector2.INF
		if patron.has_method("capraz_hedef"):
			var o = patron.capraz_hedef()
			if o:
				nisan = o.global_position-Vector2(0,44)-d.cam
	if an%2==0 or an==1 or sekme>0:
		queue_redraw()


func _plaka() -> void:
	if plaka_t<0 or plaka_can<=0 or plaka_t>506:
		return
	var u := minf(1.0,plaka_t/26.)
	var son: Vector2 = plaka_son-patron.dunya.cam
	if u<1:
		draw_line(son-Vector2(11,0),son+Vector2(11,0),ton,2)
		if Erisim.sakin():
			return
	var q: Vector2 = plaka_bas.lerp(plaka_son,u)-patron.dunya.cam-Vector2(0,17+26*sin(PI*u))
	draw_set_transform(q.round(),(1.-u)*PI)
	draw_rect(Rect2(-8,-18,16,35),LACIVERT)
	draw_rect(Rect2(-6,-16,12,31),Color("354663"))
	for i in 3:
		draw_rect(Rect2(-6,-15+i*10,12,8),Color("576a83"))
		draw_rect(Rect2(-6,-15+i*10,12,1),Color("a9bbcb"))
		draw_rect(Rect2(-3,-11+i*10,6,2),ton if i<plaka_can else LACIVERT)
	draw_rect(Rect2(-8,16,16*clampf((506.-plaka_t)/480.,0.,1.),1),ton)
	if sekme>0:
		draw_rect(Rect2(7,-16,2,32),Color("ffc669"))
	draw_set_transform(Vector2.ZERO)


func _dis_ciz(p:Vector2, aci:float, r:float, a:float) -> void:
	var vek := Vector2.from_angle(aci)
	var taban := p+r*vek
	draw_set_transform(taban.round(),aci)
	var c := Color(ton,a)
	match aile:
		PALET:
			draw_rect(Rect2(-4,-3,10,6),Color(LACIVERT,a))
			draw_rect(Rect2(-4,-3,9,2),c)
			draw_rect(Rect2(0,0,2,2),c)
		KANAT:
			for k in 3:
				draw_line(Vector2(-3,k*2),Vector2(8-k*2,-5+k*3),c,1.5)
		BOBIN:
			draw_polyline(PackedVector2Array([Vector2(-3,1),Vector2(0,-3),Vector2(2,2),Vector2(8,-2)]),c,1.5)
		TOHUM:
			draw_line(Vector2(-3,0),Vector2(6,0),c,1.5)
			draw_circle(Vector2(6,0),3,Color(LACIVERT,a))
			draw_circle(Vector2(6,0),2,c)
		PENCE:
			draw_polyline(PackedVector2Array([Vector2(-3,0),Vector2(7,-3),Vector2(4,2)]),c,2)
		DALGA:
			draw_arc(Vector2(-1,0),5,-1.4,1.4,6,c,1.5)
			draw_arc(Vector2(-1,0),8,-1.4,1.4,6,c,1.)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var sakin := Erisim.sakin()
	if evre==1:
		_plaka()
		if nisan.is_finite():
			var p := nisan.round()
			draw_line(p+Vector2(-4,-3),p,Color("ffce72"),2.)
			draw_line(p+Vector2(4,-3),p,Color("ffce72"),2.)
		if kilit.is_finite() and gecis>0:
			var a := minf(1.,gecis/10.)
			for i in 4:
				var aci := i*PI/2.+PI/4.
				var r := 17. if sakin else 14.+gecis*0.42
				draw_arc(kilit,r,aci-0.32,aci+0.32,8,Color(ton,a),2)
				if not sakin:
					_dis_ciz(kilit,aci,r+4.,a)
		return
	if sakin or evre not in [0,2]:
		return
	var giris := evre==0
	var sure := 44. if giris else 72.
	if an>sure:
		return
	var u := float(an)/sure
	var a := minf(1.,minf(u*5.,(1.-u)*5.))*0.76
	var c := Vector2(213,102) if giris else odak
	var r := 28.+88.*pow(1.-u,3.) if giris else 16.+94.*u
	for i in dis:
		var aci := TAU*i/dis+yon*u*1.35
		_dis_ciz(c,aci,r+((i%2)*8 if not giris else 0),a)
		if giris:
			draw_arc(c,r-8.,aci,aci+TAU/dis*0.66,10,Color(ton,a*0.7),1.5)
