extends SceneTree

## Sağlamlık testleri: çıkışsız olay, hayatından çıkmış kişinin adı, öksüz kalınca yaşam yeri, defter sınırı.
## Kullanım: godot --headless -s res://tools/test_saglamlik.gd

var _started := false
var _fails := 0


func _process(_delta: float) -> bool:
	if _started:
		return true
	_started = true
	_run()
	print("SONUÇ: %s" % ("BAŞARILI" if _fails == 0 else "%d HATA" % _fails))
	quit(1 if _fails > 0 else 0)
	return true


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  HATA ") + label)
	if not cond:
		_fails += 1


func _run() -> void:
	var gs = root.get_node("GameState")
	var engine = root.get_node("EventEngine")

	# Hiçbir seçeneği seçilemeyen olay: bedelsiz bir çıkış eklenir, asıl tanım değişmez
	gs.reset_new_game("female", "normal", "Test", "ayse")
	gs.current_week = 30 * gs.WEEKS_PER_YEAR
	gs.money = 0
	var locked := { "id": "t", "title": "t", "description": "t", "choices": [{ "text": "Öde", "cost": 100 }, { "text": "Şart", "requires": { "min": { "zeka": 101 } } }] }
	var fixed: Dictionary = engine.playable(locked)
	_check(fixed["choices"].size() == 3 and locked["choices"].size() == 2, "kilitli olaya çıkış seçeneği eklenir, tanım değişmez")
	_check(engine.is_choice_available(fixed["choices"][2]), "eklenen seçenek seçilebilir")
	var ruh: int = gs.get_value("ruh")
	engine.apply_choice(fixed, 2)
	_check(gs.get_value("ruh") < ruh and gs.money == 0, "kabullenmek ruhu yorar, para istemez")
	gs.money = 500
	_check(is_same(engine.playable(locked), locked), "seçilebilir seçenek varsa olay aynen kalır")
	gs.money = 0
	gs.assets["araba"] = 1
	var trafik: Dictionary = engine.events["trafik_cevirmesi"]
	_check(is_same(engine.playable(trafik), trafik), "parasız trafik çevirmesinde de bir çıkış var")
	var stuck: Array = []
	gs.money = -5000
	gs.stats = { "zeka": 0, "sosyallik": 0, "saglik": 0, "ruh": 0, "finans": 0 }
	gs.hidden_stats = { "sicil": 0, "sans": 0, "siyasi_egilim": 0, "itibar": 0, "baglanti": 0, "yozlasma": 0 }
	gs.relationships = {}
	for id in engine.events.keys():
		var ev: Dictionary = engine.events[id]
		if is_same(engine.playable(ev), ev):
			continue
		stuck.append(id)
	_check(stuck.is_empty(), "en kötü durumda bile (borçlu, yalnız, tüm statlar 0) her olayın bir çıkışı var %s" % str(stuck))

	# Hayatından çıkmış biri metinde çıplak {yer tutucu} olarak kalmaz
	gs.reset_new_game("female", "normal", "Test", "ayse")
	gs.remove_rel("arkadas")
	var t: String = engine.format_text("{arkadas} aradı. Sonra {partner} ile konuştun.")
	_check(not t.contains("{") and t.begins_with("Eski arkadaşın aradı") and t.contains("eski sevgilin ile"), "eksik kişi adı yerine genel ad: " + t)
	gs.add_rel("arkadas", "Mert", "arkadas", 50)
	_check(engine.format_text("{arkadas} aradı.") == "Mert aradı.", "kişi varsa adı yazılır")

	# Sonuç metninde stat anahtarı değil adı görünür
	var res: String = engine.apply_choice({ "choices": [{ "text": "x", "effects": { "saglik": -2, "ruh": 1 } }] }, 0)
	_check(res.contains("Sağlık -2") and res.contains("Ruh +1") and not res.contains("saglik"), "sonuçta okunur stat adları: " + res)

	# Anne baba ölünce "ailenin yanında" biter
	gs.reset_new_game("male", "normal", "Test", "tolga")
	gs.current_week = 45 * gs.WEEKS_PER_YEAR
	gs.stats["finans"] = 10
	gs._lose_parent("anne", 72)
	_check(gs.living == "aile", "bir ebeveyn hayattayken aile evinde kalınır")
	gs._lose_parent("baba", 75)
	_check(gs.living == "ev" and gs.weekly_expense() > 0, "ikisi de gidince yoksul ailenin çocuğu kiraya çıkar")
	gs.reset_new_game("male", "normal", "Test", "tolga")
	gs.current_week = 45 * gs.WEEKS_PER_YEAR
	gs.stats["finans"] = 70
	gs._lose_parent("anne", 72)
	gs._lose_parent("baba", 75)
	_check(gs.living == "kendi_ev" and gs.asset_tier("ev") > 0, "varlıklı ailenin evi miras kalır, orada yaşanır")
	gs.reset_new_game("male", "normal", "Test", "tolga")
	gs.current_week = 12 * gs.WEEKS_PER_YEAR
	gs._lose_parent("anne", 40)
	gs._lose_parent("baba", 43)
	_check(gs.living == "aile", "çocuk yaşta öksüz kalan akrabaların yanında kalır")

	# Defter kaydı sınırlı
	gs.reset_new_game("male", "normal", "Test", "tolga")
	for i in range(gs.LOG_LIMIT + 50):
		gs.add_log("satır %d" % i)
	_check(gs.event_log.size() == gs.LOG_LIMIT and gs.event_log[-1] == "satır %d" % (gs.LOG_LIMIT + 49), "defter son %d satırı saklar" % gs.LOG_LIMIT)
