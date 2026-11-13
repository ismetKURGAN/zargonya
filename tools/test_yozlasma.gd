extends SceneTree

## Torpil/rüşvet, yozlaşmışlık eşiği ve rastgele isim için hızlı testler.
## Kullanım: godot --headless -s res://tools/test_yozlasma.gd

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

	gs.reset_new_game("female", "normal", "")
	_check(gs.FEMALE_NAMES.has(gs.character_name), "boş isim → kadın isim havuzundan rastgele (%s)" % gs.character_name)
	_check(gs.ROSTER["female"].has(gs.character_id), "kadın karakter seçildi (%s)" % gs.character_id)
	gs.reset_new_game("male", "normal", "  Zorbey ", "tolga")
	gs.family = { "stance": "tarafsiz", "closeness": 0, "origin": 2 }
	_check(gs.character_name == "Zorbey", "verilen isim korunur")
	_check(gs.character_id == "tolga", "seçilen karakter korunur")

	var looks := { 7: "genc", 17: "genc", 18: "yetiskin", 38: "yetiskin", 39: "orta", 55: "orta", 56: "yasli", 80: "yasli" }
	for age in looks.keys():
		gs.current_week = age * gs.WEEKS_PER_YEAR
		_check(gs.age_look() == looks[age], "%d yaş → %s" % [age, looks[age]])

	gs.current_week = 20 * gs.WEEKS_PER_YEAR
	gs.stats["ruh"] = 70
	gs.hidden_stats["yozlasma"] = 30
	gs.corrupt(6)
	_check(gs.stats["ruh"] < 70, "yozlaşmışlık 30 iken rüşvet ruhu düşürür (ruh %d)" % gs.stats["ruh"])
	_check(gs.hidden_stats["yozlasma"] == 36, "yozlaşmışlık artar")

	gs.stats["ruh"] = 70
	gs.hidden_stats["yozlasma"] = 39
	gs.corrupt(5)
	_check(gs.stats["ruh"] < 70, "eşiği geçen işlem (39→44) hâlâ ruhu düşürür")
	gs.stats["ruh"] = 70
	gs.corrupt(5)
	_check(gs.stats["ruh"] == 70, "yozlaşmışlık 44 iken ruh etkilenmez")
	gs.hidden_stats["yozlasma"] = 40
	gs.corrupt(5)
	_check(gs.stats["ruh"] < 70, "yozlaşmışlık tam 40 iken (henüz aşmadı) ruh düşer")

	gs.relationships = {}
	gs.hidden_stats["baglanti"] = 50
	gs.torpil_ready_week = 0
	_check(not gs.can_request_torpil(), "yakın yoksa torpil istenemez")
	gs.add_rel("anne", "Hatice", "aile", 70)
	_check(gs.can_request_torpil(), "bağı yüksek yakın + bağlantı varsa torpil istenebilir")
	gs.hidden_stats["baglanti"] = 10
	_check(not gs.can_request_torpil(), "bağlantı düşükse torpil istenemez")
	gs.hidden_stats["baglanti"] = 50

	gs.life_stage = "kariyer"
	gs.job = { "title": "", "salary": 0 }
	gs.hidden_stats["yozlasma"] = 0
	gs.stats["ruh"] = 70
	var ev: Dictionary = engine.events["torpil_talebi"]
	var idx := -1
	for i in ev["choices"].size():
		if ev["choices"][i].has("set_job"):
			idx = i
	_check(engine.is_choice_available(ev["choices"][idx]), "işsizken kadro torpili seçilebilir")
	var res: String = engine.apply_choice(ev, idx)
	_check(gs.job["salary"] > 0 and gs.stats["ruh"] < 70, "torpil iş verir ve ruhu düşürür: " + res)
	_check(gs.relationships["anne"]["bond"] < 70, "torpil yakınla bağı yıpratır")
	_check(not gs.can_request_torpil(), "torpil hakkı bekleme süresine girer")

	var data: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	gs.hidden_stats["yozlasma"] = 0
	gs.character_id = ""
	gs.from_dict(data)
	_check(gs.hidden_stats["yozlasma"] > 0 and gs.character_id == "tolga", "kayıt/yükleme yozlaşmışlığı ve karakteri korur")
