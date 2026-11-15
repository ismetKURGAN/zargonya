extends SceneTree

## Seçim günü: sandık sayımı pusulaları, puanlama, hile ve miting etkisi.
## Kullanım: godot --headless -s res://tools/test_secim_gunu.gd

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
	var rng := RandomNumberGenerator.new()
	rng.seed = 5

	var ok_sets := true
	var gov_low := 0
	var gov_high := 0
	for rep in range(300):
		var low: Array = ElectionCount.make_ballots(rng, 20)
		var high: Array = ElectionCount.make_ballots(rng, 80)
		for set in [low, high]:
			var inv := 0
			for b in set:
				inv += 1 if b["mark"] == "gecersiz" else 0
				var stamps: Array = b["stamps"]
				var valid_shape: bool = stamps.size() == 1 and float(stamps[0]) in [0.0, 1.0] and not b.get("scribble", false)
				if (b["mark"] != "gecersiz") != valid_shape:
					ok_sets = false
				if b["mark"] == "iktidar" and float(stamps[0]) != 0.0:
					ok_sets = false
			ok_sets = ok_sets and set.size() == ElectionCount.BALLOTS and inv >= 2
		for b in low:
			gov_low += 1 if b["mark"] == "iktidar" else 0
		for b in high:
			gov_high += 1 if b["mark"] == "iktidar" else 0
	_check(ok_sets, "pusulalar tutarlı: geçerliler tek kutuda tek mühür, sandıkta en az 2 geçersiz")
	_check(gov_high > gov_low * 1.3, "siyasi iklim iktidar oyunu artırır (%d → %d)" % [gov_low, gov_high])

	var ballots: Array = ElectionCount.make_ballots(rng, 50)
	var perfect: Array = []
	for b in ballots:
		perfect.append(b["mark"])
	var r := ElectionCount.score(ballots, perfect, "")
	_check(r["correct"] == 10 and r["itibar"] == 3 and r["shift"] == 0.0, "hatasız sayım: itibar +3")
	var timeouts: Array = []
	timeouts.resize(ballots.size())
	timeouts.fill("")
	r = ElectionCount.score(ballots, timeouts, "muhalefet")
	_check(r["correct"] == 0 and r["itibar"] == -2 and r["sicil"] == -2 and r["shift"] < 0, "süresi dolan sayım cezalı, muhalefet hilesi puanı düşürür")

	var counted := [{ "mark": "iktidar" }, { "mark": "iktidar" }, { "mark": "muhalefet" }]
	_check(ElectionCount.briber_side(counted) == "muhalefet", "zarfı geride kalan parti uzatır")

	# count_shift ve miting seçim puanına eklenir, sonra sıfırlanır
	var wins_plain := 0
	var wins_cheat := 0
	for i in range(400):
		gs.reset_new_game("female", "normal", "Test", "ayse")
		gs.zargonya["siyasi_iklim"] = 36
		politics._rng.seed = i
		wins_plain += 1 if String(politics.run_election("yok")).contains("devam") else 0
		gs.reset_new_game("female", "normal", "Test", "ayse")
		gs.zargonya["siyasi_iklim"] = 36
		politics._rng.seed = i
		politics.count_shift = 1.5
		gs.add_flag("gun_miting")
		gs.hidden_stats["siyasi_egilim"] = 20
		wins_cheat += 1 if String(politics.run_election("yok")).contains("devam") else 0
	_check(wins_cheat > wins_plain, "hile ve iktidar yanlısı miting iktidarın şansını artırır (%d → %d)" % [wins_plain, wins_cheat])
	_check(politics.count_shift == 0.0, "sayım etkisi kullanılınca sıfırlanır")

	var ev: Dictionary = politics.build_election_event()
	var has_count := false
	for c in ev["choices"]:
		has_count = has_count or c.get("count", false)
	var has_miting := false
	for c in politics.ELECTION_DAY["sabah"]["choices"]:
		has_miting = has_miting or String(c["text"]).contains("miting")
	_check(has_count and has_miting, "seçim gününde sandık görevi sayımı ve sabah mitingi var")
	_done = true
