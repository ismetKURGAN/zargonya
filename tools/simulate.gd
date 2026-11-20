extends SceneTree

## Denge botu: yüzlerce hayatı rastgele kararlarla oynar ve özet rapor basar.
## Kullanım (proje klasöründe):
##   godot --headless -s res://tools/simulate.gd -- 300 normal
## Argümanlar: [hayat sayısı = 200] [zorluk = normal | rahat | gercekler]
## Not: Başarımları ve kayıt dosyasını değiştirmez.

var _started := false


func _process(_delta: float) -> bool:
	if _started:
		return true
	_started = true
	_run()
	quit()
	return true


func _run() -> void:
	var gs = root.get_node_or_null("GameState")
	var engine = root.get_node_or_null("EventEngine")
	var chronicle = root.get_node_or_null("Chronicle")
	if gs == null or engine == null or chronicle == null:
		push_error("Autoload'lar bulunamadı. Komutu proje klasöründen çalıştırın.")
		return

	var args := OS.get_cmdline_user_args()
	var lives := int(args[0]) if args.size() > 0 else 200
	var difficulty: String = args[1] if args.size() > 1 else "normal"
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var focus_keys: Array = engine.FOCUS_OPTIONS.keys()

	var event_counts := {}
	var title_counts := {}
	var flag_counts := {}
	var stage_counts := {}
	var sums := { "zeka": 0.0, "sosyallik": 0.0, "saglik": 0.0, "ruh": 0.0, "real_money": 0.0, "events": 0.0, "score": 0.0 }
	var counters := { "debt": 0, "job": 0, "married": 0, "child": 0, "house": 0, "house_lux": 0, "car": 0, "car_lux": 0, "seized": 0, "partner": 0, "memur": 0, "gov_change": 0, "emigrated": 0, "low_ruh": 0, "torpil": 0, "yozlasmis": 0, "makam": 0, "dayi": 0, "eyvallahsiz": 0 }
	var favor_sum := 0.0
	var refuse_sum := 0.0
	var start_time := Time.get_ticks_msec()
	var yoz_sum := 0.0
	var death_ages := {}
	var age_sum := 0.0
	var snap_ages := [10, 14, 18, 25, 35, 50, 65]
	var snaps := {} # yaş -> { stat: toplam, "n": sayı }

	for life in range(lives):
		gs.reset_new_game("male" if rng.randf() < 0.5 else "female", difficulty)
		var guard := 0
		var events_this_life := 0
		while chronicle.check_ending() == "" and guard < 6000:
			guard += 1
			if gs.current_week % gs.WEEKS_PER_YEAR == 0:
				gs.weekly_plan = [focus_keys[rng.randi_range(0, focus_keys.size() - 1)], focus_keys[rng.randi_range(0, focus_keys.size() - 1)]]
			if gs.get_age() >= 19 and gs.living == "aile" and rng.randf() < 0.01:
				events_this_life += _resolve(engine, engine.events["evden_ayrilma"], rng, event_counts)
			if gs.can_request_torpil() and rng.randf() < 0.003:
				gs.torpil_patron = gs.best_patron()
				counters["torpil"] += 1
				events_this_life += _resolve(engine, engine.events["torpil_talebi"], rng, event_counts)
			var age_before: int = gs.get_age()
			gs.advance_week()
			if gs.get_age() != age_before and snap_ages.has(gs.get_age()):
				var sn: Dictionary = snaps.get(gs.get_age(), { "n": 0 })
				sn["n"] = int(sn["n"]) + 1
				for k in ["zeka", "sosyallik", "saglik", "ruh", "ozsaygi"]:
					sn[k] = float(sn.get(k, 0.0)) + gs.get_value(k)
				sn["para"] = float(sn.get("para", 0.0)) + gs.money / gs.price_index
				snaps[gs.get_age()] = sn
			for ev in engine.check_events():
				events_this_life += _resolve(engine, ev, rng, event_counts)
			gs.pending_messages.clear()

		var title: String = chronicle.life_title()
		title_counts[title] = int(title_counts.get(title, 0)) + 1
		stage_counts[gs.life_stage] = int(stage_counts.get(gs.life_stage, 0)) + 1
		for f in gs.flags:
			flag_counts[f] = int(flag_counts.get(f, 0)) + 1
		for k in ["zeka", "sosyallik", "saglik", "ruh"]:
			sums[k] += gs.get_value(k)
		sums["real_money"] += (gs.money + gs.portfolio_value()) / gs.price_index
		sums["events"] += events_this_life
		sums["score"] += chronicle.life_score()
		counters["debt"] += 1 if gs.money < 0 else 0
		counters["job"] += 1 if gs.has_job() else 0
		counters["married"] += 1 if gs.flags.has("evli") else 0
		counters["child"] += 1 if gs.flags.has("cocuk") else 0
		counters["house"] += 1 if gs.asset_tier("ev") > 0 else 0
		counters["house_lux"] += 1 if gs.asset_tier("ev") >= 3 else 0
		counters["car"] += 1 if gs.asset_tier("araba") > 0 else 0
		counters["car_lux"] += 1 if gs.asset_tier("araba") >= 3 else 0
		counters["seized"] += 1 if gs.flags.has("mala_el_konuldu") else 0
		counters["partner"] += 1 if gs.relationships.has("partner") else 0
		counters["memur"] += 1 if gs.flags.has("memur") else 0
		counters["gov_change"] += 1 if gs.government_changes > 0 else 0
		counters["emigrated"] += 1 if gs.flags.has("yurt_disi") else 0
		counters["low_ruh"] += 1 if gs.get_value("ruh") < 25 else 0
		counters["yozlasmis"] += 1 if gs.get_value("yozlasma") > gs.YOZLASMA_ESIGI else 0
		yoz_sum += gs.get_value("yozlasma")
		counters["makam"] += 1 if gs.kayirma + gs.reddetme > 0 else 0
		counters["dayi"] += 1 if gs.flags.has("dayi") else 0
		counters["eyvallahsiz"] += 1 if gs.flags.has("eyvallahsiz") else 0
		favor_sum += gs.kayirma
		refuse_sum += gs.reddetme
		if gs.ending_reason != "olum":
			continue
		age_sum += gs.get_age()
		counters["died"] = int(counters.get("died", 0)) + 1
		var bucket := "%d-%d" % [gs.get_age() / 10 * 10, gs.get_age() / 10 * 10 + 9]
		death_ages[bucket] = int(death_ages.get(bucket, 0)) + 1
		counters["retired"] = int(counters.get("retired", 0)) + (1 if gs.flags.has("emekli") else 0)

	var n := float(lives)
	print("\n===== ZARGONYA DENGE RAPORU (%d hayat, zorluk: %s, %d ms) =====" % [lives, difficulty, Time.get_ticks_msec() - start_time])
	print("Ortalama statlar: zeka %.1f | sosyallik %.1f | sağlık %.1f | ruh %.1f" % [sums["zeka"] / n, sums["sosyallik"] / n, sums["saglik"] / n, sums["ruh"] / n])
	print("Ortalama reel servet (7 yaş fiyatlarıyla): %.0f ZL | hayat başına olay: %.1f | hayat puanı: %.1f" % [sums["real_money"] / n, sums["events"] / n, sums["score"] / n])
	print("Yaşa göre ortalamalar (para: 7 yaş fiyatlarıyla nakit):")
	for a in snap_ages:
		if snaps.has(a):
			var sn: Dictionary = snaps[a]
			var c := float(sn["n"])
			print("  %2d yaş: zeka %4.1f  sosyallik %4.1f  sağlık %4.1f  ruh %4.1f  özsaygı %4.1f  para %7.0f" % [a, sn["zeka"] / c, sn["sosyallik"] / c, sn["saglik"] / c, sn["ruh"] / c, sn["ozsaygi"] / c, sn["para"] / c])
	print("Ortalama yozlaşmışlık: %.1f (torpil sayısı hayat başına x100)" % [yoz_sum / n])
	print("Ters torpil (hayat başına): %.2f kayırma | %.2f geri çevirme" % [favor_sum / n, refuse_sum / n])
	for k in counters.keys():
		print("  %-11s %%%5.1f" % [k, counters[k] * 100.0 / n])
	var died := maxi(1, int(counters.get("died", 0)))
	print("Ortalama ömür (göç edenler hariç): %.1f yaş" % [age_sum / died])
	var buckets: Array = death_ages.keys()
	buckets.sort()
	for b in buckets:
		print("  ölüm %-8s %%%5.1f" % [b, death_ages[b] * 100.0 / died])
	print("\nUnvan dağılımı:")
	_print_sorted(title_counts, n, 20)
	print("\nSon yaşam aşaması:")
	_print_sorted(stage_counts, n, 10)
	print("\nEn sık bayraklar:")
	_print_sorted(flag_counts, n, 25)
	print("\nEn sık olaylar (hayat başına):")
	var per_life := {}
	for k in event_counts.keys():
		per_life[k] = event_counts[k]
	_print_sorted(per_life, n, 20, false)

	var never: Array = []
	for id in engine.events.keys():
		var t: String = engine.events[id].get("type", "")
		if t != "manual" and not event_counts.has(id):
			never.append(id)
	print("\nHiç tetiklenmeyen olaylar (%d): %s" % [never.size(), ", ".join(never)])


func _resolve(engine, ev: Dictionary, rng: RandomNumberGenerator, counts: Dictionary) -> int:
	if ev.has("day") and ev["day"].get("ended", false):
		return 0
	engine.focus(ev)
	ev = engine.playable(ev)
	var choices: Array = ev.get("choices", [])
	var available: Array = []
	for i in range(choices.size()):
		if engine.is_choice_available(choices[i]):
			available.append(i)
	if available.is_empty():
		return 0
	engine.apply_choice(ev, available[rng.randi_range(0, available.size() - 1)])
	var id: String = ev.get("id", "?")
	counts[id] = int(counts.get(id, 0)) + 1
	return 1


func _print_sorted(d: Dictionary, n: float, limit: int, as_percent: bool = true) -> void:
	var keys: Array = d.keys()
	keys.sort_custom(func(a, b): return d[a] > d[b])
	for k in keys.slice(0, limit):
		if as_percent:
			print("  %-34s %%%5.1f" % [k, d[k] * 100.0 / n])
		else:
			print("  %-34s %5.2f" % [k, d[k] / n])
