extends Control

const SIDE := "Margin/Root/Sidebar/Scroll/VBox/"
const PROP_PATH := "res://assets/props/%s_%d.svg"
const MAIN := "Margin/Root/MainScroll/MainCol/"
const MENU := "MenuOverlay/Center/Row/Panel/VBox/"
const CARD := "MenuOverlay/Center/Row/CharCard/VBox/"

@onready var portrait: GreetingDiorama = get_node(SIDE + "Portrait")
@onready var name_label: Label = get_node(SIDE + "NameLabel")
@onready var stage_label: Label = get_node(SIDE + "StageLabel")
@onready var stats_grid: GridContainer = get_node(SIDE + "StatsGrid")
@onready var money_label: RichTextLabel = get_node(SIDE + "MoneyLabel")
@onready var rel_grid: GridContainer = get_node(SIDE + "RelGrid")
@onready var zargonya_label: Label = get_node(SIDE + "ZargonyaLabel")
@onready var leave_button: Button = get_node(MAIN + "TopBar/LeaveHomeButton")
@onready var invest_button: Button = get_node(MAIN + "TopBar/InvestButton")
@onready var achievements_button: Button = get_node(MAIN + "TopBar/AchievementsButton")
@onready var save_button: Button = get_node(MAIN + "TopBar/SaveButton")
@onready var torpil_button: Button = get_node(MAIN + "TopBar/TorpilButton")
@onready var menu_button: Button = get_node(MAIN + "TopBar/MenuButton")
@onready var event_panel: PanelContainer = get_node(MAIN + "EventPanel")
@onready var event_title_label: Label = get_node(MAIN + "EventPanel/VBox/EventTitleLabel")
@onready var event_desc_label: RichTextLabel = get_node(MAIN + "EventPanel/VBox/EventDescLabel")
@onready var voice_label: RichTextLabel = get_node(MAIN + "EventPanel/VBox/VoiceLabel")
@onready var choices_container: VBoxContainer = get_node(MAIN + "EventPanel/VBox/ChoicesContainer")
@onready var week_panel: PanelContainer = get_node(MAIN + "WeekPanel")
@onready var evening_option: OptionButton = get_node(MAIN + "WeekPanel/VBox/PlanRow/EveningOption")
@onready var weekend_option: OptionButton = get_node(MAIN + "WeekPanel/VBox/PlanRow/WeekendOption")
@onready var plan_hint: Label = get_node(MAIN + "WeekPanel/VBox/PlanHint")
@onready var advance_button: Button = get_node(MAIN + "WeekPanel/VBox/AdvanceRow/AdvanceButton")
@onready var skip_button: Button = get_node(MAIN + "WeekPanel/VBox/AdvanceRow/SkipButton")
@onready var log_label: RichTextLabel = get_node(MAIN + "LogPanel/VBox/LogScroll/LogLabel")
@onready var menu_overlay: Control = $MenuOverlay
@onready var continue_button: Button = get_node(MENU + "ContinueButton")
@onready var continue_info: Label = get_node(MENU + "ContinueInfo")
@onready var name_edit: LineEdit = get_node(MENU + "NameEdit")
@onready var gender_option: OptionButton = get_node(MENU + "GenderOption")
@onready var character_option: OptionButton = get_node(MENU + "CharacterOption")
@onready var difficulty_option: OptionButton = get_node(MENU + "DifficultyOption")
@onready var difficulty_info: Label = get_node(MENU + "DifficultyInfo")
@onready var new_game_button: Button = get_node(MENU + "NewGameButton")
@onready var menu_achievements_button: Button = get_node(MENU + "BottomRow/MenuAchievementsButton")
@onready var quit_button: Button = get_node(MENU + "BottomRow/QuitButton")
@onready var menu_panel: PanelContainer = $MenuOverlay/Center/Row/Panel
@onready var menu_row: BoxContainer = $MenuOverlay/Center/Row
@onready var char_card: PanelContainer = $MenuOverlay/Center/Row/CharCard
@onready var card_greeting: Label = get_node(CARD + "Greeting")
@onready var card_portrait: TextureRect = get_node(CARD + "CardPortrait")
@onready var card_name: Label = get_node(CARD + "CardName")
@onready var card_trait: Label = get_node(CARD + "CardTrait")

const STAT_NAMES := { "zeka": "Zeka", "sosyallik": "Sosyallik", "saglik": "Sağlık", "ruh": "Ruh", "finans": "Aile Serveti", "para": "Para" }
const STAT_ORDER := ["zeka", "sosyallik", "saglik", "ruh", "finans"]
const STAT_COLORS := {
	"zeka": Color(0.25, 0.4, 0.62), "sosyallik": Color(0.75, 0.48, 0.15), "saglik": Color(0.33, 0.55, 0.3),
	"ruh": Color(0.52, 0.34, 0.6), "finans": Color(0.6, 0.5, 0.2),
}
const REL_COLOR := Color(0.68, 0.3, 0.3)
const REL_TYPE_NAMES := { "aile": "Kardeş", "arkadas": "Arkadaş", "partner": "Sevgili", "es": "Eş", "cocuk": "Çocuk" }
const STAGE_NAMES := {
	"dogum": "Çocukluk", "ilkokul": "İlkokul", "ortaokul": "Ortaokul", "lise": "Lise", "universite": "Üniversite",
	"mezun_hazirlik": "Mezuniyet sonrası hazırlık", "calisma": "Çalışma hayatı", "kariyer": "Kariyer", "emeklilik": "Emeklilik",
}
const GENDERS := ["male", "female"]
const GENDER_LABELS := ["Erkek", "Kadın"]
const DIFF_KEYS := ["rahat", "normal", "gercekler"]
const CHARACTER_NAMES := {
	"ayse": "Ayşe · Kitap Kurdu", "nehir": "Nehir · Mahallenin Sesi", "duru": "Duru · Koşucu",
	"leyla": "Leyla · Hayalperest", "asya": "Asya · Küçük Tüccar", "mehmet": "Mehmet · Meraklı Mucit",
	"kaan": "Kaan · Sahne Tozu", "efe": "Efe · Sahaların Çocuğu", "yusuf": "Yusuf · Sessiz Şair", "tolga": "Tolga · Pazarcı",
}
const PORTRAIT_PATH := "res://assets/characters/%s_%s.svg"
const POSITIVE := Color(0.2, 0.5, 0.2)
const NEGATIVE := Color(0.7, 0.22, 0.15)

# Kağıt paleti (menüyle ortak)
const NAVY := Color("#2E3B55")
const BURGUNDY := Color("#8E3B3B")
const MUSTARD := Color("#D2A03A")
const OCHRE := Color("#A9781F")
const TEAL := Color("#4E8C88")
const TERRA := Color("#B8674A")
const SAGE := Color("#5E7C5A")
const PLUM := Color("#6B4E71")
const CREAM := Color("#F3E7CC")
const SHEET := Color("#FBF4E2")
const STRIP := Color("#EFDFBB")
const LIGHT := Color("#FBF3E1")
const INK := Color("#2B2622")
const MUTED := Color("#8A7458")
const BAND_COLORS := [BURGUNDY, TEAL, OCHRE, NAVY, SAGE, PLUM, TERRA]
## Olay başlığının kağıt şeridi olay türüne göre renk değiştirir.
const EVENT_COLORS := { "random": TEAL, "decision": BURGUNDY, "scheduled": NAVY, "milestone": OCHRE, "manual": PLUM }

var money_row: HBoxContainer
var money_tag: Label
var money_paper: TornPaper
var money_week: RichTextLabel
var title_paper: TornPaper
var _log_squeezed := false
var new_game_armed := false
# --- Efektler ve hedefler
var fx: PaperFx
var plane := {} # kağıt uçak mini oyunu durumu
var puzzle := {} # kat bulmacası durumu
var mini := {} # cesaret ve kader kartları mini oyunları
var start_alloc := {} # başlangıç hakları: stat -> verilen puan
var start_toggle: CheckButton
var start_box: VBoxContainer
var start_left_label: Label
var start_value_labels := {}
var _shown := {} # sidebar'da en son gösterilen değerler (değişince etiket uçar)
var _fx_hold := false # true iken sidebar güncellenmez (zar sonucu ve hızlı ilerleme bitene dek)
var _fx_live := false # false iken değişimler animasyonsuz uygulanır (yükleme, yeni hayat)
var _flow := 0 # yeni hayat başlayınca artar; bekleyen animasyon sonrası kodu iptal eder
var _goal_notes: Array = []
var dream_box: VBoxContainer
var dream_label: RichTextLabel
var goal_box: VBoxContainer
var goal_label: RichTextLabel
var goal_bar: PaperBar
var goal_paper: TornPaper
var new_game_label := ""
var _fit_pending := false

var focus_keys: Array = []
var event_queue: Array = []
var stat_bars := {}
var stat_values := {}
var stat_deltas := {}
## Son oyuncu eylemi öncesi stat değerleri; kenar çubuğunda "+2 / -1" farkı buna göre gösterilir.
var baseline := {}
var return_to_menu := false
const TABS := [["hayat", "Hayat"], ["durum", "Durum"], ["defter", "Defter"]]
var portrait_mode := false
var current_tab := "hayat"
var tab_bar: HBoxContainer
var props_row: HBoxContainer
## Süren sınav bulmacası: ev, choice, exam, questions, i, correct, seconds, tween, done
var quiz := {}
var quiz_bar: PaperBar
var quiz_rng := RandomNumberGenerator.new()
## Süren pazarlık: ev, choice, st (Haggle durumu), lines, done
var haggle := {}
## Süren sandık sayımı: ev, choice, ballots, i, answers, cheat, bribed, notes, tween, done
var count := {}
## Oy kabini: ev, choice, view, res, renewed, done
var ballot := {}
## Kritik günde açık olan kağıt şehir haritası (yoksa null).
var map_view: CityMapView
var map_open := false
## Pazarlığı bozulan olay ve seçenekleri; aynı olay yeniden açılınca bunlar tam fiyattır.
var haggle_burn := { "ev": null, "idx": [] }
var prop_cards := {}
var tab_buttons := {}
var _event_hidden_by_tab := false


func _ready() -> void:
	quiz_rng.randomize()
	for key in EventEngine.FOCUS_OPTIONS.keys():
		focus_keys.append(key)
		evening_option.add_item(EventEngine.FOCUS_OPTIONS[key]["label"])
		weekend_option.add_item(EventEngine.FOCUS_OPTIONS[key]["label"])
	for label in GENDER_LABELS:
		gender_option.add_item(label)
	for key in DIFF_KEYS:
		difficulty_option.add_item(GameState.DIFFICULTIES[key]["label"])
	_build_stat_rows()

	for b in [advance_button, skip_button]:
		b.focus_mode = Control.FOCUS_NONE
	advance_button.pressed.connect(_on_advance_pressed)
	skip_button.pressed.connect(_on_skip_pressed)
	save_button.pressed.connect(_on_save_pressed)
	achievements_button.pressed.connect(_show_achievements)
	menu_button.pressed.connect(_open_menu)
	leave_button.pressed.connect(_on_leave_pressed)
	invest_button.pressed.connect(_on_invest_pressed)
	torpil_button.pressed.connect(_on_torpil_pressed)
	evening_option.item_selected.connect(_on_plan_changed)
	weekend_option.item_selected.connect(_on_plan_changed)
	continue_button.pressed.connect(_close_menu)
	new_game_button.pressed.connect(_on_new_game_button)
	menu_achievements_button.pressed.connect(func():
		return_to_menu = true
		menu_overlay.visible = false
		_show_achievements())
	quit_button.pressed.connect(func(): get_tree().quit())
	for b in [save_button, achievements_button, menu_button, leave_button, invest_button, torpil_button,
			continue_button, new_game_button, menu_achievements_button, advance_button]:
		b.pressed.connect(Sfx.play.bind("tik"))
	evening_option.item_selected.connect(func(_i): Sfx.play("tik"))
	weekend_option.item_selected.connect(func(_i): Sfx.play("tik"))
	quit_button.visible = not OS.has_feature("web")
	difficulty_option.item_selected.connect(func(_i): _update_difficulty_info())
	gender_option.item_selected.connect(func(_i): _fill_character_option())
	character_option.item_selected.connect(func(_i): _update_char_card())
	_build_paper_game()
	_build_goal_ui()
	_build_paper_menu()
	var drift := CraneDrift.new()
	add_child(drift)
	move_child(drift, 1)
	fx = PaperFx.new()
	add_child(fx)
	_fill_character_option()
	GameState.stats_changed.connect(_update_ui)
	Achievements.unlocked.connect(func(n):
		_log("[color=#8a5a10]★ Başarım açıldı: %s[/color]" % n)
		if fx and _fx_live:
			fx.chip(Vector2(size.x / 2.0, 70), "★ Başarım: %s" % n, PLUM, true))

	var has_save := GameState.load_game()
	if not has_save:
		GameState.reset_new_game("male", "normal")
	else:
		for line in GameState.event_log:
			log_label.append_text(String(line) + "\n")
	_reset_baseline()
	_sync_selectors()
	_set_controls_enabled(true)
	_sync_shown()
	if GameState.game_over:
		_show_ending()
	_open_menu(has_save)


# --- Dokunmatik kaydırma ----------------------------------------------------
# Telefonda parmakla sürükleyince altındaki kaydırılabilir alan (ana sütun, durum paneli, defter,
# uzun olay metni) kayar. Düğmelerin üstünden başlayan sürükleme de kaydırır; düğme basılmış
# sayılmaz. Mini oyunların (kağıt uçak, bulmaca, harita…) üstünde sürükleme oyuna aittir.
const DRAG_START := 12.0
var _touch := {}
var _fling := 0.0
var _fling_target: Control


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.index == 0:
		if event.pressed:
			_fling = 0.0
			var target := _scroll_target_at(event.position)
			_touch = { "start": event.position, "target": target, "drag": false, "vel": 0.0, "t": Time.get_ticks_msec() } if target else {}
		else:
			if _touch.get("drag", false):
				_fling = float(_touch.get("vel", 0.0))
				_fling_target = _touch["target"]
				get_viewport().set_input_as_handled()
			_touch = {}
	elif event is InputEventScreenDrag and event.index == 0 and not _touch.is_empty():
		var d: Vector2 = event.position - _touch["start"]
		if not _touch["drag"] and absf(d.y) > DRAG_START and absf(d.y) > absf(d.x) * 1.2:
			_touch["drag"] = true
			_cancel_gui_press()
		if _touch["drag"]:
			_scroll_by(_touch["target"], -event.relative.y)
			var now := Time.get_ticks_msec()
			var dt := maxf(1.0, float(now - int(_touch["t"])))
			_touch["vel"] = lerpf(float(_touch["vel"]), -event.relative.y / dt * 16.0, 0.5)
			_touch["t"] = now
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _touch.get("drag", false):
		get_viewport().set_input_as_handled() # dokunmadan türeyen fare hareketi düğmeleri karıştırmasın


## Sürükleme başlayınca, parmağın altındaki düğmeye "basılı" durumu bıraktır (tıklama sayılmasın).
func _cancel_gui_press() -> void:
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = Vector2(-4000, -4000)
	up.global_position = up.position
	Input.parse_input_event(up)


func _scroll_by(target: Control, dy: float) -> void:
	if not is_instance_valid(target):
		return
	var bar: VScrollBar = target.get_v_scroll_bar()
	bar.value = clampf(bar.value + dy, bar.min_value, bar.max_value - bar.page)


func _scroll_target_at(pos: Vector2) -> Control:
	for v in [plane.get("view"), puzzle.get("view"), mini.get("view"), ballot.get("view"), map_view]:
		if v is Control and is_instance_valid(v) and v.is_visible_in_tree() and v.get_global_rect().has_point(pos):
			return null
	var candidates: Array = [event_desc_label, get_node(MAIN + "LogPanel/VBox/LogScroll"), $Margin/Root/MainScroll, $Margin/Root/Sidebar/Scroll]
	for c in candidates:
		var ctl: Control = c
		if not ctl.is_visible_in_tree() or not ctl.get_global_rect().has_point(pos):
			continue
		if ctl is RichTextLabel and not (ctl as RichTextLabel).scroll_active:
			continue
		if ctl is ScrollContainer and (ctl as ScrollContainer).vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
			continue
		var bar: VScrollBar = ctl.get_v_scroll_bar()
		if bar.max_value - bar.page > 1.0:
			return ctl
	return null


func _physics_process(delta: float) -> void:
	if absf(_fling) > 0.3 and is_instance_valid(_fling_target):
		_scroll_by(_fling_target, _fling * delta * 60.0)
		_fling = lerpf(_fling, 0.0, minf(1.0, delta * 5.0))
	else:
		_fling = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key: int = event.keycode
	if menu_overlay.visible:
		if key == KEY_ESCAPE and continue_button.visible:
			_close_menu()
			get_viewport().set_input_as_handled()
		return
	if key == KEY_ESCAPE:
		_open_menu()
	elif key == KEY_SPACE and is_instance_valid(mini.get("view")) and mini["view"] is CourageView and event_panel.visible:
		(mini["view"] as CourageView).press()
	elif key == KEY_SPACE and is_instance_valid(plane.get("view")) and event_panel.visible:
		(plane["view"] as PaperPlaneView).press()
	elif key == KEY_SPACE and not skip_button.disabled:
		_on_skip_pressed()
	elif (key == KEY_ENTER or key == KEY_KP_ENTER) and not advance_button.disabled:
		_on_advance_pressed()
	elif key >= KEY_1 and key <= KEY_9 and event_panel.visible:
		# Sınav şıkları ve sayım düğmeleri iç içe kutularda durur; onlar da 1-9 ile seçilebilsin.
		var buttons := choices_container.find_children("*", "Button", true, false).filter(
			func(c): return not c.is_queued_for_deletion() and not c.get_parent().is_queued_for_deletion())
		var idx: int = key - KEY_1
		if idx < buttons.size() and not buttons[idx].disabled:
			buttons[idx].pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


# --- Ana menü ----------------------------------------------------------------

func _open_menu(can_continue: bool = true) -> void:
	_disarm_new_game()
	_sync_selectors()
	_update_difficulty_info()
	continue_button.visible = can_continue
	continue_info.visible = can_continue
	if can_continue:
		continue_button.text = "Son hayatı gör" if GameState.game_over else "Devam Et"
		continue_info.text = "%s, %d yaşında · %s · %s" % [
			GameState.character_name, GameState.get_age(), _stage_name(), GameState.diff()["label"]
		]
	menu_overlay.visible = true
	menu_overlay.modulate.a = 0.0
	create_tween().tween_property(menu_overlay, "modulate:a", 1.0, 0.2)


func _close_menu() -> void:
	menu_overlay.visible = false
	_disarm_new_game()


func _disarm_new_game() -> void:
	if new_game_armed:
		new_game_armed = false
		new_game_button.text = new_game_label


## Menüyü kat kat yırtık kağıttan kurar: panelin arkasında üç yaprak, başlık şeridi,
## kağıt şerit düğmeler ve karşılayan karakter kartı.
func _build_paper_menu() -> void:
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 34
	empty.content_margin_right = 34
	empty.content_margin_top = 30
	empty.content_margin_bottom = 30
	menu_panel.add_theme_stylebox_override("panel", empty)
	char_card.add_theme_stylebox_override("panel", empty)
	_add_sheets(menu_panel, [
		[Color("#2E3B55"), -3.2, Vector2(-14, -10), 3, 0.0],
		[Color("#D2A03A"), 2.1, Vector2(-6, -14), 5, 0.0],
		[Color("#F3E7CC"), -0.6, Vector2(0, 0), 7, 0.05],
	])
	_add_sheets(char_card, [
		[Color("#4E8C88"), 4.0, Vector2(-10, -12), 21, 0.0],
		[Color("#EAD9B5"), 1.2, Vector2(0, 0), 23, 0.07],
	])

	var title: Label = get_node(MENU + "MenuTitle")
	title.add_theme_color_override("font_color", Color("#EAD9B5"))
	_paper_behind(title, Color("#8E3B3B"), 31, -1.4, Vector2(18, 8), 6.0)
	var subtitle: Label = get_node(MENU + "MenuSubtitle")
	subtitle.add_theme_color_override("font_color", Color("#2E3B55"))

	var light := Color("#FBF3E1")
	_paper_button(continue_button, Color("#4E8C88"), light, 41, 0.8)
	_paper_button(new_game_button, Color("#B8674A"), light, 43, -0.7)
	_paper_button(menu_achievements_button, Color("#D6D2C8"), Color("#2B2622"), 45, -1.2)
	_paper_button(quit_button, Color("#D6D2C8"), Color("#2B2622"), 47, 1.0)
	var i := 0
	for ctrl in [name_edit, gender_option, character_option, difficulty_option]:
		i += 1
		_paper_field(ctrl, 50 + i, [-0.5, 0.4, -0.3, 0.5][i - 1])
	_build_start_points()
	# Telefon tarayıcısında oyunun yazı kutusu klavyeyi açamıyor: dokununca tarayıcının kendi
	# isim sorma penceresini kullan.
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		name_edit.focus_mode = Control.FOCUS_NONE
		name_edit.editable = false
		name_edit.add_theme_color_override("font_uneditable_color", Color("#2B2622"))
		name_edit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		name_edit.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) \
					or (ev is InputEventScreenTouch and not ev.pressed):
				_web_name_prompt.call_deferred())
	_web_test_hooks()
	for sep_name in ["Sep", "Sep2"]:
		var sep: HSeparator = get_node(MENU + sep_name)
		sep.add_theme_constant_override("separation", 14)

	card_greeting.add_theme_color_override("font_color", Color("#2B2622"))
	_paper_behind(card_greeting, Color("#FBF6EA"), 61, -1.5, Vector2(10, 8), 3.0)
	card_name.add_theme_color_override("font_color", Color("#2E3B55"))
	card_trait.add_theme_color_override("font_color", Color("#5A4A36"))
	_build_props_row()
	get_viewport().size_changed.connect(_layout_screen)
	_layout_screen()
	menu_overlay.resized.connect(_layout_menu)
	_layout_menu()
	_update_char_card()


## Tarayıcı testleri için: window.zargonyaRects() ekrandaki önemli düğmelerin yerlerini verir
## (otomatik dokunmatik testler bunlara dokunur). Oyuncu için görünür bir etkisi yok.
var _js_rects_cb


func _web_test_hooks() -> void:
	if not OS.has_feature("web"):
		return
	# JS geri çağırmaları değer döndüremiyor: sonucu window.zargonyaOut'a yaz
	_js_rects_cb = JavaScriptBridge.create_callback(func(_args):
		JavaScriptBridge.get_interface("window").zargonyaOut = JSON.stringify(_test_rects()))
	JavaScriptBridge.get_interface("window").zargonyaRects = _js_rects_cb


func _test_rects() -> Dictionary:
	var out := { "vp": [get_viewport_rect().size.x, get_viewport_rect().size.y] }
	var named := { "isim": name_edit, "basla": new_game_button, "ozellik": start_toggle, "ilerle": advance_button }
	if tab_buttons.size() > 0:
		for id in tab_buttons.keys():
			named["sekme_" + id] = tab_buttons[id]
	for k in named.keys():
		var c: Control = named[k]
		if is_instance_valid(c) and c.is_visible_in_tree():
			var r := c.get_global_rect()
			out[k] = [r.position.x, r.position.y, r.size.x, r.size.y]
	var i := 0
	for c in choices_container.get_children():
		if c is Control and c.is_visible_in_tree():
			var r: Rect2 = (c as Control).get_global_rect()
			out["secim%d" % i] = [r.position.x, r.position.y, r.size.x, r.size.y, c.get_class()]
			i += 1
	for k in ["plane", "puzzle", "mini"]:
		var d: Dictionary = get(k)
		var v = d.get("view")
		if v is Control and is_instance_valid(v) and v.is_visible_in_tree():
			var r: Rect2 = (v as Control).get_global_rect()
			out[k] = [r.position.x, r.position.y, r.size.x, r.size.y, String(v.get("phase")) if v.get("phase") != null else ""]
			if v is PaperPlaneView:
				var tr: Rect2 = (v as PaperPlaneView).track_rect()
				out["ucak_iz"] = [r.position.x + tr.position.x, r.position.y + tr.position.y, tr.size.x, tr.size.y, v.marker, v.zone, v.meter]
	if start_value_labels.size() > 0 and start_box.visible:
		for k in start_value_labels.keys():
			var row: Control = (start_value_labels[k] as Control).get_parent()
			var plus: Control = row.get_child(row.get_child_count() - 1)
			var r := plus.get_global_rect()
			out["arti_" + k] = [r.position.x, r.position.y, r.size.x, r.size.y]
	var ms: ScrollContainer = $Margin/Root/MainScroll
	out["kaydirma"] = [ms.scroll_vertical, ($Margin/Root/Sidebar/Scroll as ScrollContainer).scroll_vertical]
	out["stat"] = [GameState.get_value("zeka"), GameState.get_value("sosyallik"), GameState.get_value("saglik"), GameState.get_value("ruh")]
	out["ad"] = GameState.character_name
	return out


var _prompt_at := 0


func _web_name_prompt() -> void:
	# Bir dokunuş hem dokunma hem fare olayı üretir: art arda açılmasın
	if Time.get_ticks_msec() - _prompt_at < 1500:
		return
	_prompt_at = Time.get_ticks_msec()
	var cur := name_edit.text.replace("'", "").replace("\\", "")
	var got = JavaScriptBridge.eval("window.prompt('Karakterinin adı (boş bırakırsan rastgele seçilir):', '%s')" % cur, true)
	if got is String:
		name_edit.text = String(got).strip_edges().left(24)
	_prompt_at = Time.get_ticks_msec()


## Başlangıç hakları: isteyen oyuncu %d puanı zeka / sosyallik / sağlık / ruh arasında dağıtır.
## Her puan statı 2 artırır; bir stattan en fazla %d puan geri alınabilir, o da öbürlerine hak olur.
func _build_start_points() -> void:
	start_toggle = CheckButton.new()
	start_toggle.text = "Özelliklerimi kendim dağıtayım"
	start_toggle.add_theme_color_override("font_color", Color("#2B2622"))
	start_toggle.add_theme_color_override("font_pressed_color", Color("#2B2622"))
	start_toggle.add_theme_color_override("font_hover_color", Color("#2E3B55"))
	start_toggle.add_theme_color_override("font_hover_pressed_color", Color("#2B2622"))
	start_toggle.add_theme_color_override("font_focus_color", Color("#2B2622"))
	start_toggle.add_theme_font_size_override("font_size", 14)
	difficulty_option.add_sibling(start_toggle)
	start_box = VBoxContainer.new()
	start_box.visible = false
	start_box.add_theme_constant_override("separation", 2)
	start_toggle.add_sibling(start_box)
	start_left_label = Label.new()
	start_left_label.add_theme_color_override("font_color", Color("#5A4A36"))
	start_left_label.add_theme_font_size_override("font_size", 13)
	start_box.add_child(start_left_label)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	start_box.add_child(grid)
	var seed_i := 70
	for k in GameState.START_STATS:
		start_alloc[k] = 0
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var name_l := Label.new()
		name_l.text = String(STAT_NAMES.get(k, k))
		name_l.custom_minimum_size.x = 74
		name_l.add_theme_color_override("font_color", Color("#2B2622"))
		name_l.add_theme_font_size_override("font_size", 14)
		row.add_child(name_l)
		for d in [-1, 1]:
			var b := Button.new()
			b.text = "-" if d < 0 else "+"
			b.custom_minimum_size = Vector2(28, 26)
			b.focus_mode = Control.FOCUS_NONE
			seed_i += 1
			_paper_button(b, Color("#D6D2C8") if d < 0 else Color("#4E8C88"), Color("#2B2622") if d < 0 else Color("#FBF3E1"), seed_i, 0.0)
			b.pressed.connect(_start_point_step.bind(k, d))
			if d < 0:
				row.add_child(b)
				var v := Label.new()
				v.custom_minimum_size.x = 30
				v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				v.add_theme_color_override("font_color", Color("#2E3B55"))
				v.add_theme_font_size_override("font_size", 14)
				row.add_child(v)
				start_value_labels[k] = v
			else:
				row.add_child(b)
		grid.add_child(row)
	start_toggle.toggled.connect(func(on):
		start_box.visible = on
		_layout_menu())
	# Ses ayarları: müzik ve efektler ayrı ayrı açılıp kapanır
	var sound_row := HBoxContainer.new()
	sound_row.add_theme_constant_override("separation", 18)
	start_box.add_sibling(sound_row)
	for item in [["Müzik", Sfx.music_on, Sfx.set_music_on], ["Ses efektleri", Sfx.sfx_on, Sfx.set_sfx_on]]:
		var cb := CheckButton.new()
		cb.text = item[0]
		cb.button_pressed = item[1]
		cb.focus_mode = Control.FOCUS_NONE
		for c in ["font_color", "font_pressed_color", "font_hover_pressed_color"]:
			cb.add_theme_color_override(c, Color("#2B2622"))
		cb.add_theme_color_override("font_hover_color", Color("#2E3B55"))
		cb.add_theme_font_size_override("font_size", 14)
		var setter: Callable = item[2]
		cb.toggled.connect(func(on):
			setter.call(on)
			Sfx.play("tik"))
		sound_row.add_child(cb)
	# Telefon tarayıcısında adres çubuğu ekranı yiyor: tam ekran düğmesi
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		var fs := Button.new()
		fs.text = "Tam ekran"
		fs.focus_mode = Control.FOCUS_NONE
		fs.add_theme_font_size_override("font_size", 14)
		_paper_button(fs, Color("#2E3B55"), Color("#FBF3E1"), 77, 0.0)
		fs.pressed.connect(func():
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN))
		sound_row.add_child(fs)
	_refresh_start_points()


func _start_point_step(stat: String, d: int) -> void:
	var cur := int(start_alloc.get(stat, 0))
	var nxt := clampi(cur + d, GameState.START_MIN, GameState.START_MAX)
	if d > 0 and GameState.start_points_left(start_alloc) <= 0:
		return
	start_alloc[stat] = nxt
	_refresh_start_points()


func _refresh_start_points() -> void:
	for k in start_value_labels.keys():
		var p := int(start_alloc.get(k, 0))
		(start_value_labels[k] as Label).text = "%+d" % (p * 2) if p != 0 else "0"
	start_left_label.text = "Kalan hak: %d   (her hak +2; bir özellikten kısıp öbürüne verebilirsin)" % GameState.start_points_left(start_alloc)


# --- Kağıt oyun ekranı -------------------------------------------------------

## Oyun ekranındaki her panel üst üste konmuş yırtık kağıt yapraklarıdır; düğmeler kağıt şerit,
## ayraçlar origami kat çizgisi, göstergeler katlanan kağıt şerittir.
func _build_paper_game() -> void:
	var sidebar: PanelContainer = $Margin/Root/Sidebar
	var top := _sheet_panel(sidebar, Vector4(22, 18, 16, 18), [
		[NAVY, 1.3, Vector2(6, 7), 101], [TEAL, -1.1, Vector2(-5, 4), 103], [SHEET, -0.2, Vector2.ZERO, 105]])
	top.dog_ear = 28.0
	top.fold = 0.04
	var scroll: ScrollContainer = $Margin/Root/Sidebar/Scroll
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color("#C4B38A")
	grab.set_corner_radius_all(3)
	grab.content_margin_left = 3
	grab.content_margin_right = 3
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
		scroll.get_v_scroll_bar().add_theme_stylebox_override(st, grab)
	scroll.get_v_scroll_bar().add_theme_stylebox_override("scroll", StyleBoxEmpty.new())

	var title: Label = get_node(SIDE + "TitleLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", CREAM)
	_label_pad(title, 12, 5)
	_paper_behind(title, BURGUNDY, 107, -0.9, Vector2(-3, 0), 4.0)
	var crane := OrigamiDeco.new()
	crane.kind = "crane"
	crane.color = CREAM
	title.add_child(crane)
	crane.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	crane.position = Vector2(12, 1)
	crane.size = Vector2(38, 32)

	name_label.add_theme_color_override("font_color", NAVY)
	name_label.add_theme_font_size_override("font_size", 21)
	stage_label.add_theme_color_override("font_color", MUTED)
	for i in range(1, 5):
		_fold_separator(get_node(SIDE + "Sep%d" % i), i % 2 == 0)
	var rel_title: Label = get_node(SIDE + "RelTitle")
	rel_title.add_theme_color_override("font_color", BURGUNDY)

	# Nakit: hardal renkli fiyat etiketi + geçen haftanın geliri/gideri
	money_row = HBoxContainer.new()
	money_row.add_theme_constant_override("separation", 12)
	money_tag = Label.new()
	money_tag.add_theme_font_size_override("font_size", 24)
	money_tag.add_theme_color_override("font_color", INK)
	money_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_label_pad(money_tag, 14, 4)
	money_paper = _paper_behind(money_tag, MUSTARD, 109, -1.6, Vector2(0, 0), 3.0)
	money_paper.fold = 0.1
	money_week = RichTextLabel.new()
	money_week.bbcode_enabled = true
	money_week.fit_content = true
	money_week.scroll_active = false
	money_week.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	money_week.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	money_week.add_theme_font_size_override("normal_font_size", 14)
	money_row.add_child(money_tag)
	money_row.add_child(money_week)
	var vbox := get_node(SIDE.trim_suffix("/"))
	vbox.add_child(money_row)
	vbox.move_child(money_row, money_label.get_index())
	money_label.add_theme_font_size_override("normal_font_size", 15)

	zargonya_label.add_theme_color_override("font_color", Color("#3F3A34"))
	zargonya_label.add_theme_font_size_override("font_size", 13)
	_label_pad(zargonya_label, 12, 8)
	_paper_behind(zargonya_label, Color("#DAD5C9"), 111, 0.5, Vector2(-3, 0), 3.0)

	# Olay kağıdı
	top = _sheet_panel(event_panel, Vector4(28, 20, 28, 24), [
		[NAVY, -0.9, Vector2(-6, 6), 121], [MUSTARD, 0.8, Vector2(6, 4), 123], [SHEET, 0.0, Vector2.ZERO, 125]])
	top.dog_ear = 30.0
	top.fold = 0.035
	event_title_label.add_theme_color_override("font_color", LIGHT)
	event_title_label.add_theme_font_size_override("font_size", 23)
	event_title_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	event_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label_pad(event_title_label, 18, 5)
	title_paper = _paper_behind(event_title_label, BURGUNDY, 127, -0.7, Vector2(6, 0), 4.5)
	event_desc_label.add_theme_color_override("default_color", INK)
	voice_label.add_theme_color_override("default_color", Color("#4F3A5E"))
	var vsb := StyleBoxEmpty.new()
	vsb.content_margin_left = 14
	vsb.content_margin_right = 14
	vsb.content_margin_top = 7
	vsb.content_margin_bottom = 8
	voice_label.add_theme_stylebox_override("normal", vsb)
	var slip := _paper_behind(voice_label, Color("#E7DDF0"), 129, -0.35, Vector2(0, 0), 3.0)
	slip.shadow = Vector2(2, 3)
	slip.shadow_alpha = 0.22
	choices_container.add_theme_constant_override("separation", 9)
	event_panel.minimum_size_changed.connect(_queue_fit)

	# Haftalık plan
	_sheet_panel(week_panel, Vector4(26, 16, 26, 20), [
		[TEAL, 0.9, Vector2(5, 6), 131], [SHEET, -0.15, Vector2.ZERO, 133]])
	var plan_title: Label = get_node(MAIN + "WeekPanel/VBox/PlanTitle")
	plan_title.add_theme_color_override("font_color", NAVY)
	plan_title.add_theme_font_size_override("font_size", 19)
	var plane := OrigamiDeco.new()
	plane.kind = "plane"
	plane.color = TERRA
	plan_title.add_child(plane)
	plane.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	plane.position = Vector2(plan_title.size.x - 52, -6)
	plane.size = Vector2(46, 34)
	plan_title.resized.connect(func(): plane.position = Vector2(plan_title.size.x - 52, -6))
	_paper_field(evening_option, 135, -0.3)
	_paper_field(weekend_option, 137, 0.35)
	for b in [advance_button, skip_button]:
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_disabled_color", Color("#8C857A"))
	# Ana düğme: bir şey olana kadar ilerle (boş haftalarda tıklayıp durmak sıkıcı).
	skip_button.text = "İlerle ▸"
	skip_button.tooltip_text = "Bir şey olana kadar haftaları geçir (Boşluk)"
	advance_button.text = "Tek hafta"
	advance_button.tooltip_text = "Yalnızca bir hafta geçir (Enter)"
	advance_button.get_parent().move_child(skip_button, 0)
	skip_button.size_flags_stretch_ratio = 1.6
	_paper_button(skip_button, TERRA, LIGHT, 139, -0.5)
	_paper_button(advance_button, TEAL, LIGHT, 141, 0.45)
	plan_hint.add_theme_color_override("font_color", MUTED)

	# Üst şerit: renkli kağıt etiketler
	var tags := [[leave_button, SAGE, -1.0], [invest_button, OCHRE, 0.8], [achievements_button, PLUM, -0.7],
		[torpil_button, BURGUNDY, 0.9], [save_button, TEAL, -0.8], [menu_button, NAVY, 0.6]]
	for i in range(tags.size()):
		var b: Button = tags[i][0]
		b.add_theme_color_override("font_disabled_color", Color("#8C857A"))
		_paper_button(b, tags[i][1], LIGHT, 150 + i * 2, tags[i][2])
		var tag_sb := b.get_theme_stylebox("normal") as StyleBoxEmpty
		tag_sb.content_margin_left = 11
		tag_sb.content_margin_right = 11
		tag_sb.content_margin_top = 7
		tag_sb.content_margin_bottom = 8
	(get_node(MAIN + "TopBar") as HFlowContainer).add_theme_constant_override("h_separation", 12)
	(get_node(MAIN.trim_suffix("/")) as VBoxContainer).add_theme_constant_override("separation", 16)

	# Hayat Defteri: çizgili defter yaprağı
	var log_panel: PanelContainer = get_node(MAIN + "LogPanel")
	top = _sheet_panel(log_panel, Vector4(46, 12, 20, 14), [
		[Color("#D6D2C8"), -0.7, Vector2(-4, 5), 161], [Color("#FFFDF4"), 0.25, Vector2.ZERO, 163]])
	top.ruled = 20.0
	top.tear = 3.0
	var log_title: Label = get_node(MAIN + "LogPanel/VBox/LogTitle")
	log_title.add_theme_color_override("font_color", BURGUNDY)
	log_label.add_theme_color_override("default_color", Color("#3A3340"))
	var boat := OrigamiDeco.new()
	boat.kind = "boat"
	boat.color = Color("#7FA7B8")
	log_title.add_child(boat)
	boat.size = Vector2(34, 28)
	boat.position = Vector2(log_title.size.x - 40, -4)
	log_title.resized.connect(func(): boat.position = Vector2(log_title.size.x - 40, -4))


# --- Hayal ve yıllık hedef notları -----------------------------------------

## Kenar çubuğunda hayal kartı (sarı yapışkan not), haftalık planda yıllık hedef notu.
func _build_goal_ui() -> void:
	var side := get_node(SIDE.trim_suffix("/"))
	dream_box = VBoxContainer.new()
	dream_box.add_theme_constant_override("separation", 2)
	dream_label = _note_label(14)
	dream_box.add_child(dream_label)
	var note_margin := MarginContainer.new()
	for m in ["left", "right"]:
		note_margin.add_theme_constant_override("margin_" + m, 12)
	note_margin.add_theme_constant_override("margin_top", 8)
	note_margin.add_theme_constant_override("margin_bottom", 10)
	note_margin.add_child(dream_box)
	var dp := _paper_behind(note_margin, Color("#F6E27F"), 171, -1.2, Vector2.ZERO, 3.0)
	dp.shadow = Vector2(3, 4)
	dp.dog_ear = 14.0
	side.add_child(note_margin)
	side.move_child(note_margin, stage_label.get_index() + 1)
	dream_box.set_meta("holder", note_margin)

	var vbox := get_node(MAIN + "WeekPanel/VBox")
	goal_box = VBoxContainer.new()
	goal_box.add_theme_constant_override("separation", 5)
	goal_label = _note_label(15)
	goal_box.add_child(goal_label)
	goal_bar = PaperBar.new()
	goal_bar.color = OCHRE
	goal_bar.track = Color("#E9D27A")
	goal_bar.custom_minimum_size = Vector2(0, 12)
	goal_box.add_child(goal_bar)
	var gm := MarginContainer.new()
	for m in ["left", "right"]:
		gm.add_theme_constant_override("margin_" + m, 14)
	gm.add_theme_constant_override("margin_top", 9)
	gm.add_theme_constant_override("margin_bottom", 11)
	gm.add_child(goal_box)
	goal_paper = _paper_behind(gm, Color("#F6E27F"), 173, 0.8, Vector2.ZERO, 3.0)
	goal_paper.shadow = Vector2(3, 4)
	goal_paper.dog_ear = 14.0
	vbox.add_child(gm)
	vbox.move_child(gm, 1)
	goal_box.set_meta("holder", gm)


func _note_label(fs: int) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.add_theme_font_size_override("normal_font_size", fs)
	l.add_theme_font_size_override("bold_font_size", fs)
	l.add_theme_color_override("default_color", Color("#3A3020"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _update_goal_ui() -> void:
	if dream_box == null:
		return
	var s := GameState
	var dholder: Control = dream_box.get_meta("holder")
	dholder.visible = s.hayal != "" or s.yildiz > 0
	if s.hayal != "":
		# Kenar çubuğu kısa kalsın: başlık, ilerleme ve yalnızca sıradaki adım
		var steps: Array = Goals.dream_steps()
		var done_n := steps.filter(func(st): return st["done"]).size()
		var lines: Array = ["[b]Hayalin: %s[/b]  [color=#6B5B45]%d/%d[/color]   [color=#8a5a10]★ %d[/color]" % [Goals.dream_title(), done_n, steps.size(), s.yildiz]]
		for st in steps:
			if not st["done"]:
				lines.append("➜ [b]%s[/b]" % st["label"])
				break
		if Goals.dream_done():
			lines[0] = "[b]Hayalin gerçek oldu: %s[/b]   [color=#8a5a10]★ %d[/color]" % [Goals.dream_title(), s.yildiz]
		dream_label.text = "\n".join(lines)
	else:
		dream_label.text = "[b]Yıldızların[/b]   [color=#8a5a10]★ %d[/color]" % s.yildiz
	var gholder: Control = goal_box.get_meta("holder")
	var g: Dictionary = s.hedef
	gholder.visible = not g.is_empty()
	if g.is_empty():
		return
	var done: bool = g.get("done", false)
	goal_label.text = ("[b]%s[/b]  [color=#3F7A3A]✓ tamam[/color]" if done else "[b]Bu yılın hedefi:[/b] %s") % String(g["text"])
	if not done:
		goal_label.text += "\n[color=#6B5B45]%s · ipucu: %s[/color]" % [Goals.goal_value_text(), String(g.get("hint", ""))]
	var p := 1.0 if done else Goals.goal_progress()
	if absf(goal_bar.value - p * 100.0) > 0.5:
		if _fx_live:
			goal_bar.create_tween().tween_property(goal_bar, "value", p * 100.0, 0.5).set_trans(Tween.TRANS_QUAD)
		else:
			goal_bar.value = p * 100.0
	goal_paper.paper_color = Color("#CFE3B0") if done else Color("#F6E27F")


## Hedef ve hayal gelişmelerini deftere yazar; tamamlananları mühür ve konfetiyle kutlar.
func _show_goal_notes() -> void:
	var notes := _goal_notes.duplicate()
	_goal_notes.clear()
	var i := 0
	for n in notes:
		var kind := String(n["kind"])
		var col: String = { "hedef": "#3F7A3A", "adim": "#8a5a10", "hayal": "#8a5a10", "kacti": "#8E3B3B", "yeni": "#2E3B55" }.get(kind, "#2B2622")
		_log("[color=%s]%s %s[/color]" % [col, "★" if kind in ["hedef", "adim", "hayal"] else "•", n["text"]])
		if not fx or not _fx_live:
			continue
		var center := Vector2(size.x / 2.0, size.y * 0.42)
		match kind:
			"hedef":
				var gh: Control = goal_box.get_meta("holder")
				var at := _fx_point(gh.get_global_rect().get_center()) if gh.is_visible_in_tree() else center
				get_tree().create_timer(0.3 + i * 0.5).timeout.connect(func():
					fx.stamp(at, "HEDEF TAMAM!", Color("#3F7A3A"))
					fx.confetti(at, 30))
			"adim":
				get_tree().create_timer(0.3 + i * 0.5).timeout.connect(func():
					fx.chip(center, "★ Hayaline bir adım daha!", OCHRE, true)
					fx.confetti(center, 24))
			"hayal":
				get_tree().create_timer(0.3 + i * 0.5).timeout.connect(func():
					fx.stamp(center, "HAYALİN GERÇEK OLDU!", OCHRE, 1.6)
					fx.confetti(center, 80, 1.4))
			"yeni":
				var gh2: Control = goal_box.get_meta("holder")
				if gh2.is_visible_in_tree():
					gh2.pivot_offset = gh2.size / 2.0
					gh2.scale = Vector2(1.0, 0.1)
					gh2.create_tween().tween_property(gh2, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1


## Ekrandaki bir noktayı efekt katmanının koordinatına çevirir.
func _fx_point(global: Vector2) -> Vector2:
	return fx.get_global_transform_with_canvas().affine_inverse() * (get_viewport().get_canvas_transform() * global) if fx else global


## Sidebar'daki gösterilen değerleri animasyonsuz eşitler (yükleme, yeni hayat).
func _sync_shown() -> void:
	_fx_live = false
	_shown.clear()
	_update_ui()
	_fx_live = true


# --- Cesaret ve kader kartları -----------------------------------------------

func _mini_start(ev: Dictionary, choice_index: int) -> void:
	var choice: Dictionary = ev["choices"][choice_index]
	Sfx.play("kat")
	mini = { "ev": ev, "choice": choice_index }
	_clear_choices()
	voice_label.visible = false
	if choice.has("cesaret"):
		var cv := CourageView.new()
		cv.rng = quiz_rng
		cv.finished.connect(_mini_finished)
		choices_container.add_child(cv)
		mini["view"] = cv
		mini["kind"] = "cesaret"
		event_desc_label.text = "» %s\n\nKalbin küt küt atıyor. Yeşil bölgedeyken tıkla: üç denemede ikisini tutturursan cesaretini toplarsın." % EventEngine.format_text(choice.get("text", ""))
	else:
		var cards := _fate_draw(choice["kader"])
		var fv := FateCardsView.new()
		fv.titles = cards.map(func(c): return String(c.get("baslik", "")))
		fv.picked.connect(func(i):
			mini["card"] = cards[i]
			_mini_finished(true))
		choices_container.add_child(fv)
		mini["view"] = fv
		mini["kind"] = "kader"
		event_desc_label.text = "» %s\n\nMasada yüzü kapalı üç kağıt var. Hayat sana birini çektirecek; hangisi nerede, kimse bilmiyor." % EventEngine.format_text(choice.get("text", ""))


## Kader kartı havuzundan üç farklı kart çeker. Kartın ağırlığı, ilgili statın yüksekliğiyle artar.
func _fate_draw(pool: Array) -> Array:
	var bag: Array = pool.duplicate()
	var out: Array = []
	while out.size() < 3 and not bag.is_empty():
		var weights: Array = bag.map(func(c):
			var w := float(c.get("agirlik", 1.0))
			if c.has("stat"):
				w += GameState.get_value(String(c["stat"])) / 25.0
			return maxf(w, 0.05))
		var total := 0.0
		for w in weights:
			total += w
		var r := quiz_rng.randf() * total
		var k := 0
		while k < weights.size() - 1 and r > float(weights[k]):
			r -= float(weights[k])
			k += 1
		out.append(bag[k])
		bag.remove_at(k)
	return out


func _mini_finished(ok: bool) -> void:
	if mini.get("done", false) or not mini.has("ev"):
		return
	var ev: Dictionary = mini["ev"]
	var idx: int = mini["choice"]
	var choice: Dictionary = ev["choices"][idx]
	var view: Control = mini["view"]
	var outcome: Dictionary
	var text := ""
	if mini["kind"] == "cesaret":
		outcome = choice["cesaret"].get("success" if ok else "fail", {})
		text = "Cesaretini topladın!" if ok else "Kalbin ağzına geldi, dilin tutuldu."
		Sfx.play("basari" if ok else "olmadi")
		if fx and is_instance_valid(view):
			fx.stamp(_fx_point(view.get_global_rect().get_center()), "CESUR!" if ok else "OLMADI", Color("#3F7A3A") if ok else BURGUNDY, 0.7)
	else:
		outcome = mini.get("card", {})
		text = "Kartın: %s" % String(outcome.get("baslik", ""))
	mini = { "done": true, "outcome": outcome }
	event_desc_label.text = text
	for c in choices_container.get_children():
		if c is Button:
			c.queue_free()
	var cont := _choice_button("Devam", 0)
	cont.pressed.connect(func(): _on_choice_selected(ev, idx))
	choices_container.add_child(cont)
	_stagger_choices(0.3)


# --- Kat bulmacası ---------------------------------------------------------

## Zeka zarlı bir seçenekte: "Zarı at" ya da "Kafa yor: bulmacayı çöz".
func _puzzle_offer(ev: Dictionary, choice_index: int) -> void:
	var choice: Dictionary = ev["choices"][choice_index]
	var diff := FoldPuzzle.difficulty_for(int(choice["check"].get("difficulty", 50)))
	var chance := EventEngine.get_check_chance(choice)
	_clear_choices()
	voice_label.visible = false
	event_desc_label.text = "» %s\n\nBu iş kafa ister. Şansına mı güveneceksin, kafana mı?" % EventEngine.format_text(choice.get("text", ""))
	var dice_btn := _choice_button("Zarı at (Zeka · şansın %%%d)" % chance, 0)
	dice_btn.pressed.connect(func():
		puzzle = { "zar": true }
		_on_choice_selected(ev, choice_index))
	choices_container.add_child(dice_btn)
	var pz := _choice_button("Kafa yor: kat bulmacasını çöz (%s) · çözersen kesin başarı" % diff, 1)
	pz.pressed.connect(_puzzle_start.bind(ev, choice_index, diff, "zar"))
	choices_container.add_child(pz)
	_stagger_choices()


func _puzzle_start(ev: Dictionary, choice_index: int, diff: String, mode: String) -> void:
	var n := FoldPuzzle.level_count(diff)
	if n == 0:
		puzzle = { "zar": true }
		_on_choice_selected(ev, choice_index)
		return
	var order: Dictionary = GameState.bulmaca_sira
	var idx := int(order.get(diff, quiz_rng.randi_range(0, n - 1)))
	order[diff] = (idx + 1 + quiz_rng.randi_range(0, 2)) % n
	var p := FoldPuzzle.create(diff, idx)
	puzzle = { "ev": ev, "choice": choice_index, "mode": mode, "p": p }
	_clear_choices()
	voice_label.visible = false
	var view := FoldPuzzleView.new()
	choices_container.add_child(view)
	view.setup(p)
	view.moved.connect(_puzzle_text)
	view.finished.connect(_puzzle_finished)
	puzzle["view"] = view
	var reset := _choice_button("Baştan başla", 0)
	reset.pressed.connect(func():
		if view.busy():
			return
		p.reset()
		view.queue_redraw()
		_puzzle_text())
	choices_container.add_child(reset)
	var give := _choice_button("Vazgeç", 1)
	give.pressed.connect(func(): _puzzle_finished(false))
	choices_container.add_child(give)
	_puzzle_text()


func _puzzle_text() -> void:
	var p: FoldPuzzle = puzzle.get("p")
	if p == null:
		return
	event_desc_label.text = "Kat Bulmacası (%s) · Hamle %d/%d\n\nAlttan bir renk seç, sonra bir bölgeye dokun: bölge o renge katlanır. %d hamlede bütün kâğıdı tek renk yap." % [
		p.difficulty, p.moves, p.par, p.par]


func _puzzle_finished(ok: bool) -> void:
	if puzzle.get("done", false) or not puzzle.has("ev"):
		return
	var ev: Dictionary = puzzle["ev"]
	var idx: int = puzzle["choice"]
	var p: FoldPuzzle = puzzle["p"]
	var view: FoldPuzzleView = puzzle["view"]
	if ok:
		GameState.bulmaca_cozulen += 1
	if fx and is_instance_valid(view):
		var c := _fx_point(view.get_global_rect().get_center())
		if ok:
			fx.stamp(c, "ÇÖZÜLDÜ!", Color("#3F7A3A"), 0.8)
			fx.confetti(c, 40)
		else:
			fx.stamp(c, "OLMADI", BURGUNDY, 0.7)
	var choice: Dictionary = ev["choices"][idx]
	var outcome: Dictionary = {}
	if puzzle["mode"] == "olay":
		outcome = choice["bulmaca"].get("success" if ok else "fail", {})
	else:
		EventEngine.force_check = 1 if ok else 0
	puzzle = { "done": true, "outcome": outcome }
	event_desc_label.text = ("Bulmacayı %d hamlede çözdün." % p.moves) if ok else "Bu sefer olmadı; kâğıt inatçı çıktı."
	for c in choices_container.get_children():
		if c is Button:
			c.queue_free()
	var cont := _choice_button("Devam", 0)
	cont.pressed.connect(func(): _on_choice_selected(ev, idx))
	choices_container.add_child(cont)
	_stagger_choices(0.4)


# --- Kağıt uçak yarışı -----------------------------------------------------

const PLANE_RIVALS := ["Mert", "Ece", "Can", "Zeynep", "Kaan", "Defne", "Emir", "Elif"]

func _plane_intro(ev: Dictionary, choice_index: int) -> void:
	var names := PLANE_RIVALS.duplicate()
	names.shuffle()
	var wind := snappedf(quiz_rng.randf_range(-1.0, 1.0), 0.1)
	plane = { "ev": ev, "choice": choice_index, "wind": wind, "throws": [], "design": "",
		"rivals": PaperPlane.rivals(quiz_rng, names, GameState.get_age()) }
	_clear_choices()
	voice_label.visible = false
	event_desc_label.text = "Kağıt Uçak Yarışı · %s\n\nRakipler: %s. Önce uçağını katla; sonra %d atış hakkın var, en iyisi sayılır." % [
		PaperPlane.wind_text(wind), ", ".join(plane["rivals"].map(func(r): return "%s %.1f m" % [r["name"], r["distance"]])), PaperPlane.THROWS]
	var i := 0
	for id in PaperPlane.DESIGNS.keys():
		var d: Dictionary = PaperPlane.DESIGNS[id]
		var btn := _choice_button("%s katla (%s)" % [d["name"], d["desc"]], i)
		btn.pressed.connect(_plane_start.bind(id))
		choices_container.add_child(btn)
		i += 1
	_stagger_choices()


func _plane_start(design: String) -> void:
	plane["design"] = design
	_clear_choices()
	var view := PaperPlaneView.new()
	view.design = design
	view.wind = float(plane["wind"])
	view.rivals = plane["rivals"]
	view.rng = quiz_rng
	var look := PORTRAIT_PATH % [GameState.character_id, GameState.age_look()]
	if ResourceLoader.exists(look):
		view.character = load(look)
	view.thrown.connect(_plane_thrown)
	view.phase_changed.connect(func(_p): _plane_text())
	choices_container.add_child(view)
	plane["view"] = view
	view.start_throw()
	_plane_text()


func _plane_text() -> void:
	var throws: Array = plane.get("throws", [])
	var view: PaperPlaneView = plane.get("view")
	var touch := DisplayServer.is_touchscreen_available()
	var tip := ("Uçağı atacak olan sensin. Sahneye dokun, parmağını kaldırmadan yukarı aşağı kaydırarak sağdaki uçağı yeşil bölgede tut. İsabet dolunca uçak elinden çıkar." if touch else
		"Uçağı atacak olan sensin. Dokununca nişan başlar: sağdaki şeritte yeşil bölge değişen hızlarla kaçıyor. Uçağı fareyle (klavyede Boşluk/↑) yeşilin içinde tut; isabet dolunca uçak elinden çıkar.")
	if view and view.phase == "nisan":
		tip = "Yeşilin içinde kal! İçerdeyken isabet dolar, dışarıdayken boşalır. Dolunca ya da süre bitince atarsın."
	elif view and view.phase == "atis":
		tip = "İsabet %%%d: kolunu savurdun…" % int(round(view.quality * 100))
	elif view and (view.phase == "ucus" or view.phase == "bekle"):
		tip = "Uçuyor… (isabet %%%d)" % int(round(view.quality * 100))
	event_desc_label.text = "%s · %s · Atış %d/%d\n\n%s" % [PaperPlane.DESIGNS[plane["design"]]["name"], PaperPlane.wind_text(float(plane["wind"])),
		mini(throws.size() + 1, PaperPlane.THROWS), PaperPlane.THROWS, tip]


func _plane_thrown(distance: float) -> void:
	var throws: Array = plane["throws"]
	throws.append(distance)
	var view: PaperPlaneView = plane["view"]
	var best: float = throws.max()
	var place := PaperPlane.placement(best, plane["rivals"])
	if fx:
		fx.chip(_fx_point(view.get_global_rect().get_center() + Vector2(0, -60)), "%.1f m" % distance, NAVY, true)
	if throws.size() < PaperPlane.THROWS:
		event_desc_label.text = "İlk atış: %.1f m, isabet %%%d (şimdilik %d. sıradasın).\n\nBir hakkın daha var." % [distance, int(round(view.quality * 100)), place]
		var again := _choice_button("İkinci atış", 0)
		again.pressed.connect(func():
			again.queue_free()
			view.start_throw())
		choices_container.add_child(again)
		return
	var ev: Dictionary = plane["ev"]
	var outcomes: Dictionary = ev["choices"][plane["choice"]].get("ucak_sonuc", {})
	plane["outcome"] = outcomes.get(str(place), outcomes.get("4", {}))
	plane["done"] = true
	if fx:
		var c := _fx_point(view.get_global_rect().get_center())
		if place == 1:
			fx.stamp(c, "BİRİNCİ!", Color("#3F7A3A"), 1.0)
			fx.confetti(c, 50)
		else:
			fx.stamp(c, "%d." % place, NAVY, 0.8)
	event_desc_label.text = "En iyi atışın %.1f m: %d. oldun." % [best, place]
	var cont := _choice_button("Sonucu gör", 0)
	cont.pressed.connect(func(): _on_choice_selected(ev, plane["choice"]))
	choices_container.add_child(cont)


## PanelContainer'ı üst üste kağıt yapraklarına çevirir. margin: içerik boşluğu (sol, üst, sağ, alt).
## sheets: [renk, eğim, kaydırma, tohum] — sonuncusu en üstteki yapraktır ve döndürülür.
func _sheet_panel(panel: PanelContainer, margin: Vector4, sheets: Array) -> TornPaper:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = margin.x
	sb.content_margin_top = margin.y
	sb.content_margin_right = margin.z
	sb.content_margin_bottom = margin.w
	panel.add_theme_stylebox_override("panel", sb)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(holder)
	panel.move_child(holder, 0)
	var top: TornPaper
	for sh in sheets:
		var p := TornPaper.new()
		p.paper_color = sh[0]
		p.tilt_degrees = sh[1]
		p.paper_seed = sh[3]
		p.tear = 5.0
		p.shadow = Vector2(5, 7)
		holder.add_child(p)
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var shift: Vector2 = sh[2]
		p.offset_left = -margin.x + shift.x
		p.offset_top = -margin.y + shift.y
		p.offset_right = margin.z + shift.x
		p.offset_bottom = margin.w + shift.y
		top = p
	return top


## Etikete iç boşluk verir (arkasına konan kağıt, yazıdan taşsın diye).
func _label_pad(lbl: Label, h: int, v: int) -> void:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = h
	sb.content_margin_right = h
	sb.content_margin_top = v
	sb.content_margin_bottom = v
	lbl.add_theme_stylebox_override("normal", sb)


## Düz ayraç çizgisini origami kat çizgisine çevirir.
func _fold_separator(sep: Control, mountain: bool) -> void:
	sep.add_theme_stylebox_override("separator", StyleBoxEmpty.new())
	sep.custom_minimum_size.y = 12
	var line := FoldLine.new()
	line.mountain = mountain
	sep.add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Seçeneğin sağına küçük kağıt etiketler (zar şansı, bedel, enerji, kilit) dizer.
func _add_chips(btn: Button, chips: Array) -> void:
	if chips.is_empty():
		return
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 6)
	var font := get_theme_default_font()
	var total := 0.0
	for c in chips:
		var l := Label.new()
		l.text = c[0]
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", LIGHT)
		var sb := StyleBoxFlat.new()
		sb.bg_color = c[1]
		sb.skew = Vector2(0.22, 0)
		sb.content_margin_left = 9
		sb.content_margin_right = 9
		sb.content_margin_top = 2
		sb.content_margin_bottom = 3
		sb.shadow_color = Color(0, 0, 0, 0.18)
		sb.shadow_size = 1
		sb.shadow_offset = Vector2(1, 2)
		l.add_theme_stylebox_override("normal", sb)
		row.add_child(l)
		total += font.get_string_size(c[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 18 + 6
	btn.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_right = -12
	(btn.get_theme_stylebox("normal") as StyleBoxEmpty).content_margin_right = total + 16


func _add_sheets(container: Control, sheets: Array) -> void:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(holder)
	container.move_child(holder, 0)
	for sh in sheets:
		var p := TornPaper.new()
		p.paper_color = sh[0]
		p.tilt_degrees = sh[1]
		p.paper_seed = sh[3]
		p.fold = sh[4]
		p.tear = 6.0
		p.shadow = Vector2(6, 9)
		holder.add_child(p)
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var grow: Vector2 = sh[2]
		p.offset_left = grow.x
		p.offset_top = grow.y
		p.offset_right = -grow.x * 0.6
		p.offset_bottom = -grow.y * 0.4


func _paper_behind(ctrl: Control, color: Color, seed_value: int, tilt: float, pad: Vector2, tear_amp: float) -> TornPaper:
	var p := TornPaper.new()
	p.paper_color = color
	p.paper_seed = seed_value
	p.tilt_degrees = tilt
	p.tear = tear_amp
	p.shadow = Vector2(3, 4)
	p.show_behind_parent = true
	ctrl.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.offset_left = -pad.x
	p.offset_right = pad.x
	p.offset_top = -pad.y
	p.offset_bottom = pad.y
	return p


func _paper_button(btn: Button, color: Color, text_color: Color, seed_value: int, tilt: float) -> void:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_top = 9
	sb.content_margin_bottom = 10
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		btn.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		btn.add_theme_color_override(c, text_color)
	var p := _paper_behind(btn, color, seed_value, tilt, Vector2(0, 0), 3.0)
	p.fold = 0.08


func _paper_field(ctrl: Control, seed_value: int, tilt: float) -> void:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_top = 7
	sb.content_margin_bottom = 8
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	var styles := ["normal", "hover", "pressed", "focus", "read_only"]
	for st in styles:
		ctrl.add_theme_stylebox_override(st, sb)
	var ink := Color("#2B2622")
	for c in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		ctrl.add_theme_color_override(c, ink)
	ctrl.add_theme_color_override("font_placeholder_color", Color(ink, 0.45))
	var p := _paper_behind(ctrl, Color("#FFFBF1"), seed_value, tilt, Vector2(0, 0), 2.0)
	p.shadow = Vector2(1, 2)
	p.shadow_alpha = 0.35


## Telefon dikey tutulunca mantıksal genişlik 1280 yerine 720 olur (yazılar okunur kalır);
## karşılama alanı ve statlar üstte, altta kağıt sekmeler (Hayat · Durum · Defter) çıkar.
func _layout_screen() -> void:
	var win := get_window()
	var real := Vector2(win.size)
	if real.x <= 0 or real.y <= 0:
		return
	portrait_mode = real.x < real.y * 0.9
	var base := Vector2i(540, int(540.0 * real.y / real.x)) if portrait_mode else Vector2i(1280, 760)
	if win.content_scale_size != base:
		win.content_scale_size = base
	var root: BoxContainer = $Margin/Root
	root.vertical = portrait_mode
	if tab_bar == null:
		_build_tab_bar()
	tab_bar.visible = portrait_mode
	# Dar ekranda plan seçimleri alt alta: "Akşamlar: [..]" / "Hafta sonu: [..]"
	(get_node(MAIN + "WeekPanel/VBox/PlanRow") as GridContainer).columns = 2 if portrait_mode else 4
	for b in [leave_button, invest_button, achievements_button, torpil_button, save_button, menu_button]:
		b.add_theme_font_size_override("font_size", 14 if portrait_mode else 15)
	(get_node(MAIN + "TopBar") as HFlowContainer).add_theme_constant_override("h_separation", 6 if portrait_mode else 12)
	_apply_tab()


func _build_tab_bar() -> void:
	tab_bar = HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 10)
	$Margin/Root.add_child(tab_bar)
	var colors := [Color("#C9573B"), Color("#2E3B55"), Color("#5E7C5A")]
	for i in range(TABS.size()):
		var btn := Button.new()
		btn.text = TABS[i][1]
		btn.toggle_mode = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.y = 56
		btn.add_theme_font_size_override("font_size", 20)
		_paper_button(btn, colors[i], Color("#FBF6EA"), 90 + i, [-1.2, 0.8, -0.6][i])
		var id: String = TABS[i][0]
		btn.pressed.connect(func(): _set_tab(id))
		tab_bar.add_child(btn)
		tab_buttons[id] = btn


## Durum panelinde ev ve araba için kağıt kartlar (kendi mülkün ya da aile evi).
func _build_props_row() -> void:
	props_row = HBoxContainer.new()
	props_row.name = "PropsRow"
	props_row.add_theme_constant_override("separation", 14)
	var vbox := get_node(SIDE.trim_suffix("/"))
	vbox.add_child(props_row)
	vbox.move_child(props_row, money_label.get_index() + 1)
	for i in range(2):
		var kind: String = ["ev", "araba"][i]
		var card := MarginContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for side in ["left", "right", "top", "bottom"]:
			card.add_theme_constant_override("margin_" + side, 6)
		var paper := TornPaper.new()
		paper.paper_color = Color("#E9DCBF")
		paper.paper_seed = 70 + i
		paper.tilt_degrees = [-1.2, 1.0][i]
		paper.tear = 2.5
		paper.shadow = Vector2(3, 4)
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(paper)
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 0)
		card.add_child(col)
		var tex := TextureRect.new()
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.custom_minimum_size = Vector2(0, 150)
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color("#3A2F26"))
		col.add_child(tex)
		col.add_child(lbl)
		props_row.add_child(card)
		prop_cards[kind] = { "tex": tex, "label": lbl }


func _update_props() -> void:
	var s := GameState
	for kind in prop_cards.keys():
		var info: Dictionary = s.shown_asset(kind)
		var c: Dictionary = prop_cards[kind]
		var tier: int = info["tier"]
		c["tex"].texture = load(PROP_PATH % [kind, tier]) if tier > 0 else null
		c["tex"].custom_minimum_size.y = 150 if tier > 0 else 0
		var title := s.asset_name(kind, tier) if tier > 0 else s.asset_name(kind, 0)
		if tier > 0 and not info["own"]:
			title = ("Aile evi: " if kind == "ev" else "Ailenin arabası: ") + title.to_lower()
		elif tier > 0:
			title = ("Evim: " if kind == "ev" else "Arabam: ") + title.to_lower()
		c["label"].text = title


func _set_event_visible(v: bool) -> void:
	event_panel.visible = v
	if not v:
		map_open = false
		_log_squeezed = false
	_apply_tab()


func _set_tab(id: String) -> void:
	current_tab = id
	_apply_tab()


## Dikeyde sekmeye göre hangi blokların görüneceği; yatayda her şey görünür.
func _apply_tab() -> void:
	_apply_tab_inner()
	# Ana sütun dikey ekranda kaydırılabilir (uzun olay + mini oyun ekrana sığmayabilir);
	# yatay ekranda kaydırma kapalı, sığdırma _fit_event ile yapılır.
	var ms: ScrollContainer = $Margin/Root/MainScroll
	var col: Control = $Margin/Root/MainScroll/MainCol
	ms.visible = col.visible
	ms.size_flags_vertical = col.size_flags_vertical
	# Kaydırma kutusunun içinde sütun en az kutu kadar uzasın (defter alttaki boşluğu doldursun)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ms.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if portrait_mode else ScrollContainer.SCROLL_MODE_DISABLED


func _apply_tab_inner() -> void:
	var sidebar: Control = $Margin/Root/Sidebar
	var scroll: ScrollContainer = $Margin/Root/Sidebar/Scroll
	var main_col: Control = $Margin/Root/MainScroll/MainCol
	var side_extra: Array = [get_node(SIDE + "TitleLabel"), get_node(SIDE + "Sep2"), money_row, money_label,
		props_row, get_node(SIDE + "Sep3"), get_node(SIDE + "RelTitle"), rel_grid, get_node(SIDE + "Sep4"), zargonya_label]
	var log_nodes: Array = [get_node(MAIN + "LogPanel")]
	var compact_nodes: Array = [get_node(SIDE + "StageLabel"), get_node(SIDE + "Sep1"), get_node(SIDE + "StatsGrid")]
	if current_tab != "defter" or not portrait_mode:
		if _event_hidden_by_tab:
			event_panel.visible = true
			_event_hidden_by_tab = false
		week_panel.visible = true
	# Harita açıkken haftalık plan gizlenir; yoksa olay paneli ekrana sığmaz.
	var map_busy := map_open and event_panel.visible
	if not portrait_mode:
		sidebar.visible = true
		main_col.visible = true
		sidebar.custom_minimum_size = Vector2(376, 0)
		sidebar.size_flags_vertical = Control.SIZE_FILL
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		main_col.size_flags_vertical = Control.SIZE_FILL
		portrait.custom_minimum_size.y = 230.0
		for n in side_extra + log_nodes + compact_nodes:
			n.visible = true
		# Olay kağıdı masadayken haftalık plan kaldırılır; harita açıkken defter de (ekrana sığsın diye).
		week_panel.visible = not event_panel.visible
		log_nodes[0].visible = not map_busy and not _log_squeezed
		return
	for id in tab_buttons.keys():
		tab_buttons[id].set_pressed_no_signal(id == current_tab)
		tab_buttons[id].modulate = Color.WHITE if id == current_tab else Color(1, 1, 1, 0.72)
	sidebar.custom_minimum_size = Vector2.ZERO
	match current_tab:
		"hayat":
			sidebar.visible = true
			main_col.visible = true
			sidebar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			main_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
			scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			for n in side_extra + log_nodes:
				n.visible = false
			# Olay açıkken uzun seçenek listeleri sekmeleri ekran dışına itmesin.
			var busy := event_panel.visible
			for n in compact_nodes:
				n.visible = not busy
			week_panel.visible = not busy
			# Ekran yüksekliğine göre: plan paneli ve sekmeler her zaman sığsın
			var vh := float(get_window().content_scale_size.y)
			portrait.custom_minimum_size.y = clampf(vh * 0.2, 170.0, 240.0) if busy else clampf(vh - 760.0, 200.0, 440.0)
		"durum":
			sidebar.visible = true
			main_col.visible = false
			sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
			scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
			portrait.custom_minimum_size.y = clampf(float(get_window().content_scale_size.y) * 0.3, 240.0, 440.0)
			for n in side_extra + compact_nodes:
				n.visible = true
		"defter":
			sidebar.visible = false
			main_col.visible = true
			main_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
			for n in log_nodes:
				n.visible = true
			if event_panel.visible:
				_event_hidden_by_tab = true
				event_panel.visible = false
			week_panel.visible = false


## Dikey ekranda (telefon) karakter kartı menünün üstüne geçer; menü ekrana sığacak kadar ölçeklenir.
func _layout_menu() -> void:
	var area := menu_overlay.size
	var portrait_screen := area.x < area.y * 0.9
	menu_row.vertical = portrait_screen
	card_portrait.custom_minimum_size.y = 150.0 if portrait_screen else 230.0
	await get_tree().process_frame
	var need := menu_row.get_combined_minimum_size()
	if need.x <= 0 or need.y <= 0:
		return
	var fit := minf(area.x * 0.9 / need.x, area.y * 0.9 / need.y)
	if not portrait_screen:
		fit = minf(fit, 1.0)
	menu_row.pivot_offset = menu_row.size / 2.0
	menu_row.scale = Vector2(fit, fit)


func _update_char_card() -> void:
	var gender: String = GENDERS[gender_option.selected]
	var id := _selected_character()
	if id == "":
		var roster: Array = GameState.ROSTER[gender]
		card_portrait.texture = load(PORTRAIT_PATH % [roster[0], "yetiskin"])
		card_portrait.modulate = Color(0.24, 0.21, 0.19, 0.9)
		card_name.text = "Rastgele"
		card_trait.text = "Kim olacağını kader seçsin"
		card_greeting.text = "Kâğıdı kim katlarsa hayat ona benzer. Hazır mısın?"
		return
	var parts: PackedStringArray = String(CHARACTER_NAMES.get(id, id)).split(" · ")
	card_portrait.texture = load(PORTRAIT_PATH % [id, "yetiskin"])
	card_portrait.modulate = Color.WHITE
	card_name.text = parts[0]
	card_trait.text = parts[1] if parts.size() > 1 else ""
	card_greeting.text = "Merhaba, ben %s. Bu hayatı birlikte katlayalım mı?" % parts[0]


func _update_difficulty_info() -> void:
	var d: Dictionary = GameState.DIFFICULTIES[DIFF_KEYS[difficulty_option.selected]]
	var check := int(d["check"])
	difficulty_info.text = "Enflasyon x%.1f · Zar şansı %s · Başlangıç parası %d ZL · Aile serveti %d · Giderler x%.2f" % [
		float(d["inflation"]), ("%+d" % check) if check != 0 else "normal", int(d["money"]), int(d["finans"]), float(d["expense"])
	]


func _sync_selectors() -> void:
	var plan: Array = GameState.weekly_plan
	evening_option.select(maxi(0, focus_keys.find(plan[0] if plan.size() > 0 else "ders")))
	weekend_option.select(maxi(0, focus_keys.find(plan[1] if plan.size() > 1 else "dinlen")))
	gender_option.select(maxi(0, GENDERS.find(GameState.gender)))
	_fill_character_option()
	difficulty_option.select(maxi(0, DIFF_KEYS.find(GameState.difficulty)))
	_update_plan_hint()


func _on_plan_changed(_index: int) -> void:
	GameState.weekly_plan = [focus_keys[evening_option.selected], focus_keys[weekend_option.selected]]
	_update_plan_hint()


func _update_plan_hint() -> void:
	var parts: Array = []
	for pair in [["Akşamlar", evening_option.selected], ["Hafta sonu", weekend_option.selected]]:
		var focus: Dictionary = EventEngine.FOCUS_OPTIONS[focus_keys[pair[1]]]
		var fx: Array = []
		for k in ["gain", "gain2"]:
			if focus[k] != "":
				fx.append(STAT_NAMES.get(focus[k], focus[k]) + " ↑")
		if focus["cost"] != "":
			fx.append(STAT_NAMES.get(focus["cost"], focus["cost"]) + " ↓")
		if focus_keys[pair[1]] == "is":
			fx.append("Para ↑")
		if GameState.get_age() < int(focus.get("min_age", 0)):
			fx = ["%d yaşından önce ders sayılır" % int(focus["min_age"])]
		parts.append("%s: %s" % [pair[0], ", ".join(fx) if not fx.is_empty() else "-"])
	var warn := {"saglik": "Dinlen/spor", "ruh": "Dinlen ya da sevdiklerinle vakit", "sosyallik": "Arkadaşlarla vakit", "zeka": "Ders/okuma"}
	for k in warn.keys():
		if GameState.get_value(k) < 20:
			parts.append("[!] %s dipte: %s iyi gelir" % [STAT_NAMES.get(k, k), warn[k]])
			break
	if EventEngine.is_school() and GameState.ders_hafta > 0:
		parts.append("Bu dönem ders: %%%d · tahmini karne ~%d" % [int(round(EventEngine.study_ratio() * 100)), EventEngine.karne_estimate()])
	plan_hint.text = "   ·   ".join(parts)


func _set_controls_enabled(on: bool) -> void:
	var playable := on and not GameState.game_over
	advance_button.disabled = not playable
	skip_button.disabled = not playable
	leave_button.disabled = not playable
	invest_button.disabled = not playable
	torpil_button.disabled = not playable or not GameState.can_request_torpil()
	save_button.disabled = not playable
	evening_option.disabled = not playable
	weekend_option.disabled = not playable
	week_panel.modulate.a = 1.0 if playable else 0.55


# --- Zaman akışı -------------------------------------------------------------

func _advance_one_week() -> Array:
	GameState.advance_week()
	var triggered: Array = EventEngine.check_events()
	for note in EventEngine.plan_rel_notes:
		_log("[color=#8E3B3B]♥[/color] " + note)
	_drain_messages()
	_goal_notes.append_array(Goals.update(GameState.current_week % GameState.WEEKS_PER_YEAR == 0))
	return triggered


func _on_advance_pressed() -> void:
	if GameState.game_over:
		return
	Sfx.play("hafta")
	_reset_baseline()
	var before := _week_snapshot()
	_fx_hold = true
	event_queue.append_array(_advance_one_week())
	_after_weeks(before)
	_process_next_event()


## Bir olay çıkana kadar (en fazla 1 yıl) haftaları hızlıca geçirir.
func _on_skip_pressed() -> void:
	if GameState.game_over:
		return
	Sfx.play("hafta")
	_reset_baseline()
	var before := _week_snapshot()
	_fx_hold = true
	for i in range(GameState.WEEKS_PER_YEAR):
		var triggered := _advance_one_week()
		if not triggered.is_empty():
			event_queue.append_array(triggered)
			break
		if Chronicle.check_ending() != "":
			break
	_after_weeks(before)
	_process_next_event()


func _week_snapshot() -> Dictionary:
	return { "week": GameState.current_week, "age": GameState.get_age() }


## Haftalar geçtikten sonra: takvim yaprakları kopar, doğum günü kutlanır, stat etiketleri uçar,
## hedef gelişmeleri gösterilir.
func _after_weeks(before: Dictionary) -> void:
	_fx_hold = false
	var weeks := GameState.current_week - int(before["week"])
	var at := _fx_point(portrait.get_global_rect().position + Vector2(portrait.size.x - 84, 10)) if portrait.is_visible_in_tree() else Vector2(size.x - 120, 60)
	var flips := mini(weeks, 7)
	for i in range(flips):
		var wk := int(before["week"]) + weeks - flips + i + 1
		fx.page_flip(at, "%d. hafta" % (wk % GameState.WEEKS_PER_YEAR + 1), i * 0.09)
	if GameState.get_age() > int(before["age"]):
		var c := _fx_point(portrait.get_global_rect().get_center()) if portrait.is_visible_in_tree() else Vector2(size.x / 2.0, 140)
		fx.confetti(c, 46)
		fx.chip(c, "%d yaşına girdin!" % GameState.get_age(), BURGUNDY, true)
	_update_ui()
	_show_goal_notes()


func _process_next_event() -> void:
	if event_queue.is_empty():
		if event_panel.visible and fx:
			var log_panel: Control = get_node(MAIN + "LogPanel")
			var target := _fx_point(log_panel.get_global_rect().position + Vector2(120, 20)) if log_panel.is_visible_in_tree() \
				else Vector2(size.x / 2.0, size.y - 60)
			fx.fold_away(Rect2(_fx_point(event_panel.global_position), event_panel.size), target)
		_set_event_visible(false)
		if return_to_menu:
			return_to_menu = false
			_open_menu(FileAccess.file_exists(GameState.SAVE_PATH))
		if Chronicle.check_ending() != "":
			_show_ending()
			return
		_set_controls_enabled(true)
		_update_ui()
		GameState.save_game()
		return
	var next: Dictionary = event_queue.pop_front()
	if next.has("day") and next["day"].get("ended", false):
		_process_next_event()
		return
	_set_controls_enabled(false)
	_show_event(next)


# --- Olay paneli -------------------------------------------------------------

func _show_event(ev: Dictionary) -> void:
	EventEngine.focus(ev)
	ev = EventEngine.playable(ev)
	_quiz_reset()
	_count_reset()
	ballot = {}
	haggle = {}
	if not is_same(haggle_burn["ev"], ev):
		haggle_burn = { "ev": null, "idx": [] }
	if portrait_mode and current_tab != "hayat":
		_set_tab("hayat")
	_set_event_visible(true)
	event_title_label.text = EventEngine.format_text(ev.get("title", ""))
	title_paper.paper_color = TERRA if ev.has("day") else EVENT_COLORS.get(String(ev.get("type", "")), BURGUNDY)
	var desc := EventEngine.format_text(ev.get("description", ""))
	if ev.get("id", "") == "yatirim_menusu":
		desc += "\n\nPortföyün: %s\nNakit: %d ZL" % [Economy.portfolio_text(), GameState.money]
	if ev.has("day"):
		var day: Dictionary = ev["day"]
		event_title_label.text += "   " + "●".repeat(int(day["energy"])) + "○".repeat(int(day["max"]) - int(day["energy"]))
		desc = "Kritik gün · enerji %d/%d\n%s" % [int(day["energy"]), int(day["max"]), desc]
	event_desc_label.text = desc
	_event_pop()
	if ev.get("id", "") == "kumbara_doldu" and fx and _fx_live:
		get_tree().create_timer(0.3).timeout.connect(func():
			if is_instance_valid(event_title_label):
				var c := _fx_point(event_title_label.get_global_rect().get_center())
				fx.stamp(c, "KUMBARA DOLDU!", OCHRE, 1.0)
				fx.confetti(c, 40))
	if ev.get("id", "") == "karne" and fx and _fx_live:
		var band := String(ev.get("band", ""))
		if band == "takdir" or band == "tesekkur":
			get_tree().create_timer(0.35).timeout.connect(func():
				if is_instance_valid(event_title_label):
					fx.stamp(_fx_point(event_title_label.get_global_rect().get_center()),
						"TAKDİR BELGESİ" if band == "takdir" else "TEŞEKKÜR BELGESİ",
						OCHRE if band == "takdir" else Color("#3F7A3A"), 1.1))

	var voices: Array = Chronicle.get_inner_voices(ev)
	voice_label.visible = not voices.is_empty()
	voice_label.text = "\n".join(voices.map(func(v): return EventEngine.format_text(String(v))))

	_clear_choices()
	map_view = null
	var had_map := map_open
	map_open = false
	if CityMap.applies(ev):
		_map_setup(ev)
	else:
		_add_choice_buttons(ev, range((ev.get("choices", []) as Array).size()))
		if had_map:
			_apply_tab()
	_animate_unfold()


## Verilen indekslerdeki seçenekleri düğme olarak ekler (kilitli/gizli kuralları dahil).
func _add_choice_buttons(ev: Dictionary, indices: Array, shown: int = 0, tag: String = "") -> int:
	var choices: Array = ev.get("choices", [])
	for i in indices:
		var choice: Dictionary = choices[i]
		if choice.get("hide_locked", false) and not EventEngine.is_choice_available(choice):
			continue
		var chips: Array = []
		var open := EventEngine.is_choice_available(choice)
		if not open:
			chips.append(["Kilitli", Color("#8C857A")])
		var energy := EventEngine.energy_cost(choice)
		if energy > 0:
			chips.append(["Enerji %d" % energy, TERRA if open else Color("#A9A398")])
		var cost := EventEngine.get_cost(choice)
		if cost > 0:
			chips.append(["%d ZL" % cost, NAVY if open else Color("#A9A398")])
		var chance := EventEngine.get_check_chance(choice)
		if chance >= 0:
			var stat_key: String = choice["check"].get("stat", "")
			var stat_label: String = STAT_NAMES.get(stat_key, Chronicle.STAT_VOICE_NAMES.get(stat_key, stat_key.capitalize()))
			if stat_key.begins_with("rel:"):
				stat_label = "%s ile bağ" % GameState.get_rel_name(GameState.resolve_rel(stat_key.substr(4)))
			var chance_color: Color = SAGE if chance >= 65 else (OCHRE if chance >= 40 else BURGUNDY)
			chips.append(["%s %%%d" % [stat_label, chance], chance_color if open else Color("#A9A398")])
		var btn := _choice_button(EventEngine.choice_text(choice) if choice.has("text") else "Devam et", shown)
		_add_chips(btn, chips)
		shown += 1
		btn.disabled = not open
		btn.pressed.connect(_on_choice_selected.bind(ev, i))
		if tag != "":
			btn.set_meta(tag, true)
		choices_container.add_child(btn)
	return shown


# --- Kağıt şehir haritası --------------------------------------------------

## Kritik günde "yer"i olan seçenekler haritaya dizilir; bir yere dokununca o yerin seçenekleri açılır.
func _map_setup(ev: Dictionary) -> void:
	var groups := CityMap.group(ev)
	var choices: Array = ev["choices"]
	var day: Dictionary = ev["day"]
	map_view = CityMapView.new()
	map_view.max_height = 360.0 if portrait_mode else 300.0
	map_open = true
	_apply_tab()
	map_view.current = String(day.get("yer", CityMap.HOME))
	var first_open := ""
	for place in groups.keys():
		if place == "":
			continue
		var open := false
		for i in groups[place]:
			open = open or EventEngine.is_choice_available(choices[i])
		map_view.states[place] = "open" if open else "locked"
		map_view.extra[place] = CityMap.travel_energy(map_view.current, place, EventEngine.has_car())
		if open and first_open == "":
			first_open = place
	map_view.picked.connect(_map_pick.bind(ev))
	choices_container.add_child(map_view)
	var hint := Label.new()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.45, 0.36, 0.24))
	hint.set_meta("map_hint", true)
	choices_container.add_child(hint)
	var start: String = map_view.current if map_view.states.get(map_view.current, "") == "open" else first_open
	_map_pick(start, ev)


func _map_pick(place: String, ev: Dictionary) -> void:
	if map_view == null or not is_instance_valid(map_view):
		return
	map_view.selected = place
	var groups := CityMap.group(ev)
	for c in choices_container.get_children():
		if c.has_meta("map_btn"):
			choices_container.remove_child(c)
			c.queue_free()
		elif c.has_meta("map_hint"):
			var extra := int(map_view.extra.get(place, 0))
			var here: bool = place == map_view.current
			var line := "Haritadan gideceğin yeri seç."
			if place != "":
				line = "%s — %s" % [CityMap.place_name(place), "zaten buradasın." if here else ("uzak: yol 1 enerji yer." if extra > 0 else "yakın, yürüyerek gidilir.")]
				if not here and extra == 0 and EventEngine.has_car() and CityMap.is_far(map_view.current, place):
					line = "%s — uzak ama araban var, yol enerji yemez." % CityMap.place_name(place)
			(c as Label).text = line
	var shown := 0
	if place != "":
		shown = _add_choice_buttons(ev, groups.get(place, []), shown, "map_btn")
	_add_choice_buttons(ev, groups.get("", []), shown, "map_btn")


func _choice_button(text: String, index: int) -> Button:
	var btn := Button.new()
	var numbered := index < 9
	btn.text = text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 17)
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = 54 if numbered else 16
	sb.content_margin_right = 16
	sb.content_margin_top = 9
	sb.content_margin_bottom = 10
	for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		btn.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		btn.add_theme_color_override(c, INK)
	btn.add_theme_color_override("font_hover_color", Color("#6E2A22"))
	btn.add_theme_color_override("font_disabled_color", Color("#8C857A"))
	var slot := choices_container.get_child_count()
	var p := _paper_behind(btn, STRIP, 200 + slot * 7 + index, [-0.22, 0.18, -0.12, 0.26][(slot + index) % 4], Vector2(0, 0), 2.5)
	p.shadow = Vector2(2, 3)
	p.shadow_alpha = 0.24
	p.hover_color = Color("#FFF8E4")
	if numbered:
		p.band = 42.0
		p.band_color = BAND_COLORS[index % BAND_COLORS.size()]
		p.band_text = str(index + 1)
	return btn


func _clear_choices() -> void:
	_log_squeezed = false
	event_desc_label.fit_content = true
	event_desc_label.scroll_active = false
	event_desc_label.custom_minimum_size.y = 0
	_queue_fit()
	for child in choices_container.get_children():
		child.queue_free()


func _queue_fit() -> void:
	if _fit_pending:
		return
	_fit_pending = true
	_fit_event.call_deferred()


## Olay kağıdı ekrana sığmıyorsa önce defteri kaldırır, yetmezse uzun metni kaydırılır yapar.
func _fit_event() -> void:
	await get_tree().process_frame
	_fit_pending = false
	if not event_panel.visible:
		return
	# Yalnızca olayın durduğu sütunun taşmasına bak: kenar çubuğu kendi içinde kayar.
	var margin := $Margin as MarginContainer
	var avail := size.y - margin.get_theme_constant("margin_top") - margin.get_theme_constant("margin_bottom")
	var col: Control = $Margin/Root/MainScroll/MainCol
	var overflow: float = (col.get_combined_minimum_size().y - avail) if not portrait_mode else (margin.get_combined_minimum_size().y - size.y)
	if overflow <= 0.0 or portrait_mode:
		return # dikey ekranda ana sütun zaten kayar
	var log_panel: Control = get_node(MAIN + "LogPanel")
	if not portrait_mode and log_panel.visible:
		_log_squeezed = true
		log_panel.visible = false
		_queue_fit()
		return
	if event_desc_label.fit_content:
		var h := event_desc_label.size.y
		event_desc_label.fit_content = false
		event_desc_label.scroll_active = true
		event_desc_label.custom_minimum_size.y = maxf(110.0, h - overflow - 4.0)


## Panel kağıt gibi yukarıdan aşağı açılır.
## Olay kağıdı origami gibi açılır: önce yana, sonra aşağı doğru; seçenekler tek tek belirir.
func _animate_unfold() -> void:
	event_panel.pivot_offset = event_panel.size / 2.0
	event_panel.scale = Vector2(0.25, 0.06)
	event_panel.rotation = deg_to_rad(-2.5)
	event_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(event_panel, "modulate:a", 1.0, 0.1)
	tw.parallel().tween_property(event_panel, "scale", Vector2(1.0, 0.06), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(event_panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(event_panel, "rotation", 0.0, 0.26)
	_stagger_choices(0.3)


## Seçenek şeritleri yukarıdan sırayla, hafif yaylanarak belirir.
## Görünür statların toplamı (sonuç büyüklüğünü ölçmek için).
func _stat_total() -> int:
	var t := 0
	for k in ["zeka", "sosyallik", "saglik", "ruh"]:
		t += GameState.get_value(k)
	return t


## Olay kartı kâğıt gibi açılır: hafif eğik ve küçük başlar, yaylanarak yerine oturur.
func _event_pop() -> void:
	if not _fx_live or not event_panel.is_visible_in_tree():
		return
	Sfx.play("kagit")
	event_panel.pivot_offset = event_panel.size / 2.0
	event_panel.scale = Vector2(0.94, 0.9)
	event_panel.rotation = deg_to_rad(-1.6)
	var tw := event_panel.create_tween().set_parallel()
	tw.tween_property(event_panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(event_panel, "rotation", 0.0, 0.38).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Büyük iyi sonuç: konfeti ve zıplama. Büyük kötü sonuç: kart sarsılır, kırmızı mühür.
func _outcome_juice(stat_delta: int, money_delta: int) -> void:
	if not _fx_live or not fx or not event_panel.is_visible_in_tree():
		return
	var c := _fx_point(event_panel.get_global_rect().get_center())
	var big_money := GameState.scaled(400)
	if money_delta >= big_money:
		Sfx.play("para")
	if stat_delta >= 7 or money_delta >= big_money:
		fx.confetti(c + Vector2(0, -40), 34)
		event_panel.pivot_offset = event_panel.size / 2.0
		var tw := event_panel.create_tween()
		tw.tween_property(event_panel, "scale", Vector2(1.025, 1.025), 0.09)
		tw.tween_property(event_panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif stat_delta <= -7 or money_delta <= -big_money:
		_shake(event_panel, 9.0)
		Sfx.play("olmadi", -4.0)
		fx.stamp(c + Vector2(0, -30), "AH BE…", BURGUNDY, 0.5)


func _shake(node: Control, strength: float) -> void:
	var tw := node.create_tween()
	var base_rot := node.rotation
	node.pivot_offset = node.size / 2.0
	for i in range(6):
		var k := strength * (1.0 - i / 6.0)
		tw.tween_property(node, "rotation", base_rot + deg_to_rad(k * 0.25 * (1 if i % 2 == 0 else -1)), 0.04)
	tw.tween_property(node, "rotation", base_rot, 0.06)


func _stagger_choices(delay := 0.0) -> void:
	var i := 0
	for c in choices_container.get_children():
		if not (c is Button) or c.is_queued_for_deletion():
			continue
		var b: Control = c
		b.modulate.a = 0.0
		b.pivot_offset = Vector2(0, b.size.y / 2.0)
		b.scale = Vector2(0.92, 0.6)
		var tw := b.create_tween()
		tw.tween_interval(delay + i * 0.06)
		tw.tween_property(b, "modulate:a", 1.0, 0.12)
		tw.parallel().tween_property(b, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1


func _on_choice_selected(ev: Dictionary, choice_index: int) -> void:
	if ev.get("no_log", false) and choice_index == ev["choices"].size() - 1:
		_process_next_event()
		return
	var choice: Dictionary = ev["choices"][choice_index]
	if choice.has("exam") and not quiz.get("done", false):
		_quiz_intro(ev, choice_index)
		return
	quiz = {}
	if choice.get("count", false) and not count.get("done", false):
		_count_intro(ev, choice_index)
		return
	count = {}
	if String(choice.get("vote", "")) in ["iktidar", "muhalefet"] and not ballot.get("done", false):
		_ballot_intro(ev, choice_index)
		return
	ballot = {}
	if choice.get("ucak", false) and not plane.get("done", false):
		_plane_intro(ev, choice_index)
		return
	if (choice.has("cesaret") or choice.has("kader")) and not mini.get("done", false):
		_mini_start(ev, choice_index)
		return
	if choice.has("bulmaca") and not puzzle.get("done", false):
		_puzzle_start(ev, choice_index, String(choice["bulmaca"].get("zorluk", "orta")), "olay")
		return
	# Zeka zarı: zar atmak yerine kafa yorup bulmaca çözmek de mümkün.
	if choice.has("check") and String(choice["check"].get("stat", "")) == "zeka" and not puzzle.get("done", false) \
			and not puzzle.get("zar", false) and FoldPuzzle.level_count("kolay") > 0:
		_puzzle_offer(ev, choice_index)
		return
	if not haggle.get("done", false) and not ev.has("day") and not (is_same(haggle_burn.get("ev"), ev) and choice_index in haggle_burn["idx"]) \
			and Haggle.applies(choice, int(choice.get("cost", 0))):
		_haggle_intro(ev, choice_index)
		return
	haggle = {}
	_reset_baseline()
	var choice_text: String = EventEngine.choice_text(choice)
	var title: String = EventEngine.format_text(ev.get("title", ""))
	_fx_hold = true
	EventEngine.mini_handled = mini.get("done", false)
	var stat_before := _stat_total()
	var money_before := GameState.money
	var result := EventEngine.apply_choice(ev, choice_index)
	var plane_result: Dictionary = plane.get("outcome", {}) if plane.get("done", false) else {}
	if not plane_result.is_empty():
		result = (result + " " + EventEngine.apply_extra(plane_result)).strip_edges()
	plane = {}
	var mini_result: Dictionary = mini.get("outcome", {}) if mini.get("done", false) else {}
	if not mini_result.is_empty():
		result = (result + " " + EventEngine.apply_extra(mini_result)).strip_edges()
	mini = {}
	var puzzle_result: Dictionary = puzzle.get("outcome", {}) if puzzle.get("done", false) else {}
	if not puzzle_result.is_empty():
		result = (result + " " + EventEngine.apply_extra(puzzle_result)).strip_edges()
	puzzle = {}
	if not ev.get("no_log", false):
		_log("[b]Yaş %d — %s[/b] → %s %s" % [GameState.get_age(), title, choice_text, result])
	_drain_messages()
	_goal_notes.append_array(Goals.update(false))
	Achievements.check()

	_clear_choices()
	voice_label.visible = false
	var lc: Dictionary = EventEngine.last_check
	if not lc.is_empty() and fx:
		var flow := _flow
		var stat: String = STAT_NAMES.get(lc["stat"], GameState.STAT_LABELS.get(lc["stat"], String(lc["stat"]).capitalize()))
		if String(lc["stat"]).begins_with("rel:"):
			stat = "%s ile bağ" % GameState.get_rel_name(GameState.resolve_rel(String(lc["stat"]).substr(4)))
		event_desc_label.text = "» " + choice_text + "\n\nZar atılıyor…"
		fx.dice(_fx_point(event_panel.get_global_rect().get_center()), "Zar: %s · şansın %%%d" % [stat, int(lc["chance"])],
			int(lc["chance"]), int(lc["roll"]), bool(lc["success"]))
		await fx.dice_done
		if flow != _flow:
			return
	_fx_hold = false
	_update_ui()
	_show_goal_notes()
	_outcome_juice(_stat_total() - stat_before, GameState.money - money_before)
	event_desc_label.text = "» " + choice_text + "\n\n" + (result if result != "" else "Hayat devam ediyor.")
	var idx := 0
	if ev.get("id", "") == "yatirim_menusu" and choice_index < ev["choices"].size() - 1:
		var back := _choice_button("Masaya dön", idx)
		idx += 1
		back.pressed.connect(func():
			event_queue.push_front(ev)
			_process_next_event())
		choices_container.add_child(back)
	var cont := _choice_button("Devam", idx)
	cont.pressed.connect(_process_next_event)
	choices_container.add_child(cont)
	_stagger_choices()


# --- Sınav bulmacası -------------------------------------------------------

func _quiz_reset() -> void:
	var tw = quiz.get("tween")
	if tw is Tween and tw.is_valid():
		tw.kill()
	quiz = {}


func _quiz_intro(ev: Dictionary, choice_index: int) -> void:
	var exam := String(ev["choices"][choice_index]["exam"])
	var secs := ExamQuiz.seconds_per_question(GameState)
	quiz = { "ev": ev, "choice": choice_index, "exam": exam, "seconds": secs, "i": 0, "correct": 0,
		"questions": ExamQuiz.make_set(exam, quiz_rng) }
	_clear_choices()
	voice_label.visible = false
	event_desc_label.text = ("%s — kağıtlar dağıtıldı.\n\n%d soru var, her biri için %d saniyen olacak. " +
		"Doğru sayın puanına eklenir (hepsi doğruysa +%d, hiçbiri doğru değilse %d). Zeka ve sabah kararların süreyi değiştirir.") % [
		ExamQuiz.EXAM_NAMES.get(exam, exam), ExamQuiz.QUESTIONS, int(secs), ExamQuiz.bonus(ExamQuiz.QUESTIONS), ExamQuiz.bonus(0)]
	var start := _choice_button("Kalemi al, başla", 0)
	start.pressed.connect(_quiz_next)
	choices_container.add_child(start)
	var skip := _choice_button("Bulmacasız geç (puana etkisi yok)", 1)
	skip.pressed.connect(_quiz_finish.bind(true))
	choices_container.add_child(skip)


func _quiz_next() -> void:
	var i: int = quiz["i"]
	if i >= quiz["questions"].size():
		_quiz_finish(false)
		return
	var q: Dictionary = quiz["questions"][i]
	_clear_choices()
	event_desc_label.text = "Soru %d / %d   ·   Doğru: %d\n\n%s" % [i + 1, quiz["questions"].size(), quiz["correct"], q["text"]]
	# Her soruda yeni çubuk: eskisi _clear_choices ile silinmek üzere sıraya girdi.
	quiz_bar = PaperBar.new()
	quiz_bar.color = TERRA
	quiz_bar.custom_minimum_size = Vector2(0, 12)
	quiz_bar.size_flags_vertical = Control.SIZE_FILL
	quiz_bar.max_value = quiz["seconds"]
	quiz_bar.value = quiz["seconds"]
	choices_container.add_child(quiz_bar)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	choices_container.add_child(grid)
	for k in range(q["options"].size()):
		var btn := _choice_button(String(q["options"][k]), 9)
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 20)
		btn.pressed.connect(_quiz_answer.bind(i, k))
		grid.add_child(btn)
	var tw := create_tween()
	tw.tween_property(quiz_bar, "value", 0.0, quiz["seconds"])
	tw.finished.connect(_quiz_answer.bind(i, -1))
	quiz["tween"] = tw


func _quiz_answer(i: int, k: int) -> void:
	if quiz.is_empty() or quiz["i"] != i:
		return
	var tw: Tween = quiz.get("tween")
	if tw and tw.is_valid():
		tw.kill()
	var q: Dictionary = quiz["questions"][i]
	var ok := k == int(q["answer"])
	if ok:
		quiz["correct"] += 1
	quiz["i"] = i + 1
	var right := String(q["options"][q["answer"]])
	var verdict := "Doğru!" if ok else "%s Doğrusu: %s" % ["Süre doldu." if k < 0 else "Yanlış.", right]
	event_desc_label.text += "\n\n" + verdict
	for b in choices_container.get_children():
		if b is GridContainer:
			for btn in b.get_children():
				btn.disabled = true
	get_tree().create_timer(0.8 if ok else 1.4).timeout.connect(func():
		if not quiz.is_empty() and quiz["i"] == i + 1:
			_quiz_next())


func _quiz_finish(skipped: bool) -> void:
	var ev: Dictionary = quiz["ev"]
	var idx: int = quiz["choice"]
	var b := 0 if skipped else ExamQuiz.bonus(int(quiz["correct"]), quiz["questions"].size())
	EventEngine.exam_bonus = b
	if not skipped:
		_log("Sınav bulmacası: %d / %d doğru (puana %+d)" % [quiz["correct"], quiz["questions"].size(), b])
	quiz["done"] = true
	_on_choice_selected(ev, idx)


# --- Oy kabini -------------------------------------------------------------

func _ballot_intro(ev: Dictionary, choice_index: int) -> void:
	var view := VoteBallotView.new()
	view.order = VoteBallot.shuffled_order(quiz_rng)
	ballot = { "ev": ev, "choice": choice_index, "view": view, "renewed": false }
	view.stamped.connect(_ballot_stamp)
	_clear_choices()
	voice_label.visible = false
	var intent: String = "İktidar Partisi" if ev["choices"][choice_index]["vote"] == "iktidar" else "Ana Muhalefet Partisi"
	event_desc_label.text = ("Kabine girdin, perdeyi çektin. Elinde mühür, önünde pusula. Partilerin yeri her seçimde değişiyor.\n" +
		"Niyetin: %s. Mührü kutunun ortasına bas; çizgiye taşan mühür oyu geçersiz kılar.") % intent
	choices_container.add_child(view)


func _ballot_stamp(p: Vector2) -> void:
	var view: VoteBallotView = ballot["view"]
	var t := VoteBallot.tremor(GameState)
	var at := p + Vector2.from_angle(quiz_rng.randf() * TAU) * quiz_rng.randf_range(0.0, t)
	view.put_stamp(at)
	var res := VoteBallot.resolve(view.order, VoteBallot.cell_rects(view.paper_rect()), at)
	ballot["res"] = res
	var line := ("Mühür %s kutusunun içinde." % res["name"]) if res["valid"] else (String(res["why"]) + "! Bu pusula geçersiz sayılır.")
	if t >= 8.0:
		line = "Elin titredi. " + line
	event_desc_label.text = event_desc_label.text.get_slice("\n\n", 0) + "\n\n" + line
	for c in choices_container.get_children():
		if c is Button:
			c.queue_free()
	var cast := _choice_button("Pusulayı katla, zarfa koy, sandığa at", 0)
	cast.pressed.connect(_ballot_finish)
	choices_container.add_child(cast)
	if not ballot["renewed"]:
		var renew := _choice_button("Pusulayı boz, görevliden yenisini iste", 1)
		renew.pressed.connect(func():
			ballot["renewed"] = true
			ballot.erase("res")
			view.clear_stamp()
			event_desc_label.text = event_desc_label.text.get_slice("\n\n", 0) + "\n\nGörevli homurdanarak yeni pusula verdi; bir daha vermez."
			for c in choices_container.get_children():
				if c is Button:
					c.queue_free())
		choices_container.add_child(renew)


func _ballot_finish() -> void:
	var ev: Dictionary = ballot["ev"]
	var idx: int = ballot["choice"]
	var ev2 := ev.duplicate()
	var choices: Array = (ev["choices"] as Array).duplicate()
	choices[idx] = VoteBallot.to_choice(choices[idx], ballot["res"])
	ev2["choices"] = choices
	ballot = { "done": true }
	_on_choice_selected(ev2, idx)


# --- Sandık sayımı ---------------------------------------------------------

func _count_reset() -> void:
	var tw = count.get("tween")
	if tw is Tween and tw.is_valid():
		tw.kill()
	count = {}


func _count_intro(ev: Dictionary, choice_index: int) -> void:
	count = { "ev": ev, "choice": choice_index, "i": 0, "answers": [], "cheat": "", "bribed": false, "notes": [],
		"ballots": ElectionCount.make_ballots(quiz_rng, GameState.get_value("siyasi_iklim")) }
	_clear_choices()
	voice_label.visible = false
	event_desc_label.text = ("Sandık kurulu masası. Mühürlü torba açıldı, iki parti gözlemcisi başında bekliyor.\n\n" +
		"%d pusulayı tek tek İktidar, Muhalefet ya da Geçersiz diye ayıracaksın; her biri için %d saniyen var. " +
		"İki kutuda mühür, çizgiye taşan mühür, boş ya da üstüne yazı yazılmış pusula geçersizdir. Doğru sayım itibar kazandırır.") % [
		ElectionCount.BALLOTS, int(ElectionCount.SECONDS)]
	var start := _choice_button("Torbayı aç, saymaya başla", 0)
	start.pressed.connect(_count_next)
	choices_container.add_child(start)
	var skip := _choice_button("Sayımı başkana bırak, tutanağı imzala", 1)
	skip.pressed.connect(func():
		count["done"] = true
		_on_choice_selected(ev, choice_index))
	choices_container.add_child(skip)


func _count_next() -> void:
	var i: int = count["i"]
	var ballots: Array = count["ballots"]
	if i == ElectionCount.BRIBE_AT and not count["bribed"]:
		_count_bribe()
		return
	if i >= ballots.size():
		_count_finish()
		return
	_clear_choices()
	event_desc_label.text = "Pusula %d / %d" % [i + 1, ballots.size()]
	var view := BallotView.new()
	view.ballot = ballots[i]
	choices_container.add_child(view)
	var bar := PaperBar.new()
	bar.color = TERRA
	bar.custom_minimum_size = Vector2(0, 12)
	bar.size_flags_vertical = Control.SIZE_FILL
	bar.max_value = ElectionCount.SECONDS
	bar.value = ElectionCount.SECONDS
	choices_container.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	choices_container.add_child(row)
	for m in ElectionCount.MARKS:
		var btn := _choice_button(ElectionCount.MARK_NAMES[m], 9)
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_count_answer.bind(i, m))
		row.add_child(btn)
	var tw := create_tween()
	tw.tween_property(bar, "value", 0.0, ElectionCount.SECONDS)
	tw.finished.connect(_count_answer.bind(i, ""))
	count["tween"] = tw


func _count_answer(i: int, mark: String) -> void:
	if count.is_empty() or count["i"] != i:
		return
	var tw = count.get("tween")
	if tw is Tween and tw.is_valid():
		tw.kill()
	var b: Dictionary = count["ballots"][i]
	count["answers"].append(mark)
	count["i"] = i + 1
	var ok := mark == String(b["mark"])
	var right := String(ElectionCount.MARK_NAMES[b["mark"]])
	if b.has("hint"):
		right += " (%s)" % b["hint"]
	event_desc_label.text += "\n" + ("Doğru: " + right if ok else ("Süre doldu. " if mark == "" else "Yanlış. ") + "Doğrusu: " + right)
	for c in choices_container.get_children():
		if c is HBoxContainer:
			for btn in c.get_children():
				btn.disabled = true
	get_tree().create_timer(0.7 if ok else 1.3).timeout.connect(func():
		if not count.is_empty() and count["i"] == i + 1:
			_count_next())


func _count_bribe() -> void:
	count["bribed"] = true
	var side := ElectionCount.briber_side(count["ballots"].slice(0, count["i"]))
	var amount := GameState.scaled(1500)
	_clear_choices()
	event_desc_label.text = ("Başkan çay almaya çıktı. %s gözlemcisi masanın altından bir zarf uzatıyor:\n" +
		"\"Geride kaldık. Şu geçersizleri bizim say, %d ZL senin. Kimse fark etmez.\"") % [ElectionCount.MARK_NAMES[side], amount]
	var take := _choice_button("Zarfı al, geçersizleri onların say (%d ZL)" % amount, 0)
	take.pressed.connect(func():
		GameState.add_money(amount)
		var note := "[Zarfı aldın: +%d ZL] %s" % [amount, GameState.corrupt(4)]
		if quiz_rng.randf() < 0.25:
			GameState.modify_stat("sicil", -8)
			GameState.modify_stat("itibar", -5)
			note += "Öbür gözlemci tutanağa itiraz etti; oylar yeniden sayıldı, hakkında suç duyurusu var. (sicil -8, itibar -5) "
		else:
			count["cheat"] = side
		count["notes"].append(note)
		_count_next())
	choices_container.add_child(take)
	var refuse := _choice_button("Zarfı geri it, saymaya devam et", 1)
	refuse.pressed.connect(func():
		count["notes"].append("Zarfı geri ittin.")
		_count_next())
	choices_container.add_child(refuse)
	var report := _choice_button("Başkana ve tutanağa bildir", 2)
	report.pressed.connect(func():
		GameState.modify_stat("itibar", 2)
		var note := "Rüşvet teklifini tutanağa geçirttin. (itibar +2)"
		if quiz_rng.randf() < 0.3:
			GameState.modify_stat("baglanti", -3)
			note += " Gözlemcinin partisi adını not etti. (bağlantılar -3)"
		count["notes"].append(note)
		_count_next())
	choices_container.add_child(report)


func _count_finish() -> void:
	var res := ElectionCount.score(count["ballots"], count["answers"], count["cheat"])
	GameState.modify_stat("itibar", res["itibar"])
	if res["sicil"] != 0:
		GameState.modify_stat("sicil", res["sicil"])
	Politics.count_shift = res["shift"]
	var notes: Array = count["notes"]
	_log("Sandık sayımı: %d / %d doğru (itibar %+d%s) %s" % [res["correct"], count["ballots"].size(), res["itibar"],
		", sicil %d" % res["sicil"] if res["sicil"] != 0 else "", " ".join(notes)])
	count["done"] = true
	_on_choice_selected(count["ev"], count["choice"])


# --- Pazarlık --------------------------------------------------------------

const SELLERS := {
	"ev": ["Ev sahibi Nuri Bey", "Emlakçı Sevim Hanım", "Mal sahibi Hacı Rıza"],
	"araba": ["Galerici Cemil", "İkinci elci Tayfun", "Bayi temsilcisi Melis"],
}


func _haggle_intro(ev: Dictionary, choice_index: int) -> void:
	var choice: Dictionary = ev["choices"][choice_index]
	var kind := "ev" if choice["set_asset"].has("ev") else "araba"
	var sellers: Array = SELLERS[kind]
	var st := Haggle.start(EventEngine.get_cost(choice), GameState.get_value("sosyallik"), GameState.get_value("baglanti"), quiz_rng)
	var seller := String(sellers[quiz_rng.randi() % sellers.size()])
	haggle = { "ev": ev, "choice": choice_index, "st": st, "seller": seller,
		"lines": ["%s: \"%d ZL, son fiyat. Ama konuşuruz.\"" % [seller, st["ask0"]]] }
	_haggle_show()


func _haggle_show() -> void:
	var st: Dictionary = haggle["st"]
	var choice: Dictionary = haggle["ev"]["choices"][haggle["choice"]]
	_clear_choices()
	voice_label.visible = false
	var lines: Array = haggle["lines"]
	event_desc_label.text = "Pazarlık · %s\n\n%s\n\nİstenen: %d ZL   ·   Kasan: %d ZL   ·   Satıcının sabrı: %s" % [
		EventEngine.format_text(choice.get("text", "")), "\n".join(lines.slice(maxi(0, lines.size() - 4))),
		st["ask"], GameState.money, "●".repeat(maxi(0, st["patience"]))]
	var idx := 0
	var seen := {}
	for o in Haggle.OFFERS:
		var amount := Haggle.offer_amount(st, o[1])
		if amount >= int(st["ask"]) or seen.has(amount):
			continue
		seen[amount] = true
		var btn := _choice_button("%s: %d ZL" % [o[0], amount], idx)
		idx += 1
		btn.pressed.connect(_haggle_offer.bind(amount))
		choices_container.add_child(btn)
	var acc := _choice_button("%d ZL öde, el sıkış" % st["ask"], idx)
	acc.pressed.connect(func():
		Haggle.accept(st)
		_haggle_close())
	choices_container.add_child(acc)
	var quit := _choice_button("Vazgeç, seçeneklere dön", idx + 1)
	quit.pressed.connect(_haggle_lost.bind("Pazarlıktan çekildin; %s başka alıcıya baktı." % haggle["seller"]))
	choices_container.add_child(quit)


func _haggle_offer(amount: int) -> void:
	var st: Dictionary = haggle["st"]
	var lines: Array = haggle["lines"]
	var seller: String = haggle["seller"]
	lines.append("Sen: \"%d ZL veririm.\"" % amount)
	match Haggle.offer(st, amount, quiz_rng):
		"deal":
			_haggle_close()
		"walk":
			_haggle_lost("%s: \"Benimle dalga mı geçiyorsun?\" Kapıyı gösterdi; pazarlık bozuldu." % seller)
		_:
			var low := amount < int(st["floor"]) * Haggle.LOWBALL
			lines.append("%s: \"%s %d ZL olur.\"" % [seller, "Ayıp ediyorsun. En fazla" if low else "Sana özel", st["ask"]])
			_haggle_show()


func _haggle_close() -> void:
	var st: Dictionary = haggle["st"]
	var ev: Dictionary = haggle["ev"]
	var idx: int = haggle["choice"]
	EventEngine.price_factor = float(st["price"]) / float(st["ask0"])
	var d := Haggle.discount_pct(st)
	_log("Pazarlık: %d ZL yerine %d ZL%s" % [st["ask0"], st["price"], " (%%%d indirim)" % d if d > 0 else ""])
	haggle["done"] = true
	_on_choice_selected(ev, idx)


## Anlaşma olmadı: aynı seçenek artık pazarlıksız, tam fiyatla.
func _haggle_lost(msg: String) -> void:
	var ev: Dictionary = haggle["ev"]
	if not is_same(haggle_burn["ev"], ev):
		haggle_burn = { "ev": ev, "idx": [] }
	haggle_burn["idx"].append(haggle["choice"])
	haggle = {}
	_log("[b]Yaş %d — %s[/b] → %s" % [GameState.get_age(), EventEngine.format_text(ev.get("title", "")), msg])
	_clear_choices()
	event_desc_label.text = msg + "\n\nAynı alımı istersen artık tam fiyatına yapabilirsin."
	var back := _choice_button("Seçeneklere dön", 0)
	back.pressed.connect(func():
		event_queue.push_front(ev)
		_process_next_event())
	choices_container.add_child(back)


# --- Son ekranı ve başarımlar -----------------------------------------------

func _show_ending() -> void:
	if portrait_mode and current_tab != "hayat":
		_set_tab("hayat")
	Sfx.ending()
	Achievements.check(true)
	_drain_messages()
	_set_controls_enabled(false)
	GameState.save_game()
	var summary: Dictionary = Chronicle.build_summary()
	_set_event_visible(true)
	event_title_label.text = summary["title"]
	event_desc_label.text = summary["description"] + "\n\nBaşarımlar: %d / %d" % [Achievements.unlocked_count(), Achievements.total_count()]
	voice_label.visible = false
	_clear_choices()
	var again := _choice_button("Yeni bir hayata başla", 0)
	again.pressed.connect(func(): _open_menu(false))
	choices_container.add_child(again)
	var ach := _choice_button("Başarımları gör", 1)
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
	if eid == "eve_donus" and not GameState.has_parents():
		return
	if EventEngine.events.has(eid):
		event_queue.append(EventEngine.events[eid])
		_process_next_event()


func _on_invest_pressed() -> void:
	if EventEngine.events.has("yatirim_menusu"):
		event_queue.append(EventEngine.events["yatirim_menusu"])
		_process_next_event()


func _on_torpil_pressed() -> void:
	if not GameState.can_request_torpil() or not EventEngine.events.has("torpil_talebi"):
		return
	GameState.torpil_patron = GameState.best_patron()
	event_queue.append(EventEngine.events["torpil_talebi"])
	_process_next_event()


func _fill_character_option() -> void:
	character_option.clear()
	character_option.add_item("Karakter: rastgele")
	for id in GameState.ROSTER[GENDERS[gender_option.selected]]:
		character_option.add_item(CHARACTER_NAMES.get(id, id))
	character_option.select(0)
	if card_portrait and card_name:
		_update_char_card()


func _selected_character() -> String:
	var roster: Array = GameState.ROSTER[GENDERS[gender_option.selected]]
	var i := character_option.selected - 1
	return roster[i] if i >= 0 and i < roster.size() else ""


## Süren bir hayat varken "Yeni hayat" ikinci bir tıklamayla onay ister (yanlışlıkla silinmesin).
func _on_new_game_button() -> void:
	if continue_button.visible and not GameState.game_over and not new_game_armed:
		new_game_armed = true
		new_game_label = new_game_button.text
		new_game_button.text = "Emin misin? Süren hayat silinir"
		return
	_on_new_game_pressed()


func _on_new_game_pressed() -> void:
	_disarm_new_game()
	_fx_live = false # eski hayatın değerlerinden yenisine geçerken etiket uçmasın
	Sfx.new_life()
	GameState.reset_new_game(GENDERS[gender_option.selected], DIFF_KEYS[difficulty_option.selected], name_edit.text, _selected_character())
	if start_toggle and start_toggle.button_pressed:
		GameState.apply_start_points(start_alloc)
	name_edit.text = ""
	event_queue.clear()
	log_label.clear()
	_reset_baseline()
	_sync_selectors()
	_set_event_visible(false)
	_close_menu()
	_set_controls_enabled(true)
	_log("[b]Yeni hayat: %s — zorluk: %s[/b]" % [GameState.character_name, GameState.diff()["label"]])
	_log("[i]%s[/i]" % GameState.family_intro())
	_flow += 1
	_fx_hold = false
	plane = {}
	puzzle = {}
	mini = {}
	_sync_shown()
	GameState.save_game()
	# Tarayıcıda test kolaylığı: adres satırında ?olay=<id> varsa o olay hemen açılır
	if OS.has_feature("web"):
		var test_id = JavaScriptBridge.eval("new URLSearchParams(location.search).get('olay') || ''", true)
		if test_id is String and test_id != "" and EventEngine.events.has(test_id):
			event_queue.push_front(EventEngine.events[test_id])
			_process_next_event()


func _on_care_pressed(id: String) -> void:
	var msg := GameState.spend_time_with(id)
	if msg == "":
		return
	Ses.play("kagit")
	_log("[color=#8E3B3B]♥[/color] " + msg)
	_update_ui()
	GameState.save_game()


func _on_save_pressed() -> void:
	GameState.save_game()
	_log("[Oyun kaydedildi]")


# --- Kenar çubuğu ------------------------------------------------------------

func _build_stat_rows() -> void:
	for key in STAT_ORDER:
		var name_lbl := Label.new()
		name_lbl.text = STAT_NAMES[key]
		name_lbl.custom_minimum_size.x = 100
		stats_grid.add_child(name_lbl)
		var bar := _make_bar(STAT_COLORS[key])
		stats_grid.add_child(bar)
		stat_bars[key] = bar
		var val := RichTextLabel.new()
		val.bbcode_enabled = true
		val.fit_content = true
		val.scroll_active = false
		val.autowrap_mode = TextServer.AUTOWRAP_OFF
		val.custom_minimum_size.x = 70
		stats_grid.add_child(val)
		stat_values[key] = val


func _make_bar(color: Color) -> PaperBar:
	var bar := PaperBar.new()
	bar.color = color
	return bar


func _reset_baseline() -> void:
	for key in STAT_ORDER:
		baseline[key] = GameState.get_value(key)


func _stage_name() -> String:
	return STAGE_NAMES.get(GameState.life_stage, GameState.life_stage.capitalize())


func _update_ui() -> void:
	_update_plan_hint()
	if _fx_hold:
		return
	var s := GameState
	var age := s.get_age()
	name_label.text = "%s, %d yaşında" % [s.character_name, age]
	var portrait_path := PORTRAIT_PATH % [s.character_id, s.age_look()]
	portrait.set_character(portrait_path)
	portrait.set_scene(GreetingDiorama.scene_for_state(s))
	portrait.set_message(GreetingDiorama.message_for_state(s))
	var car := s.shown_asset("araba")
	portrait.set_car(PROP_PATH % ["araba", car["tier"]] if car["tier"] > 0 else "")
	_update_props()
	stage_label.text = "%s · %d. hafta · Sınav sistemi: %s · %s" % [
		_stage_name(), s.current_week % s.WEEKS_PER_YEAR + 1,
		Politics.EXAM_SYSTEM_NAMES.get(s.exam_system, s.exam_system), s.diff()["label"]
	]

	var chip_i := 0
	for key in STAT_ORDER:
		var v := s.get_value(key)
		var old := int(_shown.get(key, v))
		if v != old and _fx_live and fx:
			var bar: PaperBar = stat_bars[key]
			var tw := bar.create_tween()
			bar.value = old
			tw.tween_property(bar, "value", float(v), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			var label := "%+d %s" % [v - old, STAT_NAMES[key]]
			if bar.is_visible_in_tree():
				fx.chip(_fx_point(bar.get_global_rect().position + Vector2(bar.size.x * 0.75, 4)), label, STAT_COLORS[key])
			else:
				fx.chip(Vector2(size.x / 2.0 + (chip_i % 3 - 1) * 130, 120 + int(chip_i / 3.0) * 40), label, STAT_COLORS[key])
			chip_i += 1
		else:
			stat_bars[key].value = v
		_shown[key] = v
		var delta: int = v - int(baseline.get(key, v))
		var txt := "%d" % v
		if delta != 0:
			txt += " [color=#%s]%+d[/color]" % [(POSITIVE if delta > 0 else NEGATIVE).to_html(false), delta]
		stat_values[key].text = txt

	var job_text := "İşsiz" if not s.has_job() else "%s (%s/hf)" % [s.job["title"], s.zl(int(s.job["salary"]))]
	if s.has_job():
		var mw := s.market_wage()
		var r := float(s.job["salary"]) / maxf(1.0, mw)
		job_text += " · piyasa ~%s%s" % [s.zl(mw), " (üstündesin)" if r > 1.6 else (" (altındasın)" if r < 0.8 else "")]
	if s.pension > 0 and not s.has_job():
		job_text = "Emekli (%d ZL/hf aylık)" % s.pension
	money_tag.text = s.zl(s.money)
	var mlen := money_tag.text.length()
	money_tag.add_theme_font_size_override("font_size", 24 if mlen <= 8 else (19 if mlen <= 11 else 16))
	var old_money := int(_shown.get("para", s.money))
	if s.money != old_money and _fx_live and fx and money_tag.is_visible_in_tree():
		var dm := s.money - old_money
		fx.chip(_fx_point(money_tag.get_global_rect().get_center() + Vector2(0, -18)), ("+" if dm > 0 else "") + s.zl(dm), SAGE if dm > 0 else BURGUNDY)
		money_tag.pivot_offset = money_tag.size / 2.0
		var mt := money_tag.create_tween()
		mt.tween_property(money_tag, "scale", Vector2(1.12, 1.12), 0.08)
		mt.tween_property(money_tag, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	_shown["para"] = s.money
	money_tag.add_theme_color_override("font_color", LIGHT if s.money < 0 else INK)
	money_paper.paper_color = BURGUNDY if s.money < 0 else MUSTARD
	money_week.text = "[color=#%s]nakit · geçen hafta[/color]\n[color=#%s]+%s[/color]  [color=#%s]-%s[/color]" % [
		MUTED.to_html(false), POSITIVE.to_html(false), s.zl(s.last_income), NEGATIVE.to_html(false), s.zl(s.last_expense)]
	var key := "[color=#%s]%%s[/color]  %%s" % MUTED.to_html(false)
	var lines: Array = [
		key % ["Aile", s.family_text()],
		key % ["Aile evi", s.family_home_text()],
		key % ["İş", job_text],
		key % ["Yaşam", String(s.LIVING_COSTS[s.living]["label"])],
	]
	if s.portfolio_value() > 0:
		lines.append(key % ["Yatırım", "%d ZL" % s.portfolio_value()])
	if not s.loans.is_empty():
		lines.append(key % ["Kredi", "%d ZL/hf (%d adet)" % [s.loan_total_weekly(), s.loans.size()]])
	var yoz := s.get_value("yozlasma")
	var yoz_color := NEGATIVE if yoz > s.YOZLASMA_ESIGI else INK
	lines.append((key % ["Bağlantılar", str(s.get_value("baglanti"))]) + "   " + (key % ["Yozlaşmışlık", "[color=#%s]%d[/color]" % [yoz_color.to_html(false), yoz]]))
	var oz := s.get_value("ozsaygi")
	var oz_line := key % ["Özsaygı", "[color=#%s]%d[/color]" % [(NEGATIVE if oz < 25 else INK).to_html(false), oz]]
	if s.son_karne >= 0:
		oz_line += "   " + key % ["Son karne", str(s.son_karne)]
	lines.append(oz_line)
	if s.kumbara_active() or int(s.kumbara.get("amount", 0)) > 0:
		var cap := maxi(1, int(s.kumbara.get("capacity", 1)))
		var amt := int(s.kumbara.get("amount", 0))
		var cells := 10
		var full := clampi(int(float(amt) / cap * cells), 0, cells)
		lines.append(key % ["Kumbara", "[color=#B23A6A]%s[/color][color=#C9B9A0]%s[/color] %s" % ["●".repeat(full), "○".repeat(cells - full), s.kumbara_text()]])
	if s.kayirma + s.reddetme > 0:
		lines.append(key % ["Torpil isteyenler", "%d kayırdın · %d geri çevirdin" % [s.kayirma, s.reddetme]])
	lines.append(key % ["Fiyatlar", "x%.2f · enflasyon %%%d" % [s.price_index, int(s.inflation_rate * 100)]])
	money_label.text = "\n".join(lines)

	for child in rel_grid.get_children():
		child.queue_free()
	for id in s.relationships.keys():
		var r: Dictionary = s.relationships[id]
		var who := Label.new()
		who.text = r["name"] if id == "anne" or id == "baba" else "%s %s" % [REL_TYPE_NAMES.get(r["type"], ""), r["name"]]
		who.custom_minimum_size.x = 100
		who.add_theme_font_size_override("font_size", 14)
		rel_grid.add_child(who)
		var bar := _make_bar(REL_COLOR)
		bar.custom_minimum_size.y = 10
		bar.value = int(r["bond"])
		rel_grid.add_child(bar)
		var val := Label.new()
		val.text = str(int(r["bond"]))
		val.add_theme_font_size_override("font_size", 14)
		rel_grid.add_child(val)
		# Emek: haftada bir kişiye bilerek vakit ayır
		var care := Button.new()
		var wait := s.can_spend_time(id)
		care.text = "İlgilen" if wait == 0 else ("%d hf" % wait if wait > 0 else "İlgilen")
		care.disabled = wait != 0 or s.game_over
		care.tooltip_text = "Bu hafta %s ile vakit geçir" % r["name"] if wait == 0 else ("Bu hafta zaten birine vakit ayırdın" if wait < 0 else "%d hafta sonra yeniden" % wait)
		care.focus_mode = Control.FOCUS_NONE
		care.custom_minimum_size = Vector2(72, 30)
		care.add_theme_font_size_override("font_size", 13)
		_paper_button(care, Color("#E9D9C2") if wait == 0 else Color("#D6D2C8"), Color("#8E3B3B") if wait == 0 else Color("#8C857A"), 300 + rel_grid.get_child_count(), 0.0)
		care.pressed.connect(_on_care_pressed.bind(id))
		rel_grid.add_child(care)

	_update_goal_ui()
	var z := s.zargonya
	zargonya_label.text = "Zargonya: Ekonomi %d · Eğitim %d · Siyasi iklim %d · İşsizlik %d\nİktidar %d yıldır görevde · Sonraki seçim: %d yaşında" % [
		int(z["ekonomi"]), int(z["egitim_kalitesi"]), int(z["siyasi_iklim"]), int(z["issizlik"]),
		s.ruling_party_years, int(s.next_election_week / float(s.WEEKS_PER_YEAR))
	]

	leave_button.visible = age >= 17 and (s.living == "aile" or s.has_parents())
	leave_button.text = "Evden Ayrıl" if s.living == "aile" else "Ailenin Yanına Dön"
	invest_button.visible = age >= 16
	torpil_button.visible = age >= 12
	if s.can_request_torpil():
		torpil_button.tooltip_text = "%s senin için araya girebilir." % s.get_rel_name(s.best_patron())
	elif s.current_week < s.torpil_ready_week:
		torpil_button.tooltip_text = "Son torpilin üstünden az zaman geçti (%d hafta kaldı)." % (s.torpil_ready_week - s.current_week)
	elif s.get_value("baglanti") < s.TORPIL_MIN_BAGLANTI:
		torpil_button.tooltip_text = "Bağlantıların yetersiz (en az %d gerekir). Sosyalleşerek ve çalışarak artar." % s.TORPIL_MIN_BAGLANTI
	else:
		torpil_button.tooltip_text = "Senin için araya girecek kadar yakın biri yok (bağ en az %d olmalı)." % s.TORPIL_MIN_BAG
	if event_queue.is_empty() and not event_panel.visible:
		torpil_button.disabled = GameState.game_over or not s.can_request_torpil()


# --- Yardımcılar -------------------------------------------------------------

func _drain_messages() -> void:
	for m in GameState.pending_messages:
		_log(String(m))
	GameState.pending_messages.clear()


func _log(msg: String) -> void:
	GameState.add_log(msg)
	log_label.append_text(msg + "\n")
