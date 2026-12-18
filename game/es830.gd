extends RefCounted
# Sıralı durum ve bağımsız, tekrar iletilmeyen hareket kanalı. Oyun mesajları Firebase'e gitmez.
var pc:WebRTCPeerConnection
var kanal:WebRTCDataChannel
var hiz:WebRTCDataChannel
var yerel := {}
var adaylar := []
var sunucu := false
var hata := false
var baslangic := 0
var transfer_mode := 0
var refuse_new_connections := false

func kur(ev:bool, test:bool) -> bool:
	sunucu = ev
	pc = WebRTCPeerConnection.new()
	var ayar := {} if test else {"iceServers":[{"urls":["stun:stun.l.google.com:19302","stun:stun1.l.google.com:19302"]}]}
	if pc.initialize(ayar)!=OK:
		return false
	pc.session_description_created.connect(_tanim)
	pc.ice_candidate_created.connect(_aday)
	kanal = pc.create_data_channel("ah840",{"negotiated":true,"id":1,"ordered":true})
	hiz = pc.create_data_channel("anlik",{"negotiated":true,"id":3,"ordered":false,"maxRetransmits":0})
	if not kanal or not hiz:
		return false
	hiz.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
	kanal.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
	return not ev or pc.create_offer()==OK

func _tanim(t:String,s:String) -> void:
	yerel = {"type":t,"sdp":s}
	baslangic = Time.get_ticks_msec()
	hata = pc.set_local_description(t,s)!=OK

func _aday(m:String,i:int,s:String) -> void:
	if adaylar.size()<40:
		adaylar.append([m,i,s])

func hazir() -> bool:
	return not yerel.is_empty() and not adaylar.is_empty() and (pc.get_gathering_state()==WebRTCPeerConnection.GATHERING_STATE_COMPLETE or Time.get_ticks_msec()-baslangic>3500)

func tanim() -> String:
	yerel["ice"] = adaylar
	return JSON.stringify(yerel)

func al(t:String) -> bool:
	var j := JSON.new()
	if j.parse(t)!=OK or not j.data is Dictionary:
		return false
	var d:Dictionary = j.data
	var tur := "answer" if sunucu else "offer"
	if d.get("type")!=tur or not d.get("sdp") is String or not d.get("ice") is Array or d.ice.size()>40:
		return false
	if pc.set_remote_description(tur,d.sdp)!=OK:
		return false
	for a in d.ice:
		if not a is Array or a.size()!=3 or not a[0] is String or not a[1] is float or not a[2] is String:
			return false
		if pc.add_ice_candidate(a[0],int(a[1]),a[2])!=OK:
			return false
	return true

func poll() -> void:
	pc.poll()
	kanal.poll()
	hiz.poll()

func get_connection_status() -> int:
	if hata or pc.get_connection_state() in [WebRTCPeerConnection.STATE_FAILED,WebRTCPeerConnection.STATE_CLOSED] or kanal.get_ready_state()>=WebRTCDataChannel.STATE_CLOSING:
		return MultiplayerPeer.CONNECTION_DISCONNECTED
	return MultiplayerPeer.CONNECTION_CONNECTED if kanal.get_ready_state()==WebRTCDataChannel.STATE_OPEN and hiz.get_ready_state()==WebRTCDataChannel.STATE_OPEN else MultiplayerPeer.CONNECTION_CONNECTING

func set_target_peer(_id:int) -> void:
	pass

func put_packet(p:PackedByteArray) -> void:
	if transfer_mode==MultiplayerPeer.TRANSFER_MODE_UNRELIABLE:
		hiz.put_packet(p)
		return
	if kanal.get_buffered_amount()>256000 or kanal.put_packet(p)!=OK:
		hata = true

func get_packet_peer() -> int:
	return 2 if sunucu else 1

func get_available_packet_count() -> int:
	return kanal.get_available_packet_count()+hiz.get_available_packet_count()

func get_packet() -> PackedByteArray:
	return kanal.get_packet() if kanal.get_available_packet_count()>0 else hiz.get_packet()

func disconnect_peer(_id:int) -> void:
	close()

func close() -> void:
	if hiz:
		hiz.close()
	if kanal:
		kanal.close()
	if pc:
		pc.close()
	hata = true
