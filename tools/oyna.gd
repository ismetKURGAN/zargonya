extends SceneTree

## Oynanış günlüğü: ana sahneyi açar, bir "oyuncu" gibi hayat oynar ve gördüğü her olayı
## (başlık, açıklama, seçenekler, seçilen, sonuç, stat değişimi) bir metin dosyasına yazar.
## Metinlerdeki tuhaflıkları, tekrarları ve dengesiz sonuçları gözle incelemek için.
## Kullanım: godot --headless -s res://tools/oyna.gd -- [çıktı.txt] [hayat] [tohum] [kişilik]
##   kişilik: dengeli | inek | sosyal | rastgele

const BACKUP := ["user://zargonya_save.json", "user://zargonya_achievements.json"]

var _main
var _rng := RandomNumberGenerator.new()
var _out: FileAccess
var _lives := 1
var _done := 0
var _persona := "dengeli"
var _backup := {}
var _frame := 0
var _cur_title := ""
var _pending := {}
var _events := 0
var _last_age := -1
var _counts := {}
var _shot_dir := ""
var _shot_every := 50
var _next_shot := 1
var _shot_next := -1 # bu karede ekran görüntüsü alınacak mı (olay numarası)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if args.size() > 0 else "user://oyun_gunlugu.txt"
	if args.size() > 1:
		_lives = int(args[1])
	_rng.seed = int(args[2]) if args.size() > 2 else 1
	if args.size() > 3:
		_persona = args[3]
	if args.size() > 4:
		_shot_dir = args[4]
		Engine.time_scale = 3.0
	_out = FileAccess.open(path, FileAccess.WRITE)
	Engine.time_scale = 12.0
	for p in BACKUP:
		if FileAccess.file_exists(p):
			_backup[p] = FileAccess.get_file_as_bytes(p)
			DirAccess.remove_absolute(p)
	_main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(_main)


func _w(line: String) -> void:
	_out.store_line(line)


func _stats_line(gs) -> String:
	return "zeka %d · sosyallik %d · sağlık %d · ruh %d · servet %d · özsaygı %d · para %d ZL" % [
		gs.get_value("zeka"), gs.get_value("sosyallik"), gs.get_value("saglik"), gs.get_value("ruh"),
		gs.get_value("finans"), gs.get_value("ozsaygi"), gs.money] + " (reel %d, endeks %.1f)" % [int(gs.money / gs.price_index), gs.price_index]


func _finish() -> void:
	_w("\n===== ÖZET =====")
	var keys: Array = _counts.keys()
	keys.sort_custom(func(a, b): return _counts[a] > _counts[b])
	for k in keys.slice(0, 40):
		_w("%4d  %s" % [_counts[k], k])
	_out.close()
	for p in BACKUP:
		if _backup.has(p):
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_buffer(_backup[p])
			f.close()
		elif FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	print("OYNANDI: %d hayat, %d olay" % [_done, _events])
	Engine.time_scale = 1.0
	_main.queue_free()
	for i in range(3):
		await process_frame
	quit()


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < 3:
		return false
	var gs = root.get_node("GameState")
	if _shot_next >= 0:
		_shot_next -= 1
		if _shot_next == 0:
			_snap("%04d" % _events)
		return false
	for i in range(30):
		if _done >= _lives:
			_finish()
			return true
		if _main.menu_overlay.visible:
			_main._on_new_game_pressed()
			_w("\n\n######## YENİ HAYAT: %s (%s) ########" % [gs.character_name, gs.gender])
			_w(_stats_line(gs))
			continue
		if not _step(gs):
			break
	return false


## Kişiliğe göre seçenek puanı: metindeki ipuçlarına bakar (gerçek oyuncu da metne bakar).
func _score(text: String) -> float:
	var t := text.to_lower()
	var s := _rng.randf()
	if t.begins_with("kafa yor"):
		return -5.0
	match _persona:
		"inek":
			for k in ["ders", "kitap", "çalış", "oku", "kütüphane"]:
				if t.contains(k):
					s += 1.0
		"sosyal":
			for k in ["arkadaş", "git", "parti", "konuş", "katıl", "birlikte"]:
				if t.contains(k):
					s += 1.0
		"dengeli":
			for k in ["dürüst", "reddet", "kendi", "söz ver", "konuş"]:
				if t.contains(k):
					s += 0.5
	return s


func _step(gs) -> bool:
	if gs.get_age() != _last_age:
		_last_age = gs.get_age()
		_w("\n--- %d yaş · %s · %s" % [_last_age, gs.life_stage, _stats_line(gs)])
		# Okul çağında haftalık plan: kişiliğe göre
		if gs.get_age() >= 7 and gs.get_age() < 23:
			match _persona:
				"inek":
					gs.weekly_plan = ["ders", "ders"]
				"sosyal":
					gs.weekly_plan = ["sosyal", "sosyal"]
				"dengeli":
					gs.weekly_plan = _balanced_plan(gs)
		elif _persona == "dengeli" and gs.get_age() >= 23:
			gs.weekly_plan = _balanced_plan(gs)
	if _main.event_panel.visible:
		var buttons: Array = _main.choices_container.find_children("*", "Button", true, false).filter(
			func(c): return not c.is_queued_for_deletion() and not c.get_parent().is_queued_for_deletion())
		var enabled: Array = buttons.filter(func(c): return not c.disabled)
		# Mini oyunlar: orta karar bir oyuncu gibi
		if _main.map_view != null and is_instance_valid(_main.map_view) and not _main.map_view.is_queued_for_deletion():
			pass
		if not _main.ballot.is_empty() and not _main.ballot.has("res") and is_instance_valid(_main.ballot.get("view")):
			var view: Control = _main.ballot["view"]
			if view.size.x < 10:
				return false
			var r: Rect2 = view.paper_rect()
			view.stamped.emit(r.position + Vector2(_rng.randf(), _rng.randf()) * r.size)
			return true
		var fv = _main.puzzle.get("view")
		if is_instance_valid(fv):
			for b in enabled:
				if _btn_text(b) == "Vazgeç":
					b.pressed.emit()
					return true
		var mv = _main.mini.get("view")
		if is_instance_valid(mv) and not mv.busy():
			if mv is CourageView:
				if _rng.randf() < 0.3:
					mv.press()
				return false
			if mv is FateCardsView:
				mv.choose(_rng.randi_range(0, 2))
				return true
		var pv = _main.plane.get("view")
		if is_instance_valid(pv) and pv.phase in ["hazir", "nisan"]:
			if pv.phase == "hazir":
				pv.press()
			else:
				pv.set_marker(pv.zone + _rng.randf_range(-0.15, 0.15))
			return false
		if gs.game_over:
			if _shot_dir != "":
				_snap("son")
			_w("\n*** HAYAT BİTTİ: %d yaş · %s" % [gs.get_age(), _stats_line(gs)])
			_w(_main.event_desc_label.text.left(1500))
			_done += 1
			if _done < _lives:
				_main._on_new_game_pressed()
				_w("\n\n######## YENİ HAYAT: %s (%s) ########" % [gs.character_name, gs.gender])
			return true
		if enabled.is_empty():
			return false
		var title: String = _main.event_title_label.text
		var desc: String = _main.event_desc_label.text
		var texts: Array = buttons.map(func(b): return ("" if not b.disabled else "[kilitli] ") + _btn_text(b))
		var is_continue := enabled.size() == 1 and _btn_text(enabled[0]) in ["Devam", "Devam et"]
		if is_continue:
			if not _pending.is_empty():
				_w("   ⇒ " + desc.replace("\n", " ").left(600))
				_w("   [%s]" % _stats_line(gs))
				_pending = {}
			enabled[0].pressed.emit()
			return true
		if title != _cur_title or _pending.is_empty():
			_cur_title = title
			_events += 1
			_counts[title] = int(_counts.get(title, 0)) + 1
			_w("\n[%d] %s" % [gs.get_age(), title])
			if _shot_dir != "" and _events >= _next_shot:
				_next_shot = _events + _shot_every
				_shot_next = 12 # birkaç kare bekle: kart açılış animasyonu otursun
			_w("   " + desc.replace("\n", " ").left(700))
			for i in range(texts.size()):
				_w("   %d) %s" % [i + 1, texts[i]])
		if _shot_next > 0:
			return false
		var best: Button = enabled[0]
		var best_s := -1.0
		for b in enabled:
			var sc := _score(_btn_text(b)) if _persona != "rastgele" else _rng.randf()
			if sc > best_s:
				best_s = sc
				best = b
		_w("   → " + _btn_text(best))
		_pending = { "t": title }
		best.pressed.emit()
		return true
	if _main.advance_button.disabled:
		return false
	_pending = {}
	_main._on_skip_pressed()
	return true


## Mantıklı bir oyuncu: en düşük iki ihtiyaca göre haftalık plan yapar.
func _balanced_plan(gs) -> Array:
	var need := {"ders": gs.get_value("zeka"), "sosyal": gs.get_value("sosyallik"),
		"dinlen": mini(gs.get_value("saglik"), gs.get_value("ruh"))}
	if gs.get_age() >= 18 and gs.money < 0:
		need["is"] = -1
	var keys: Array = need.keys()
	keys.sort_custom(func(a, b): return need[a] < need[b])
	return [keys[0], keys[1]]


func _snap(tag: String) -> void:
	var img := root.get_texture().get_image()
	if img:
		img.save_png("%s/%s.png" % [_shot_dir, tag])


func _btn_text(b: Button) -> String:
	if b.text != "":
		return b.text
	var labels: Array = b.find_children("*", "Label", true, false)
	var parts: Array = []
	for l in labels:
		if l.text.strip_edges() != "" and not l.text.is_valid_int():
			parts.append(l.text)
	return " ".join(parts)
