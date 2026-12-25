extends Node

# Kimliği silmeyi reddeden (400) veya o anda ulaşılamayan (0) sunucu
class Red extends "res://game/bulut830.gd":
	var kod := 400
	func _http(url:String, metot:int, govde:String, form:=false) -> Dictionary:
		if url.contains(":delete"):
			return {"ok":false,"data":null,"code":kod}
		return await super(url,metot,govde,form)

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
	var ilk=await a.oda()
	var oda=await a.oda()
	assert(ilk!="" and oda!="" and ilk!=oda)
	assert(await a.oku("owner/"+k)==oda)
	assert(await a.oku("rooms/"+ilk+"/host")!=k)
	assert(await b.yaz("rooms/"+oda+"/guest",b.uid))
	assert(await a.hesap_sil())
	assert(a.uid=="")
	assert(await b.oku("players/"+k)==null)
	assert(await b.oku("codes/"+kod)==null)
	assert(await b.oku("links/"+b.uid+"/"+k)==null)
	assert(await b.oku("players/"+b.uid)!=null)
	var c:=Red.new()
	add_child(c)
	assert(await c.nabiz())
	k=c.uid
	c.kod=0
	assert(not await c.hesap_sil() and c.uid==k)     # bağlantı koptu: oturum durur, yeniden denenir
	assert(await c.nabiz())
	c.kod=400
	assert(await c.hesap_sil() and c.uid=="")
	assert(await b.oku("players/"+k)==null)
	assert(await c.nabiz() and c.uid!=k)             # sonraki giriş yeni kimlik açar
	print("SILME OK")
	get_tree().quit()
