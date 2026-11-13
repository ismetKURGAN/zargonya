extends Control

## Ana menü arka planı: dünya hali sahneleri yavaşça yakınlaşarak birbirine geçer,
## fare ile hafif kayar (sahte derinlik); kenarlarda üç kat yırtık kağıt çerçeve var.

const SCENES := [
	["pastel", "Pastel Diorama", "Ülke huzurlu; evler bile uçmak istiyor."],
	["kriz", "Gri Yırtık Harita", "Kriz yılları; ülke ortadan yarıldı."],
	["altin", "Lacivert ve Altın", "Terazi hep aynı kefeye eğik."],
	["kalabalik", "Kalabalık Origami", "Meydanlar dolu, ipler başkasının elinde."],
]
const HOLD := 7.0
const FADE := 1.6
const PARALLAX := 18.0
## Çerçeve katları (arkadan öne): renk, derinlik (kısa kenarın oranı), yırtık genliği.
const FRAME_LAYERS := [
	[Color("#2E3B55"), 0.085, 10.0],
	[Color("#B8674A"), 0.06, 8.0],
	[Color("#EAD9B5"), 0.038, 7.0],
]

var _images: Array[TextureRect] = []
var _textures: Array = []
var _index := 0
var _time := 0.0
var _mouse := Vector2.ZERO
var _frame: Array = []
var caption_title: Label
var caption_text: Label
var _caption: Control
var _frame_layer: Control


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in SCENES:
		_textures.append(load("res://assets/scenes/%s.jpg" % s[0]))
	for i in range(2):
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		_images.append(tr)
	_index = randi() % SCENES.size()
	_images[0].texture = _textures[_index]
	_images[1].modulate.a = 0.0
	var frame_layer := Control.new()
	frame_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame_layer.draw.connect(func(): draw_frame(frame_layer))
	add_child(frame_layer)
	_frame_layer = frame_layer
	_build_caption()
	resized.connect(_layout)
	_layout()


func _build_caption() -> void:
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", _margin_box(22, 12, 26, 14))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := TornPaper.new()
	paper.paper_color = Color("#EAD9B5")
	paper.tilt_degrees = -2.0
	paper.fold = 0.06
	paper.paper_seed = 11
	tag.add_child(paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	tag.add_child(box)
	caption_title = Label.new()
	caption_title.add_theme_font_size_override("font_size", 17)
	caption_title.add_theme_color_override("font_color", Color("#2E3B55"))
	caption_text = Label.new()
	caption_text.add_theme_font_size_override("font_size", 13)
	caption_text.add_theme_color_override("font_color", Color("#5A4A36"))
	box.add_child(caption_title)
	box.add_child(caption_text)
	caption_title.text = SCENES[_index][1]
	caption_text.text = SCENES[_index][2]
	add_child(tag)
	_caption = tag


static func _margin_box(l: int, t: int, r: int, b: int) -> StyleBoxEmpty:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = l
	sb.content_margin_top = t
	sb.content_margin_right = r
	sb.content_margin_bottom = b
	return sb


func current_scene() -> Array:
	return SCENES[_index]


func _layout() -> void:
	for tr in _images:
		tr.size = size * 1.12
		tr.pivot_offset = tr.size / 2.0
	_build_frame()
	_place_images()
	if _caption:
		var short := minf(size.x, size.y)
		_caption.reset_size()
		_caption.position = Vector2(short * 0.1, size.y - short * 0.1 - _caption.size.y)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	var target := Vector2.ZERO
	if size.x > 0:
		target = (get_local_mouse_position() / size - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	_mouse = _mouse.lerp(target, clampf(delta * 3.0, 0.0, 1.0))
	if _time >= HOLD:
		_time = 0.0
		_next_scene()
	_place_images()
	_frame_layer.queue_redraw()


func _place_images() -> void:
	var zoom := 1.0 + 0.04 * (_time / HOLD)
	for i in range(_images.size()):
		var tr := _images[i]
		var z := zoom if i == 0 else 1.0 + 0.04 * maxf(0.0, _time - (HOLD - FADE)) / HOLD
		tr.scale = Vector2(z, z)
		tr.position = (size - tr.size) / 2.0 - _mouse * PARALLAX


func _next_scene() -> void:
	_index = (_index + 1) % SCENES.size()
	var front := _images[0]
	var back := _images[1]
	back.texture = _textures[_index]
	back.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(back, "modulate:a", 1.0, FADE)
	tw.tween_callback(func():
		front.texture = back.texture
		front.modulate.a = 1.0
		back.modulate.a = 0.0)
	if caption_title:
		caption_title.text = SCENES[_index][1]
		caption_text.text = SCENES[_index][2]


## Her kat için dört kenar şeridi: dış kenar düz, iç kenar yırtık.
func _build_frame() -> void:
	_frame.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var short := minf(size.x, size.y)
	for layer in FRAME_LAYERS:
		var depth := float(layer[1]) * short
		var amp: float = layer[2]
		var strips := []
		strips.append(_strip(rng, Vector2(0, 0), Vector2(size.x, 0), depth, amp))
		strips.append(_strip(rng, Vector2(size.x, 0), Vector2(size.x, size.y), depth, amp))
		strips.append(_strip(rng, Vector2(size.x, size.y), Vector2(0, size.y), depth, amp))
		strips.append(_strip(rng, Vector2(0, size.y), Vector2(0, 0), depth, amp))
		_frame.append([layer[0], strips])


func _strip(rng: RandomNumberGenerator, a: Vector2, b: Vector2, depth: float, amp: float) -> Array:
	var length := a.distance_to(b)
	if length < 1.0:
		return []
	var dir := (b - a) / length
	var inward := Vector2(-dir.y, dir.x)
	var edge := PackedVector2Array()
	var core := PackedVector2Array()
	var n := maxi(2, int(length / 9.0))
	var walk := 0.0
	for i in range(n + 1):
		var t := float(i) / n
		walk = clampf(walk * 0.75 + rng.randf_range(-1.0, 1.0) * 0.5, -1.0, 1.0)
		var big := sin(t * TAU * 1.5 + depth) * 0.6
		var d := depth + (walk + big) * amp + rng.randf_range(-0.3, 0.3) * amp
		var p := a + dir * length * t
		edge.append(p + inward * d)
		core.append(p + inward * (d + amp * 0.5 + 1.5 + rng.randf() * amp * 0.4))
	var paper := PackedVector2Array([a - dir * depth * 3.0 - inward * (PARALLAX + 6.0)])
	paper.append_array(edge)
	paper.append(b + dir * depth * 3.0 - inward * (PARALLAX + 6.0))
	var core_poly := PackedVector2Array([a - dir * depth * 3.0 - inward * (PARALLAX + 6.0)])
	core_poly.append_array(core)
	core_poly.append(b + dir * depth * 3.0 - inward * (PARALLAX + 6.0))
	return [paper, core_poly, inward]


## Çerçeve resimlerin üstünde ayrı bir katmanda çizilir; öndeki (ince) katlar fareyle daha çok kayar.
func draw_frame(canvas: CanvasItem) -> void:
	var shift := -_mouse * PARALLAX * 0.2
	for layer in _frame:
		var col: Color = layer[0]
		for strip in layer[1]:
			if strip.is_empty():
				continue
			var inward: Vector2 = strip[2]
			for k in range(3):
				var c := Color(0.06, 0.04, 0.02, 0.22 - 0.06 * k)
				canvas.draw_colored_polygon(_shift(strip[1], inward * (3.0 + 4.0 * k) + Vector2(2, 4) + shift), c)
			canvas.draw_colored_polygon(_shift(strip[1], shift), Color("#FBF6EA"))
			canvas.draw_colored_polygon(_shift(strip[0], shift), col)
		shift *= 1.8


func _shift(poly: PackedVector2Array, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(poly.size())
	for i in range(poly.size()):
		out[i] = poly[i] + off
	return out
