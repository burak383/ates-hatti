## 12.43: Cloudflare worker uçlarının istemcisi (günün koşusu; 12.47 yedek ve satın alma doğrulaması).
## Kimlik çevrimiçi hesabın (Bulut830) belirtecidir; worker onu Firebase'e doğrulatır.
class_name Sunucu

const ADRES := "https://ates-hatti.ateshatti-58578.workers.dev"
static var f: Node                 # Lobi830 açılışta koyar
static var kesik := false          # test: internet yok


static func adres() -> String:
	var a := OS.get_cmdline_user_args() if OS.has_feature("editor") else PackedStringArray()
	var i := a.find("--sunucu-adres")
	if kesik:
		return "http://127.0.0.1:9"
	return a[i + 1] if i >= 0 else ADRES


## POST; dönen sözlükte her zaman "ok" ve "kod" vardır, sunucu reddettiyse "hata" kısa addır ("" = bağlantı yok).
static func istek(yol: String, g := {}, kimlikli := true) -> Dictionary:
	if f == null or kimlikli and not await f.oturum():
		return {"ok": false, "kod": 0, "hata": ""}
	var h := HTTPRequest.new()
	h.timeout = 15
	h.max_redirects = 0
	h.body_size_limit = 1 << 20
	f.add_child(h)
	var bas := ["Content-Type: application/json"]
	if kimlikli:
		bas.append("Authorization: Bearer " + f.token)
	if h.request(adres() + yol, bas, HTTPClient.METHOD_POST, JSON.stringify(g)) != OK:
		h.queue_free()
		return {"ok": false, "kod": 0, "hata": ""}
	var c: Array = await h.request_completed
	h.queue_free()
	var j := JSON.new()
	var v := {}
	if c[0] == HTTPRequest.RESULT_SUCCESS and j.parse(c[3].get_string_from_utf8()) == OK and j.data is Dictionary:
		v = j.data
	v["ok"] = c[0] == HTTPRequest.RESULT_SUCCESS and c[1] == 200
	v["kod"] = c[1] if c[0] == HTTPRequest.RESULT_SUCCESS else 0
	v["hata"] = str(v.get("hata", ""))
	return v
