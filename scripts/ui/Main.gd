extends Control

@onready var header_label: Label = $Margin/VBox/HeaderLabel
@onready var stats_label: Label = $Margin/VBox/StatsLabel
@onready var money_label: Label = $Margin/VBox/MoneyLabel
@onready var rel_label: Label = $Margin/VBox/RelLabel
@onready var zargonya_label: Label = $Margin/VBox/ZargonyaLabel
@onready var gender_option: OptionButton = $Margin/VBox/ButtonsRow/GenderOption
@onready var difficulty_option: OptionButton = $Margin/VBox/ButtonsRow/DifficultyOption
@onready var new_game_button: Button = $Margin/VBox/ButtonsRow/NewGameButton
@onready var save_button: Button = $Margin/VBox/ButtonsRow/SaveButton
@onready var load_button: Button = $Margin/VBox/ButtonsRow/LoadButton
@onready var achievements_button: Button = $Margin/VBox/ButtonsRow/AchievementsButton
@onready var leave_button: Button = $Margin/VBox/LifeRow/LeaveHomeButton
@onready var invest_button: Button = $Margin/VBox/LifeRow/InvestButton
@onready var event_panel: PanelContainer = $Margin/VBox/EventPanel
@onready var event_title_label: Label = $Margin/VBox/EventPanel/VBox/EventTitleLabel
@onready var event_desc_label: RichTextLabel = $Margin/VBox/EventPanel/VBox/EventDescLabel
@onready var voice_label: RichTextLabel = $Margin/VBox/EventPanel/VBox/VoiceLabel
@onready var choices_container: VBoxContainer = $Margin/VBox/EventPanel/VBox/ChoicesContainer
@onready var evening_option: OptionButton = $Margin/VBox/PlanRow/EveningOption
@onready var weekend_option: OptionButton = $Margin/VBox/PlanRow/WeekendOption
@onready var advance_button: Button = $Margin/VBox/AdvanceRow/AdvanceButton
@onready var skip_button: Button = $Margin/VBox/AdvanceRow/SkipButton
@onready var log_label: RichTextLabel = $Margin/VBox/LogScroll/LogLabel

const STAT_NAMES := { "zeka": "Zeka", "sosyallik": "Sosyallik", "saglik": "Sağlık", "ruh": "Ruh", "finans": "Aile Serveti", "para": "Para" }
const REL_TYPE_NAMES := { "aile": "Aile", "arkadas": "Arkadaş", "partner": "Sevgili", "es": "Eş", "cocuk": "Çocuk" }
const GENDERS := ["male", "female"]
const GENDER_LABELS := ["Mehmet (erkek)", "Ayşe (kadın)"]
const DIFF_KEYS := ["rahat", "normal", "gercekler"]

var focus_keys: Array = []
var event_queue: Array = []


func _ready() -> void:
	for key in EventEngine.FOCUS_OPTIONS.keys():
		focus_keys.append(key)
		evening_option.add_item(EventEngine.FOCUS_OPTIONS[key]["label"])
		weekend_option.add_item(EventEngine.FOCUS_OPTIONS[key]["label"])
	for label in GENDER_LABELS:
		gender_option.add_item(label)
	for key in DIFF_KEYS:
		difficulty_option.add_item(GameState.DIFFICULTIES[key]["label"])

	advance_button.pressed.connect(_on_advance_pressed)
	skip_button.pressed.connect(_on_skip_pressed)
	new_game_button.pressed.connect(_on_new_game_pressed)
	save_button.pressed.connect(_on_save_pressed)
	load_button.pressed.connect(_on_load_pressed)
	achievements_button.pressed.connect(_show_achievements)
	leave_button.pressed.connect(_on_leave_pressed)
	invest_button.pressed.connect(_on_invest_pressed)
	evening_option.item_selected.connect(_on_plan_changed)
	weekend_option.item_selected.connect(_on_plan_changed)
	GameState.stats_changed.connect(_update_ui)
	Achievements.unlocked.connect(func(n): _log("★ Başarım açıldı: " + n))

	if not GameState.load_game():
		GameState.reset_new_game("male", "normal")
	else:
		for line in GameState.event_log:
			log_label.append_text(String(line) + "\n")
	_sync_selectors()
	_set_controls_enabled(true)
	_update_ui()
	if GameState.game_over:
		_show_ending()


func _sync_selectors() -> void:
	var plan: Array = GameState.weekly_plan
	evening_option.select(maxi(0, focus_keys.find(plan[0] if plan.size() > 0 else "ders")))
	weekend_option.select(maxi(0, focus_keys.find(plan[1] if plan.size() > 1 else "dinlen")))
	gender_option.select(maxi(0, GENDERS.find(GameState.gender)))
	difficulty_option.select(maxi(0, DIFF_KEYS.find(GameState.difficulty)))


func _on_plan_changed(_index: int) -> void:
	GameState.weekly_plan = [focus_keys[evening_option.selected], focus_keys[weekend_option.selected]]


func _set_controls_enabled(on: bool) -> void:
	var playable := on and not GameState.game_over
	advance_button.disabled = not playable
	skip_button.disabled = not playable
	leave_button.disabled = not playable
	invest_button.disabled = not playable
	save_button.disabled = not playable


# --- Zaman akışı -------------------------------------------------------------

func _advance_one_week() -> Array:
	GameState.advance_week()
	var triggered: Array = EventEngine.check_events()
	_drain_messages()
	return triggered


func _on_advance_pressed() -> void:
	if GameState.game_over:
		return
	event_queue.append_array(_advance_one_week())
	_update_ui()
	_process_next_event()


## Bir olay çıkana kadar (en fazla 1 yıl) haftaları hızlıca geçirir.
func _on_skip_pressed() -> void:
	if GameState.game_over:
		return
	for i in range(GameState.WEEKS_PER_YEAR):
		var triggered := _advance_one_week()
		if not triggered.is_empty():
			event_queue.append_array(triggered)
			break
		if Chronicle.check_ending() != "":
			break
	_update_ui()
	_process_next_event()


func _process_next_event() -> void:
	if event_queue.is_empty():
		event_panel.visible = false
		if Chronicle.check_ending() != "":
			_show_ending()
			return
		_set_controls_enabled(true)
		_update_ui()
		return
	_set_controls_enabled(false)
	_show_event(event_queue.pop_front())


# --- Olay paneli -------------------------------------------------------------

func _show_event(ev: Dictionary) -> void:
	event_panel.visible = true
	event_title_label.text = EventEngine.format_text(ev.get("title", ""))
	var desc := EventEngine.format_text(ev.get("description", ""))
	if ev.get("id", "") == "yatirim_menusu":
		desc += "\n\nPortföyün: %s\nNakit: ₺%d" % [Economy.portfolio_text(), GameState.money]
	event_desc_label.text = desc

	var voices: Array = Chronicle.get_inner_voices(ev)
	voice_label.visible = not voices.is_empty()
	voice_label.text = "\n".join(voices.map(func(v): return EventEngine.format_text(String(v))))

	_clear_choices()
	var choices: Array = ev.get("choices", [])
	for i in range(choices.size()):
		var choice: Dictionary = choices[i]
		var prefix := ""
		var chance := EventEngine.get_check_chance(choice)
		if chance >= 0:
			var stat_key: String = choice["check"].get("stat", "")
			var stat_label: String = STAT_NAMES.get(stat_key, Chronicle.STAT_VOICE_NAMES.get(stat_key, stat_key.capitalize()))
			if stat_key.begins_with("rel:"):
				stat_label = "%s ile bağ" % GameState.get_rel_name(stat_key.substr(4))
			prefix = "[%s - %%%d] " % [stat_label, chance]
		var cost := EventEngine.get_cost(choice)
		if cost > 0:
			prefix = "(₺%d) " % cost + prefix
		var btn := Button.new()
		btn.text = prefix + EventEngine.format_text(choice.get("text", "Devam et"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not EventEngine.is_choice_available(choice):
			btn.disabled = true
			btn.text = "[KİLİTLİ] " + btn.text
		btn.pressed.connect(_on_choice_selected.bind(ev, i))
		choices_container.add_child(btn)
	_animate_unfold()


func _clear_choices() -> void:
	for child in choices_container.get_children():
		child.queue_free()


## Panel kağıt gibi yukarıdan aşağı açılır.
func _animate_unfold() -> void:
	event_panel.pivot_offset = Vector2(event_panel.size.x / 2.0, 0.0)
	event_panel.scale = Vector2(1.0, 0.05)
	event_panel.modulate.a = 0.0
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(event_panel, "scale", Vector2.ONE, 0.35)
	tw.parallel().tween_property(event_panel, "modulate:a", 1.0, 0.2)


func _on_choice_selected(ev: Dictionary, choice_index: int) -> void:
	var choice: Dictionary = ev["choices"][choice_index]
	var choice_text: String = EventEngine.format_text(choice.get("text", ""))
	var title: String = EventEngine.format_text(ev.get("title", ""))
	var result := EventEngine.apply_choice(ev, choice_index)
	if not ev.get("no_log", false):
		_log("Yaş %d — %s → %s %s" % [GameState.get_age(), title, choice_text, result])
	_drain_messages()
	Achievements.check()
	_update_ui()

	_clear_choices()
	voice_label.visible = false
	event_desc_label.text = "» " + choice_text + "\n\n" + (result if result != "" else "Hayat devam ediyor.")
	if ev.get("id", "") == "yatirim_menusu" and choice_index < ev["choices"].size() - 1:
		var back := Button.new()
		back.text = "Masaya dön"
		back.pressed.connect(func():
			event_queue.push_front(ev)
			_process_next_event())
		choices_container.add_child(back)
	var cont := Button.new()
	cont.text = "Devam"
	cont.pressed.connect(_process_next_event)
	choices_container.add_child(cont)


# --- Son ekranı ve başarımlar -----------------------------------------------

func _show_ending() -> void:
	Achievements.check(true)
	_drain_messages()
	_set_controls_enabled(false)
	var summary: Dictionary = Chronicle.build_summary()
	event_panel.visible = true
	event_title_label.text = summary["title"]
	event_desc_label.text = summary["description"] + "\n\nBaşarımlar: %d / %d" % [Achievements.unlocked_count(), Achievements.total_count()]
	voice_label.visible = false
	_clear_choices()
	var again := Button.new()
	again.text = "Yeni bir hayata başla"
	again.pressed.connect(_on_new_game_pressed)
	choices_container.add_child(again)
	var ach := Button.new()
	ach.text = "Başarımları gör"
	ach.pressed.connect(_show_achievements)
	choices_container.add_child(ach)
	_animate_unfold()


func _show_achievements() -> void:
	event_queue.push_front({
		"id": "basarimlar",
		"type": "synthetic",
		"no_log": true,
		"title": "Başarımlar (%d / %d)" % [Achievements.unlocked_count(), Achievements.total_count()],
		"description": Achievements.list_text(),
		"choices": [{ "text": "Kapat" }],
	})
	_process_next_event()


# --- Butonlar ----------------------------------------------------------------

func _on_leave_pressed() -> void:
	var eid := "evden_ayrilma" if GameState.living == "aile" else "eve_donus"
	if EventEngine.events.has(eid):
		event_queue.append(EventEngine.events[eid])
		_process_next_event()


func _on_invest_pressed() -> void:
	if EventEngine.events.has("yatirim_menusu"):
		event_queue.append(EventEngine.events["yatirim_menusu"])
		_process_next_event()


func _on_new_game_pressed() -> void:
	GameState.reset_new_game(GENDERS[gender_option.selected], DIFF_KEYS[difficulty_option.selected])
	event_queue.clear()
	log_label.clear()
	_sync_selectors()
	event_panel.visible = false
	_set_controls_enabled(true)
	_log("Yeni hayat: %s — zorluk: %s" % [GameState.character_name, GameState.diff()["label"]])
	_update_ui()


func _on_save_pressed() -> void:
	GameState.save_game()
	_log("[Oyun kaydedildi]")


func _on_load_pressed() -> void:
	if not GameState.load_game():
		_log("[Kayıt bulunamadı ya da yüklenemedi]")
		return
	event_queue.clear()
	log_label.clear()
	for line in GameState.event_log:
		log_label.append_text(String(line) + "\n")
	_sync_selectors()
	event_panel.visible = false
	_set_controls_enabled(true)
	_log("[Kayıt yüklendi]")
	_update_ui()
	if GameState.game_over:
		_show_ending()


# --- Yardımcılar -------------------------------------------------------------

func _drain_messages() -> void:
	for m in GameState.pending_messages:
		_log(String(m))
	GameState.pending_messages.clear()


func _log(msg: String) -> void:
	GameState.add_log(msg)
	log_label.append_text(msg + "\n")


func _update_ui() -> void:
	var s := GameState
	var age := s.get_age()
	header_label.text = "%s  |  Yaş %d  |  Hafta %d  |  %s  |  Sınav sistemi: %s  |  Zorluk: %s" % [
		s.character_name, age, s.current_week, s.life_stage, s.exam_system, s.diff()["label"]
	]
	stats_label.text = "Zeka %d   ·   Sosyallik %d   ·   Sağlık %d   ·   Ruh %d   ·   Aile Serveti %d" % [
		s.get_value("zeka"), s.get_value("sosyallik"), s.get_value("saglik"), s.get_value("ruh"), s.get_value("finans")
	]

	var job_text := "İşsiz" if not s.has_job() else "%s (₺%d/hf)" % [s.job["title"], int(s.job["salary"])]
	var owned: Array = []
	if s.assets.get("ev", false):
		owned.append("ev")
	if s.assets.get("araba", false):
		owned.append("araba")
	money_label.text = "Para ₺%d  |  Yatırım ₺%d  |  Kredi ₺%d/hf (%d)  |  %s  |  İş: %s  |  Geçen hafta +₺%d / -₺%d  |  Fiyat x%.2f (enflasyon %%%d)%s" % [
		s.money, s.portfolio_value(), s.loan_total_weekly(), s.loans.size(), s.LIVING_COSTS[s.living]["label"], job_text,
		s.last_income, s.last_expense, s.price_index, int(s.inflation_rate * 100),
		("  |  Mülk: " + ", ".join(owned)) if not owned.is_empty() else ""
	]
	money_label.modulate = Color(1.0, 0.55, 0.5) if s.money < 0 else Color(1, 1, 1)

	var rel_parts: Array = []
	for id in s.relationships.keys():
		var r: Dictionary = s.relationships[id]
		var who: String = r["name"] if id == "anne" or id == "baba" else "%s %s" % [REL_TYPE_NAMES.get(r["type"], ""), r["name"]]
		rel_parts.append("%s (%d)" % [who, int(r["bond"])])
	rel_label.text = "İlişkiler: " + "  ·  ".join(rel_parts)

	var z := s.zargonya
	zargonya_label.text = "Zargonya — Ekonomi %d · Eğitim %d · Siyasi iklim %d · İşsizlik %d · İktidar %d yıldır görevde · Sonraki seçim: %d yaşında" % [
		int(z["ekonomi"]), int(z["egitim_kalitesi"]), int(z["siyasi_iklim"]), int(z["issizlik"]),
		s.ruling_party_years, int(s.next_election_week / float(s.WEEKS_PER_YEAR))
	]

	leave_button.visible = age >= 17
	leave_button.text = "Evden Ayrıl" if s.living == "aile" else "Ailenin Yanına Dön"
	invest_button.visible = age >= 16
