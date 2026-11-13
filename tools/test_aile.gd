extends SceneTree

## Rastgele aile, iktidar değişimi şokları ve memurluk kuralları için testler.
## Kullanım: godot --headless -s res://tools/test_aile.gd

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


func _election_lost(gs, politics) -> String:
	gs.zargonya["siyasi_iklim"] = 0
	gs.ruling_party_years = 40
	return politics.run_election("muhalefet")


func _run() -> void:
	var gs = root.get_node("GameState")
	var politics = root.get_node("Politics")
	var engine = root.get_node("EventEngine")

	var tiers := [0, 0, 0, 0, 0]
	var stances := { "yandas": 0, "tarafsiz": 0, "muhalif": 0 }
	var combos := {}
	for i in range(2000):
		gs.reset_new_game("male", "normal")
		tiers[gs.wealth_tier()] += 1
		stances[gs.family["stance"]] += 1
		combos["%s_%d" % [gs.family["stance"], gs.family["origin"]]] = true
	print("  servet kademeleri: %s, duruş: %s" % [tiers, stances])
	_check(tiers[0] > 250 and tiers[4] > 20 and tiers[4] < 150, "her servet kademesi çıkıyor, zengin nadir")
	_check(stances["yandas"] > 600 and stances["muhalif"] > 500 and stances["tarafsiz"] > 300, "üç siyasi duruş da çıkıyor")
	_check(combos.has("yandas_0") and combos.has("muhalif_0") and combos.has("yandas_4") and combos.has("muhalif_4"), "yandaş fakir, muhalif fakir, yandaş zengin, muhalif zengin mümkün")

	# Yandaş aile + iktidar düşer → servet kaybı, duruş tersine döner
	gs.reset_new_game("male", "normal")
	gs.family = { "stance": "yandas", "closeness": 80, "origin": 4 }
	gs.stats["finans"] = 88
	var text := _election_lost(gs, politics)
	_check(gs.stats["finans"] == 88 - (10 + 28), "yandaş aile iktidar düşünce 38 servet kaybeder (finans %d)" % gs.stats["finans"])
	_check(gs.wealth_name() == "Orta halli", "Zengin → Orta halli (iki kademe)")
	_check(gs.family["stance"] == "muhalif", "eski yandaş aile artık muhalif")
	_check(text.contains("ihaleler iptal"), "seçim sonucu metni aile şokunu anlatıyor")

	# Mallar kaçırıldıysa kayıp yarıya iner
	gs.reset_new_game("male", "normal")
	gs.family = { "stance": "yandas", "closeness": 80, "origin": 4 }
	gs.stats["finans"] = 88
	gs.add_flag("varlik_kacirildi")
	_election_lost(gs, politics)
	_check(gs.stats["finans"] == 88 - 19, "mallar akrabalara geçirildiyse kayıp yarıya iner (finans %d)" % gs.stats["finans"])

	# Muhalif aile yükselir
	gs.reset_new_game("male", "normal")
	gs.family = { "stance": "muhalif", "closeness": 60, "origin": 1 }
	gs.stats["finans"] = 30
	_election_lost(gs, politics)
	_check(gs.stats["finans"] > 30 and gs.family["stance"] == "yandas", "muhalif aile yeni iktidarda yükselir ve yandaş olur")

	# Torpilli memur iktidar değişince işsiz kalır, liyakatli memur kalmaz
	gs.reset_new_game("male", "normal")
	gs.current_week = 30 * gs.WEEKS_PER_YEAR
	gs.job = { "title": "Memur (referanslı)", "salary": 380 }
	gs.add_flag("memur")
	gs.add_flag("torpilli_memur")
	_election_lost(gs, politics)
	_check(not gs.has_job() and not gs.flags.has("memur") and gs.flags.has("kadrodan_atildi"), "torpilli memur iktidar değişince işsiz kalır")
	gs.reset_new_game("male", "normal")
	gs.job = { "title": "Devlet memuru", "salary": 360 }
	gs.add_flag("memur")
	_election_lost(gs, politics)
	_check(gs.has_job() and gs.flags.has("memur"), "liyakatle giren memur işini korur")

	# Muhalif aile → memur olma şansı ~%15
	gs.reset_new_game("male", "normal")
	gs.family = { "stance": "muhalif", "closeness": 50, "origin": 2 }
	var ok := 0
	for i in range(4000):
		if gs.memur_admitted():
			ok += 1
	var rate := ok / 4000.0
	_check(rate > 0.12 and rate < 0.18, "muhalif aile memur kabul oranı ~%%15 (%.3f)" % rate)
	ok = 0
	for i in range(4000):
		if gs.memur_admitted(1.0):
			ok += 1
	_check(ok / 4000.0 < 0.28, "sınav bonusu en fazla +%%10 (%.3f)" % (ok / 4000.0))
	gs.family["stance"] = "tarafsiz"
	_check(gs.memur_admitted(), "tarafsız aile için engel yok")

	# Olay seçeneğiyle torpilli kadro: muhalif aileye çoğunlukla engel
	var ev: Dictionary = engine.events["torpil_talebi"]
	var idx := -1
	for i in range(ev["choices"].size()):
		if String(ev["choices"][i]["text"]).begins_with("Bir kadroya"):
			idx = i
	var hired := 0
	for i in range(400):
		gs.reset_new_game("male", "normal")
		gs.current_week = 25 * gs.WEEKS_PER_YEAR
		gs.family = { "stance": "muhalif", "closeness": 50, "origin": 2 }
		engine.apply_choice(ev, idx)
		if gs.has_job():
			hired += 1
			_check(gs.flags.has("torpilli_memur"), "torpille kadroya giren 'torpilli_memur' işaretlenir") if hired == 1 else null
	_check(hired > 30 and hired < 100, "muhalif aile torpille bile ~%%15 kadroya girer (%d/400)" % hired)

	# Kayıt / yükleme
	gs.reset_new_game("female", "normal")
	gs.family = { "stance": "muhalif", "closeness": 33, "origin": 0 }
	var d: Dictionary = gs.to_dict()
	gs.reset_new_game("male", "normal")
	gs.from_dict(JSON.parse_string(JSON.stringify(d)))
	_check(gs.family["stance"] == "muhalif" and int(gs.family["closeness"]) == 33 and int(gs.family["origin"]) == 0, "aile bilgisi kayıtta korunur")
	d.erase("family")
	gs.from_dict(d)
	_check(gs.family["stance"] == "tarafsiz", "eski kayıtlarda aile tarafsız sayılır")
	_check(gs.family_intro().length() > 20, "aile tanıtım metni üretiliyor")
