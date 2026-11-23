extends SceneTree

## Karne sistemi, başlangıç hakları, rastgele sonuçlar ve yeni olay dalları için testler.
## Kullanım: godot --headless -s res://tools/test_karne.gd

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


func _karne_after(gs, engine, plan: Array, zeka: int) -> Dictionary:
	gs.reset_new_game("male", "normal")
	gs.life_stage = "ilkokul"
	gs.stats["zeka"] = zeka
	gs.weekly_plan = plan
	for i in range(engine.KARNE_WEEKS):
		engine._track_study()
	return engine.build_karne_event()


func _run() -> void:
	var gs = root.get_node("GameState")
	var engine = root.get_node("EventEngine")

	# Bant sınırları
	_check(engine.karne_band(69) == "orta", "69 → belge yok")
	_check(engine.karne_band(70) == "tesekkur", "70 → teşekkür")
	_check(engine.karne_band(84) == "tesekkur", "84 → teşekkür")
	_check(engine.karne_band(85) == "takdir", "85 → takdir")
	_check(engine.karne_band(100) == "takdir", "100 → takdir")
	_check(engine.karne_band(30) == "kotu", "30 → kötü")

	# Çok çalışan ile hiç çalışmayan
	var cok: Dictionary = _karne_after(gs, engine, ["ders", "ders"], 70)
	_check(int(cok["karne"]) >= 85 and cok["band"] == "takdir", "her hafta ders + zeka 70 → takdir (%d)" % cok["karne"])
	_check(gs.ders_hafta == 0 and gs.son_karne == int(cok["karne"]), "karne sonrası sayaç sıfırlandı, son karne saklandı")
	var az: Dictionary = _karne_after(gs, engine, ["oyun", "oyun"], 50)
	_check(int(az["karne"]) < 70, "hiç ders yok → belge yok (%d)" % az["karne"])
	for k in [cok, az]:
		_check(k["karne"] >= 0 and k["karne"] <= 100, "karne 0-100 arası")
		_check(not (k["choices"] as Array).is_empty(), "karne olayının seçenekleri var")

	# Okulda 26 hafta sonra karne olayı tetiklenir
	gs.reset_new_game("female", "normal")
	gs.life_stage = "ilkokul"
	gs.ders_hafta = engine.KARNE_WEEKS - 1
	var evs: Array = engine.check_events()
	_check(evs.any(func(e): return e.get("id", "") == "karne"), "dönem sonunda karne günü geliyor")

	# Başlangıç hakları
	gs.reset_new_game("male", "normal")
	var before := int(gs.stats["zeka"])
	var alloc := { "zeka": 6, "sosyallik": 2, "saglik": 0, "ruh": 0 }
	_check(gs.start_points_left(alloc) == 0, "8 hak dağıtıldı → kalan 0")
	gs.apply_start_points(alloc)
	_check(int(gs.stats["zeka"]) == mini(100, before + 12), "zeka +12")
	_check(gs.start_points_left({ "zeka": -2 }) == gs.START_POINTS + 2, "bir stattan kısmak hak kazandırır")

	# Rastgele: alık kuzen zekayı düşürür, sevdiğin kuzen sosyalliği artırır
	var ev: Dictionary = engine.events["akrabalar_geldi"]
	var seen := {}
	for i in range(60):
		gs.reset_new_game("male", "normal")
		var z := int(gs.stats["zeka"])
		var so := int(gs.stats["sosyallik"])
		engine.apply_choice(ev, 0)
		if int(gs.stats["zeka"]) < z:
			seen["alik"] = true
		if int(gs.stats["sosyallik"]) > so:
			seen["sevilen"] = true
	_check(seen.has("alik") and seen.has("sevilen"), "kuzen bazen sevilen, bazen alık geliyor")

	# Kader kartları ve cesaret: arayüz yoksa motor kendisi seçer
	gs.reset_new_game("male", "normal")
	gs.life_stage = "universite"
	var yig: Dictionary = engine.events["university_overcrowded_department"]
	var idx := (yig["choices"] as Array).size() - 1
	var res: String = engine.apply_choice(yig, idx)
	_check(gs.life_stage == "calisma" and gs.flags.has("okulu_birakti"), "okulu bırakınca çalışma hayatına geçildi")
	_check(res.length() > 0, "kader kartı sonucu yazıldı")

	# Ailenin yanında kalma yalnızca üniversite ailenin şehrindeyse
	gs.reset_new_game("male", "normal")
	var yurt: Dictionary = engine.events["uni_yurt"]
	_check(not engine.is_choice_available(yurt["choices"][3]), "üniversite uzaktaysa ailenin yanı yok")
	gs.add_flag("uni_aile_yakin")
	_check(engine.is_choice_available(yurt["choices"][3]), "üniversite yakınsa ailenin yanı açık")
	var oz := int(gs.hidden_stats["ozsaygi"])
	engine.apply_choice(yurt, 1)
	_check(int(gs.hidden_stats["ozsaygi"]) <= oz - 10, "cemaat yurdu özsaygıyı 10 düşürür")

	# Bedelli parasızsa seçilemez
	gs.reset_new_game("male", "normal")
	gs.money = 0
	var ask: Dictionary = engine.events["askerlik"]
	var bed: Dictionary = (ask["choices"] as Array).filter(func(c): return c.has("cost_policy"))[0]
	_check(not engine.is_choice_available(bed), "parasız bedelli ödenemez")

	# Yurt dışı: evliysen eşinle gidersin, sevgiliysen ayrılırsın
	var bg: Dictionary = engine.events["beyin_gocu"]
	gs.reset_new_game("male", "normal")
	gs.add_rel("partner", "Deniz", "partner", 50)
	_check(engine.is_choice_available(bg["choices"][1]) and not engine.is_choice_available(bg["choices"][0]), "sevgili varken 'ayrılarak git' seçeneği")
	engine.apply_choice(bg, 1)
	_check(not gs.relationships.has("partner"), "yurt dışına gidince sevgili ayrıldı")
	gs.reset_new_game("male", "normal")
	gs.add_rel("partner", "Deniz", "es", 60)
	gs.add_flag("evli")
	_check(engine.is_choice_available(bg["choices"][2]), "evliyken 'eşinle git' seçeneği")

	# Plastik kumbara: harçlığın yarısı içine gider, dolunca kesilir
	var eco = root.get_node("Economy")
	gs.reset_new_game("male", "normal")
	engine.apply_choice(engine.events["kumbara"], 0)
	_check(gs.kumbara_active(), "kumbara başladı")
	var m0: int = gs.money
	eco.weekly(8)
	_check(int(gs.kumbara["amount"]) > 0, "harçlığın bir kısmı kumbaraya gitti")
	engine.apply_choice(engine.events["harclik_bayram"], 0)
	_check(int(gs.kumbara["amount"]) >= 120, "bayram harçlığı kumbaraya atıldı")
	gs.kumbara["amount"] = int(gs.kumbara["capacity"])
	var full_evs: Array = engine.check_events()
	var kd: Array = full_evs.filter(func(e): return e.get("id", "") == "kumbara_doldu")
	_check(kd.size() == 1 and String(kd[0]["description"]).contains(str(gs.kumbara["amount"])), "kumbara dolunca 'Kumbara Doldu' geliyor")
	var cap: int = gs.kumbara["amount"]
	m0 = gs.money
	engine.apply_choice(kd[0], 2) # ansiklopedi: %60 harca, kalanı cebe
	_check(gs.kumbara.is_empty() and gs.money - m0 == cap - int(cap * 0.6), "kesilen kumbaradan artan para cebe girdi")
	_check(gs.flags.has("ansiklopedi"), "alınan şey kaydedildi")

	# Bayram harçlığı yılda en fazla iki kez
	gs.reset_new_game("female", "normal")
	var bayram := 0
	for wk in range(52):
		gs.current_week = 9 * 52 + wk
		for e in engine._check_random(9):
			if e["id"] == "harclik_bayram":
				bayram += 1
	_check(bayram <= 2, "bayram harçlığı bir yılda en fazla 2 (%d)" % bayram)

	# Ebeveynlik: çocuğun yaşına bağlı olaylar
	gs.reset_new_game("female", "normal")
	gs.current_week = 30 * 52
	gs.add_rel("cocuk", "Defne", "cocuk", 85)
	_check(gs.child_age() == 0, "yeni doğan çocuk 0 yaşında")
	var okul: Dictionary = engine.events["cocuk_okul"]
	_check(not engine._conditions_match(okul["conditions"], gs.get_age()), "bebekken okul olayı gelmez")
	gs.current_week += 6 * 52
	_check(gs.child_age() == 6 and engine._conditions_match(okul["conditions"], gs.get_age()), "6 yaşında ilk okul günü gelebilir")
	_check(engine.format_text("{cocuk}'ın karnesi").begins_with("Defne'nin"), "çocuğun adı ekle uyumlu")

	# Maaş: piyasanın çok üstündeyken zam kırpılır
	gs.reset_new_game("male", "normal")
	gs.current_week = 25 * 52
	gs.job = { "title": "Uzman", "salary": gs.market_wage() * 3 }
	_check(gs.effective_raise(30.0) == 0.0, "piyasanın 3 katı maaşa zam yok")
	gs.job["salary"] = int(gs.market_wage() * 0.8)
	_check(gs.effective_raise(30.0) == 30.0, "piyasanın altındaysan zam tam")
	_check(gs.zl(7194194) == "7.194.194 ZL" and gs.zl(-1500) == "-1.500 ZL" and gs.zl(12300000) == "12,3 milyon ZL", "para okunur yazılıyor")

	# Borç yapılandırma: eksi bakiye uzun vadeli krediye döner
	gs.reset_new_game("male", "normal")
	gs.current_week = 40 * 52
	gs.money = -26000
	var n_loans: int = gs.loans.size()
	engine.apply_choice(engine.events["borc_yapilandirma"], 0)
	_check(gs.money == 0 and gs.loans.size() == n_loans + 1, "borç krediye çevrildi")
	var ln: Dictionary = gs.loans[-1]
	_check(absi(int(ln["weekly"]) * 260 - int(26000 * 1.35)) < 600, "taksit toplamı borç + faiz kadar (%d/hf)" % ln["weekly"])

	# İlişkiler emeksiz gelişmez
	gs.reset_new_game("female", "normal")
	gs.current_week = 10 * 52
	gs.living = "aile"
	gs.weekly_plan = ["ders", "dinlen"]
	var before_bonds := {}
	for id in gs.relationships.keys():
		before_bonds[id] = gs.get_rel_bond(id)
	var grew := false
	for w in range(104):
		engine._apply_relationship_drift()
		for id in gs.relationships.keys():
			if gs.get_rel_bond(id) > int(before_bonds[id]):
				grew = true
	_check(not grew, "planda aile/sosyal yokken hiçbir bağ kendiliğinden artmadı")
	var some: String = gs.relationships.keys()[0]
	var b0: int = gs.get_rel_bond(some)
	var msg: String = gs.spend_time_with(some)
	_check(msg != "" and gs.get_rel_bond(some) > b0, "İlgilen bağı artırır: " + msg)
	_check(gs.can_spend_time(gs.relationships.keys()[1]) == -1, "haftada yalnızca bir kişiye vakit ayrılır")
	gs.current_week += 1
	_check(gs.can_spend_time(some) > 0, "aynı kişiye hemen tekrar olmaz")

	# Gazete: köşeler ve kişisel haber
	var pol = root.get_node("Politics")
	gs.reset_new_game("male", "normal", "Kerem")
	gs.current_week = 12 * 52
	gs.year_snapshot = { "flags": [] }
	gs.add_flag("takdir_aldi")
	var paper: Dictionary = pol.build_newspaper(pol.yearly(0.1))
	var txt: String = paper["description"]
	_check(txt.contains("★") and txt.contains("Kerem"), "gazetede oyuncunun haberi var")
	_check(txt.count("— ") >= 2, "gazetede iki köşe var")
	var titles := {}
	for i in range(6):
		var t: String = pol.build_newspaper(pol.yearly(0.1))["description"]
		titles["|".join(t.split("\n").slice(3, 6))] = true
	_check(titles.size() >= 4, "manşetler yıldan yıla değişiyor (%d farklı)" % titles.size())
