extends SceneTree

## Arayüz duman testi: ana sahneyi açar ve rastgele tıklayarak birkaç hayat oynar.
## Amaç: mini oyunlar dahil tüm ekran akışlarında betik hatası ve çıkışsız (kilitli) ekran yakalamak.
## Kullanım: godot --headless -s res://tools/test_arayuz.gd [-- hayat_sayısı]

const BACKUP := ["user://zargonya_save.json", "user://zargonya_achievements.json"]

var _main
var _rng := RandomNumberGenerator.new()
var _lives := 2
var _done := 0
var _fails := 0
var _last_progress := 0
var _actions := 0
var _seen := {}
var _backup := {}
var _frame := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_lives = int(args[0])
	_rng.seed = 20261117
	Engine.time_scale = 12.0 # sınav / sayım sayaçları ve bekleme süreleri hızlansın
	for p in BACKUP:
		if FileAccess.file_exists(p):
			_backup[p] = FileAccess.get_file_as_bytes(p)
			DirAccess.remove_absolute(p)
	_last_progress = Time.get_ticks_msec()
	_main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(_main)


func _finish() -> void:
	for p in BACKUP:
		if _backup.has(p):
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_buffer(_backup[p])
			f.close()
		elif FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	print("  %d hayat, %d tıklama; görülen ekranlar: %s" % [_done, _actions, ", ".join(_seen.keys())])
	print("SONUÇ: %s" % ("BAŞARILI" if _fails == 0 else "%d HATA" % _fails))
	# Ana sahneyi bırak ki çıkışta sızıntı uyarısı yazılmasın
	Engine.time_scale = 1.0
	_main.queue_free()
	for i in range(3):
		await process_frame
	quit(1 if _fails > 0 else 0)


func _waited() -> int:
	return Time.get_ticks_msec() - _last_progress


func _fail(msg: String) -> void:
	_fails += 1
	print("  HATA " + msg)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < 3:
		return false
	var gs = root.get_node("GameState")
	for i in range(40):
		if _done >= _lives or _fails > 3:
			_finish()
			return true
		if _main.menu_overlay.visible:
			_main._on_new_game_pressed()
			continue
		if not _step(gs):
			break
	return false


## Bir tıklama yapar. false dönerse bu karede yapılacak bir şey kalmadı (bir sonraki kareyi bekle).
func _step(gs) -> bool:
	if _main.event_panel.visible:
		var all_buttons: Array = _main.choices_container.find_children("*", "Button", true, false).filter(
			func(c): return not c.is_queued_for_deletion() and not c.get_parent().is_queued_for_deletion())
		var buttons: Array = all_buttons.filter(func(c): return not c.disabled)
		# Harita: arada bir başka bir yere bak
		if _main.map_view != null and is_instance_valid(_main.map_view) and not _main.map_view.is_queued_for_deletion():
			_seen["harita"] = true
			if _rng.randf() < 0.5:
				var places: Array = _main.map_view.states.keys()
				_main.map_view.picked.emit(places[_rng.randi_range(0, places.size() - 1)])
				return true
		# Oy pusulası: mührü rastgele bir yere bas
		if not _main.ballot.is_empty() and not _main.ballot.has("res") and is_instance_valid(_main.ballot.get("view")):
			_seen["oy pusulası"] = true
			var view: Control = _main.ballot["view"]
			if view.size.x < 10:
				return false
			var r: Rect2 = view.paper_rect()
			view.stamped.emit(r.position + Vector2(_rng.randf(), _rng.randf()) * r.size)
			return true
		# Kat bulmacası: rastgele renk ve üçgen (arada bir çözümün ilk hamlesini dene)
		var fv = _main.puzzle.get("view")
		if is_instance_valid(fv) and not fv.busy():
			_seen["kat bulmacası"] = true
			var p = fv.puzzle
			if _rng.randf() < 0.85:
				fv.tap(_rng.randi_range(0, p.size() - 1), _rng.randi_range(0, p.ncolors - 1))
				_last_progress = Time.get_ticks_msec()
				return true
		# Cesaret / kader kartları
		var mv = _main.mini.get("view")
		if is_instance_valid(mv) and not mv.busy():
			if mv is CourageView:
				_seen["cesaret"] = true
				if _rng.randf() < 0.3:
					mv.press()
					_last_progress = Time.get_ticks_msec()
				return false
			if mv is FateCardsView:
				_seen["kader kartları"] = true
				mv.choose(_rng.randi_range(0, 2))
				_last_progress = Time.get_ticks_msec()
				return true
		# Kağıt uçak: açıyı ve gücü rastgele bir anda kilitle
		var pv = _main.plane.get("view")
		if is_instance_valid(pv) and pv.phase in ["hazir", "nisan"]:
			_seen["kağıt uçak"] = true
			if pv.phase == "hazir":
				pv.press()
			else:
				# Bot bazen yeşili kovalar, bazen şaşırır
				pv.set_marker(pv.zone + _rng.randf_range(-0.25, 0.25))
			_last_progress = Time.get_ticks_msec()
			return false
		if not _main.quiz.is_empty():
			_seen["sınav bulmacası"] = true
		if not _main.count.is_empty():
			_seen["sandık sayımı"] = true
		if not _main.haggle.is_empty():
			_seen["pazarlık"] = true
		if gs.game_over:
			_seen["hayat gazetesi"] = true
			_done += 1
			if buttons.is_empty():
				_fail("oyun sonu ekranında düğme yok")
				return false
			_main._on_new_game_pressed()
			return true
		if buttons.is_empty():
			if _waited() > 20000:
				_fail("çıkışsız ekran: '%s' (%d düğmenin hepsi kilitli) yaş %d para %d" % [
					_main.event_title_label.text, all_buttons.size(), gs.get_age(), gs.money])
				_last_progress = Time.get_ticks_msec()
				_main._on_new_game_pressed()
			return false
		_last_progress = Time.get_ticks_msec()
		_actions += 1
		buttons[_rng.randi_range(0, buttons.size() - 1)].pressed.emit()
		return true
	if _main.advance_button.disabled:
		if _waited() > 20000:
			_fail("olay yok ama hafta düğmesi kapalı (yaş %d)" % gs.get_age())
			_last_progress = Time.get_ticks_msec()
			_main._on_new_game_pressed()
		return false
	_last_progress = Time.get_ticks_msec()
	# Ara sıra üstteki düğmeleri de dene
	var roll := _rng.randf()
	_actions += 1
	if roll < 0.02 and not _main.invest_button.disabled and _main.invest_button.visible:
		_main.invest_button.pressed.emit()
	elif roll < 0.03 and not _main.torpil_button.disabled and _main.torpil_button.visible:
		_main.torpil_button.pressed.emit()
	elif roll < 0.035 and not _main.leave_button.disabled and _main.leave_button.visible:
		_main.leave_button.pressed.emit()
	elif roll < 0.04:
		_main.achievements_button.pressed.emit()
	elif roll < 0.05:
		_main.save_button.pressed.emit()
	elif roll < 0.3:
		_main._on_advance_pressed()
	else:
		_main._on_skip_pressed()
	return true
