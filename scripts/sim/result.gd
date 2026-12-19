## Kết quả của một lệnh: { ok: true } hoặc { ok: false, reason: <khoá chữ để dịch>, missing: [...] }.
extends RefCounted


static func ok(extra: Dictionary = {}) -> Dictionary:
	var r := {"ok": true}
	r.merge(extra)
	return r


static func fail(reason: String, missing: Array = []) -> Dictionary:
	return {"ok": false, "reason": reason, "missing": missing}
