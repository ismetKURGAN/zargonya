extends Node

## data/events/*.json dosyalarını yükler ve her hafta hangi olayların
## tetiklenmesi gerektiğine karar verir. GameState'teki kalıcı
## alanları (triggered_event_ids, scheduled_events) günceller.

const EVENTS_DIR := "res://data/events/"
const EVENT_FILES := ["cocukluk", "lise", "universite", "kariyer", "iliskiler", "ekonomi", "genel", "meslek", "yasam", "ruh", "zincirler", "yozlasma", "yaslilik", "aile", "varlik", "ters_torpil", "oyunlar", "ebeveynlik", "gundelik", "orta_yas_yaslilik"]

var events: Dictionary = {} # id -> event tanımı
var _rng := RandomNumberGenerator.new()
## Sınav bulmacasından gelen puan (bir sonraki sınavda kullanılıp sıfırlanır).
var exam_bonus := 0
## Pazarlıkla anlaşılan fiyat oranı (bir sonraki maliyette kullanılıp 1'e döner).
var price_factor := 1.0
## Son zar atışı: { stat, chance, roll, success } (arayüz zar animasyonu için).
var last_check: Dictionary = {}
## Zar yerine bulmaca çözüldüyse sonucu buradan gelir: 1 başarı, 0 başarısızlık, -1 normal zar.
var force_check := -1


const DAY_PHASES := ["Sabah", "Öğle", "Akşam"]

func _ready() -> void:
	_rng.randomize()
	_load_events()


func _load_events() -> void:
	events.clear()
	for file_name in EVENT_FILES:
		var path: String = EVENTS_DIR + file_name + ".json"
		if not FileAccess.file_exists(path):
			push_warning("Olay dosyası bulunamadı: %s" % path)
			continue
		var f := FileAccess.open(path, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		f.close()
		if not parsed is Array:
			push_error("Olay dosyası okunamadı (JSON hatası?): %s" % path)
			continue
		for ev in parsed:
			if ev is Dictionary and ev.has("id"):
				if events.has(ev["id"]):
					push_warning("Tekrarlanan olay id: %s" % ev["id"])
				events[ev["id"]] = ev


## Bu haftaki tüm tetiklenen olayları döndürür (sırayla gösterilmek üzere).
func check_events() -> Array:
	var triggered: Array = []
	var age := GameState.get_age()
	var week := GameState.current_week

	GameState.update_makam()
	_track_study()
	_apply_weekly_plan(age)
	Economy.weekly(age)
	_apply_relationship_drift()
	var hint: String = Chronicle.weekly_hint()
	if hint != "":
		GameState.message("~ " + hint)
	if week % GameState.WEEKS_PER_YEAR == 0:
		GameState.yearly_aging(_rng)
		if GameState.death_pending:
			return triggered
		var inflation: float = Economy.yearly()
		triggered.append(Politics.build_newspaper(Politics.yearly(inflation)))
	if Politics.is_election_due():
		triggered.append(Politics.build_election_event())
		GameState.next_election_week = week + GameState.WEEKS_PER_YEAR * Politics.ELECTION_INTERVAL_YEARS

	# Sağlık dibe vurduysa beden fren yapar
	if GameState.get_value("saglik") < 15 and events.has("bitkin") and week >= int(GameState.event_cooldowns.get("bitkin", 0)):
		GameState.event_cooldowns["bitkin"] = week + 30
		triggered.append(events["bitkin"])
	var kb: Dictionary = GameState.kumbara
	if GameState.kumbara_active() and int(kb.get("amount", 0)) >= int(kb.get("capacity", 1)) and events.has("kumbara_doldu"):
		kb["rate"] = 0.0 # doldu: artık para almıyor, kesilmeyi bekliyor
		var full: Dictionary = events["kumbara_doldu"].duplicate(true)
		full["description"] = String(full["description"]).replace("{tutar}", str(int(kb["amount"])))
		triggered.append(full)
	if is_school() and GameState.ders_hafta >= KARNE_WEEKS:
		triggered.append(build_karne_event())
	triggered.append_array(_check_scheduled(week))
	triggered.append_array(_check_milestones_and_decisions(age))
	triggered.append_array(_check_random(age))

	var expanded: Array = []
	for ev in triggered:
		var with_requester := _assign_requester(ev)
		if not with_requester.is_empty():
			expanded.append_array(expand_day(with_requester))
	return expanded


## "isteyen": true olan olaylara torpil isteyen yakını atar (olayın kopyasına `_isteyen` yazılır).
## Zamanlanmış olay kendi isteyenini taşır; o kişi artık hayatında yoksa olay düşer ({} döner).
func _assign_requester(ev: Dictionary) -> Dictionary:
	if not ev.get("isteyen", false):
		return ev
	if ev.has("_isteyen"):
		return ev if GameState.relationships.has(String(ev["_isteyen"])) else {}
	var pool: Array = GameState.requester_pool()
	if pool.is_empty():
		return {}
	var out := ev.duplicate()
	out["_isteyen"] = pool[_rng.randi_range(0, pool.size() - 1)]
	return out


## Olay gösterilmeden / uygulanmadan önce çağrılır: {isteyen} ve "rel:isteyen" bu olayın kişisine bakar.
func focus(ev: Dictionary) -> void:
	if ev.has("_isteyen"):
		GameState.torpil_isteyen = String(ev["_isteyen"])


## Kritik gün: olay sabah / öğle / akşam diye üç karara bölünür. Asıl olay öğleye düşer;
## gün boyunca paylaşılan bir enerji vardır ve "gun_" ile başlayan bayraklar akşam silinir.
func expand_day(ev: Dictionary) -> Array:
	var cd: Dictionary = ev.get("critical_day", {})
	if cd.is_empty():
		return [ev]
	_clear_day_flags()
	var energy := int(cd.get("energy", 3))
	var day := { "energy": energy, "max": energy, "ended": false, "yer": String(cd.get("start", CityMap.HOME)) }
	var title := String(cd.get("title", ev.get("title", "")))
	var main_ev := ev.duplicate(true)
	main_ev.erase("critical_day")
	var phases: Array = [cd.get("sabah", {}), main_ev, cd.get("aksam", {})]
	var out: Array = []
	for i in range(phases.size()):
		var p: Dictionary = (phases[i] as Dictionary).duplicate(true)
		if p.is_empty():
			continue
		if not p.has("id"):
			p["id"] = "%s_%s" % [ev.get("id", "gun"), DAY_PHASES[i].to_lower()]
			p["type"] = "synthetic"
		p["day"] = day
		p["phase"] = DAY_PHASES[i]
		if i == 1 and cd.has("yer") and not p.has("yer"):
			p["yer"] = cd["yer"]
		p["title"] = "%s · %s" % [title, DAY_PHASES[i]]
		for c in p.get("choices", []):
			c["_day"] = day
		out.append(p)
	out[out.size() - 1]["day_end"] = true
	return out


## Seçeneğin gün enerjisinden götüreceği toplam: kendi "enerji"si + haritada uzak yere gitmenin yol payı.
func energy_cost(choice: Dictionary) -> int:
	var e := int(choice.get("enerji", 0))
	if choice.has("_day") and choice.has("yer"):
		e += CityMap.travel_energy(String(choice["_day"].get("yer", "")), String(choice["yer"]), has_car())
	return e


## Araban (ya da ailenin yanındaysan ailenin arabası) var mı? Varsa uzak yerler ek enerji istemez.
func has_car() -> bool:
	return int(GameState.shown_asset("araba")["tier"]) > 0


func _clear_day_flags() -> void:
	GameState.flags = GameState.flags.filter(func(f): return not String(f).begins_with("gun_"))


func _end_day(day: Dictionary) -> void:
	day["ended"] = true
	_clear_day_flags()


## Haftalık plan seçenekleri. Her hafta 2 blok (akşamlar + hafta sonu) seçilir.
const FOCUS_OPTIONS := {
	"ders": { "label": "Ders / kendini geliştir", "gain": "zeka", "gain2": "", "cost": "sosyallik" },
	"sosyal": { "label": "Sosyalleş", "gain": "sosyallik", "gain2": "ruh", "cost": "zeka" },
	"dinlen": { "label": "Dinlen / spor", "gain": "saglik", "gain2": "ruh", "cost": "" },
	"is": { "label": "Para kazan / mesai", "gain": "", "gain2": "", "cost": "saglik", "min_age": 15 },
	"iliski": { "label": "Sevdiklerine vakit ayır", "gain": "ruh", "gain2": "", "cost": "zeka" },
}


# --- Karne ----------------------------------------------------------------
## Okul yıllarında her dönem (26 hafta) karne gelir. Not, dönem boyunca haftalık planda derse
## ayrılan blokların oranına ve zekaya göre 0-100 arası hesaplanır.
const KARNE_WEEKS := 26
const SCHOOL_STAGES := ["ilkokul", "ortaokul", "lise"]
const TESEKKUR := 70
const TAKDIR := 85


func is_school() -> bool:
	return SCHOOL_STAGES.has(GameState.life_stage)


func _track_study() -> void:
	if not is_school():
		return
	GameState.ders_hafta += 1
	GameState.ders_puan += GameState.weekly_plan.count("ders")


## Bu dönem derse ayrılan zamanın oranı (0-1).
func study_ratio() -> float:
	var s := GameState
	return clampf(s.ders_puan / maxf(1.0, s.ders_hafta * 2.0), 0.0, 1.0)


## Rastgelelik olmadan beklenen karne notu (plan panelindeki tahmin için).
func karne_estimate() -> int:
	return clampi(roundi(25.0 + 60.0 * study_ratio() + (GameState.get_value("zeka") - 50) * 0.5), 0, 100)


static func karne_band(score: int) -> String:
	if score >= TAKDIR:
		return "takdir"
	if score >= TESEKKUR:
		return "tesekkur"
	return "orta" if score >= 50 else "kotu"


func build_karne_event() -> Dictionary:
	var s := GameState
	var score := clampi(karne_estimate() + _rng.randi_range(-4, 4), 0, 100)
	var ratio := roundi(study_ratio() * 100)
	s.ders_hafta = 0
	s.ders_puan = 0.0
	s.son_karne = score
	s.karneler.append(score)
	var band := karne_band(score)
	var head := "Karneni açtın: ortalaman %d. (Bu dönem derse ayırdığın zaman: %%%d)\n\n" % [score, ratio]
	var ev := { "id": "karne", "type": "scheduled", "title": "Karne Günü", "karne": score, "band": band }
	match band:
		"takdir":
			ev["description"] = head + "Öğretmen adını okurken 'takdir' kelimesini özellikle uzattı. Karnenin arasında kalın, parlak bir kâğıt var: TAKDİR BELGESİ. Komşu teyzenin oğlu teşekkür almış."
			ev["choices"] = [
				{ "text": "Eve koş, babana göster", "effects": { "ruh": 4, "itibar": 2, "rel:baba": 4, "para": 50 }, "set_flags": ["takdir_aldi"] },
				{ "text": "Komşu teyzeye 'tesadüfen' göster", "effects": { "sosyallik": 2, "itibar": 3, "ruh": 2 }, "set_flags": ["takdir_aldi"] },
			]
		"tesekkur":
			ev["description"] = head + "Teşekkür belgesi! Takdire az kaldı; annen 'az kalmış, az' diye üç kere söyledi, sonra yine de sarıldı."
			ev["choices"] = [
				{ "text": "Belgeyi buzdolabına as", "effects": { "ruh": 3, "rel:anne": 3 } },
				{ "text": "'Gelecek dönem kesin takdir' diye söz ver", "effects": { "zeka": 1, "ruh": 1 } },
			]
		"orta":
			ev["description"] = head + "Belge yok. Baban 'idare eder' dedi, annen 'komşunun kızı takdir almış' dedi. İkisi de aynı anda içini çekti."
			ev["choices"] = [
				{ "text": "Karneyi göster, 'gelecek dönem çalışacağım' de", "effects": { "zeka": 1, "ruh": -1 } },
				{ "text": "Karneyi çantanın en dibine katla", "effects": { "ruh": -1, "sosyallik": 1 } },
			]
		_:
			ev["description"] = head + "Karnede kırmızıyla yazılmış notlar var; öğretmen alt köşeye 'Veli toplantısına bekliyoruz' diye not düşmüş."
			ev["choices"] = [
				{ "text": "Karneyi babana göster, kaderine razı ol", "effects": { "ruh": -4, "rel:baba": -3 } },
				{ "text": "Karneyi 'kaybettiğini' söyle", "effects": { "sicil": -2, "sosyallik": 1, "ozsaygi": -2 } },
				{ "text": "Veli imzasını kendin at", "check": { "stat": "sans", "difficulty": 50,
					"success": { "text": "Kimse fark etmedi. İmzan babanınkinden güzel bile.", "effects": { "sicil": -1 } },
					"fail": { "text": "Öğretmen imzayı tanıdı; baban okula çağrıldı.", "effects": { "sicil": -4, "rel:baba": -5, "ruh": -3 } } } },
			]
	return ev


## İki blokluk haftalık planı uygular (blok başına yılda ~+4).
func _apply_weekly_plan(age: int) -> void:
	var s := GameState
	for key in s.weekly_plan:
		var focus: Dictionary = FOCUS_OPTIONS.get(key, FOCUS_OPTIONS["ders"])
		if age < int(focus.get("min_age", 0)):
			focus = FOCUS_OPTIONS["ders"]
		if focus["gain"] != "" and _rng.randf() < 0.08:
			s.modify_stat(focus["gain"], 1)
		if focus["gain2"] != "" and _rng.randf() < 0.05:
			s.modify_stat(focus["gain2"], 1)
		if focus["cost"] != "" and _rng.randf() < 0.04:
			s.modify_stat(focus["cost"], -1)
		if (key == "sosyal" or key == "is") and age >= 14 and _rng.randf() < 0.03:
			s.modify_stat("baglanti", 1)
	# Okul da az da olsa öğretir (derse oturmasan bile)
	if is_school() and _rng.randf() < 0.04:
		s.modify_stat("zeka", 1)
	# Kullanmadığın körelir: yüksek zeka ders/okumayla, yüksek sosyallik insanla korunur.
	if age >= 16 and s.get_value("zeka") > 55 and not s.weekly_plan.has("ders") and _rng.randf() < 0.035:
		s.modify_stat("zeka", -1)
	if age >= 10 and s.get_value("sosyallik") > 55 and not s.weekly_plan.has("sosyal") and _rng.randf() < 0.035:
		s.modify_stat("sosyallik", -1)
	if not s.weekly_plan.has("dinlen") and _rng.randf() < (0.03 if age < 16 else 0.06):
		s.modify_stat("saglik", -1)
	# Çocuk bünyesi çabuk toparlar
	if age < 16 and s.get_value("saglik") < 60 and _rng.randf() < 0.06:
		s.modify_stat("saglik", 1)
	# Özsaygısı dibe vurmuş biri kendini iyi hissetmekte zorlanır.
	if s.get_value("ozsaygi") < 25 and _rng.randf() < 0.05:
		s.modify_stat("ruh", -1)
	if not (s.weekly_plan.has("dinlen") or s.weekly_plan.has("iliski") or s.weekly_plan.has("sosyal")) and _rng.randf() < 0.06:
		s.modify_stat("ruh", -1)
	# Yetişkinlikte arkadaşlıklar emek ister: sosyalleşmeyen biri yavaş yavaş çevresini kaybeder.
	if age >= 18 and not (s.weekly_plan.has("sosyal") or s.weekly_plan.has("iliski")) and _rng.randf() < 0.06:
		s.modify_stat("sosyallik", -1)


## İlişkiler kendiliğinden gelişmez: ilgi görmeyen bağ zamanla zayıflar. Artış yalnızca
## emekle gelir: haftalık planda "aile/ilişki" ya da "sosyal" seçmek bir kişiyi biraz yakınlaştırır,
## "İlgilen" ile birine bilerek vakit ayırmak daha çok. Plandan gelen artış deftere yazılır.
var plan_rel_notes: Array = []


func _apply_relationship_drift() -> void:
	var s := GameState
	plan_rel_notes.clear()
	var iliski: int = s.weekly_plan.count("iliski")
	var sosyal: int = s.weekly_plan.count("sosyal")
	for id in s.relationships.keys():
		if _rng.randf() < 0.05:
			s.modify_rel(id, -1)
	var close: Array = s.relationships.keys().filter(func(i): return s.relationships[i]["type"] != "arkadas")
	var friends: Array = s.relationships.keys().filter(func(i): return s.relationships[i]["type"] in ["arkadas", "partner"])
	for k in range(iliski):
		if not close.is_empty() and _rng.randf() < 0.3:
			var id: String = close[_rng.randi() % close.size()]
			s.modify_rel(id, 1)
			plan_rel_notes.append("%s ile vakit geçirdin (+1)" % s.get_rel_name(id))
	for k in range(sosyal):
		if not friends.is_empty() and _rng.randf() < 0.25:
			var id: String = friends[_rng.randi() % friends.size()]
			s.modify_rel(id, 1)
			plan_rel_notes.append("%s ile takıldınız (+1)" % s.get_rel_name(id))
	if s.living != "aile" and _rng.randf() < 0.05:
		s.modify_stat("sosyallik", 1)
	if s.living != "aile" and s.relationships.size() <= 2 and _rng.randf() < 0.05:
		s.modify_stat("ruh", -1)


func _check_scheduled(week: int) -> Array:
	var triggered: Array = []
	var remaining: Array = []
	for sched in GameState.scheduled_events:
		if week >= int(sched.get("trigger_week", 0)):
			var eid = sched.get("event_id", "")
			if events.has(eid):
				var sev: Dictionary = events[eid]
				if sched.has("isteyen"):
					sev = sev.duplicate()
					sev["_isteyen"] = String(sched["isteyen"])
				triggered.append(sev)
		else:
			remaining.append(sched)
	GameState.scheduled_events = remaining
	return triggered


func _check_milestones_and_decisions(age: int) -> Array:
	var triggered: Array = []
	for id in events.keys():
		var ev: Dictionary = events[id]
		var etype: String = ev.get("type", "")
		if etype != "milestone" and etype != "decision":
			continue
		if GameState.triggered_event_ids.has(id):
			continue
		if ev.has("trigger_age") and age >= int(ev["trigger_age"]) and _conditions_match(ev.get("conditions", {}), age):
			triggered.append(ev)
			GameState.triggered_event_ids.append(id)
	return triggered


## Haftada en fazla bir rastgele olay seçilir; tetiklenen olay cooldown'a girer.
func _check_random(age: int) -> Array:
	var candidates: Array = []
	var week := GameState.current_week
	for id in events.keys():
		var ev: Dictionary = events[id]
		if ev.get("type", "") != "random":
			continue
		var once: bool = ev.get("once", false)
		if once and GameState.triggered_event_ids.has(id):
			continue
		if week < int(GameState.event_cooldowns.get(id, 0)):
			continue
		if ev.has("yilda_en_fazla") and int(GameState.event_cooldowns.get("%s@%d" % [id, age], 0)) >= int(ev["yilda_en_fazla"]):
			continue
		if not _conditions_match(ev.get("conditions", {}), age):
			continue
		if ev.get("isteyen", false) and GameState.requester_pool().is_empty():
			continue
		if _rng.randf() < float(ev.get("probability", 0.0)):
			candidates.append(ev)
	if candidates.is_empty():
		return []
	var picked: Dictionary = candidates[_rng.randi_range(0, candidates.size() - 1)]
	var pid: String = picked["id"]
	if picked.get("once", false):
		GameState.triggered_event_ids.append(pid)
	GameState.event_cooldowns[pid] = week + int(picked.get("cooldown_weeks", 26))
	if picked.has("yilda_en_fazla"):
		var yk := "%s@%d" % [pid, age]
		GameState.event_cooldowns[yk] = int(GameState.event_cooldowns.get(yk, 0)) + 1
	return [picked]


func _conditions_match(cond: Dictionary, age: int) -> bool:
	if cond.has("min_age") and age < int(cond["min_age"]):
		return false
	if cond.has("max_age") and age > int(cond["max_age"]):
		return false
	if cond.has("hayal_bitmedi") and (GameState.hayal == "" or Goals.dream_done()):
		return false
	if cond.has("cocuk_yas"):
		var ca := GameState.child_age()
		var rng_a: Array = cond["cocuk_yas"]
		if ca < int(rng_a[0]) or ca > int(rng_a[1]):
			return false
	if cond.has("stage") and String(cond["stage"]) != GameState.life_stage:
		return false
	if cond.has("stages") and not (cond["stages"] as Array).has(GameState.life_stage):
		return false
	if cond.has("exam_system") and String(cond["exam_system"]) != GameState.exam_system:
		return false
	if cond.has("gender") and String(cond["gender"]) != GameState.gender:
		return false
	if cond.has("family_stance") and String(cond["family_stance"]) != String(GameState.family.get("stance", "tarafsiz")):
		return false
	if cond.has("family_min_closeness") and int(GameState.family.get("closeness", 0)) < int(cond["family_min_closeness"]):
		return false
	if cond.has("election_within") and GameState.next_election_week - GameState.current_week > int(cond["election_within"]):
		return false
	if cond.has("can_torpil") and bool(cond["can_torpil"]) != GameState.can_request_torpil():
		return false
	if cond.has("makam") and bool(cond["makam"]) != (GameState.makam() != ""):
		return false
	if cond.has("makams") and not (cond["makams"] as Array).has(GameState.makam()):
		return false
	if cond.has("min_makam_weeks") and GameState.makam_weeks() < int(cond["min_makam_weeks"]):
		return false
	for key in cond.get("min", {}).keys():
		if GameState.get_value(key) < int(cond["min"][key]):
			return false
	for key in cond.get("max", {}).keys():
		var v := GameState.get_value(key)
		if v > int(cond["max"][key]) or (String(key).begins_with("rel:") and v < 0):
			return false
	for f in cond.get("flags_all", []):
		if not GameState.flags.has(f):
			return false
	for f in cond.get("flags_none", []):
		if GameState.flags.has(f):
			return false
	if cond.has("flags_any"):
		var any_found := false
		for f in cond["flags_any"]:
			if GameState.flags.has(f):
				any_found = true
				break
		if not any_found:
			return false
	if cond.has("has_asset") and GameState.asset_tier(cond["has_asset"]) == 0:
		return false
	if cond.has("no_asset") and GameState.asset_tier(cond["no_asset"]) > 0:
		return false
	if cond.has("living") and String(cond["living"]) != GameState.living:
		return false
	if cond.has("livings") and not (cond["livings"] as Array).has(GameState.living):
		return false
	if cond.has("not_living") and String(cond["not_living"]) == GameState.living:
		return false
	if cond.has("has_job") and bool(cond["has_job"]) != (int(GameState.job.get("salary", 0)) > 0):
		return false
	for r in cond.get("has_rel", []):
		if not GameState.relationships.has(r):
			return false
	for r in cond.get("no_rel", []):
		if GameState.relationships.has(r):
			return false
	return true


## Herhangi bir koşul sözlüğünü güncel duruma göre değerlendirir.
func conditions_ok(cond: Dictionary) -> bool:
	return _conditions_match(cond, GameState.get_age())


## Seçeneğin bugünkü fiyatlarla maliyeti (cost veya politika kaynaklı cost_policy). Maliyet yoksa 0.
func get_cost(choice: Dictionary) -> int:
	if choice.has("cost_policy"):
		return GameState.scaled(int(GameState.policy.get(choice["cost_policy"], 0)))
	if choice.has("cost"):
		return GameState.scaled(choice["cost"])
	if choice.has("invest"):
		var total := 0
		for k in choice["invest"].keys():
			total += GameState.scaled(choice["invest"][k])
		return total
	return 0


## Seçeneğin `requires` şartları ve maliyeti karşılanıyor mu?
func is_choice_available(choice: Dictionary) -> bool:
	if choice.has("_day") and int(choice["_day"]["energy"]) < energy_cost(choice):
		return false
	var cost := get_cost(choice)
	if cost > 0 and GameState.money < cost:
		return false
	if choice.get("sell_all", false) and GameState.portfolio_value() <= 0:
		return false
	return _conditions_match(choice.get("requires", {}), GameState.get_age())


## {partner}, {kardes}, {arkadas} gibi yer tutucuları isimlerle değiştirir.
## Seçenek metni: yer tutucular + metinde yazan tutar (ör. "2.000 ZL yatır") o günün fiyatına çevrilir,
## böylece yazı ile etiket aynı parayı söyler.
func choice_text(choice: Dictionary) -> String:
	var t := format_text(String(choice.get("text", "")))
	if not t.contains("ZL"):
		return t
	var amount := -1
	if choice.has("cost") or choice.has("cost_policy"):
		amount = get_cost(choice)
	elif choice.has("invest"):
		var inv: Dictionary = choice["invest"]
		if inv.size() == 1:
			amount = GameState.scaled(int(inv.values()[0]))
	if amount < 0:
		return t
	var re := RegEx.new()
	re.compile("\\d[\\d.]*\\s*ZL")
	return re.sub(t, GameState.zl(amount), false)


func format_text(text: String) -> String:
	text = _format_names(text)
	# İsimlerden sonra gelen ekleri ünlü uyumuna göre düzelt (Zeynep'in, Arda'nın…)
	if text.contains("'"):
		var names := {}
		for id in GameState.relationships.keys():
			names[GameState.get_rel_name(id)] = true
		names[GameState.character_name] = true
		for n in names.keys():
			text = TrEk.apply(text, String(n))
	return text


func _format_names(text: String) -> String:
	for id in GameState.relationships.keys():
		text = text.replace("{" + id + "}", GameState.get_rel_name(id))
	if text.contains("{isteyen}"):
		text = text.replace("{isteyen}", GameState.get_rel_name(GameState.torpil_isteyen) if GameState.relationships.has(GameState.torpil_isteyen) else "Bir tanıdığın")
	text = text.replace("{makam}", GameState.makam_name())
	if text.contains("{patron}"):
		var p := GameState.torpil_patron if GameState.relationships.has(GameState.torpil_patron) else GameState.best_patron()
		text = text.replace("{patron}", GameState.get_rel_name(p) if p != "" else "bir tanıdığın")
	# Hayatından çıkmış biri anılıyorsa yer tutucu çıplak kalmasın.
	for id in GameState.REL_FALLBACK_NAMES.keys():
		var token: String = "{" + id + "}"
		if not text.contains(token):
			continue
		var fallback: String = GameState.REL_FALLBACK_NAMES[id]
		for lead in ["", ". ", "! ", "? ", "\n", "'", ": '"]:
			if lead == "":
				if text.begins_with(token):
					text = fallback.capitalize().substr(0, 1) + fallback.substr(1) + text.substr(token.length())
			else:
				text = text.replace(lead + token, lead + fallback.substr(0, 1).to_upper() + fallback.substr(1))
		text = text.replace(token, fallback)
	return text


## Hiçbir seçeneği seçilemeyen olay ekranı kilitler (ör. her seçenek para ister, cebinde yok).
## Böyle bir olayın kopyasına bedelsiz bir "kabullen" seçeneği ekler; sorun yoksa olayı aynen döndürür.
const FALLBACK_CHOICE := { "text": "Elinden bir şey gelmiyor; olanı kabullen", "effects": { "ruh": -2 }, "fallback": true }

func playable(ev: Dictionary) -> Dictionary:
	var choices: Array = ev.get("choices", [])
	if choices.is_empty():
		return ev
	for c in choices:
		if is_choice_available(c):
			return ev
	var out := ev.duplicate()
	var extra := FALLBACK_CHOICE.duplicate(true)
	if ev.has("day"):
		extra["_day"] = ev["day"]
	out["choices"] = choices + [extra]
	return out


## Disco Elysium tarzı stat-check başarı olasılığı (0-100). Check yoksa -1.
func get_check_chance(choice: Dictionary) -> int:
	if not choice.has("check"):
		return -1
	var check: Dictionary = choice["check"]
	var stat_val := GameState.get_value(check.get("stat", "zeka"))
	var luck := GameState.get_value("sans")
	var chance := 50 + (stat_val - int(check.get("difficulty", 50))) * 2 + int((luck - 50) / 10.0) + int(GameState.diff()["check"])
	if GameState.flags.has("gun_odak"):
		chance += 10
	if GameState.flags.has("gun_yorgun"):
		chance -= 10
	return clampi(chance, 5, 95)


## Oyuncunun bir olay için seçtiği seçeneği uygular: statları değiştirir,
## yaşam aşamasını/sınav sistemini günceller, gecikmeli olay varsa kuyruğa ekler.
func apply_choice(event: Dictionary, choice_index: int) -> String:
	last_check = {}
	var choices: Array = event.get("choices", [])
	if choice_index < 0 or choice_index >= choices.size():
		return ""
	var choice: Dictionary = choices[choice_index]
	focus(event)
	var result := _apply_outcome(choice)
	if event.has("day"):
		var went := String(choice.get("yer", event.get("yer", "")))
		if CityMap.has_place(went):
			event["day"]["yer"] = went

	if choice.has("check"):
		var check: Dictionary = choice["check"]
		var chance := get_check_chance(choice)
		var roll := _rng.randi_range(1, 100)
		var success := roll <= chance
		last_check = { "stat": String(check.get("stat", "")), "chance": chance, "roll": roll, "success": success }
		var tag := "[%s %%%d]" % ["BAŞARILI" if success else "BAŞARISIZ", chance]
		if force_check >= 0:
			success = force_check == 1
			last_check = {}
			force_check = -1
			tag = "[BULMACAYI ÇÖZDÜN]" if success else "[BULMACA OLMADI]"
		var outcome: Dictionary = check.get("success" if success else "fail", {})
		result += "%s %s " % [tag, outcome.get("text", "")]
		result += _apply_outcome(outcome)
	if event.has("day") and (event.get("day_end", false) or choice.get("end_day", false)):
		_end_day(event["day"])
	return format_text(result.strip_edges())


## Mini oyun sonucu gibi, bir seçeneğe bağlı olmayan ek sonucu uygular.
## Plastik kumbara sonuçları:
##   { "baslat": oran }        kumbarayı başlatır, harçlığın bu oranı her hafta içine gider
##   { "ekle": tutar }         kumbaraya para atar (yoksa nakde gider)
##   { "kes": oran }           kumbarayı keser; içindekinin bu oranı harcanır, kalanı cebe
##   { "yeni": çarpan }        kesmeden yeni ve daha büyük bir hedef koyar
func _kumbara_outcome(k: Dictionary) -> String:
	var s := GameState
	if k.has("baslat"):
		s.kumbara = { "rate": float(k["baslat"]), "amount": int(s.kumbara.get("amount", 0)), "capacity": s.scaled(int(k.get("hedef", 220))) }
		return "[Kumbara hedefi: %d ZL]" % s.kumbara["capacity"]
	if k.has("ekle"):
		var amt := s.scaled(int(k["ekle"]))
		if s.kumbara_active():
			s.kumbara["amount"] = int(s.kumbara["amount"]) + amt
			return "[Kumbaraya +%d ZL: %s]" % [amt, s.kumbara_text()]
		s.add_money(amt)
		return "[+%d ZL]" % amt
	if k.has("yeni"):
		s.kumbara["capacity"] = int(int(s.kumbara.get("capacity", 0)) * float(k["yeni"]))
		s.kumbara["rate"] = float(k.get("oran", 0.5))
		return "[Yeni kumbara hedefi: %d ZL]" % s.kumbara["capacity"]
	if k.has("kes"):
		var total := int(s.kumbara.get("amount", 0))
		var spent := int(total * float(k["kes"]))
		Ses.play("para")
		s.kumbara = {}
		s.add_money(total - spent)
		return "[Kumbaradan %d ZL çıktı%s]" % [total, (", %d ZL cebine kaldı" % (total - spent)) if total > spent else ""]
	return ""


## Arayüz cesaret / kader mini oyununu kendisi oynattıysa true yapar; yoksa (simülasyon, testler)
## motor sonucu kendisi zar atarak seçer.
var mini_handled := false


func apply_extra(outcome: Dictionary) -> String:
	var text := String(outcome.get("text", ""))
	return format_text((text + " " + _apply_outcome(outcome)).strip_edges())


func _apply_outcome(choice: Dictionary) -> String:
	var s := GameState
	var result := ""
	if choice.has("rastgele"):
		var opts: Array = choice["rastgele"]
		var total := 0.0
		for o in opts:
			total += float(o.get("agirlik", 1.0))
		var r := _rng.randf() * total
		for o in opts:
			r -= float(o.get("agirlik", 1.0))
			if r <= 0.0:
				result += String(o.get("text", "")) + " " + _apply_outcome(o)
				break
	if (choice.has("cesaret") or choice.has("kader")) and not mini_handled:
		var o: Dictionary
		if choice.has("cesaret"):
			o = choice["cesaret"]["success" if _rng.randf() < 0.5 else "fail"]
		else:
			var cards: Array = choice["kader"]
			o = cards[_rng.randi() % cards.size()]
		result += apply_extra(o) + " "
	mini_handled = false
	if choice.has("kumbara"):
		result += _kumbara_outcome(choice["kumbara"]) + " "
	if choice.has("hayal"):
		Goals.set_dream(String(choice["hayal"]))
		result += "[Hayalin: %s] " % Goals.dream_title()
	if choice.has("_day") and energy_cost(choice) > 0:
		var day: Dictionary = choice["_day"]
		day["energy"] = clampi(int(day["energy"]) - energy_cost(choice), 0, int(day.get("max", day["energy"])))
	if (choice.get("set_flags", []) as Array).has("memur") and not s.memur_admitted():
		choice = choice.duplicate(true)
		choice.erase("set_job")
		choice.erase("set_life_stage")
		choice["set_flags"] = (choice["set_flags"] as Array).filter(func(f): return f != "memur" and f != "torpilli_memur")
		result += "[Güvenlik soruşturması: 'Ailenizin siyasi geçmişi kadro için uygun görülmedi.'] "


	if choice.has("cost") or choice.has("cost_policy"):
		var c := get_cost(choice)
		if price_factor != 1.0:
			c = int(round(c * price_factor))
			price_factor = 1.0
		s.add_money(-c)
		result += "(-%s) " % s.zl(c)

	if choice.has("invest"):
		for k in choice["invest"].keys():
			var amount := s.scaled(choice["invest"][k])
			if Economy.invest(k, amount):
				result += "[%s yatırımı: %d ZL] " % [Economy.INVEST_NAMES.get(k, k), amount]

	if choice.get("sell_all", false):
		result += "[Portföy bozduruldu: +%s] " % s.zl(Economy.sell_all())

	if choice.has("add_loan"):
		var ln: Dictionary = choice["add_loan"]
		Economy.add_loan(ln.get("name", "Kredi"), int(ln.get("weekly", 100)), int(ln.get("weeks", 52)))
		result += "[%s: %d hafta boyunca %s/hafta] " % [ln.get("name", "Kredi"), int(ln.get("weeks", 52)), s.zl(s.scaled(ln.get("weekly", 100)))]

	# Borç yapılandırma: eksi bakiye faiziyle birlikte uzun vadeli krediye çevrilir
	if choice.has("yapilandir") and s.money < 0:
		var weeks := int(choice["yapilandir"])
		var debt := -s.money
		var weekly_now := int(ceil(debt * 1.35 / weeks))
		s.money = 0
		Economy.add_loan("Borç yapılandırma", int(ceil(weekly_now / maxf(0.01, s.price_index))), weeks)
		result += "[Borç yapılandırıldı: %d hafta boyunca ~%s/hafta] " % [weeks, s.zl(weekly_now)]

	if choice.has("sell_asset"):
		var kind := String(choice["sell_asset"])
		var sold_name := s.asset_name(kind)
		var got := s.sell_asset(kind)
		if got > 0:
			result += "[%s satıldı: +%s] " % [sold_name, s.zl(got)]

	if choice.has("set_asset"):
		for k in choice["set_asset"].keys():
			var before := s.asset_tier(k)
			s.set_asset(k, choice["set_asset"][k])
			if s.asset_tier(k) != before:
				result += "[%s → %s] " % [s.asset_name(k, before), s.asset_name(k)]

	if choice.has("add_rel"):
		var ar: Dictionary = choice["add_rel"]
		s.add_rel(ar.get("id", "partner"), ar.get("name", "$random"), ar.get("type", "arkadas"), int(ar.get("bond", 45)))
		result += "[Yeni ilişki: %s] " % s.get_rel_name(ar.get("id", "partner"))

	if choice.has("set_rel_type"):
		for rid in choice["set_rel_type"].keys():
			if s.relationships.has(rid):
				s.relationships[rid]["type"] = choice["set_rel_type"][rid]

	if choice.has("torpil"):
		result += s.use_torpil(int(choice["torpil"]))
	if choice.has("rusvet"):
		result += "[Rüşvet verdin] " + s.corrupt(int(choice["rusvet"]))
	if choice.has("yozlas"):
		result += s.corrupt(int(choice["yozlas"]))
	if choice.has("kayir"):
		s.kayirma += int(choice["kayir"])
		s.add_flag("kayirdi")
		if s.kayirma >= 3:
			s.add_flag("dayi")
		s.modify_stat("ozsaygi", -2)
		result += "[Araya girdin: bugüne dek kayırdıkların %d] " % s.kayirma
	if choice.has("reddet"):
		s.reddetme += int(choice["reddet"])
		if s.reddetme >= 3 and s.kayirma == 0:
			s.add_flag("eyvallahsiz")
		s.modify_stat("ozsaygi", 2)
		result += "[Torpil talebini geri çevirdin] "
	if choice.has("family_closeness"):
		s.family["closeness"] = clampi(int(s.family.get("closeness", 0)) + int(choice["family_closeness"]), 0, 100)
	if choice.has("baglanti"):
		s.modify_stat("baglanti", int(choice["baglanti"]))
		result += "(Bağlantılar %+d) " % int(choice["baglanti"])

	var effects: Dictionary = choice.get("effects", {})
	var parts: Array = []
	for stat_key in effects.keys():
		var delta := int(effects[stat_key])
		if stat_key == "para":
			var amount := s.scaled(delta)
			s.add_money(amount)
			parts.append(("+" if amount > 0 else "") + s.zl(amount))
		elif String(stat_key).begins_with("rel:"):
			var rid: String = s.resolve_rel(String(stat_key).substr(4))
			if s.relationships.has(rid):
				s.modify_rel(rid, delta)
				parts.append("%s %+d" % [s.get_rel_name(rid), delta])
		elif s.stats.has(stat_key):
			s.modify_stat(stat_key, delta)
			parts.append("%s %+d" % [s.STAT_LABELS.get(stat_key, stat_key), delta])
		elif s.hidden_stats.has(stat_key):
			s.modify_stat(stat_key, delta)
		elif s.zargonya.has(stat_key):
			s.modify_zargonya(stat_key, delta)
			parts.append("%s %+d" % [s.STAT_LABELS.get(stat_key, stat_key), delta])
	if not parts.is_empty():
		result += "(" + ", ".join(parts) + ") "

	if choice.has("remove_rel"):
		var rr := String(choice["remove_rel"])
		if s.relationships.has(rr):
			result += "[%s hayatından çıktı] " % s.get_rel_name(rr)
			s.remove_rel(rr)

	if choice.has("set_living"):
		s.set_living(String(choice["set_living"]))
		result += "[Yeni yaşam: %s] " % s.LIVING_COSTS[s.living]["label"]

	if choice.has("set_job"):
		var sj: Dictionary = choice["set_job"]
		s.job = { "title": sj.get("title", "Çalışan"), "salary": s.scaled(sj.get("salary", 300)) }
		result += "[İş: %s, %s/hafta] " % [s.job["title"], s.zl(int(s.job["salary"]))]

	if choice.get("quit_job", false):
		s.job = { "title": "", "salary": 0 }
		result += "[İşsiz kaldın] "

	if choice.has("salary_raise") and int(s.job.get("salary", 0)) > 0:
		var pct := s.effective_raise(float(choice["salary_raise"]))
		s.job["salary"] = int(int(s.job["salary"]) * (1.0 + pct / 100.0))
		if pct < float(choice["salary_raise"]) * 0.5 and float(choice["salary_raise"]) > 0:
			result += "(Piyasanın çok üstündesin; zam kırpıldı) "
		result += "[Maaş: %s/hafta] " % s.zl(int(s.job["salary"]))

	if choice.has("rent_increase"):
		s.rent_extra += s.scaled(choice["rent_increase"])

	if choice.get("retire", false):
		result += GameState.retire()
	if choice.has("set_life_stage"):
		GameState.life_stage = String(choice["set_life_stage"])

	if choice.has("set_exam_system"):
		GameState.exam_system = String(choice["set_exam_system"])

	if choice.has("schedule"):
		var sched: Dictionary = choice["schedule"]
		var entry := {
			"trigger_week": GameState.current_week + int(sched.get("weeks", 0)),
			"event_id": sched.get("event_id", ""),
		}
		if sched.get("isteyen", false) and GameState.torpil_isteyen != "":
			entry["isteyen"] = GameState.torpil_isteyen
		GameState.scheduled_events.append(entry)

	for f in choice.get("set_flags", []):
		GameState.add_flag(f)
	for f in choice.get("clear_flags", []):
		GameState.flags.erase(f)

	if choice.has("exam"):
		result += _run_exam(String(choice["exam"])) + " "

	if choice.has("result_text"):
		result += String(choice["result_text"]) + " "
	if choice.has("vote"):
		result += Politics.run_election(String(choice["vote"])) + " "
	return result


## Sınav puanı: zeka + şans + geçmiş kararların izleri (flag'ler) + rastgelelik.
func _run_exam(exam: String) -> String:
	var s := GameState
	var score := s.get_value("zeka") * 0.8 + s.get_value("sans") * 0.2 + _rng.randf_range(-8.0, 8.0)
	var quiz := exam_bonus
	exam_bonus = 0
	score += quiz
	if s.flags.has("sinav_soku"):
		score -= 10
	if s.flags.has("dershane"):
		score += 6
	if s.flags.has("ozel_ders"):
		score += 4
	if s.get_value("saglik") < 30:
		score -= 6
	if s.get_value("ruh") < 30:
		score -= 6
	if exam != "kpss":
		if s.exam_system == "yeni":
			score -= maxf(0.0, s.get_value("sosyallik") - 50) * 0.3
		elif s.exam_system == "karma":
			score = score * 0.85 + s.get_value("sosyallik") * 0.15
	if s.flags.has("sizdirilmis_soru"):
		score += 8
	# Garip dershanenin 'bildiği' sorular (yalnızca üniversite sınavında).
	var sorulu := exam == "yks" and s.flags.has("sorulu_dershane")
	if sorulu:
		score += 15
	# Karneler: okul boyunca nasıl çalıştığın sınavda da konuşur.
	var karne_text := ""
	if exam != "kpss" and not s.karneler.is_empty():
		var recent: Array = s.karneler.slice(maxi(0, s.karneler.size() - 4))
		var avg := 0.0
		for k in recent:
			avg += float(k)
		avg /= recent.size()
		var kb := 4 if avg >= TAKDIR else (2 if avg >= TESEKKUR else (-3 if avg < 50 else 0))
		score += kb
		if kb != 0:
			karne_text = "Karnelerin %+d. " % kb
	if s.flags.has("gun_dinc"):
		score += 3
	if s.flags.has("gun_tekrar"):
		score += 4
	if s.flags.has("gun_gec_kaldi"):
		score -= 8
	if s.flags.has("gun_yorgun"):
		score -= 4
	s.flags.erase("sinav_soku")
	s.flags.erase("sizdirilmis_soru")

	var quiz_text := ("Sınav bulmacası %+d. " % quiz if quiz != 0 else "") + karne_text
	if sorulu:
		quiz_text += "Soruların yarısını dershanede 'çalışmıştın'. "
	if exam == "kpss":
		return quiz_text + _resolve_kpss(score)

	var tier := ""
	if exam == "lgs":
		tier = "iyi" if score >= 60 else ("orta" if score >= 44 else "kotu")
		s.add_flag("lise_" + tier)
		s.life_stage = "lise"
	elif exam == "yks":
		if s.flags.has("lise_iyi"):
			score += 6
		elif s.flags.has("lise_kotu"):
			score -= 6
		if score >= 64:
			tier = "iyi"
		elif score >= 48:
			tier = "orta"
		elif score >= 36:
			tier = "kotu"
		else:
			tier = "yok"
		s.add_flag("uni_" + tier)
		s.life_stage = "calisma" if tier == "yok" else "universite"
		# Üniversite ancak beşte bir ihtimalle ailenin şehrinde çıkar.
		if tier != "yok" and _rng.randf() < 0.2:
			s.add_flag("uni_aile_yakin")
	var names := { "iyi": "İyi", "orta": "Orta", "kotu": "Kötü", "yok": "Yerleşemedin" }
	return quiz_text + "Puanın: %d → %s" % [int(score), names.get(tier, tier)]


## KPSS: puan + mülakat (siyasi yakınlık / network) + güvenlik soruşturması (sicil).
func _resolve_kpss(score: float) -> String:
	var s := GameState
	if s.flags.has("kpss_kurs"):
		score += 5
	var text := "KPSS puanın: %d. " % int(score)
	var aile_destek: bool = s.family.get("stance", "") == "yandas" and int(s.family.get("closeness", 0)) >= 40
	var mulakat_destek := aile_destek or s.get_value("siyasi_egilim") >= 25 or s.get_value("sosyallik") >= 70
	var hired := false
	if score < 50:
		text += "Puanın atanmaya yetmedi."
	elif score < 62 and not mulakat_destek:
		text += "Puanın yetiyordu ama sözlü mülakatta 'yeterli görülmedin'."
	elif s.get_value("sicil") < 40:
		text += "Atanacaktın ama güvenlik soruşturmasından geçemedin."
	elif not s.memur_admitted((score - 62.0) * 0.005):
		text += "Puanın yetiyordu ama güvenlik soruşturması 'ailenin siyasi geçmişi' yüzünden olumsuz sonuçlandı."
	else:
		hired = true
		text += "ATANDIN!" if score >= 62 else "Mülakatı 'bir şekilde' geçtin. ATANDIN!"
	if hired:
		var ogretmen := s.flags.has("bolum_ogretmenlik")
		s.job = { "title": "Öğretmen" if ogretmen else "Devlet memuru", "salary": s.scaled(380 if ogretmen else 360) }
		s.add_flag("memur")
		s.life_stage = "kariyer"
		text += " [İş: %s, %d ZL/hafta]" % [s.job["title"], s.job["salary"]]
	else:
		s.add_flag("kpss_kaybetti")
	return text
