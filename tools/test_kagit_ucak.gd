extends SceneTree

## Kağıt uçak nişanı (balık tutma mekaniği) için testler.
## Kullanım: godot --headless -s res://tools/test_kagit_ucak.gd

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


## Nişanı oynatır: follow true ise imleç yeşili izler, false ise hep yanlış yerde durur.
func _aim(follow: bool, seed_v: int) -> PaperPlaneView:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var v := PaperPlaneView.new()
	v.size = Vector2(700, 280)
	v.rng = rng
	v.wind = 0.5
	v.start_throw()
	v.press()
	var t := 0.0
	while v.phase == "nisan" and t < 20.0:
		v.set_marker(v.zone if follow else (0.02 if v.zone > 0.5 else 0.98))
		v._process(1.0 / 30.0)
		t += 1.0 / 30.0
	return v


func _run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for d in PaperPlane.DESIGNS.keys():
		var good := 0.0
		var bad := 0.0
		for i in range(80):
			var p: Dictionary = PaperPlane.throw_params(d, 1.0, rng)
			good += float(PaperPlane.simulate(d, p["angle"], p["power"], 0.0, rng)["distance"])
			p = PaperPlane.throw_params(d, 0.1, rng)
			bad += float(PaperPlane.simulate(d, p["angle"], p["power"], 0.0, rng)["distance"])
		_check(good > bad * 1.8, "%s: tam isabet, titrek atıştan çok daha uzağa (%.1f / %.1f m)" % [d, good / 80.0, bad / 80.0])
		var pr: Dictionary = PaperPlane.aim_profile(d, 1.0)
		_check(float(pr["zone"]) > 0.12 and float(pr["zone"]) < 0.4, "%s: yeşil bölge makul boyda" % d)

	var v := _aim(true, 11)
	_check(v.phase == "atis" and v.quality >= 0.99, "yeşili izleyen tam isabetle fırlatır (%.2f)" % v.quality)
	v.free()
	v = _aim(false, 12)
	_check(v.phase == "atis" and v.quality <= 0.01, "yeşilden kaçan uçağı elinde buruşturur (%.2f)" % v.quality)
	v.free()

	# Uçuş bitince mesafe bildirilir
	v = _aim(true, 13)
	var got := []
	v.thrown.connect(func(d): got.append(d))
	var t := 0.0
	while v.phase != "bekle" and t < 30.0:
		v._process(1.0 / 30.0)
		t += 1.0 / 30.0
	_check(got.size() == 1 and float(got[0]) > 5.0, "atış mesafesi bildirildi (%s)" % str(got))
	_check(v.marks.size() == 1, "düştüğü yere işaret kondu")
	v.free()
