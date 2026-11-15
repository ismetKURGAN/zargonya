class_name BallotView
extends Control
## Oy pusulası çizimi: iki parti kutusu, mühür izleri, karalama. Sandık sayımı mini oyununda kullanılır.

const PAPER := Color("#F4ECD8")
const SHADE := Color("#D9CBA8")
const INK := Color("#3B3A46")
const STAMP := Color("#B23A32")

var ballot: Dictionary = {}:
	set(v):
		ballot = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(320, 170)


func _draw() -> void:
	var w := minf(size.x, 460.0)
	var h := size.y
	var o := Vector2((size.x - w) / 2.0, 0)
	var r := Rect2(o + Vector2(6, 6), Vector2(w - 12, h - 12))
	draw_rect(Rect2(r.position + Vector2(5, 6), r.size), Color(0, 0, 0, 0.18))
	draw_rect(r, PAPER)
	# katlanma izi ve kat gölgesi
	var mid := r.position.x + r.size.x / 2.0
	draw_rect(Rect2(Vector2(mid, r.position.y), Vector2(r.size.x / 2.0, r.size.y)), Color(SHADE, 0.35))
	draw_line(Vector2(mid, r.position.y), Vector2(mid, r.end.y), Color(SHADE.darkened(0.2), 0.8), 1.5)
	var font := get_theme_default_font()
	draw_string(font, r.position + Vector2(0, 22), "OY PUSULASI", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, INK)
	var names := ["İKTİDAR PARTİSİ", "MUHALEFET PARTİSİ"]
	var box_w := r.size.x / 2.0 - 24
	var boxes: Array = []
	for i in range(2):
		var b := Rect2(Vector2(r.position.x + 12 + i * (box_w + 24), r.position.y + 34), Vector2(box_w, r.size.y - 48))
		boxes.append(b)
		draw_rect(b, INK, false, 2.0)
		draw_string(font, b.position + Vector2(0, 20), names[i], HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 13, INK)
		draw_circle(b.get_center() + Vector2(0, 12), 22, Color(INK, 0.08))
	for s in ballot.get("stamps", []):
		var c0: Vector2 = boxes[0].get_center() + Vector2(0, 12)
		var c1: Vector2 = boxes[1].get_center() + Vector2(0, 12)
		var c := c0.lerp(c1, float(s))
		draw_arc(c, 24, 0, TAU, 40, Color(STAMP, 0.85), 4.0)
		draw_arc(c, 17, 0, TAU, 40, Color(STAMP, 0.6), 1.5)
		draw_string(font, c + Vector2(-24, 5), "EVET", HORIZONTAL_ALIGNMENT_CENTER, 48, 12, Color(STAMP, 0.9))
	if ballot.get("scribble", false):
		var p := r.position + Vector2(r.size.x * 0.18, r.size.y - 18)
		var pts := PackedVector2Array()
		for k in range(24):
			pts.append(p + Vector2(k * 9.0, sin(k * 1.3) * 5.0))
		draw_polyline(pts, Color("#2B4C8C"), 2.0)
		draw_string(font, p + Vector2(r.size.x * 0.45, -6), "Ahmet", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#2B4C8C"))
