extends SceneTree

## Ev / araba kademeleri, varlık giderleri, satış ve el koyma için testler.
## Kullanım: godot --headless -s res://tools/test_varlik.gd

var _started := false
var _fails := 0
var _done := false


func _process(_delta: float) -> bool:
	if _started:
		return true
	_started = true
	_run()
	_check(_done, "test sonuna kadar çalıştı")
	print("SONUÇ: %s" % ("BAŞARILI" if _fails == 0 else "%d HATA" % _fails))
	quit(1 if _fails > 0 else 0)
	return true


func _check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  HATA ") + label)
	if not cond:
		_fails += 1


func _choice_index(ev: Dictionary, prefix: String) -> int:
	var choices: Array = ev["choices"]
	for i in range(choices.size()):
		if String(choices[i]["text"]).begins_with(prefix):
			return i
	return -1


func _run() -> void:
	var gs = root.get_node("GameState")
	var politics = root.get_node("Politics")
	var engine = root.get_node("EventEngine")

	gs.reset_new_game("female", "normal", "Test", "ayse")
	gs.current_week = gs.WEEKS_PER_YEAR * 30
	_check(gs.asset_tier("ev") == 0 and gs.asset_tier("araba") == 0, "yeni oyunda varlık yok")
	_check(gs.family_home_text() != "", "aile evi metni var: " + gs.family_home_text())

	# Gider kademeye göre artar
	gs.living = "aile"
	var base: int = gs.weekly_expense()
	gs.set_asset("araba", 1)
	var e1: int = gs.weekly_expense()
	gs.set_asset("araba", 3)
	var e3: int = gs.weekly_expense()
	_check(e1 > base and e3 > e1, "araba gideri kademeyle artar (%d < %d < %d)" % [base, e1, e3])

	# Satın alma ve yaşam yeri
	gs.set_asset("araba", 0)
	gs.living = "ev"
	gs.money = 100000
	var ev: Dictionary = engine.events["ev_firsati"]
	var idx := _choice_index(ev, "Şehrin kenarında bir gecekondu")
	_check(idx >= 0 and engine.is_choice_available(ev["choices"][idx]), "gecekondu seçeneği alınabilir")
	engine.apply_choice(ev, idx)
	_check(gs.asset_tier("ev") == 1 and gs.living == "kendi_ev", "gecekondu alındı, kendi evinde")
	_check(engine.conditions_ok({ "min": { "ev": 1 }, "max": { "ev": 1 } }), "min/max ev koşulu çalışır")

	# Villa seçeneği sadece yandaş, yakın ailede
	var villa := _choice_index(ev, "Babanın ihale parasıyla villa")
	gs.family = { "stance": "muhalif", "closeness": 80, "origin": 3 }
	gs.stats["finans"] = 70
	_check(not engine.is_choice_available(ev["choices"][villa]), "muhalif aileye ihale villası yok")
	gs.family = { "stance": "yandas", "closeness": 80, "origin": 3 }
	_check(engine.is_choice_available(ev["choices"][villa]), "yandaş yakın aileye ihale villası açık")

	# Yükseltme
	var up: Dictionary = engine.events["ev_yukselt"]
	gs.money = 100000
	var i_daire := _choice_index(up, "Gecekonduyu satıp")
	var i_mustakil := _choice_index(up, "Daireyi satıp")
	_check(engine.is_choice_available(up["choices"][i_daire]) and not engine.is_choice_available(up["choices"][i_mustakil]), "gecekondudan sadece daireye geçilir")
	engine.apply_choice(up, i_daire)
	_check(gs.asset_tier("ev") == 2, "daireye geçildi")

	# Satış: bugünkü fiyatın %80'i, kiraya çıkılır
	gs.price_index = 2.0
	var before: int = gs.money
	var got: int = gs.sell_asset("ev")
	_check(got == 96000 and gs.money == before + got, "daire %%80 ve enflasyonla satılır (%d ZL)" % got)
	_check(gs.asset_tier("ev") == 0 and gs.living == "ev", "satınca kiraya çıkılır")
	gs.price_index = 1.0

	# İhale malına el konur
	gs.set_asset("ev", 4)
	gs.set_asset("araba", 3)
	gs.flags.append("ihale_evi")
	var txt: String = politics._seize_ihale_mali()
	_check(gs.asset_tier("ev") == 0 and gs.asset_tier("araba") == 3, "ihale villasına el konur, kendi arabana dokunulmaz")
	_check(txt.contains("villa") and gs.flags.has("mala_el_konuldu"), "el koyma mesajı ve bayrağı")
	_check(politics._seize_ihale_mali() == "", "el koyma ikinci kez olmaz")

	# Yandaş aile düşünce aile evi küçülür
	gs.family = { "stance": "yandas", "closeness": 90, "origin": 4 }
	gs.stats["finans"] = 85
	var home_before: String = gs.family_home_text()
	var shock: String = politics._family_regime_shock()
	_check(gs.family_home_text() != home_before and shock.contains("Aile evi"), "iktidar düşünce aile evi elden çıkar: " + gs.family_home_text())

	# Statü: gösterişli mülk bağlantı getirir
	gs.set_asset("ev", 4)
	_check(gs.status_bonus() == 4, "villa + lüks araba statü bonusu 4")

	# Kayıt/yükleme ve eski bool kayıtlar
	var d: Dictionary = gs.to_dict()
	gs.from_dict(d)
	_check(gs.asset_tier("ev") == 4 and gs.asset_tier("araba") == 3, "kayıt/yükleme kademeleri korur")
	d["assets"] = { "ev": true, "araba": false }
	gs.from_dict(d)
	_check(gs.asset_tier("ev") == 2 and gs.asset_tier("araba") == 0 and typeof(gs.assets["ev"]) == TYPE_INT, "eski true/false kayıt kademeye çevrilir")
	gs.set_asset("araba", true)
	_check(gs.asset_tier("araba") == 1, "set_asset(true) varsayılan kademe")

	# Ebeveynler ölünce baba evi kalır
	gs.set_asset("ev", 0)
	gs.stats["finans"] = 65
	gs.remove_rel("baba")
	gs._lose_parent("anne", 80)
	_check(gs.asset_tier("ev") == 3, "varlıklı ailenin evi mirasla kalır")

	# Çizimde gösterilen mülk: kendi mülk, yoksa aile evindeyken ailenin ki
	gs.set_asset("ev", 0)
	gs.set_asset("araba", 0)
	gs.living = "aile"
	gs.stats["finans"] = 95
	var fam_ev: Dictionary = gs.shown_asset("ev")
	_check(fam_ev["tier"] == 4 and not fam_ev["own"], "zengin ailenin evi villa olarak çizilir")
	gs.stats["finans"] = 5
	_check(gs.shown_asset("ev")["tier"] == 1 and gs.shown_asset("araba")["tier"] == 0, "yoksul aile: gecekondu, araba yok")
	gs.living = "ev"
	_check(gs.shown_asset("ev")["tier"] == 0, "kiradayken aile evi çizilmez")
	gs.set_asset("araba", 2)
	_check(gs.shown_asset("araba")["tier"] == 2 and gs.shown_asset("araba")["own"], "kendi araban çizilir")
	for kind in gs.ASSET_TIERS.keys():
		for t in range(1, gs.ASSET_TIERS[kind].size()):
			_check(ResourceLoader.exists("res://assets/props/%s_%d.svg" % [kind, t]), "çizim var: %s_%d" % [kind, t])

	# Tüm varlık olaylarının seçenek metinleri okunabilir
	for id in ["ev_yukselt", "araba_yenile", "kentsel_donusum", "deprem_gecekondu", "deprem_hasar", "borc_ev_sat", "borc_araba_sat", "luks_vergisi", "luks_araba_davet"]:
		_check(engine.events.has(id), "olay yüklendi: " + id)
	_done = true
