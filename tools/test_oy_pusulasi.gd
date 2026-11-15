extends SceneTree

## Oy kabini: pusula yerleşimi, mührün düştüğü yere göre oy, el titremesi.
## Kullanım: godot --headless -s res://tools/test_oy_pusulasi.gd

var _started := false
var _fails := 0
var _done := false


func _process(_delta: float) -> bool:
	if _started:
		return true
	_started = true
	_run()
	_check(_done, "test sonuna kadar çalıştı")
	print("SONUÇ: %s" % ("BAŞARILI" if _fails == 0 else "%d HATA" % _fails))
	quit(1 if _fails > 0 else 0)
	return true


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  HATA ") + label)
	if not cond:
		_fails += 1


func _choice_index(ev: Dictionary, prefix: String) -> int:
	var choices: Array = ev["choices"]
	for i in range(choices.size()):
		if String(choices[i]["text"]).begins_with(prefix):
			return i
	return -1

func _run() -> void:
	var gs = root.get_node("GameState")
	var politics = root.get_node("Politics")
	var ee = root.get_node("EventEngine")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11

	var firsts := {}
	var perm_ok := true
	for i in range(200):
		var o: Array = VoteBallot.shuffled_order(rng)
		var sorted := o.duplicate()
		sorted.sort()
		perm_ok = perm_ok and sorted == [0, 1, 2, 3]
		firsts[o[0]] = true
	_check(perm_ok and firsts.size() == 4, "parti sırası her seferinde karışık bir permütasyon")

	var area := Rect2(Vector2(6, 6), Vector2(420, 220))
	var rects: Array = VoteBallot.cell_rects(area)
	var no_overlap := true
	for a in range(4):
		no_overlap = no_overlap and area.encloses(rects[a])
		for b in range(a + 1, 4):
			no_overlap = no_overlap and not rects[a].intersects(rects[b])
	_check(no_overlap, "dört kutu pusulanın içinde ve üst üste binmiyor")

	var order := [2, 0, 3, 1]
	var r: Dictionary = VoteBallot.resolve(order, rects, rects[1].get_center())
	_check(r["valid"] and r["party"] == "iktidar", "kutunun ortasına basılan mühür o partiye oy")
	r = VoteBallot.resolve(order, rects, Vector2(rects[3].position.x + 2, rects[3].get_center().y))
	_check(not r["valid"] and r["party"] == "muhalefet", "çizgiye taşan mühür geçersiz")
	r = VoteBallot.resolve(order, rects, Vector2(rects[0].end.x + VoteBallot.GAP / 2.0, rects[0].get_center().y))
	_check(not r["valid"] and r["party"] == "", "kutular arasındaki boşluk geçersiz")

	gs.reset_new_game("female", "normal", "Test", "ayse")
	gs.current_week = 25 * gs.WEEKS_PER_YEAR
	var young: float = VoteBallot.tremor(gs)
	gs.current_week = 82 * gs.WEEKS_PER_YEAR
	gs.add_flag("gun_yorgun")
	var old: float = VoteBallot.tremor(gs)
	_check(young <= 3.0 and old > 15.0, "yaşlı ve yorgun el titrer (%.0f → %.0f px)" % [young, old])

	var base := { "text": "İktidara oy ver", "vote": "iktidar", "effects": { "siyasi_egilim": 10, "ruh": 1 }, "_day": { "energy": 3 } }
	var c: Dictionary = VoteBallot.to_choice(base, { "valid": true, "party": "muhalefet", "name": "Ana Muhalefet Partisi" })
	_check(c["vote"] == "muhalefet" and c["effects"]["siyasi_egilim"] == -10 and c["effects"]["ruh"] == 1 and is_same(c["_day"], base["_day"]),
		"yanlış kutuya basılan mühür oyu oraya yazar, gün bilgisi korunur")
	c = VoteBallot.to_choice(base, { "valid": true, "party": "yesil", "name": "Yeşil Kağıt Partisi" })
	_check(c["vote"] == "yok" and not c["effects"].has("siyasi_egilim"), "küçük partiye oy seçimi etkilemez")
	c = VoteBallot.to_choice(base, { "valid": false, "party": "", "name": "", "why": "Mühür hiçbir kutuya denk gelmedi" })
	_check(c["vote"] == "yok" and base["vote"] == "iktidar", "geçersiz oy sayılmaz, asıl seçenek değişmez")

	gs.reset_new_game("female", "normal", "Test", "ayse")
	gs.current_week = 30 * gs.WEEKS_PER_YEAR
	var ev := { "id": "genel_secim", "title": "Genel Seçim", "choices": [c] }
	var text: String = ee.apply_choice(ev, 0)
	_check(text.contains("denk gelmedi") and text.contains("SONUÇ"), "geçersiz oy açıklaması sonuç metninde, seçim yine yapılıyor")
	_done = true
