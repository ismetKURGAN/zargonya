class_name TornPaper
extends Control

## Yırtık kenarlı bir kağıt yaprağı çizer: yumuşak gölge, yırtıkta görünen beyaz kağıt özü,
## isteğe bağlı origami kat yüzü. Bir düğmenin altına konursa (show_behind_parent) üzerine
## gelince kalkar, basınca yapışır.

@export var paper_color := Color("#EAD9B5"):
	set(v): paper_color = v; queue_redraw()
@export var core_color := Color("#FBF6EA"):
	set(v): core_color = v; queue_redraw()
@export var tear := 4.0:
	set(v): tear = v; _rebuild()
@export var step := 7.0:
	set(v): step = v; _rebuild()
@export var tilt_degrees := 0.0:
	set(v): tilt_degrees = v; _apply_tilt()
@export var shadow := Vector2(4, 6):
	set(v): shadow = v; queue_redraw()
@export var shadow_alpha := 0.28:
	set(v): shadow_alpha = v; queue_redraw()
## 0 = kat yok; >0 kağıdın sol üst yarısını bu oranda aydınlatır (origami katı).
@export var fold := 0.0:
	set(v): fold = v; queue_redraw()
@export var paper_seed := 1:
	set(v): paper_seed = v; _rebuild()
## Sadece bu kenarlar yırtık olur (diğerleri düz kesik). Sıra: üst, sağ, alt, sol.
@export var torn_edges := [true, true, true, true]:
	set(v): torn_edges = v; _rebuild()

## >0 ise sağ üst köşe bu kadar piksel içe katlanır (kulak kıvrığı).
@export var dog_ear := 0.0:
	set(v): dog_ear = v; _rebuild()
## >0 ise defter çizgileri (satır aralığı, piksel) ve solda kırmızı kenar çizgisi çizilir.
@export var ruled := 0.0:
	set(v): ruled = v; queue_redraw()
## >0 ise sol uçta bu genişlikte renkli bir kat bandı çizilir; üstüne band_text yazılır (seçenek numarası).
@export var band := 0.0:
	set(v): band = v; queue_redraw()
@export var band_color := Color("#8E3B3B"):
	set(v): band_color = v; queue_redraw()
@export var band_text := "":
	set(v): band_text = v; queue_redraw()
## Düğme altındayken: üzerine gelince kağıt bu renge döner (Color(0,0,0,0) = sadece açılır).
@export var hover_color := Color(0, 0, 0, 0)

var _paper := PackedVector2Array()
var _core := PackedVector2Array()
var _button: BaseButton


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_rebuild)
	var p := get_parent()
	if p is BaseButton:
		_button = p
		for sig in ["mouse_entered", "mouse_exited", "button_down", "button_up", "focus_entered", "focus_exited"]:
			_button.connect(sig, queue_redraw)
	_rebuild()


func _apply_tilt() -> void:
	pivot_offset = size / 2.0
	rotation = deg_to_rad(tilt_degrees)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	_apply_tilt()
	var rng := RandomNumberGenerator.new()
	rng.seed = paper_seed
	_paper = _outline(rng, tear, 0.0)
	rng.seed = paper_seed * 7 + 3
	_core = _outline(rng, tear * 1.25, tear * 0.45 + 1.0)
	queue_redraw()


## Dikdörtgen çevresinde, kenara dik sapmalarla yırtık bir çokgen üretir.
## Sapma bir rastgele yürüyüş + ince gürültüdür; köşelerde sıfıra iner ki çokgen kendini kesmesin.
func _outline(rng: RandomNumberGenerator, amp: float, grow: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var w := size.x
	var h := size.y
	if w < 4 or h < 4:
		return pts
	var corners := [Vector2(-grow, -grow), Vector2(w + grow, -grow), Vector2(w + grow, h + grow), Vector2(-grow, h + grow)]
	for e in range(4):
		var a: Vector2 = corners[e]
		var b: Vector2 = corners[(e + 1) % 4]
		var length := a.distance_to(b)
		var dir := (b - a) / length
		var outward := Vector2(dir.y, -dir.x)
		var n := maxi(2, int(length / step))
		var walk := 0.0
		var torn: bool = torn_edges[e] if e < torn_edges.size() else true
		# Kulak kıvrığı: üst kenar köşeden önce biter, sağ kenar köşeden sonra başlar.
		if dog_ear > 0.0 and e == 0:
			b -= dir * dog_ear
			length -= dog_ear
		elif dog_ear > 0.0 and e == 1:
			pts.append(a - Vector2(dog_ear, 0))
			a += dir * dog_ear
			length -= dog_ear
		for i in range(n):
			var t := float(i) / n
			var p := a + dir * length * t
			if torn and amp > 0.0:
				walk = clampf(walk * 0.7 + rng.randf_range(-1.0, 1.0) * 0.6, -1.0, 1.0)
				var jitter := walk * amp + rng.randf_range(-0.35, 0.35) * amp
				var taper := clampf(minf(t, 1.0 - t) * length / (amp * 4.0 + 1.0), 0.0, 1.0)
				p += outward * jitter * taper
			pts.append(p)
	return pts


func _draw() -> void:
	if _paper.size() < 3:
		return
	var lift := 0.0
	if _button:
		match _button.get_draw_mode():
			BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED:
				lift = -1.0
			BaseButton.DRAW_HOVER:
				lift = 1.0
	var col := paper_color
	if _button and _button.disabled:
		col = col.lerp(Color("#D6D2C8"), 0.6)
	elif lift > 0:
		col = hover_color if hover_color.a > 0.0 else col.lightened(0.06)
	var sh := shadow * (1.0 + 0.6 * lift) if lift >= 0 else shadow * 0.25
	var press := Vector2(0, 2) if lift < 0 else Vector2(0, -1.5 * lift)

	# yumuşak gölge: üç kat, giderek şeffaflaşan
	for k in range(3):
		var off := sh * (0.55 + 0.3 * k) + press
		var c := Color(0.08, 0.05, 0.03, shadow_alpha * (0.5 - 0.13 * k))
		draw_colored_polygon(_offset(_core, off), c)
	draw_colored_polygon(_offset(_core, press), core_color)
	draw_colored_polygon(_offset(_paper, press), col)
	var w := size.x
	var h := size.y
	if ruled > 0.0:
		var inset := tear + 3.0
		var y := inset + ruled * 1.6
		while y < h - inset:
			draw_line(Vector2(inset, y) + press, Vector2(w - inset, y) + press, Color(0.36, 0.52, 0.66, 0.22), 1.0)
			y += ruled
		draw_line(Vector2(inset + 26, inset) + press, Vector2(inset + 26, h - inset) + press, Color(0.72, 0.25, 0.22, 0.35), 1.2)
		var hy := inset + 26.0
		while hy < h - inset - 10:
			draw_circle(Vector2(inset + 11, hy) + press, 4.0, Color(0.16, 0.13, 0.2, 0.55))
			hy += 64.0
	if band > 0.0:
		var bi := tear * 0.5 + 1.0
		var bc := band_color
		if _button and _button.disabled:
			bc = bc.lerp(Color("#A9A398"), 0.75)
		var strip := PackedVector2Array([Vector2(bi, bi), Vector2(band, bi), Vector2(band - 9, h - bi), Vector2(bi, h - bi)])
		draw_colored_polygon(_offset(strip, press), bc)
		draw_colored_polygon(_offset(PackedVector2Array([Vector2(bi, bi), Vector2(band, bi), Vector2(bi, h - bi)]), press), Color(1, 1, 1, 0.13))
		draw_line(Vector2(band, bi) + press, Vector2(band - 9, h - bi) + press, Color(0, 0, 0, 0.25), 1.0, true)
		if band_text != "":
			var font := get_theme_default_font()
			var fs := 17
			var tw := font.get_string_size(band_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, Vector2((band - 6 - tw) / 2.0 + bi * 0.5, h / 2.0 + fs * 0.36) + press, band_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#FBF3E1"))
	if dog_ear > 0.0:
		var d := dog_ear
		var ear := PackedVector2Array([Vector2(w - d, 0), Vector2(w, d), Vector2(w - d, d)])
		draw_colored_polygon(_offset(ear, press + Vector2(-1.5, 2.0)), Color(0, 0, 0, 0.16))
		draw_colored_polygon(_offset(ear, press), col.lightened(0.35).lerp(core_color, 0.5))
		draw_line(Vector2(w - d, 0) + press, Vector2(w, d) + press, Color(0, 0, 0, 0.18), 1.0, true)
	if fold > 0.0:
		var i := tear + 2.0
		var facet := PackedVector2Array([Vector2(i, i), Vector2(w * 0.62, i), Vector2(w * 0.38, h - i), Vector2(i, h - i)])
		draw_colored_polygon(_offset(facet, press), Color(1, 1, 1, fold))
		draw_line(Vector2(w * 0.62, i) + press, Vector2(w * 0.38, h - i) + press, Color(0, 0, 0, fold * 0.5), 1.0, true)


func _offset(poly: PackedVector2Array, off: Vector2) -> PackedVector2Array:
	if off == Vector2.ZERO:
		return poly
	var out := PackedVector2Array()
	out.resize(poly.size())
	for i in range(poly.size()):
		out[i] = poly[i] + off
	return out
