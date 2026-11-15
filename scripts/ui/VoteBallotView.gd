class_name VoteBallotView
extends Control
## Oy kabinindeki pusula: dört parti kutusu, dokunulan yere düşen "EVET" mührü.

signal stamped(point: Vector2)

const PAPER := Color("#F4ECD8")
const SHADE := Color("#D9CBA8")
const INK := Color("#3B3A46")
const STAMP := Color("#B23A32")

var order: Array = [0, 1, 2, 3]
var stamp_pos := Vector2(-1, -1)
var stamp_scale := 1.0:
	set(v):
		stamp_scale = v
		queue_redraw()
var locked := false


func _init() -> void:
	custom_minimum_size = Vector2(320, 230)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func paper_rect() -> Rect2:
	var w := minf(size.x, 480.0)
	return Rect2(Vector2((size.x - w) / 2.0 + 6, 6), Vector2(w - 12, size.y - 12))


func _gui_input(event: InputEvent) -> void:
	if locked:
		return
	var press: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if press and paper_rect().has_point(event.position):
		accept_event()
		stamped.emit(event.position)


func put_stamp(p: Vector2) -> void:
	stamp_pos = p
	locked = true
	stamp_scale = 1.8
	create_tween().tween_property(self, "stamp_scale", 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func clear_stamp() -> void:
	stamp_pos = Vector2(-1, -1)
	locked = false
	queue_redraw()


func _draw() -> void:
	var r := paper_rect()
	draw_rect(Rect2(r.position + Vector2(5, 6), r.size), Color(0, 0, 0, 0.18))
	draw_rect(r, PAPER)
	var mid := r.position.y + r.size.y / 2.0 + VoteBallot.HEADER / 2.0
	draw_rect(Rect2(Vector2(r.position.x, mid), Vector2(r.size.x, r.end.y - mid)), Color(SHADE, 0.3))
	draw_line(Vector2(r.position.x, mid), Vector2(r.end.x, mid), Color(SHADE.darkened(0.2), 0.7), 1.0)
	var font := get_theme_default_font()
	draw_string(font, r.position + Vector2(0, 23), "OY PUSULASI — mührü tek kutuya bas", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, INK)
	var rects := VoteBallot.cell_rects(r)
	for k in range(rects.size()):
		var c: Rect2 = rects[k]
		var party: Dictionary = VoteBallot.PARTIES[order[k]]
		draw_rect(c, INK, false, 2.0)
		var col := Color(party["color"])
		var e := c.position + Vector2(24, c.size.y / 2.0)
		_emblem(String(party["emblem"]), e, minf(16.0, c.size.y * 0.28), col)
		draw_string(font, Vector2(c.position.x + 44, c.position.y + c.size.y / 2.0 + 5), String(party["name"]),
			HORIZONTAL_ALIGNMENT_LEFT, c.size.x - 50, 13, INK)
	if stamp_pos.x >= 0:
		var rad := VoteBallot.STAMP_RADIUS * stamp_scale
		draw_arc(stamp_pos, rad, 0, TAU, 40, Color(STAMP, 0.85), 4.0)
		draw_arc(stamp_pos, rad * 0.72, 0, TAU, 40, Color(STAMP, 0.6), 1.5)
		draw_string(font, stamp_pos + Vector2(-rad, 4), "EVET", HORIZONTAL_ALIGNMENT_CENTER, rad * 2, int(11 * stamp_scale), Color(STAMP, 0.9))


func _emblem(kind: String, c: Vector2, s: float, col: Color) -> void:
	match kind:
		"gunes":
			for i in range(8):
				var a := i * TAU / 8.0
				draw_line(c + Vector2.from_angle(a) * s * 0.6, c + Vector2.from_angle(a) * s, col, 2.0)
			draw_circle(c, s * 0.45, col)
		"yildiz":
			var pts := PackedVector2Array()
			for i in range(10):
				pts.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5.0) * (s if i % 2 == 0 else s * 0.42))
			draw_colored_polygon(pts, col)
		"yaprak":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.6, 0), c + Vector2(0, s), c + Vector2(-s * 0.6, 0)]), col)
			draw_line(c + Vector2(0, -s * 0.8), c + Vector2(0, s * 0.8), PAPER, 1.5)
		"kus":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.2), c + Vector2(0, s * 0.35), c + Vector2(s, -s * 0.5), c + Vector2(0, -s * 0.05)]), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, s * 0.35), c + Vector2(s * 0.25, s * 0.8), c + Vector2(-s * 0.15, s * 0.3)]), col.darkened(0.25))
