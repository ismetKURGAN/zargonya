extends SceneTree

## Metin biçimlendirme testleri: Türkçe ek uyumu ve yer tutucular.
## Kullanım: godot --headless -s res://tools/test_metin.gd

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


func _eq(got: String, want: String) -> void:
	var ok := got == want
	print(("  ok   " if ok else "  HATA ") + "%s%s" % [got, "" if ok else "  (beklenen: %s)" % want])
	if not ok:
		_fails += 1


func _run() -> void:
	_eq(TrEk.apply("Zeynep'ın Doğum Günü", "Zeynep"), "Zeynep'in Doğum Günü")
	_eq(TrEk.apply("Arda'ın Doğum Günü", "Arda"), "Arda'nın Doğum Günü")
	_eq(TrEk.apply("Burak'ın Doğum Günü", "Burak"), "Burak'ın Doğum Günü")
	_eq(TrEk.apply("Annen Ece'i çok sevdi", "Ece"), "Annen Ece'yi çok sevdi")
	_eq(TrEk.apply("Annen Umut'i çok sevdi", "Umut"), "Annen Umut'u çok sevdi")
	_eq(TrEk.apply("Kerem'a yaz", "Kerem"), "Kerem'e yaz")
	_eq(TrEk.apply("Ahmet'da kaldı, Ahmet'dan aldı", "Ahmet"), "Ahmet'te kaldı, Ahmet'ten aldı")
	_eq(TrEk.apply("Gül'ın kedisi", "Gül"), "Gül'ün kedisi")
	_eq(TrEk.apply("Elif'la geldi", "Elif"), "Elif'le geldi")
	_eq(TrEk.apply("Mert'ınla", "Mert"), "Mert'ınla") # tanınmayan birleşik ek olduğu gibi kalır
	_eq(TrEk.apply("Zargonya'ya hoş geldin", "Zeynep"), "Zargonya'ya hoş geldin")

	_eq(TrEk.num(49, "e"), "49'a")
	_eq(TrEk.num(60, "e"), "60'a")
	_eq(TrEk.num(100, "e"), "100'e")
	_eq(TrEk.num(55, "e"), "55'e")
	_eq(TrEk.num(43, "e"), "43'e")
	_eq(TrEk.num(70, "e"), "70'e")

	var gs = root.get_node("GameState")
	var engine = root.get_node("EventEngine")
	gs.reset_new_game("female", "normal", "Duru")
	gs.add_rel("arkadas", "Zeynep", "arkadas", 50)
	_eq(engine.format_text("{arkadas}'ın Doğum Günü"), "Zeynep'in Doğum Günü")
	gs.add_rel("partner", "Arda", "partner", 50)
	_eq(engine.format_text("Annen {partner}'i çok sevdi"), "Annen Arda'yı çok sevdi")
