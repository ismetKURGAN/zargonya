class_name CourageView
extends Control
## Cesaret mini oyunu: kalbin küt küt atıyor. İbre şeridin üstünde gidip geliyor; yeşil bölgedeyken
## tıkla. Üç denemede iki kez tutturursan cesaretini toplarsın. Her turda bölge daralır, ibre hızlanır.

signal finished(success: bool)

const INK := Color("#2B2622")
const RED := Color("#B23A32")
const ZONES := [0.30, 0.22, 0.15]
const SPEEDS := [0.75, 1.05, 1.4] # tur başına saniyedeki gidiş-geliş
const NEED := 2

var round_i := 0
var hits: Array = [] # her tur: true/false
var _t := 0.0
var _pos := 0.0
var _zone_center := 0.5
var _flash := 0.0
var _done := false
var rng: RandomNumberGenerator


func _init() -> void:
	custom_minimum_size = Vector2(320, 230)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	_new_zone()


func _new_zone() -> void:
	var w: float = ZONES[mini(round_i, ZONES.size() - 1)]
	_zone_center = rng.randf_range(w / 2.0 + 0.05, 1.0 - w / 2.0 - 0.05) if rng else 0.5


func busy() -> bool:
	return _done or _flash > 0.0


func press() -> void:
	if busy():
		return
	var w: float = ZONES[round_i]
	var ok := absf(_pos - _zone_center) <= w / 2.0
	hits.append(ok)
	Ses.play("kat" if ok else "olmadi", 0.0 if ok else -8.0)
	_flash = 0.55
	var good := hits.count(true)
	var bad := hits.count(false)
	if good >= NEED or bad > ZONES.size() - NEED:
		_done = true
		get_tree().create_timer(0.6).timeout.connect(func(): finished.emit(good >= NEED))
	else:
		round_i += 1
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed):
		accept_event()
		press()


func _process(delta: float) -> void:
	_t += delta
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0 and not _done:
			_new_zone()
	elif not _done:
		var sp: float = SPEEDS[round_i]
		_pos = 0.5 - 0.5 * cos(_t * TAU * sp)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var w := size.x
	draw_rect(Rect2(Vector2.ZERO, size), Color("#F6EEDB"))
	# Kağıt kalp: atış hızı tura göre artar
	var beat := 1.0 + 0.09 * maxf(0.0, sin(_t * TAU * (1.2 + round_i * 0.5))) ** 6
	var c := Vector2(w / 2.0, 70)
	var r := 26.0 * beat
	var heart := PackedVector2Array()
	for i in range(40):
		var a := TAU * i / 40.0
		var x := 16.0 * pow(sin(a), 3)
		var y := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
		heart.append(c + Vector2(x, y) * r / 16.0)
	draw_colored_polygon(heart, RED)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.3), c + Vector2(r, -r * 0.7), c + Vector2(0, r * 1.05)]), RED.darkened(0.15))
	draw_line(c + Vector2(0, -r * 0.3), c + Vector2(0, r * 1.0), Color(0, 0, 0, 0.2), 1.5)
	# Şerit
	var bar := Rect2(30, 140, w - 60, 26)
	draw_rect(Rect2(bar.position + Vector2(2, 3), bar.size), Color(0, 0, 0, 0.15))
	draw_rect(bar, Color("#E3D6B6"))
	var zw: float = ZONES[mini(round_i, ZONES.size() - 1)]
	var zone := Rect2(bar.position.x + (_zone_center - zw / 2.0) * bar.size.x, bar.position.y, zw * bar.size.x, bar.size.y)
	draw_rect(zone, Color("#7FA36F"))
	var nx := bar.position.x + _pos * bar.size.x
	var col := INK
	if _flash > 0.0 and not hits.is_empty():
		col = Color("#3F7A3A") if hits[-1] else RED
	draw_line(Vector2(nx, bar.position.y - 10), Vector2(nx, bar.end.y + 10), col, 4.0)
	draw_rect(bar, Color(INK, 0.4), false, 1.0)
	# Turlar
	for i in range(ZONES.size()):
		var p := Vector2(w / 2.0 - 40 + i * 40, 196)
		draw_circle(p, 11, Color("#E3D6B6"))
		if i < hits.size():
			draw_string(font, p + Vector2(-6, 6), "✓" if hits[i] else "✗", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#3F7A3A") if hits[i] else RED)
	var tip := "Yeşil bölgede tıkla (ya da Boşluk) · %d/%d tutturman lazım" % [NEED, ZONES.size()]
	var tw := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(font, Vector2((w - tw) / 2.0, 126), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#6B5B45"))
