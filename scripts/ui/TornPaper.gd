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
		col = col.lightened(0.06)
	var sh := shadow * (1.0 + 0.6 * lift) if lift >= 0 else shadow * 0.25
	var press := Vector2(0, 2) if lift < 0 else Vector2(0, -1.5 * lift)

	# yumuşak gölge: üç kat, giderek şeffaflaşan
	for k in range(3):
		var off := sh * (0.55 + 0.3 * k) + press
		var c := Color(0.08, 0.05, 0.03, shadow_alpha * (0.5 - 0.13 * k))
		draw_colored_polygon(_offset(_core, off), c)
	draw_colored_polygon(_offset(_core, press), core_color)
	draw_colored_polygon(_offset(_paper, press), col)
	if fold > 0.0:
		var w := size.x
		var h := size.y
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
