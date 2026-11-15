class_name GreetingDiorama
extends Control

## Ana ekranın karşılama alanı: ülkenin durumuna göre seçilen kağıt sahne, önünde yırtık
## kağıt zeminde duran karakter ve duruma göre değişen konuşma balonu.

const SCENE_PATH := "res://assets/scenes/%s.jpg"

var _scene := TextureRect.new()
var _ground := TornPaper.new()
var _character := TextureRect.new()
var _car := TextureRect.new()
var _car_path := ""
var _bubble := MarginContainer.new()
var _bubble_label := Label.new()
var _frame := TornPaper.new()
var _scene_id := ""
var _char_path := ""


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_frame.paper_color = Color("#2E3B55")
	_frame.core_color = Color("#FBF6EA")
	_frame.tear = 5.0
	_frame.shadow = Vector2(2, 4)
	_frame.paper_seed = 17
	add_child(_frame)

	_scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.modulate = Color(1, 1, 1, 0.92)
	add_child(_scene)

	_ground.paper_color = Color("#D9C7A0")
	_ground.tear = 4.0
	_ground.shadow = Vector2(0, -2)
	_ground.paper_seed = 23
	_ground.fold = 0.25
	add_child(_ground)

	_car.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_car.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_car.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_car.visible = false
	add_child(_car)

	_character.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_character.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_character.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_character)

	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		_bubble.add_theme_constant_override("margin_" + side, 12)
	for side in ["top", "bottom"]:
		_bubble.add_theme_constant_override("margin_" + side, 8)
	var paper := TornPaper.new()
	paper.paper_color = Color("#FBF6EA")
	paper.tear = 3.0
	paper.shadow = Vector2(2, 3)
	paper.paper_seed = 41
	paper.tilt_degrees = -1.5
	paper.show_behind_parent = true
	_bubble.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.add_theme_color_override("font_color", Color("#2B2622"))
	_bubble_label.add_theme_font_size_override("font_size", 14)
	_bubble.add_child(_bubble_label)
	add_child(_bubble)

	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var w := size.x
	var h := size.y
	if w <= 0 or h <= 0:
		return
	_frame.position = Vector2.ZERO
	_frame.size = size
	var inset := 6.0
	_scene.position = Vector2(inset, inset)
	_scene.size = size - Vector2(inset, inset) * 2
	_ground.position = Vector2(-10, h * 0.82)
	_ground.size = Vector2(w + 20, h * 0.25)
	var ch := h * 0.86
	_character.size = Vector2(ch * 0.55, ch)
	_character.position = Vector2(w * 0.08, h * 0.9 - ch)
	var cw := minf(w * 0.4, h * 0.75)
	_car.size = Vector2(cw, cw * 190.0 / 260.0)
	_car.position = Vector2(_character.position.x + _character.size.x * 0.7, h - _car.size.y * 0.92)
	var bx := _character.position.x + _character.size.x + 6
	var bw := maxf(w - bx - 14, 120.0)
	_bubble.position = Vector2(bx, h * 0.1)
	_bubble_label.add_theme_font_size_override("font_size", 20 if w > 500 else 14)
	_bubble.size = Vector2(bw, 0)
	_bubble.custom_minimum_size.x = bw


func set_character(path: String) -> void:
	if path == _char_path or not ResourceLoader.exists(path):
		return
	_char_path = path
	_character.texture = load(path)


## Boş yol arabayı gizler.
func set_car(path: String) -> void:
	if path == _car_path:
		return
	_car_path = path
	_car.visible = path != ""
	_car.texture = load(path) if path != "" else null


func set_scene(id: String) -> void:
	if id == _scene_id:
		return
	_scene_id = id
	_scene.texture = load(SCENE_PATH % id)


func set_message(text: String) -> void:
	_bubble_label.text = text
	_bubble.size.y = 0


## Ülkenin durumuna ve oyuncunun hayatına göre arka plan sahnesi.
static func scene_for_state(s) -> String:
	var z: Dictionary = s.zargonya
	if int(z["ekonomi"]) < 35 or int(z["issizlik"]) > 70:
		return "kriz"
	if int(z["siyasi_iklim"]) < 35:
		return "kalabalik"
	if s.get_value("yozlasma") > s.YOZLASMA_ESIGI or s.wealth_tier() >= 3:
		return "altin"
	return "pastel"


## Karakterin balondaki cümlesi: önce acil durumlar, sonra yaşa göre gündelik bir söz.
static func message_for_state(s) -> String:
	var age: int = s.get_age()
	var week_of_year: int = s.current_week % s.WEEKS_PER_YEAR
	var weeks_to_election: int = s.next_election_week - s.current_week
	if s.game_over:
		return "Kâğıt katlandı, hikâye bitti."
	if week_of_year == 0 and age > 7:
		return "Bugün %d yaşına girdim!" % age
	if s.money < 0:
		return "Cebimde para yok, borç da büyüyor. Bir çıkış yolu bulmalıyız."
	if s.get_value("saglik") < 25:
		return "Kendimi iyi hissetmiyorum; biraz dinlenmem lazım."
	if s.get_value("ruh") < 25:
		return "İçim kararıyor. Biraz nefes almam gerek."
	if weeks_to_election > 0 and weeks_to_election <= 8 and age >= 16:
		return "Seçime %d hafta kaldı; evde herkes gergin." % weeks_to_election
	if age == 13 or age == 17:
		return "Sınav yılı! Masamdaki kâğıtlar bitmiyor."
	if s.get_value("yozlasma") > s.YOZLASMA_ESIGI:
		return "Kimin kime ne verdiğini artık dert etmiyorum."
	if s.pension > 0:
		return "Emekliyim; çay demli, gazete taze."
	if s.has_job():
		return "Bu hafta da mesai ağır. Ne yapıyoruz?"
	if age < 12:
		return "Merhaba! Ben %s. Bu hafta ne yapalım?" % s.character_name
	if age < 18:
		return "Okul, arkadaşlar, aile… Hepsine yetişmek zor."
	return "Merhaba, ben %s. Hayat seni bekliyor." % s.character_name
