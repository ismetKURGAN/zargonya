class_name PaperPlaneView
extends Control
## Kağıt Uçak Yarışı sahnesi: okul bahçesi şeridi, metre çizgileri, rakip bayrakları.
## Önce açı ibresi sallanır (tıkla: açıyı kilitle), sonra güç çubuğu dolup boşalır (tıkla: fırlat),
## uçak hesaplanan yol boyunca uçar ve düştüğü yere işaret konur.

signal thrown(distance: float)
signal phase_changed(phase: String)

const INK := Color("#2B2622")
const GROUND := Color("#D9C79E")
const GROUND_DARK := Color("#C4B083")
const SKY := Color("#E9F0EC")
const PAPER := Color("#FBF4E2")
const RED := Color("#8E3B3B")
const COLORS := [Color("#4E8C88"), Color("#6B4E71"), Color("#B8674A")]
const RANGE_M := 32.0

var design := "sivri"
var wind := 0.0
var rivals: Array = []
var marks: Array = [] # oyuncunun önceki atışları (metre)
var rng: RandomNumberGenerator

var phase := "aci" # aci | guc | ucus | bekle
var angle := 30.0
var power := 0.0
var _t := 0.0
var _path := PackedVector2Array()
var _shown := 0.0
var _result := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(320, 230)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func start_throw() -> void:
	phase = "aci"
	_t = 0.0
	_path = PackedVector2Array()
	_shown = 0.0
	phase_changed.emit(phase)
	queue_redraw()


func press() -> void:
	match phase:
		"aci":
			phase = "guc"
			_t = 0.0
			phase_changed.emit(phase)
		"guc":
			var r: Dictionary = PaperPlane.simulate(design, angle, power, wind, rng)
			_path = r["points"]
			_result = r["distance"]
			_shown = 0.0
			phase = "ucus"
			phase_changed.emit(phase)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var hit: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if hit:
		accept_event()
		press()


func _process(delta: float) -> void:
	_t += delta
	match phase:
		"aci":
			angle = 10.0 + 55.0 * (0.5 - 0.5 * cos(_t * TAU / 1.7))
		"guc":
			power = 0.5 - 0.5 * cos(_t * TAU / 1.15)
		"ucus":
			_shown += delta / PaperPlane.DT * 2.2
			if _shown >= _path.size() - 1:
				_shown = _path.size() - 1
				phase = "bekle"
				marks.append(_result)
				thrown.emit(_result)
		_:
			return
	queue_redraw()


func _px() -> float:
	return (size.x - 70.0) / RANGE_M


func _to_screen(m: Vector2) -> Vector2:
	var ground := size.y - 46.0
	return Vector2(44.0 + m.x * _px(), ground - m.y * _px())


func _draw() -> void:
	var font := get_theme_default_font()
	var w := size.x
	var h := size.y
	var ground := h - 46.0
	draw_rect(Rect2(0, 0, w, h), SKY)
	# Bulutlar: rüzgâr yönünde kayan kağıt bulutlar
	for i in range(3):
		var cx := fposmod(60.0 + i * w / 3.0 + _t * wind * 18.0, w + 80.0) - 40.0
		var cy := 26.0 + i * 13.0
		draw_circle(Vector2(cx, cy), 13, Color(1, 1, 1, 0.9))
		draw_circle(Vector2(cx + 15, cy + 3), 10, Color(1, 1, 1, 0.9))
		draw_circle(Vector2(cx - 14, cy + 4), 9, Color(1, 1, 1, 0.9))
	# Zemin ve metre çizgileri
	draw_rect(Rect2(0, ground, w, h - ground), GROUND)
	draw_rect(Rect2(0, ground, w, 4), GROUND_DARK)
	var m := 0
	while m <= int(RANGE_M):
		var x := _to_screen(Vector2(m, 0)).x
		if m % 5 == 0:
			draw_line(Vector2(x, ground + 4), Vector2(x, ground + 16), Color(INK, 0.45), 1.5)
			var lbl := "%d m" % m
			draw_string(font, Vector2(x - 10, ground + 32), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(INK, 0.6))
		else:
			draw_line(Vector2(x, ground + 4), Vector2(x, ground + 9), Color(INK, 0.25), 1.0)
		m += 1
	# Rakip bayrakları
	for i in range(rivals.size()):
		var r: Dictionary = rivals[i]
		var x := _to_screen(Vector2(float(r["distance"]), 0)).x
		var col: Color = COLORS[i % COLORS.size()]
		var top := ground - 34.0 - (i % 2) * 14.0
		draw_line(Vector2(x, ground), Vector2(x, top), INK, 1.5)
		draw_colored_polygon(PackedVector2Array([Vector2(x, top), Vector2(x + 16, top + 5), Vector2(x, top + 10)]), col)
		draw_string(font, Vector2(x + 3, top - 3), String(r["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col.darkened(0.2))
	# Önceki atışlar
	for i in range(marks.size()):
		var x := _to_screen(Vector2(float(marks[i]), 0)).x
		draw_line(Vector2(x - 6, ground - 6), Vector2(x + 6, ground + 6), RED, 2.5)
		draw_line(Vector2(x + 6, ground - 6), Vector2(x - 6, ground + 6), RED, 2.5)
		draw_string(font, Vector2(x - 14, ground - 10), "%.1f m" % marks[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RED)
	# Atan çocuk: kağıt figür
	var kid := Vector2(24, ground)
	draw_rect(Rect2(kid + Vector2(-6, -30), Vector2(12, 22)), Color("#2E3B55"))
	draw_circle(kid + Vector2(0, -36), 7, Color("#E8C9A6"))
	draw_line(kid + Vector2(-4, -8), kid + Vector2(-5, 0), INK, 2)
	draw_line(kid + Vector2(4, -8), kid + Vector2(5, 0), INK, 2)
	var hand := kid + Vector2(6, -24)
	# Uçuş yolu ve uçak
	if phase == "ucus" or phase == "bekle":
		var n := int(_shown)
		var trail := PackedVector2Array()
		for i in range(0, n + 1, 3):
			trail.append(_to_screen(_path[i]))
		if trail.size() > 1:
			for i in range(trail.size() - 1):
				if i % 2 == 0:
					draw_line(trail[i], trail[i + 1], Color(INK, 0.35), 1.2)
		var p := _to_screen(_path[n])
		var prev := _to_screen(_path[maxi(0, n - 2)])
		_draw_plane(p, (p - prev).angle() if p != prev else 0.0)
	else:
		# Atışa hazır uçak çocuğun elinde, açı ibresi ve güç çubuğu
		var a := deg_to_rad(angle)
		var dir := Vector2(cos(a), -sin(a))
		draw_arc(hand, 56, -deg_to_rad(70), 0, 24, Color(INK, 0.15), 1.0)
		var best := float(PaperPlane.DESIGNS[design]["best"])
		var bd := Vector2(cos(deg_to_rad(best)), -sin(deg_to_rad(best)))
		draw_line(hand + bd * 30, hand + bd * 62, Color("#3F7A3A", 0.35), 6.0)
		draw_line(hand, hand + dir * 60, RED if phase == "aci" else INK, 2.5)
		draw_string(font, hand + dir * 64 + Vector2(2, 4), "%d°" % int(angle), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
		_draw_plane(hand + dir * 8, -a)
		var bar := Rect2(w - 34, 22, 14, ground - 40)
		draw_rect(bar, Color(INK, 0.12))
		var fill := bar.size.y * (power if phase == "guc" else 0.0)
		var pc := Color("#7FA36F").lerp(Color("#8E3B3B"), power) if phase == "guc" else Color(INK, 0.2)
		draw_rect(Rect2(bar.position.x, bar.end.y - fill, bar.size.x, fill), pc)
		draw_rect(bar, Color(INK, 0.5), false, 1.0)
		draw_string(font, Vector2(bar.position.x - 14, bar.position.y - 6), "Güç", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
	# Rüzgâr oku
	var wt := PaperPlane.wind_text(wind)
	draw_string(font, Vector2(w / 2.0 - 60, 18), wt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	if absf(wind) >= 0.2:
		var ax := w / 2.0 - 90
		var len := 14.0 + absf(wind) * 16.0
		var sgn := signf(wind)
		draw_line(Vector2(ax - len / 2.0 * sgn, 13), Vector2(ax + len / 2.0 * sgn, 13), INK, 2)
		draw_colored_polygon(PackedVector2Array([Vector2(ax + len / 2.0 * sgn, 13), Vector2(ax + (len / 2.0 - 7) * sgn, 8), Vector2(ax + (len / 2.0 - 7) * sgn, 18)]), INK)
	var tip: String = { "aci": "Tıkla: açıyı kilitle", "guc": "Tıkla: fırlat!", "ucus": "", "bekle": "" }[phase]
	if tip != "":
		var tw := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var bx := Rect2(w / 2.0 - tw / 2.0 - 10, ground - 70, tw + 20, 26)
		draw_rect(bx, Color(PAPER, 0.92))
		draw_rect(bx, Color(INK, 0.3), false, 1.0)
		draw_string(font, Vector2(bx.position.x + 10, bx.position.y + 19), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, RED)


func _draw_plane(at: Vector2, rot: float) -> void:
	var s := 15.0
	var pts := [Vector2(1.0, 0.0), Vector2(-0.8, -0.55), Vector2(-0.45, 0.0), Vector2(-0.8, 0.5)]
	var wide := design == "genis"
	var tr := Transform2D(rot, at)
	var top := PackedVector2Array()
	for p in [pts[0], pts[1], pts[2]]:
		top.append(tr * (Vector2(p.x, p.y * (1.5 if wide else 1.0)) * s))
	var bottom := PackedVector2Array()
	for p in [pts[0], pts[2], pts[3]]:
		bottom.append(tr * (Vector2(p.x, p.y * (1.5 if wide else 1.0)) * s))
	draw_colored_polygon(top, PAPER)
	draw_colored_polygon(bottom, Color("#D9CDB0"))
	draw_polyline(PackedVector2Array([top[0], top[1], top[2], bottom[2], bottom[0]]), Color(INK, 0.6), 1.0)
