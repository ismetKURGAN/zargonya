extends SceneTree

## Kritik gün (sabah / öğle / akşam) ve gün enerjisi testleri.
## Kullanım: godot --headless -s res://tools/test_kritik_gun.gd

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


func _run() -> void:
	var gs = root.get_node("GameState")
	var engine = root.get_node("EventEngine")
	var politics = root.get_node("Politics")
	gs.reset_new_game("female", "normal")
	gs.current_week = 18 * gs.WEEKS_PER_YEAR

	var day: Array = engine.expand_day(engine.events["yks_exam"])
	_check(day.size() == 3, "sınav günü üç karara bölünür")
	_check(day[0]["phase"] == "Sabah" and day[1]["phase"] == "Öğle" and day[2]["phase"] == "Akşam", "sabah / öğle / akşam sırası")
	_check(day[1]["id"] == "yks_exam" and not day[1].has("critical_day"), "asıl olay öğleye düşer")
	_check(day[2].get("day_end", false), "akşam günü bitirir")
	_check(not engine.events["yks_exam"]["choices"][0].has("_day"), "olay tanımı değişmez")

	var tekrar := _index(day[0], "Formül")
	engine.apply_choice(day[0], tekrar)
	_check(int(day[0]["day"]["energy"]) == 1, "sabah 2 enerji harcandı")
	_check(gs.flags.has("gun_tekrar"), "sabah kararı gün bayrağı bırakır")
	var disari := _index(day[2], "Arkadaşlarınla")
	var anahtar := _index(day[2], "Cevap")
	_check(engine.is_choice_available(day[2]["choices"][disari]), "1 enerjiyle akşam çıkılabilir")
	engine.apply_choice(day[2], disari)
	_check(not engine.is_choice_available(day[2]["choices"][anahtar]), "enerji bitince enerjili seçenek kilitlenir")
	_check(engine.is_choice_available(day[2]["choices"][_index(day[2], "Eve git")]), "enerjisiz seçenek hep açık")
	_check(not gs.flags.has("gun_tekrar") and day[0]["day"]["ended"], "akşam gün bayrakları silinir")

	var plain: Array = engine.expand_day(engine.events["aile_ihale"])
	_check(plain.size() == 1 and not plain[0].has("day"), "sıradan olay bölünmez")

	_check(politics.build_election_event().has("critical_day"), "18 yaşında seçim kritik gün")
	gs.current_week = 10 * gs.WEEKS_PER_YEAR
	_check(not politics.build_election_event().has("critical_day"), "çocukken seçim sıradan olay")

	gs.current_week = 30 * gs.WEEKS_PER_YEAR
	gs.zargonya["siyasi_iklim"] = 0
	gs.ruling_party_years = 40
	politics.run_election("muhalefet")
	gs.current_week += 1
	var found := false
	for ev in engine.check_events():
		if String(ev.get("id", "")) == "hukumet_dustu_gunu":
			found = ev.get("phase", "") == "Öğle"
	_check(found, "hükümet düşünce ertesi hafta kritik gün gelir")
