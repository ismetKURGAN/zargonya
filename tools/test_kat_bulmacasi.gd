extends SceneTree

## Kat bulmacası testleri: her bölüm saklı çözümüyle par hamlede çözülür; kurallar doğru işler;
## zar yerine bulmaca çözmek sonucu belirler.
## Kullanım: godot --headless -s res://tools/test_kat_bulmacasi.gd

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
	var total := 0
	var bad: Array = []
	for diff in ["kolay", "orta", "zor"]:
		var n := FoldPuzzle.level_count(diff)
		_check(n >= 15, "%s: %d bölüm" % [diff, n])
		for i in range(n):
			var p := FoldPuzzle.create(diff, i)
			total += 1
			if p.solved() or p.par < 2:
				bad.append("%s/%d hazır çözülü" % [diff, i])
				continue
			for mv in p.solution:
				p.play(int(mv[0]), int(mv[1]))
			if not p.solved() or p.moves != p.par:
				bad.append("%s/%d (%d hamle, par %d)" % [diff, i, p.moves, p.par])
	_check(bad.is_empty(), "%d bölümün hepsi saklı çözümüyle par hamlede çözülüyor %s" % [total, str(bad)])

	# Kurallar
	var p := FoldPuzzle.create("kolay", 0)
	_check(p.size() == p.rows * p.cols and p.colors.size() == p.size(), "tahta boyutu")
	var up := 0
	for i in range(p.size()):
		for j in p.neighbors(i):
			if not p.neighbors(j).has(i):
				up = -999
		up += 1 if p.is_up(i) else 0
	_check(up == p.size() / 2, "komşuluk simetrik, yarısı yukarı bakan üçgen")
	var i0 := 0
	var reg := p.region(i0)
	var same := true
	for x in reg.keys():
		same = same and p.colors[x] == p.colors[i0]
	_check(same and reg.has(i0) and int(reg[i0]) == 0, "bölge aynı renkli bitişik üçgenlerden oluşur")
	var other := (p.colors[i0] + 1) % p.ncolors
	var changed := p.play(i0, other)
	_check(changed.size() == reg.size() and p.colors[i0] == other and p.moves == 1, "hamle bölgeyi boyar, hamle sayılır")
	_check(p.play(i0, other).is_empty() and p.moves == 1, "aynı renge boyamak hamle sayılmaz")
	_check(p.play(i0, 7).is_empty(), "olmayan renk reddedilir")
	p.reset()
	_check(p.moves == 0 and p.colors == p.start_colors, "baştan başla")
	_check(FoldPuzzle.difficulty_for(40) == "kolay" and FoldPuzzle.difficulty_for(55) == "orta" and FoldPuzzle.difficulty_for(70) == "zor", "zar zorluğu bulmaca zorluğuna çevrilir")

	# Zar yerine bulmaca: sonucu çözüm belirler
	var gs = root.get_node("GameState")
	var engine = root.get_node("EventEngine")
	gs.reset_new_game("female", "normal", "Test", "ayse")
	gs.current_week = 10 * gs.WEEKS_PER_YEAR
	gs.stats["zeka"] = 0
	var ev := { "id": "t", "title": "t", "description": "t", "choices": [{ "text": "x", "check": { "stat": "zeka", "difficulty": 95,
		"success": { "text": "oldu", "effects": { "ruh": 5 } }, "fail": { "text": "olmadı" } } }] }
	var ok := true
	for k in range(20):
		engine.force_check = 1
		ok = ok and engine.apply_choice(ev, 0).contains("oldu") and engine.last_check.is_empty()
	_check(ok, "bulmaca çözülünce zeka 0 olsa bile kesin başarı (zar animasyonu yok)")
	engine.force_check = 0
	_check(engine.apply_choice(ev, 0).contains("olmadı") and engine.force_check == -1, "çözülemezse başarısız; sonraki zar normal")
