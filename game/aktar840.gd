extends RefCounted
# Yalnız Cloudflare Workers Free oda aktarıcısı. TURN kimliği taşımaz.
var ws := WebSocketPeer.new()
var sunucu := false
var hazir := false
var hata := false
var transfer_mode := 0
var refuse_new_connections := false
var alinan:Array[PackedByteArray] = []

func kur(rol:bool,kod:String,token:String) -> bool:
	sunucu = rol
	ws.handshake_headers = ["Authorization: Bearer "+token]
	ws.max_queued_packets = 256
	return ws.connect_to_url("wss://ates-hatti.ateshatti-58578.workers.dev/play/"+kod)==OK

func poll() -> void:
	ws.poll()
	for i in mini(256,ws.get_available_packet_count()):
		var p := ws.get_packet()
		if ws.was_string_packet():
			if p.get_string_from_ascii()=="OK":
				hazir = true
			else:
				hata = true
		elif p.size()<=1400 and alinan.size()<256:
			alinan.append(p)
		else:
			hata = true

func get_connection_status() -> int:
	if hata or ws.get_ready_state()>=WebSocketPeer.STATE_CLOSING:
		return MultiplayerPeer.CONNECTION_DISCONNECTED
	return MultiplayerPeer.CONNECTION_CONNECTED if hazir else MultiplayerPeer.CONNECTION_CONNECTING

func set_target_peer(_id:int) -> void:
	pass

func put_packet(p:PackedByteArray) -> void:
	if ws.put_packet(p)!=OK:
		hata = true

func get_packet_peer() -> int:
	return 2 if sunucu else 1

func get_available_packet_count() -> int:
	return alinan.size()

func get_packet() -> PackedByteArray:
	return alinan.pop_front()

func disconnect_peer(_id:int) -> void:
	close()

func close() -> void:
	ws.close()
	hata = true
