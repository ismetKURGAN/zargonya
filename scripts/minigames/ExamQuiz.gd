class_name ExamQuiz
extends RefCounted
## Sınav bulmacası: kritik sınav günlerinde süreli, kağıt temalı sorular.
## Sorular her seferinde rastgele üretilir; doğru sayısı sınav puanına bonus olarak eklenir.

const QUESTIONS := 6
const EXAM_NAMES := { "lgs": "LGS", "yks": "Üniversite Sınavı", "kpss": "KPSS" }
const DEN := { "Ali": "Ali'den", "Ece": "Ece'den", "Can": "Can'dan", "Naz": "Naz'dan", "Umut": "Umut'tan" }
const KINDS := {
	"lgs": ["islem", "dizi", "katla", "kesir"],
	"yks": ["islem2", "dizi", "katla", "yuzde", "sira"],
	"kpss": ["yuzde", "dizi2", "sira", "islem2", "katla"],
}


## Soru başına süre: zeka ve sınav sabahı kararları etkiler.
static func seconds_per_question(s) -> float:
	var t: float = 8.0 + s.get_value("zeka") / 10.0
	if s.flags.has("gun_dinc") or s.flags.has("gun_odak"):
		t += 2.0
	if s.flags.has("gun_yorgun") or s.flags.has("gun_gec_kaldi"):
		t -= 2.0
	return clampf(t, 6.0, 20.0)


## 0/6 → -6, 3/6 → +2, 6/6 → +10. Bulmacasız geçmek 0.
static func bonus(correct: int, total: int = QUESTIONS) -> int:
	if total <= 0:
		return 0
	return int(round(-6.0 + 16.0 * float(correct) / float(total)))


static func make_set(exam: String, rng: RandomNumberGenerator, n: int = QUESTIONS) -> Array:
	var kinds: Array = (KINDS.get(exam, KINDS["lgs"]) as Array).duplicate()
	var out: Array = []
	for i in range(n):
		if i % kinds.size() == 0:
			kinds.shuffle()
		out.append(make_question(String(kinds[i % kinds.size()]), rng))
	return out


## { text, options: [4 metin], answer: doğru seçeneğin indeksi }
static func make_question(kind: String, rng: RandomNumberGenerator) -> Dictionary:
	var text := ""
	var ans := 0
	match kind:
		"islem":
			var a := rng.randi_range(12, 60)
			var b := rng.randi_range(3, 9)
			if rng.randf() < 0.5:
				text = "%d × %d = ?" % [a, b]
				ans = a * b
			else:
				var c := rng.randi_range(5, 30)
				text = "%d + %d − %d = ?" % [a, b * 7, c]
				ans = a + b * 7 - c
		"islem2":
			var a := rng.randi_range(8, 19)
			var b := rng.randi_range(4, 12)
			var c := rng.randi_range(2, 5)
			text = "%d × %d − %d × %d = ?" % [a, b, c, c + 1]
			ans = a * b - c * (c + 1)
		"dizi":
			var start := rng.randi_range(2, 20)
			var step := rng.randi_range(3, 11)
			var seq: Array = []
			for i in range(4):
				seq.append(start + step * i)
			text = "Sıradaki sayı? %s, …" % ", ".join(seq.map(func(v): return str(v)))
			ans = start + step * 4
		"dizi2":
			var x := rng.randi_range(1, 6)
			var k := rng.randi_range(2, 3)
			var add := rng.randi_range(1, 4)
			var seq: Array = [x]
			for i in range(3):
				seq.append(int(seq[-1]) * k + add)
			text = "Sıradaki sayı? %s, …" % ", ".join(seq.map(func(v): return str(v)))
			ans = int(seq[-1]) * k + add
		"katla":
			var n := rng.randi_range(1, 4)
			var holes := rng.randi_range(1, 2)
			text = "Bir kağıdı %d kez ikiye katlayıp %d delik açtın. Açınca kaç delik olur?" % [n, holes]
			ans = int(pow(2, n)) * holes
		"kesir":
			var n := rng.randi_range(2, 4)
			var whole := int(pow(2, n)) * rng.randi_range(3, 12)
			text = "%d sayfalık defterden her gün kalan sayfaların yarısını kullandın. %d gün sonra kaç sayfa kalır?" % [whole, n]
			ans = whole / int(pow(2, n))
		"yuzde":
			var p: int = [10, 15, 20, 25, 30, 40, 50][rng.randi_range(0, 6)]
			var base := rng.randi_range(4, 30) * 20
			if rng.randf() < 0.5:
				text = "%d ZL maaşa %%%d zam geldi. Yeni maaş kaç ZL?" % [base, p]
				ans = base + base * p / 100
			else:
				text = "%d ZL'lik ceket %%%d indirimde. Kaç ZL ödersin?" % [base, p]
				ans = base - base * p / 100
		"sira":
			var names: Array = ["Ali", "Ece", "Can", "Naz", "Umut"]
			names.shuffle()
			var who := rng.randi_range(0, 3)
			text = "%s, %s uzun. %s, %s uzun. %s, %s uzun. %s uzun kaç kişi var?" % [
				names[0], DEN[names[1]], names[1], DEN[names[2]], names[2], DEN[names[3]], DEN[names[who]]]
			ans = who
	return _pack(text, ans, rng)


static func _pack(text: String, ans: int, rng: RandomNumberGenerator) -> Dictionary:
	var opts := [ans]
	var spread := maxi(2, absi(ans) / 8)
	var tries := 0
	while opts.size() < 4 and tries < 60:
		tries += 1
		var v := ans + rng.randi_range(1, spread) * (1 if rng.randf() < 0.5 else -1)
		if tries == 1 and ans > 3:
			v = ans * 2
		if v >= 0 and not opts.has(v):
			opts.append(v)
	var k := 1
	while opts.size() < 4:
		if not opts.has(ans + k):
			opts.append(ans + k)
		k += 1
	opts.shuffle()
	var money := text.contains("ZL")
	return {
		"text": text,
		"options": opts.map(func(v): return ("%d ZL" if money else "%d") % v),
		"answer": opts.find(ans),
	}
