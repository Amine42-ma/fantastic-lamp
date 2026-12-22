extends Node
## Talks to the name service (server/worker.js). Each name's voice is kept on the phone.

# ضع رابط الخدمة هنا، مثال: https://nitro-names.yourname.workers.dev
const URL := ""


static func path(n: String) -> String:
	return "user://name_%s.mp3" % n.md5_text()


func _player_id() -> String:
	var id := OS.get_unique_id()
	if id != "":
		return id
	if not FileAccess.file_exists("user://id.txt"):
		FileAccess.open("user://id.txt", FileAccess.WRITE).store_string(Crypto.new().generate_random_bytes(16).hex_encode())
	return FileAccess.get_file_as_string("user://id.txt")


## returns {"ok": bool, "msg": String}
func submit(n: String) -> Dictionary:
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 25.0
	var body := JSON.stringify({"id": _player_id(), "name": n})
	if http.request(URL.trim_suffix("/") + "/name", ["Content-Type: application/json"], HTTPClient.METHOD_POST, body) != OK:
		http.queue_free()
		return {"ok": false, "msg": "تعذر الاتصال"}
	var res: Array = await http.request_completed
	http.queue_free()
	var data = JSON.parse_string(res[3].get_string_from_utf8())
	if not data is Dictionary:
		return {"ok": false, "msg": "تعذر الاتصال بالخدمة"}
	if not data.get("ok", false):
		return {"ok": false, "msg": str(data.get("msg", "خطأ"))}
	var f := FileAccess.open(path(n), FileAccess.WRITE)
	f.store_buffer(Marshalls.base64_to_raw(data.audio))
	f.close()
	return {"ok": true, "msg": "باقي لك %d تغييرات" % int(data.left)}
