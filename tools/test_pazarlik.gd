extends SceneTree

## Pazarlık: satıcı tabanı, karşı teklif, sabır ve indirimli alım.
## Kullanım: godot --headless -s res://tools/test_pazarlik.gd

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
	var engine = root.get_node("EventEngine")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11

	var yasam: Dictionary = engine.events["ev_firsati"]
	var daire: Dictionary = yasam["choices"][_choice_index(yasam, "Peşin daire")]
	var kredi: Dictionary = yasam["choices"][_choice_index(yasam, "Konut kredisiyle")]
	var villa: Dictionary = yasam["choices"][_choice_index(yasam, "Babanın ihale")]
	_check(Haggle.applies(daire, int(daire["cost"])), "peşin daire pazarlığa açık")
	_check(not Haggle.applies(kredi, int(kredi["cost"])), "krediyle alım pazarlığa kapalı")
	_check(not Haggle.applies(villa, 0), "bedava ihale villası pazarlığa kapalı")

	var lo := 1.0
	var hi := 0.0
	for i in range(500):
		var f := Haggle.floor_ratio(50, 30, rng)
		lo = minf(lo, f)
		hi = maxf(hi, f)
	_check(lo >= 0.80 and hi <= 0.94, "orta sosyallikte taban %%80–94 (%.2f–%.2f)" % [lo, hi])
	var avg_low := 0.0
	var avg_high := 0.0
	for i in range(500):
		avg_low += Haggle.floor_ratio(20, 10, rng) / 500.0
		avg_high += Haggle.floor_ratio(95, 90, rng) / 500.0
	_check(avg_high < avg_low - 0.05, "sosyallik ve bağlantı tabanı düşürür (%.2f → %.2f)" % [avg_low, avg_high])

	# Taban üstü teklif hemen kabul
	var st := Haggle.start(60000, 50, 30, rng)
	_check(Haggle.offer(st, int(st["floor"]), rng) == "deal" and st["price"] == st["floor"], "tabana eşit teklif kabul edilir")

	# Karşı teklif fiyatı düşürür ama tabanın altına inmez
	st = Haggle.start(60000, 50, 30, rng)
	st["patience"] = 9
	var prev: int = st["ask"]
	var ok_counter := true
	for i in range(6):
		var r := Haggle.offer(st, int(st["floor"]) - 100, rng)
		ok_counter = ok_counter and r == "counter" and st["ask"] <= prev and st["ask"] >= st["floor"]
		prev = st["ask"]
	_check(ok_counter, "karşı teklif iner, tabanın altına düşmez (%d ZL, taban %d ZL)" % [st["ask"], st["floor"]])

	# Çok düşük teklif sabrı iki kat tüketir
	st = Haggle.start(60000, 50, 30, rng)
	st["patience"] = 2
	_check(Haggle.offer(st, 1000, rng) == "walk", "çok düşük teklif satıcıyı kaçırır")

	# Makul tekliflerle oynayan oyuncu çoğunlukla anlaşır ve indirim alır
	var deals := 0
	var disc := 0.0
	for i in range(400):
		st = Haggle.start(60000, 50, 30, rng)
		var res := "counter"
		while res == "counter":
			res = Haggle.offer(st, Haggle.offer_amount(st, 0.88), rng)
		if res == "deal":
			deals += 1
			disc += Haggle.discount_pct(st)
	_check(deals > 200 and deals < 400, "makul teklif stratejisi: %d / 400 anlaşma" % deals)
	_check(disc / maxf(1, deals) >= 5.0, "anlaşmalarda ortalama indirim %%%.1f" % (disc / maxf(1, deals)))

	# price_factor maliyete uygulanır ve sıfırlanır
	gs.reset_new_game("female", "normal", "Test", "ayse")
	gs.money = 200000
	var cost: int = engine.get_cost(daire)
	engine.price_factor = 0.85
	var before: int = gs.money
	engine.apply_choice(yasam, _choice_index(yasam, "Peşin daire"))
	_check(before - gs.money == int(round(cost * 0.85)), "pazarlık fiyatı ödenir (%d ZL yerine %d ZL)" % [cost, before - gs.money])
	_check(engine.price_factor == 1.0 and gs.asset_tier("ev") == 2, "oran sıfırlanır, daire alınır")
	_done = true
