class_name VoteBallot
extends RefCounted
## Oy kabini: pusuladaki kutulardan birine "EVET" mührü basılır. Parti sırası her seçimde karışır;
## el titremesi (yaş, yorgunluk, sağlık) mührü kaydırabilir, çizgiye taşan mühür oyu geçersiz kılar.

const PARTIES := [
	{ "id": "iktidar", "name": "İktidar Partisi", "color": "#B23A32", "emblem": "gunes" },
	{ "id": "muhalefet", "name": "Ana Muhalefet Partisi", "color": "#2B4C8C", "emblem": "yildiz" },
	{ "id": "yesil", "name": "Yeşil Kağıt Partisi", "color": "#4F7A4A", "emblem": "yaprak" },
	{ "id": "halk", "name": "Halkın Sesi Partisi", "color": "#C08A2E", "emblem": "kus" },
]
const STAMP_RADIUS := 18.0
const HEADER := 34.0
const PAD := 10.0
const GAP := 8.0


static func shuffled_order(rng: RandomNumberGenerator) -> Array:
	var order: Array = [0, 1, 2, 3]
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	return order


## Pusuladaki 2x2 parti kutuları (pusula alanına göre piksel cinsinden).
static func cell_rects(area: Rect2) -> Array:
	var w := (area.size.x - PAD * 2 - GAP) / 2.0
	var h := (area.size.y - HEADER - PAD - GAP) / 2.0
	var out: Array = []
	for k in range(4):
		var col := k % 2
		var row := k / 2
		out.append(Rect2(area.position + Vector2(PAD + col * (w + GAP), HEADER + row * (h + GAP)), Vector2(w, h)))
	return out


## El titremesi (piksel): yaşlılık, yorgun sabah ve kötü sağlık mührü oynatır.
static func tremor(s) -> float:
	var t := 2.0 + maxf(0.0, s.get_age() - 60) * 0.6
	if s.flags.has("gun_yorgun") or s.flags.has("gun_gec_kaldi"):
		t += 6.0
	if s.get_value("saglik") < 30:
		t += 4.0
	return clampf(t, 2.0, 24.0)


## Mührün nereye düştüğüne göre oy. Mühür bir kutunun içinde kalmalı (en fazla yarıçapının %40'ı taşabilir).
static func resolve(order: Array, rects: Array, point: Vector2) -> Dictionary:
	var allow := STAMP_RADIUS * 0.6
	for k in range(rects.size()):
		var r: Rect2 = rects[k]
		if r.has_point(point):
			var inner := r.grow(-allow)
			var party: Dictionary = PARTIES[order[k]]
			if inner.has_point(point):
				return { "valid": true, "party": party["id"], "name": party["name"] }
			return { "valid": false, "party": party["id"], "name": party["name"], "why": "Mühür kutunun çizgisine taştı" }
	return { "valid": false, "party": "", "name": "", "why": "Mühür hiçbir kutuya denk gelmedi" }


## Oy sonucunu seçim seçeneğine çevirir (choice'un _day gibi alanları korunur).
static func to_choice(base: Dictionary, res: Dictionary) -> Dictionary:
	var c := base.duplicate()
	var effects: Dictionary = (base.get("effects", {}) as Dictionary).duplicate()
	effects.erase("siyasi_egilim")
	if not res["valid"]:
		c["vote"] = "yok"
		c["text"] = "Pusulaya mühür bastın — geçersiz oy"
		c["result_text"] = res.get("why", "") + "; oyun sayılmayacak."
	elif res["party"] == "iktidar" or res["party"] == "muhalefet":
		c["vote"] = res["party"]
		c["text"] = "Pusulaya mühür bastın — %s" % res["name"]
		effects["siyasi_egilim"] = 10 if res["party"] == "iktidar" else -10
	else:
		c["vote"] = "yok"
		c["text"] = "Pusulaya mühür bastın — %s" % res["name"]
		c["result_text"] = "Küçük partiler barajı geçemez ama vicdanın rahat."
	c["effects"] = effects
	return c
