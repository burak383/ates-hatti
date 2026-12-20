extends Node
func _ready():
	var a=preload("res://game/bulut830.gd").new()
	var b=preload("res://game/bulut830.gd").new()
	add_child(a)
	add_child(b)
	if not a.test or not b.test:
		get_tree().quit(2)
		return
	assert(await a.nabiz())
	assert(await b.nabiz())
	var k=a.uid
	var kod=a.kodum
	assert(await a.arkadas(b.uid))
	assert(await b.arkadas(k,true))
	var oda=await a.oda()
	assert(await b.yaz("rooms/"+oda+"/guest",b.uid))
	assert(await a.hesap_sil())
	assert(a.uid=="")
	assert(await b.oku("players/"+k)==null)
	assert(await b.oku("codes/"+kod)==null)
	assert(await b.oku("links/"+b.uid+"/"+k)==null)
	assert(await b.oku("players/"+b.uid)!=null)
	print("SILME OK")
	get_tree().quit()
