class_name FoldPuzzleView
extends Control
## Kat Bulmacası tahtası. Altta renk paleti; bir renk seçip bir üçgene dokununca bölge,
## dokunulan yerden dalga gibi yayılarak (her üçgen kendi ekseninde katlanarak) yeni renge döner.

signal moved
signal finished(solved: bool)

const INK := Color("#2B2622")
const PALETTE_H := 58.0
const FLIP := 0.22 # bir üçgenin katlanma süresi
const STEP := 0.035 # dalganın bir üçgenden ötekine geçme süresi

var puzzle: FoldPuzzle
var selected := 0
var _anim := {} # üçgen -> [eski renk, başlangıç zamanı]
var _clock := 0.0
var _busy_until := 0.0
var _done := false
var _hover := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(320, 260)


func setup(p: FoldPuzzle) -> void:
	puzzle = p
	selected = 0
	_anim.clear()
	_done = false
	resized.connect(_fit)
	_fit()
	queue_redraw()


func _fit() -> void:
	if puzzle == null:
		return
	var s := _side_for(size.x)
	var h := s * sqrt(3.0) / 2.0 * puzzle.rows + PALETTE_H + 10.0
	if absf(custom_minimum_size.y - h) > 1.0:
		custom_minimum_size.y = h


func _side_for(width: float) -> float:
	return clampf(minf((width - 8.0) / ((puzzle.cols + 1) / 2.0), 330.0 / (puzzle.rows * sqrt(3.0) / 2.0)), 26.0, 90.0)


func _side() -> float:
	return _side_for(size.x)


func _origin() -> Vector2:
	var s := _side()
	var w := (puzzle.cols + 1) / 2.0 * s
	return Vector2((size.x - w) / 2.0, 4.0)


func tri_points(i: int) -> PackedVector2Array:
	var s := _side()
	var hh := s * sqrt(3.0) / 2.0
	var r := i / puzzle.cols
	var c := i % puzzle.cols
	var o := _origin() + Vector2(c * s / 2.0, r * hh)
	if puzzle.is_up(i):
		return PackedVector2Array([o + Vector2(0, hh), o + Vector2(s, hh), o + Vector2(s / 2.0, 0)])
	return PackedVector2Array([o, o + Vector2(s, 0), o + Vector2(s / 2.0, hh)])


func tri_at(p: Vector2) -> int:
	for i in range(puzzle.size()):
		if Geometry2D.is_point_in_polygon(p, tri_points(i)):
			return i
	return -1


func _palette_rect(k: int) -> Rect2:
	var n := puzzle.ncolors
	var w := 62.0
	var gap := 14.0
	var total := n * w + (n - 1) * gap
	var y := size.y - PALETTE_H + 6.0
	return Rect2(Vector2((size.x - total) / 2.0 + k * (w + gap), y), Vector2(w, PALETTE_H - 14.0))


func busy() -> bool:
	return _clock < _busy_until or _done


## Bir hamle yapar (dokunma ya da test). Geçersizse false.
func tap(i: int, col: int) -> bool:
	if puzzle == null or busy() or puzzle.moves >= puzzle.par:
		return false
	var before := puzzle.colors[i] if i >= 0 and i < puzzle.size() else -1
	var reg := puzzle.play(i, col)
	if reg.is_empty():
		return false
	Ses.play("kat")
	var far := 0
	for x in reg.keys():
		_anim[x] = [before, _clock + int(reg[x]) * STEP]
		far = maxi(far, int(reg[x]))
	_busy_until = _clock + far * STEP + FLIP
	moved.emit()
	if puzzle.solved() or puzzle.moves >= puzzle.par:
		_done = true
		var ok := puzzle.solved()
		get_tree().create_timer(far * STEP + FLIP + 0.15).timeout.connect(func(): finished.emit(ok))
	return true


func _gui_input(event: InputEvent) -> void:
	if puzzle == null:
		return
	if event is InputEventMouseMotion:
		var h := tri_at(event.position)
		if h != _hover:
			_hover = h
			queue_redraw()
		return
	var press: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if not press:
		return
	accept_event()
	for k in range(puzzle.ncolors):
		if _palette_rect(k).grow(4).has_point(event.position):
			selected = k
			queue_redraw()
			return
	var i := tri_at(event.position)
	if i >= 0:
		tap(i, selected)


func _process(delta: float) -> void:
	_clock += delta
	if not _anim.is_empty():
		for x in _anim.keys():
			if _clock > float(_anim[x][1]) + FLIP:
				_anim.erase(x)
		queue_redraw()


func _draw() -> void:
	if puzzle == null:
		return
	var s := _side()
	var hh := s * sqrt(3.0) / 2.0
	var board := Rect2(_origin(), Vector2((puzzle.cols + 1) / 2.0 * s, hh * puzzle.rows))
	draw_rect(Rect2(board.position + Vector2(4, 6), board.size), Color(0, 0, 0, 0.22))
	var hover_region := {}
	if _hover >= 0 and not busy():
		hover_region = puzzle.region(_hover)
	for i in range(puzzle.size()):
		var pts := tri_points(i)
		var col: Color = FoldPuzzle.PALETTE[puzzle.colors[i]]
		var squash := 1.0
		if _anim.has(i):
			var t := clampf((_clock - float(_anim[i][1])) / FLIP, 0.0, 1.0)
			if t < 0.5:
				col = FoldPuzzle.PALETTE[int(_anim[i][0])] if int(_anim[i][0]) >= 0 else col
			squash = absf(cos(t * PI))
			col = col.darkened((1.0 - squash) * 0.35)
		# Kağıt dokusu: yukarı bakan yüzler ışık alır, aşağı bakanlar gölgede
		col = col.lightened(0.07) if puzzle.is_up(i) else col.darkened(0.06)
		if hover_region.has(i):
			col = col.lightened(0.12)
		if squash < 0.999:
			var c := (pts[0] + pts[1] + pts[2]) / 3.0
			for k in range(3):
				pts[k] = Vector2(c.x + (pts[k].x - c.x) * squash, pts[k].y)
		draw_colored_polygon(pts, col)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(0, 0, 0, 0.10), 1.0, true)
	draw_rect(board, Color(0, 0, 0, 0.25), false, 1.5)
	# Palet: kağıt renk kartelaları
	var font := get_theme_default_font()
	for k in range(puzzle.ncolors):
		var r := _palette_rect(k)
		var lift := Vector2(0, -5) if k == selected else Vector2.ZERO
		draw_rect(Rect2(r.position + Vector2(2, 4), r.size), Color(0, 0, 0, 0.22))
		draw_rect(Rect2(r.position + lift, r.size), FoldPuzzle.PALETTE[k])
		draw_colored_polygon(PackedVector2Array([r.position + lift + Vector2(r.size.x - 14, 0), r.position + lift + Vector2(r.size.x, 0), r.position + lift + Vector2(r.size.x, 14)]), Color(1, 1, 1, 0.35))
		if k == selected:
			draw_rect(Rect2(r.position + lift, r.size).grow(3), INK, false, 2.5)
			var name: String = FoldPuzzle.PALETTE_NAMES[k]
			var nw := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var tc := INK if FoldPuzzle.PALETTE[k].get_luminance() > 0.5 else Color("#FBF3E1")
			draw_string(font, r.position + lift + Vector2((r.size.x - nw) / 2.0, r.size.y / 2.0 + 5), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tc)
