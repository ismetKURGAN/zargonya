class_name FateCardsView
extends Control
## Kader Kartları: masada yüzü kapalı üç kağıt kart. Birini seç; kart dönerek açılır.
## Kartların içeriği yeteneklerine göre ağırlıklı seçilir ama hangisinin nerede olduğu bilinmez.

signal picked(index: int)

const INK := Color("#2B2622")
const BACKS := [Color("#2E3B55"), Color("#8E3B3B"), Color("#4E8C88")]

var titles: Array = [] # açılınca görünen başlıklar
var _flip := [0.0, 0.0, 0.0] # 0 kapalı, 1 açık
var _chosen := -1
var _hover := -1
var _t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(320, 230)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func busy() -> bool:
	return _chosen >= 0


func card_rect(i: int) -> Rect2:
	var cw := clampf((size.x - 60.0) / 3.0, 90.0, 170.0)
	var ch := minf(size.y - 20.0, cw * 1.35)
	var total := cw * 3 + 30.0
	return Rect2(Vector2((size.x - total) / 2.0 + i * (cw + 15.0), (size.y - ch) / 2.0), Vector2(cw, ch))


func choose(i: int) -> void:
	if busy() or i < 0 or i > 2:
		return
	_chosen = i
	Ses.play("sayfa")
	var tw := create_tween()
	tw.tween_method(func(v): _flip[i] = v; queue_redraw(), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.5)
	# Ötekiler de açılsın: neyi kaçırdığını gör
	for k in range(3):
		if k != i:
			tw.parallel().tween_method(func(v): _flip[k] = v; queue_redraw(), 0.0, 1.0, 0.35).set_delay(0.2)
	tw.tween_interval(0.6)
	tw.tween_callback(func(): picked.emit(i))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := -1
		for i in range(3):
			if card_rect(i).has_point(event.position):
				h = i
		if h != _hover:
			_hover = h
			queue_redraw()
		return
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed):
		accept_event()
		for i in range(3):
			if card_rect(i).has_point(event.position):
				choose(i)


func _process(delta: float) -> void:
	_t += delta
	if not busy():
		queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	for i in range(3):
		var r := card_rect(i)
		if i == _hover and not busy():
			r.position.y -= 8
		r.position.y += sin(_t * 2.0 + i) * 2.0 if not busy() else 0.0
		var f: float = _flip[i]
		var sx := absf(cos(f * PI))
		var c := r.get_center()
		var shown := Rect2(Vector2(c.x - r.size.x * sx / 2.0, r.position.y), Vector2(r.size.x * sx, r.size.y))
		draw_rect(Rect2(shown.position + Vector2(4, 6), shown.size), Color(0, 0, 0, 0.2))
		if f < 0.5:
			var back: Color = BACKS[i]
			draw_rect(shown, back)
			draw_rect(shown.grow(-6), back.lightened(0.12), false, 2.0)
			# Arka yüzde katlanmış turna izi
			var m := shown.get_center()
			var s := minf(shown.size.x, shown.size.y) * 0.22
			draw_colored_polygon(PackedVector2Array([m + Vector2(-s, s * 0.3), m + Vector2(0, -s), m + Vector2(s, s * 0.3), m + Vector2(0, s * 0.1)]), Color(1, 1, 1, 0.18))
			draw_line(m + Vector2(0, -s), m + Vector2(0, s * 0.1), Color(1, 1, 1, 0.3), 1.5)
			if sx > 0.6:
				var q := "?"
				draw_string(font, Vector2(m.x - 6, shown.end.y - 18), q, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.7))
		else:
			var front := Color("#FBF4E2") if i == _chosen else Color("#E9E1CC")
			draw_rect(shown, front)
			draw_rect(shown, Color(INK, 0.35), false, 1.5)
			if sx > 0.8 and i < titles.size():
				var lines := _wrap(String(titles[i]), font, shown.size.x - 16.0, 14)
				var y := shown.position.y + 26.0
				for ln in lines:
					draw_string(font, Vector2(shown.position.x + 8, y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK if i == _chosen else Color(INK, 0.55))
					y += 19.0
			if i == _chosen:
				draw_rect(shown.grow(3), Color("#B23A32"), false, 3.0)


func _wrap(text: String, font: Font, width: float, fs: int) -> Array:
	var out: Array = []
	var cur := ""
	for word in text.split(" "):
		var trial := word if cur == "" else cur + " " + word
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = trial
	if cur != "":
		out.append(cur)
	return out
