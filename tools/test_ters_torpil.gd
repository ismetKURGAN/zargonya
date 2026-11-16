extends SceneTree

## Ters torpil testleri: makam, torpil isteyen yakın, kayırma/geri çevirme, sonuç zincirleri.
## Kullanım: godot --headless -s res://tools/test_ters_torpil.gd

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


func _index(ev: Dictionary, prefix: String) -> int:
	for i in range(ev["choices"].size()):
		if String(ev["choices"][i]["text"]).begins_with(prefix):
			return i
	return -1


func _memur(gs) -> void:
	gs.reset_new_game("female", "normal", "Test", "ayse")
	gs.family = { "stance": "tarafsiz", "closeness": 0, "origin": 2 }
	gs.current_week = 30 * gs.WEEKS_PER_YEAR
	gs.life_stage = "kariyer"
	gs.job = { "title": "Devlet memuru", "salary": 400 }
	gs.add_flag("memur")
	gs.update_makam()


func _run() -> void:
	var gs = root.get_node("GameState")
	var engine = root.get_node("EventEngine")
	var politics = root.get_node("Politics")
	var chronicle = root.get_node("Chronicle")

	# Makam
	gs.reset_new_game("male", "normal", "Test", "tolga")
	_check(gs.makam() == "" and gs.makam_weeks() == -1, "işsizin makamı yok")
	gs.job = { "title": "Kasiyer", "salary": 260 }
	_check(gs.makam() == "", "kasiyerin makamı yok")
	var titles := { "Devlet memuru": "daire", "Öğretmen": "okul", "Hakim adayı": "adliye", "Asistan hekim": "hastane", "Pratisyen hekim (mecburi hizmet)": "hastane" }
	var ok_titles := true
	for t in titles.keys():
		gs.job = { "title": t, "salary": 400 }
		gs.flags = ["memur"] if titles[t] in ["daire", "okul", "adliye"] else []
		ok_titles = ok_titles and gs.makam() == titles[t]
	_check(ok_titles, "unvanlar doğru makama denk geliyor")
	gs.flags = ["akademisyen"]
	gs.job = { "title": "Araştırma Görevlisi", "salary": 400 }
	_check(gs.makam() == "akademi", "akademisyen → akademi")
	gs.flags = []
	gs.job = { "title": "Kafe sahibi", "salary": 550 }
	_check(gs.makam() == "isyeri", "kafe sahibi → kendi iş yeri")

	_memur(gs)
	_check(gs.makam_weeks() == 0, "makam süresi işe girince başlar")
	gs.current_week += 30
	_check(gs.makam_weeks() == 30, "makam süresi haftalarla artar")
	_check(not engine.conditions_ok({ "min_makam_weeks": 52 }) and engine.conditions_ok({ "min_makam_weeks": 26, "makams": ["daire"] }), "makam koşulları")
	gs.job = { "title": "", "salary": 0 }
	gs.update_makam()
	_check(gs.makam_week == -1 and not engine.conditions_ok({ "makam": true }), "işten çıkınca makam sıfırlanır")

	# Olay verisi
	var ids := ["tt_ilk_telefon", "tt_kadro", "tt_evrak", "tt_not", "tt_rapor", "tt_dosya", "tt_ise_al", "tt_genel", "tt_kayirilan", "tt_kus", "tt_teftis", "tt_kuyruk", "tt_eyvallahsiz"]
	var missing := ids.filter(func(id): return not engine.events.has(id))
	_check(missing.is_empty(), "ters torpil olayları yüklü %s" % str(missing))
	var bad_sched: Array = []
	for id in ids:
		_collect_schedules(engine.events.get(id, {}), bad_sched, engine)
	_check(bad_sched.is_empty(), "zamanlanan olay id'leri geçerli %s" % str(bad_sched))
	var covered := {}
	for id in ids:
		var cond: Dictionary = engine.events[id].get("conditions", {})
		for m in cond.get("makams", []):
			covered[m] = true
	_check(covered.size() == gs.MAKAM_NAMES.size(), "her makam türü için özel bir talep var")

	var jobs := { "tt_rapor": ["Asistan hekim", []], "tt_dosya": ["Hakim adayı", ["memur"]], "tt_not": ["Araştırma Görevlisi", ["akademisyen"]],
		"tt_ise_al": ["Kafe sahibi", []], "tt_kadro": ["Öğretmen", ["memur"]], "tt_evrak": ["Devlet memuru", ["memur"]] }
	var ok_jobs := true
	for id in jobs.keys():
		gs.reset_new_game("female", "normal", "Test", "ayse")
		gs.current_week = 35 * gs.WEEKS_PER_YEAR
		gs.job = { "title": jobs[id][0], "salary": 400 }
		gs.flags = jobs[id][1]
		gs.update_makam()
		gs.current_week += 30
		for other in jobs.keys():
			var expect: bool = other == id or (other == "tt_not" and id == "tt_kadro") or (other == "tt_kadro" and id == "tt_evrak")
			if engine.conditions_ok(engine.events[other]["conditions"]) != expect:
				ok_jobs = false
				print("    beklenmeyen: ", id, " → ", other)
	_check(ok_jobs, "her meslek yalnızca kendi talebini alır")

	# Torpil isteyen yakın
	_memur(gs)
	gs.current_week += 40
	var ev: Dictionary = engine._assign_requester(engine.events["tt_kadro"])
	_check(ev.has("_isteyen") and gs.requester_pool().has(ev["_isteyen"]), "talebe bir yakın atanır")
	_check(not engine.events["tt_kadro"].has("_isteyen"), "olay tanımı değişmez")
	ev["_isteyen"] = "kardes"
	gs.relationships["kardes"]["name"] = "Ece"
	engine.focus(ev)
	_check(engine.format_text(ev["description"]).begins_with("Ece akşam yemeğine"), "{isteyen} isimle değişir")
	_check(engine.format_text("{makam}") == "devlet dairesinde", "{makam} yer adıyla değişir")

	# Kayırmak
	var bond: int = gs.get_rel_bond("kardes")
	var sicil: int = gs.get_value("sicil")
	var res: String = engine.apply_choice(ev, _index(ev, "Komisyondaki"))
	_check(gs.kayirma == 1 and gs.flags.has("kayirdi"), "araya girince kayırma sayılır: " + res)
	_check(gs.get_rel_bond("kardes") > bond and gs.get_value("sicil") < sicil and gs.get_value("yozlasma") > 0, "bağ artar, sicil düşer, yozlaşma artar")
	var sched: Dictionary = gs.scheduled_events[-1]
	_check(sched["event_id"] == "tt_kayirilan" and sched.get("isteyen", "") == "kardes", "sonuç olayı aynı yakınla zamanlanır")

	# Zamanlanmış sonuç aynı kişiyi taşır; o kişi gittiyse olay düşer
	gs.torpil_isteyen = "anne"
	gs.current_week = int(sched["trigger_week"])
	var fired: Array = engine._check_scheduled(gs.current_week)
	_check(fired.size() == 1 and fired[0].get("_isteyen", "") == "kardes", "zamanı gelince olay isteyeniyle gelir")
	var kept: Dictionary = engine._assign_requester(fired[0])
	_check(not kept.is_empty(), "isteyen hayattaysa olay kalır")
	gs.remove_rel("kardes")
	_check(engine._assign_requester(fired[0]).is_empty(), "isteyen hayatından çıktıysa olay düşer")

	# Geri çevirmek
	_memur(gs)
	ev = engine._assign_requester(engine.events["tt_evrak"])
	ev["_isteyen"] = "arkadas"
	bond = gs.get_rel_bond("arkadas")
	for i in range(3):
		engine.apply_choice(ev, _index(ev, "'Sıra neyse o'"))
	_check(gs.reddetme == 3 and gs.kayirma == 0 and gs.flags.has("eyvallahsiz"), "üç ret, sıfır kayırma → eyvallahsız")
	_check(gs.get_rel_bond("arkadas") < bond, "ret bağı yıpratır")
	_check(chronicle.life_title() == "Eyvallahsız", "unvan: Eyvallahsız (%s)" % chronicle.life_title())
	_check(engine.conditions_ok(engine.events["tt_eyvallahsiz"]["conditions"]), "eyvallahsız olayı açılır")

	# Çok kayıran: dayı, kuyruk, unvan
	_memur(gs)
	ev = engine._assign_requester(engine.events["tt_evrak"])
	_check(not engine.conditions_ok(engine.events["tt_kuyruk"]["conditions"]), "kimseyi kayırmadan kuyruk oluşmaz")
	for i in range(4):
		engine.apply_choice(ev, _index(ev, "Sırasını öne al"))
	_check(gs.kayirma == 4 and gs.flags.has("dayi"), "üç kayırmadan sonra 'dayı' bayrağı")
	_check(engine.conditions_ok(engine.events["tt_kuyruk"]["conditions"]), "üç kayırmadan sonra kapıda kuyruk")
	gs.hidden_stats["yozlasma"] = 0
	_check(chronicle.life_title() == "Herkesin Dayısı", "unvan: Herkesin Dayısı (%s)" % chronicle.life_title())
	_check(String(chronicle.build_summary()["description"]).contains("4 kişiyi kayırdı"), "hayat gazetesi kayırmaları yazar")

	# İktidar değişince teftiş
	gs.scheduled_events = []
	gs.zargonya["siyasi_iklim"] = 0
	gs.ruling_party_years = 40
	politics.run_election("muhalefet")
	var has_teftis := false
	for s in gs.scheduled_events:
		has_teftis = has_teftis or s["event_id"] == "tt_teftis"
	_check(gs.government_changes == 1 and has_teftis, "iktidar değişince kayıran memura teftiş gelir")

	# Teftiş: itiraf
	_memur(gs)
	gs.hidden_stats["yozlasma"] = 20
	var teftis: Dictionary = engine.events["tt_teftis"]
	engine.apply_choice(teftis, _index(teftis, "Olduğu gibi"))
	_check(gs.flags.has("teftis_yedi") and gs.get_value("yozlasma") == 14, "itiraf yozlaşmayı azaltır, dosyaya not düşer")

	# Rastgele havuz: yakını olmayan birine talep gelmez
	_memur(gs)
	gs.current_week += 60
	gs.relationships = {}
	gs.add_rel("cocuk1", "Can", "cocuk", 80)
	var got := 0
	for i in range(3000):
		gs.event_cooldowns = {}
		for e in engine._check_random(gs.get_age()):
			got += 1 if e.get("isteyen", false) else 0
	_check(got == 0, "torpil isteyecek yakın yoksa talep olayı seçilmez")
	gs.add_rel("arkadas", "Mert", "arkadas", 50)
	got = 0
	for i in range(3000):
		gs.event_cooldowns = {}
		gs.triggered_event_ids = []
		for e in engine._check_random(gs.get_age()):
			got += 1 if e.get("isteyen", false) else 0
	_check(got > 0, "makam + yakın varsa talepler gelir (3000 haftada %d)" % got)

	# Kayıt / yükleme
	_memur(gs)
	gs.kayirma = 2
	gs.reddetme = 1
	gs.makam_week = 1500
	gs.scheduled_events = [{ "trigger_week": 9999, "event_id": "tt_kayirilan", "isteyen": "anne" }]
	var data: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	gs.reset_new_game("male", "normal")
	gs.from_dict(data)
	_check(gs.kayirma == 2 and gs.reddetme == 1 and gs.makam_week == 1500 and gs.scheduled_events[0]["isteyen"] == "anne", "kayıt/yükleme ters torpil durumunu korur")
	data.erase("kayirma")
	data.erase("makam_week")
	gs.from_dict(data)
	_check(gs.kayirma == 0 and gs.makam_week == -1, "eski kayıtlar varsayılanlarla açılır")


func _collect_schedules(o, bad: Array, engine) -> void:
	if o is Dictionary:
		if o.has("schedule") and not engine.events.has(String(o["schedule"].get("event_id", ""))):
			bad.append(o["schedule"].get("event_id", ""))
		for v in o.values():
			_collect_schedules(v, bad, engine)
	elif o is Array:
		for v in o:
			_collect_schedules(v, bad, engine)
