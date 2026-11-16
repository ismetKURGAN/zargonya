extends SceneTree

## Kağıt şehir haritası testleri: yerler, yol enerjisi, araba, kritik gün entegrasyonu.
## Kullanım: godot --headless -s res://tools/test_sehir_haritasi.gd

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


func _walk(o, found: Array) -> void:
	if o is Dictionary:
		if o.has("yer"):
			found.append(String(o["yer"]))
		for v in o.values():
			_walk(v, found)
	elif o is Array:
		for v in o:
			_walk(v, found)


func _run() -> void:
	var gs = root.get_node("GameState")
	var engine = root.get_node("EventEngine")
	var politics = root.get_node("Politics")

	# Harita verisi
	var ok_pos := true
	for id in CityMap.PLACES.keys():
		var p: Vector2 = CityMap.PLACES[id]["pos"]
		ok_pos = ok_pos and p.x > 0.05 and p.x < 0.95 and p.y > 0.05 and p.y < 0.95
		for other in CityMap.PLACES.keys():
			if other != id and CityMap.distance(id, other) < 0.15:
				ok_pos = false
	_check(ok_pos, "yerler haritanın içinde ve birbirinin üstüne binmiyor")
	var used: Array = []
	_walk(engine.events, used)
	_walk(politics.ELECTION_DAY, used)
	var unknown := used.filter(func(y): return not CityMap.has_place(y))
	_check(used.size() >= 20 and unknown.is_empty(), "olaylardaki tüm 'yer'ler haritada var (%d kullanım) %s" % [used.size(), str(unknown)])

	# Yol enerjisi
	_check(CityMap.travel_energy("ev", "okul", false) == 0, "yakın yer ek enerji istemez")
	_check(CityMap.travel_energy("ev", "sahil", false) == 1, "uzak yer +1 enerji ister")
	_check(CityMap.travel_energy("ev", "sahil", true) == 0, "araba varsa uzak yer ek enerji istemez")
	_check(CityMap.travel_energy("sahil", "ev", false) == 0, "eve dönüş hep bedava")
	_check(CityMap.travel_energy("okul", "okul", false) == 0, "bulunduğun yer bedava")
	var reach := true
	for id in CityMap.PLACES.keys():
		reach = reach and CityMap.travel_energy("carsi", id, false) == 0
	_check(reach, "çarşı merkezde: her yere yakın")

	# Kritik gün entegrasyonu: sınav akşamı okuldan çıkış
	gs.reset_new_game("female", "normal", "Test", "ayse")
	gs.current_week = 18 * gs.WEEKS_PER_YEAR
	gs.living = "yurt" # ailenin arabası sayılmasın
	_check(not engine.has_car(), "yurtta kalan arabasız öğrenci")
	var day: Array = engine.expand_day(engine.events["yks_exam"])
	_check(not CityMap.applies(day[0]) and CityMap.applies(day[2]), "sınav sabahı düğmeli, akşamı haritalı")
	_check(day[0]["day"]["yer"] == "ev", "gün evde başlar")
	engine.apply_choice(day[0], _index(day[0], "Erken kalk"))
	engine.exam_bonus = 0
	engine.apply_choice(day[1], 1)
	_check(day[1]["day"]["yer"] == "okul", "sınavdan sonra okuldasın")
	var energy := int(day[2]["day"]["energy"])
	var sahil := _index(day[2], "Sahile")
	var carsi := _index(day[2], "Arkadaşlarınla")
	_check(engine.energy_cost(day[2]["choices"][sahil]) == 2, "okuldan sahile: 1 enerji + 1 yol")
	_check(engine.energy_cost(day[2]["choices"][carsi]) == 1, "okuldan çarşıya yol payı yok")
	var groups := CityMap.group(day[2])
	_check(groups.has("sahil") and groups.has("ev") and groups.has("okul") and not groups.has(""), "akşam seçenekleri yerlere dağılıyor")
	engine.apply_choice(day[2], sahil)
	_check(int(day[2]["day"]["energy"]) == energy - 2 and day[2]["day"]["yer"] == "sahil", "sahile gidince 2 enerji düşer, konum değişir")

	# Araba yol payını siler
	gs.assets["araba"] = 1
	_check(engine.has_car(), "araba sahibi")
	day = engine.expand_day(engine.events["yks_exam"])
	day[2]["day"]["yer"] = "okul"
	_check(engine.energy_cost(day[2]["choices"][_index(day[2], "Sahile")]) == 1, "arabayla sahil yalnızca 1 enerji")

	# Enerji yetmezse uzak yer kilitlenir, ev hep açık
	gs.assets["araba"] = 0
	day = engine.expand_day(engine.events["yks_exam"])
	day[2]["day"]["yer"] = "okul"
	day[2]["day"]["energy"] = 1
	_check(not engine.is_choice_available(day[2]["choices"][_index(day[2], "Sahile")]), "1 enerjiyle uzak sahile gidilemez")
	_check(engine.is_choice_available(day[2]["choices"][_index(day[2], "Arkadaşlarınla")]), "1 enerjiyle yakın çarşıya gidilir")
	day[2]["day"]["energy"] = 0
	_check(engine.is_choice_available(day[2]["choices"][_index(day[2], "Eve git")]), "enerji bitse de eve dönülür")

	# Seçim günü: sabah haritası, öğlen sandık okulda
	gs.current_week = 30 * gs.WEEKS_PER_YEAR
	var eday: Array = engine.expand_day(politics.build_election_event())
	_check(CityMap.applies(eday[0]) and CityMap.applies(eday[2]) and not CityMap.applies(eday[1]), "seçim sabahı ve akşamı haritalı")
	var miting := _index(eday[0], "Sandıktan önce")
	_check(engine.energy_cost(eday[0]["choices"][miting]) == 3, "evden meydana miting: 2 enerji + 1 yol")
	engine.apply_choice(eday[0], _index(eday[0], "Uyu"))
	engine.apply_choice(eday[1], 3)
	_check(eday[1]["day"]["yer"] == "okul", "oy verdikten sonra okuldasın")
	_check(not CityMap.applies(engine.events["aile_ihale"]), "sıradan olayda harita açılmaz")
