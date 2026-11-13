extends SceneTree

## Ölüme kadar süren hayat: ölüm olasılığı, yaşlanma, emeklilik ve anne-baba kaybı testleri.
## Kullanım: godot --headless -s res://tools/test_yaslilik.gd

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
	var chronicle = root.get_node("Chronicle")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	_check(gs.mortality_chance(25, 0) == 0.0, "30 yaş altında yaşlılıktan ölüm yok")
	_check(gs.mortality_chance(80, 60) > gs.mortality_chance(60, 60), "yaş arttıkça ölüm riski artar")
	_check(gs.mortality_chance(70, 10) > gs.mortality_chance(70, 90), "kötü sağlık riski artırır")
	_check(gs.mortality_chance(104, 100) <= 0.9, "risk %90 ile sınırlı")

	gs.reset_new_game("male", "normal", "Test")
	gs.current_week = gs.WEEKS_PER_YEAR * 31
	gs.advance_week()
	_check(chronicle.check_ending() == "", "30 yaşında oyun artık bitmiyor")

	gs.current_week = gs.WEEKS_PER_YEAR * 72
	gs.stats["saglik"] = 60
	gs.relationships.erase("anne")
	gs.relationships.erase("baba")
	gs.death_pending = false
	gs.yearly_aging(rng)
	_check(gs.get_value("saglik") == 57, "70+ yaşta yılda 3 sağlık kaybı")

	gs.current_week = gs.WEEKS_PER_YEAR * gs.MAX_AGE
	gs.yearly_aging(rng)
	_check(gs.death_pending, "azami yaşta ölüm kesin")
	_check(chronicle.check_ending() == "olum", "ölüm sonu 'olum'")
	var summary: String = chronicle.build_summary()["description"]
	_check(summary.contains("hayata gözlerini yumdu"), "hayat gazetesi ölümü anlatır")

	gs.reset_new_game("male", "normal", "Test")
	gs.current_week = gs.WEEKS_PER_YEAR * gs.MAX_AGE
	var after_death: Array = engine.check_events()
	_check(gs.death_pending and after_death.is_empty(), "ölüm doğum gününde gazete/olay çıkmaz")

	gs.reset_new_game("female", "normal", "Test")
	gs.current_week = gs.WEEKS_PER_YEAR * 70
	var ruh_before: int = gs.get_value("ruh")
	var money_before: int = gs.money
	var lost := false
	for i in range(200):
		gs.yearly_aging(rng)
		gs.death_pending = false
		if not gs.relationships.has("anne"):
			lost = true
			break
	_check(lost and gs.flags.has("anne_kaybetti"), "anne yaşlanıp vefat eder")
	_check(gs.get_value("ruh") < ruh_before and gs.money > money_before, "kayıp ruhu düşürür, miras kalır")

	gs.reset_new_game("male", "normal", "Test")
	gs.current_week = gs.WEEKS_PER_YEAR * 60
	gs.job = { "title": "Mühendis", "salary": 1000 }
	gs.life_stage = "kariyer"
	engine.apply_choice(engine.events["emeklilik_teklifi"], 0)
	_check(gs.pension == 600 and gs.life_stage == "emeklilik" and not gs.has_job(), "emeklilik: maaşın %60'ı aylık")
	engine.check_events()
	_check(gs.last_income >= 600, "emekli aylığı haftalık gelire eklenir")

	gs.reset_new_game("female", "normal", "Test")
	gs.current_week = gs.WEEKS_PER_YEAR * 65
	gs.job = { "title": "", "salary": 0 }
	_check(engine._conditions_match(engine.events["yasli_ayligi"]["conditions"], 65), "hiç çalışmayana 65 yaş aylığı")
	engine.apply_choice(engine.events["yasli_ayligi"], 0)
	_check(gs.pension > 0, "65 yaş aylığı bağlanır")
	var data: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	gs.pension = 0
	gs.from_dict(data)
	_check(gs.pension > 0, "kayıt/yükleme emekli aylığını korur")
