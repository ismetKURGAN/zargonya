class_name CityMapView
extends Control
## Katlanmış kağıt şehir haritası. Seçeneği olan yerler renkli, kilitli yerler soluk çizilir;
## dokunulan yer `picked` sinyaliyle bildirilir. Oyuncunun bulunduğu yerde küçük bir kağıt iğne durur.

signal picked(place: String)

const PAPER := Color("#F1E6C8")
const PAPER_DARK := Color("#E4D5AE")
const CREASE := Color("#B9A77C")
const INK := Color("#3B3A46")
const ROAD := Color("#FBF6EA")
const SEA := Color("#8FB4C4")
const SEA_DARK := Color("#6E9BB0")
const PIN := Color("#B23A32")
const ROADS := [
	["ev", "okul"], ["okul", "kutuphane"], ["kutuphane", "konak"], ["ev", "kahve"], ["kahve", "carsi"],
	["okul", "carsi"], ["carsi", "park"], ["park", "konak"], ["park", "hastane"], ["carsi", "meydan"],
	["meydan", "hastane"], ["kahve", "sahil"], ["meydan", "sahil"],
]
const SEA_TOP := 0.80
const ASPECT := 0.56
const MAX_WIDTH := 640.0

## yer -> "open" (gidilebilir) | "locked" (seçenek var ama enerji/şart yetmiyor)
var states: Dictionary = {}
## yer -> yol için ek enerji (0 ise yakın)
var extra: Dictionary = {}
var max_height := 360.0
var current := "ev"
var selected := "":
	set(v):
		selected = v
		queue_redraw()
var _hover := ""
var _pulse := 0.0:
	set(v):
		_pulse = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(320, 250)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	resized.connect(_fit_height)
	_fit_height()
	var tw := create_tween().set_loops()
	tw.tween_property(self, "_pulse", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_pulse", 0.0, 0.9).set_trans(Tween.TRANS_SINE)


func _fit_height() -> void:
	var h := clampf(minf(size.x, MAX_WIDTH) * ASPECT, 250.0, max_height)
	if absf(custom_minimum_size.y - h) > 1.0:
		custom_minimum_size.y = h
	queue_redraw()


func map_rect() -> Rect2:
	var w := minf(size.x, MAX_WIDTH) - 12.0
	return Rect2(Vector2((size.x - w) / 2.0, 6.0), Vector2(w, size.y - 14.0))


func place_point(id: String) -> Vector2:
	var r := map_rect()
	return r.position + (CityMap.PLACES[id]["pos"] as Vector2) * r.size


func _unit() -> float:
	return clampf(map_rect().size.x / 34.0, 10.0, 18.0)


func place_at(p: Vector2) -> String:
	var best := ""
	var best_d := _unit() * 2.4
	for id in CityMap.PLACES.keys():
		var d := p.distance_to(place_point(id) + Vector2(0, _unit() * 0.3))
		if d < best_d:
			best = id
			best_d = d
	return best


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := place_at(event.position)
		if not states.has(h):
			h = ""
		if h != _hover:
			_hover = h
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h != "" else Control.CURSOR_ARROW
			queue_redraw()
		return
	var press: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if not press:
		return
	var id := place_at(event.position)
	if id != "" and states.has(id):
		accept_event()
		picked.emit(id)


func _draw() -> void:
	var r := map_rect()
	var u := _unit()
	var font := get_theme_default_font()
	# Kağıt ve gölgesi
	draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(0, 0, 0, 0.18))
	draw_rect(r, PAPER)
	# Katlanma panelleri: dönüşümlü açık/koyu yüzler
	var cols := 4
	for i in range(cols):
		if i % 2 == 1:
			draw_rect(Rect2(r.position + Vector2(r.size.x * i / cols, 0), Vector2(r.size.x / cols, r.size.y)), Color(PAPER_DARK, 0.55))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y / 2.0), Vector2(r.size.x, r.size.y / 2.0)), Color(CREASE, 0.10))
	# Deniz (alt şerit, dalgalı kıyı)
	var shore := PackedVector2Array()
	var n := 28
	for i in range(n + 1):
		var x := r.position.x + r.size.x * i / n
		var y := r.position.y + r.size.y * (SEA_TOP + 0.022 * sin(i * 1.7) + 0.012 * sin(i * 0.6 + 1.0))
		shore.append(Vector2(x, y))
	var sea := shore.duplicate()
	sea.append(r.end)
	sea.append(Vector2(r.position.x, r.end.y))
	draw_colored_polygon(sea, SEA)
	draw_polyline(shore, ROAD, 3.0, true)
	for k in range(3):
		var wy := r.position.y + r.size.y * (0.875 + 0.04 * k)
		var wave := PackedVector2Array()
		for i in range(n + 1):
			wave.append(Vector2(r.position.x + r.size.x * i / n, wy + 2.0 * sin(i * 1.3 + k * 2.0)))
		draw_polyline(wave, Color(SEA_DARK, 0.55), 1.2, true)
	# Yollar: beyaz kağıt şeritler
	for road in ROADS:
		var a := place_point(road[0])
		var b := place_point(road[1])
		draw_line(a, b, Color(CREASE, 0.55), u * 0.62, true)
		draw_line(a, b, ROAD, u * 0.42, true)
	# Süs: küçük kağıt evler ve ağaçlar
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(26):
		var p := r.position + Vector2(rng.randf_range(0.04, 0.96), rng.randf_range(0.06, 0.74)) * r.size
		var s := u * rng.randf_range(0.28, 0.42)
		var tree := rng.randf() < 0.4
		var clear := true
		for id in CityMap.PLACES.keys():
			if p.distance_to(place_point(id)) < u * 2.6:
				clear = false
		if not clear:
			continue
		if tree:
			_tri(p + Vector2(0, -s), s * 0.9, Color("#8FAE7A", 0.7))
		else:
			draw_rect(Rect2(p - Vector2(s, s * 0.6), Vector2(s * 2, s * 1.2)), Color("#DCC9A0", 0.9))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-s * 1.15, -s * 0.6), p + Vector2(0, -s * 1.5), p + Vector2(s * 1.15, -s * 0.6)]), Color("#C9B184", 0.9))
	# Kat çizgileri
	for i in range(1, cols):
		var x := r.position.x + r.size.x * i / cols
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(CREASE, 0.45), 1.0)
	draw_line(Vector2(r.position.x, r.position.y + r.size.y / 2.0), Vector2(r.end.x, r.position.y + r.size.y / 2.0), Color(CREASE, 0.45), 1.0)
	draw_rect(r, Color(CREASE, 0.9), false, 1.5)
	# Rota: bulunduğun yerden seçilen yere kesik çizgi
	if selected != "" and CityMap.has_place(current) and selected != current:
		var a := place_point(current)
		var b := place_point(selected)
		draw_dashed_line(a, b, PIN, 2.5, 7.0)
		var e := int(extra.get(selected, 0))
		var tag := "uzak: +%d enerji" % e if e > 0 else "yakın"
		_tag(font, (a + b) / 2.0 + Vector2(0, -8), tag, PIN if e > 0 else INK, 12)
	# Yerler
	for id in CityMap.PLACES.keys():
		var c := place_point(id)
		var st := String(states.get(id, ""))
		var col := Color(String(CityMap.PLACES[id]["color"]))
		var alpha := 1.0
		if st == "":
			col = col.lerp(PAPER_DARK, 0.72)
			alpha = 0.55
		elif st == "locked":
			col = col.lerp(Color("#9A9488"), 0.75)
		var scale_f := 1.0 + (0.10 if id == _hover else 0.0) + (0.08 if id == selected else 0.0)
		if id == selected:
			draw_circle(c + Vector2(0, u * 0.2), u * (2.0 + 0.15 * _pulse), Color(PIN, 0.13))
			draw_arc(c + Vector2(0, u * 0.2), u * (2.0 + 0.15 * _pulse), 0, TAU, 40, Color(PIN, 0.8), 2.0, true)
		elif st == "open":
			draw_arc(c + Vector2(0, u * 0.2), u * (1.75 + 0.12 * _pulse), 0, TAU, 36, Color(INK, 0.22 + 0.2 * _pulse), 1.5, true)
		_building(String(CityMap.PLACES[id]["kind"]), c, u * scale_f, Color(col, alpha))
		var label := String(CityMap.PLACES[id]["name"])
		if st == "locked":
			label += " (kilitli)"
		if st != "":
			_tag(font, c + Vector2(0, u * 1.75), label, INK if st == "open" else Color(INK, 0.6), 13)
		else:
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string(font, c + Vector2(-w / 2.0, u * 1.95), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(INK, 0.4))
	# Oyuncu iğnesi
	if CityMap.has_place(current):
		var c := place_point(current) + Vector2(u * 1.25, -u * (1.5 + 0.12 * _pulse))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.42, -u * 0.25), c + Vector2(u * 0.42, -u * 0.25), c + Vector2(0, u * 0.75)]), PIN)
		draw_circle(c + Vector2(0, -u * 0.3), u * 0.5, PIN)
		draw_circle(c + Vector2(0, -u * 0.3), u * 0.2, PAPER)
		_tag(font, c + Vector2(0, -u * 1.05), "Sen", PIN, 11)


func _tag(font: Font, center: Vector2, text: String, col: Color, fs: int) -> void:
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var box := Rect2(center - Vector2(sz.x / 2.0 + 5, fs * 0.8), Vector2(sz.x + 10, fs + 6))
	draw_rect(Rect2(box.position + Vector2(1, 2), box.size), Color(0, 0, 0, 0.14))
	draw_rect(box, Color("#FBF6EA"))
	draw_string(font, Vector2(box.position.x + 5, box.position.y + fs + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _tri(top: Vector2, s: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(s, s * 1.6), top + Vector2(-s, s * 1.6)]), col)
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(s, s * 1.6), top + Vector2(0, s * 1.6)]), col.darkened(0.14))


## İki yüzlü (açık / gölgeli) kağıt kutu: origami katı hissi verir.
func _box(c: Vector2, w: float, h: float, col: Color) -> void:
	draw_rect(Rect2(c + Vector2(-w, -h), Vector2(w * 2, h * 2)), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(w, -h), c + Vector2(w, h), c + Vector2(-w, h)]), col.darkened(0.12))


func _roof(c: Vector2, w: float, h: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-w, 0), c + Vector2(0, -h), c + Vector2(w, 0)]), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, 0), c + Vector2(0, -h), c + Vector2(w, 0)]), col.darkened(0.15))


func _flag(base: Vector2, h: float, col: Color) -> void:
	draw_line(base, base + Vector2(0, -h), Color(INK, col.a), 1.5)
	draw_colored_polygon(PackedVector2Array([base + Vector2(0, -h), base + Vector2(h * 0.6, -h * 0.8), base + Vector2(0, -h * 0.6)]), Color(PIN, col.a))


func _building(kind: String, c: Vector2, u: float, col: Color) -> void:
	var ink := Color(INK, col.a)
	var light := Color(Color("#FBF6EA"), col.a)
	draw_set_transform(Vector2(2, 3))
	_shape(kind, c, u, Color(0, 0, 0, 0.16 * col.a), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), true)
	draw_set_transform(Vector2.ZERO)
	_shape(kind, c, u, col, ink, light, false)


func _shape(kind: String, c: Vector2, u: float, col: Color, ink: Color, light: Color, shadow: bool) -> void:
	match kind:
		"ev":
			_box(c + Vector2(0, u * 0.35), u * 0.85, u * 0.65, col.lightened(0.25))
			_roof(c + Vector2(0, -u * 0.3), u * 1.15, u * 0.9, col)
			if not shadow:
				draw_rect(Rect2(c + Vector2(-u * 0.2, u * 0.35), Vector2(u * 0.4, u * 0.65)), ink.lightened(0.2))
		"okul":
			_box(c + Vector2(0, u * 0.3), u * 1.35, u * 0.7, col)
			_roof(c + Vector2(0, -u * 0.4), u * 0.6, u * 0.55, col.darkened(0.1))
			if not shadow:
				for i in range(4):
					draw_rect(Rect2(c + Vector2(-u * 1.05 + i * u * 0.6, u * 0.0), Vector2(u * 0.3, u * 0.35)), light)
				_flag(c + Vector2(0, -u * 0.95), u * 0.7, col)
		"kutuphane":
			_box(c + Vector2(0, u * 0.45), u * 1.2, u * 0.55, col.lightened(0.3))
			_roof(c + Vector2(0, -u * 0.1), u * 1.35, u * 0.7, col)
			if not shadow:
				for i in range(4):
					draw_rect(Rect2(c + Vector2(-u * 0.95 + i * u * 0.56, -u * 0.05), Vector2(u * 0.2, u * 1.05)), light)
		"konak":
			_box(c + Vector2(0, u * 0.35), u * 1.3, u * 0.65, col)
			draw_circle(c + Vector2(0, -u * 0.3), u * 0.6, col.darkened(0.1))
			draw_rect(Rect2(c + Vector2(-u * 0.6, -u * 0.3), Vector2(u * 1.2, u * 0.3)), col)
			if not shadow:
				for i in range(3):
					draw_rect(Rect2(c + Vector2(-u * 0.9 + i * u * 0.75, u * 0.15), Vector2(u * 0.3, u * 0.5)), light)
				_flag(c + Vector2(0, -u * 0.9), u * 0.75, col)
		"kahve":
			_box(c + Vector2(0, u * 0.4), u * 0.95, u * 0.6, col.lightened(0.3))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 1.15, u * 0.0), c + Vector2(-u * 0.9, -u * 0.55), c + Vector2(u * 0.9, -u * 0.55), c + Vector2(u * 1.15, u * 0.0)]), col)
			if not shadow:
				draw_rect(Rect2(c + Vector2(-u * 0.35, u * 0.3), Vector2(u * 0.7, u * 0.4)), light)
				draw_arc(c + Vector2(u * 0.5, u * 0.5), u * 0.2, -PI / 2, PI / 2, 8, ink, 1.5)
				draw_arc(c + Vector2(0, -u * 0.85), u * 0.18, PI * 0.5, PI * 1.5, 8, ink, 1.2)
				draw_arc(c + Vector2(0, -u * 1.2), u * 0.18, -PI * 0.5, PI * 0.5, 8, ink, 1.2)
		"carsi":
			for i in range(3):
				var x := (i - 1) * u * 0.85
				draw_rect(Rect2(c + Vector2(x - u * 0.36, u * 0.1), Vector2(u * 0.72, u * 0.85)), col.lightened(0.35))
				var stripe := col if i % 2 == 0 else light
				if shadow:
					stripe = col
				draw_colored_polygon(PackedVector2Array([c + Vector2(x - u * 0.48, u * 0.15), c + Vector2(x - u * 0.3, -u * 0.5), c + Vector2(x + u * 0.3, -u * 0.5), c + Vector2(x + u * 0.48, u * 0.15)]), stripe)
		"park":
			_tri(c + Vector2(-u * 0.55, -u * 0.9), u * 0.6, col)
			_tri(c + Vector2(u * 0.5, -u * 0.55), u * 0.5, col.lightened(0.15))
			draw_rect(Rect2(c + Vector2(-u * 0.9, u * 0.75), Vector2(u * 1.8, u * 0.16)), col.darkened(0.3))
		"hastane":
			_box(c + Vector2(0, u * 0.15), u * 1.0, u * 0.9, col)
			if not shadow:
				draw_rect(Rect2(c + Vector2(-u * 0.14, -u * 0.5), Vector2(u * 0.28, u * 0.9)), Color(PIN, col.a))
				draw_rect(Rect2(c + Vector2(-u * 0.45, -u * 0.19), Vector2(u * 0.9, u * 0.28)), Color(PIN, col.a))
		"meydan":
			draw_circle(c + Vector2(0, u * 0.55), u * 1.15, col.lightened(0.45))
			draw_circle(c + Vector2(0, u * 0.55), u * 0.8, col.lightened(0.25))
			draw_rect(Rect2(c + Vector2(-u * 0.3, u * 0.3), Vector2(u * 0.6, u * 0.4)), col.darkened(0.15))
			draw_rect(Rect2(c + Vector2(-u * 0.1, -u * 0.8), Vector2(u * 0.2, u * 1.1)), col)
			_roof(c + Vector2(0, -u * 0.8), u * 0.28, u * 0.35, col.darkened(0.1))
		"sahil":
			# Kağıttan kayık
			draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 1.2, u * 0.2), c + Vector2(u * 1.2, u * 0.2), c + Vector2(u * 0.65, u * 0.85), c + Vector2(-u * 0.65, u * 0.85)]), light if not shadow else col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, u * 0.2), c + Vector2(u * 1.2, u * 0.2), c + Vector2(u * 0.65, u * 0.85), c + Vector2(0, u * 0.85)]), col.lightened(0.45))
			_roof(c + Vector2(0, u * 0.2), u * 0.6, u * 1.0, col)
