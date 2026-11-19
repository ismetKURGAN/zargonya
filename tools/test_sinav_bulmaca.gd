extends SceneTree

## Sınav bulmacası: soru üretimi, bonus ve sınav puanına etkisi.
## Kullanım: godot --headless -s res://tools/test_sinav_bulmaca.gd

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
	var engine = root.get_node("EventEngine")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	var bad := 0
	var count := 0
	for exam in ["lgs", "yks", "kpss"]:
		for rep in range(150):
			var qs: Array = ExamQuiz.make_set(exam, rng)
			if qs.size() != ExamQuiz.QUESTIONS:
				bad += 1
				print("    eksik set: ", exam, " ", qs.size())
			for q in qs:
				count += 1
				var opts: Array = q["options"]
				var uniq := {}
				for o in opts:
					uniq[o] = true
				var a := int(q["answer"])
				if String(q["text"]) == "" or opts.size() != 4 or uniq.size() != 4 or a < 0 or a > 3:
					bad += 1
					print("    kötü soru: ", q)
				for o in opts:
					if String(o).replace(" ZL", "").replace("ZL", "").to_int() < 0:
						bad += 1
						print("    negatif: ", q)
	_check(bad == 0, "%d sorunun hepsinde 4 farklı seçenek ve geçerli cevap var" % count)

	# Anlamsal kontrol: dizi ve katlama soruları
	var ok_sem := true
	for i in range(200):
		var q := ExamQuiz.make_question("dizi", rng)
		var nums: PackedStringArray = String(q["text"]).get_slice("? ", 1).replace(", …", "").split(", ")
		var step := nums[1].to_int() - nums[0].to_int()
		if int(String(q["options"][q["answer"]])) != nums[3].to_int() + step:
			ok_sem = false
		var k := ExamQuiz.make_question("katla", rng)
		var t := String(k["text"])
		var n := t.get_slice("kağıdı ", 1).get_slice(" ", 0).to_int()
		var h := t.get_slice("katlayıp ", 1).get_slice(" ", 0).to_int()
		if int(String(k["options"][k["answer"]])) != int(pow(2, n)) * h:
			ok_sem = false
	_check(ok_sem, "dizi ve katlama sorularının cevabı doğru")

	_check(ExamQuiz.bonus(0) == -6 and ExamQuiz.bonus(3) == 2 and ExamQuiz.bonus(6) == 10, "bonus: 0→-6, 3→+2, 6→+10")
	var mono := true
	for c in range(ExamQuiz.QUESTIONS):
		mono = mono and ExamQuiz.bonus(c + 1) > ExamQuiz.bonus(c)
	_check(mono, "bonus doğru sayısıyla artar")

	gs.reset_new_game("female", "normal", "Test", "ayse")
	gs.stats["zeka"] = 50
	var base_t := ExamQuiz.seconds_per_question(gs)
	gs.add_flag("gun_yorgun")
	_check(ExamQuiz.seconds_per_question(gs) < base_t, "yorgun sabah süreyi kısaltır (%.0f sn)" % base_t)
	gs.flags.erase("gun_yorgun")

	# Bonus sınav puanına eklenir ve bir kez kullanılır
	engine._rng.seed = 99
	var plain := String(engine._run_exam("lgs")).get_slice("Puanın: ", 1).get_slice(" ", 0).to_int()
	gs.reset_new_game("female", "normal", "Test", "ayse")
	gs.stats["zeka"] = 50
	engine._rng.seed = 99
	engine.exam_bonus = 10
	var res := String(engine._run_exam("lgs"))
	var boosted := res.get_slice("Puanın: ", 1).get_slice(" ", 0).to_int()
	_check(boosted == plain + 10 and res.contains("bulmacası +10"), "bonus puana eklenir (%d → %d)" % [plain, boosted])
	_check(engine.exam_bonus == 0, "bonus kullanılınca sıfırlanır")
	_done = true
