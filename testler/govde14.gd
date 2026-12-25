extends Node

const Govde = preload("res://oyun/dusman/patron/boss_kum_solucani.gd")
var hata := 0
var say := 0

func dene(ok:bool, ad:String) -> void:
	say+=1
	if not ok:
		hata+=1
		push_error(ad)

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var p := Govde.new()
	p.add_child(p.can)
	var s := Sprites.make_sprite()
	add_child(s)
	for k in Govde.HD:
		p.on = str(k).get_slice("_",0)
		for ters in [true,false]:
			p._hd(s,k,ters)
			dene(s.visible and s.texture != null,k)
			dene(s.texture.resource_path.ends_with("/"+k+".png") and not s.region_enabled,k)
			dene(s.flip_v==ters and is_equal_approx(s.scale.x,Govde.OLCEK*Govde.HD[k][2]),k)
			dene(s.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,k)
	p.free()
	print("GOVDE14 ",say," hata=",hata)
	get_tree().quit(int(hata>0))
