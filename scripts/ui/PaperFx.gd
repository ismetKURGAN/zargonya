class_name PaperFx
extends Control
## Ekranın en üstünde duran efekt katmanı: uçuşan stat etiketleri, kağıt konfeti, mühür, zar,
## kopan takvim yaprağı ve deftere uçan kağıt uçak. Hiçbiri tıklamayı engellemez (zar kartı hariç).

signal dice_done

const INK := Color("#2B2622")
const LIGHT := Color("#FBF3E1")
const SHEET := Color("#FBF4E2")
const CONFETTI := [Color("#8E3B3B"), Color("#D2A03A"), Color("#4E8C88"), Color("#2E3B55"), Color("#B8674A"), Color("#6B4E71"), Color("#F3E7CC")]
const GOOD := Color("#3F7A3A")
const BAD := Color("#8E3B3B")

var _rng := RandomNumberGenerator.new()
var _chip_slots := {} # aynı noktadan art arda çıkan etiketler üst üste binmesin
var _dice_card: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 50


## Küçük kağıt etiket: belirdiği yerden yukarı süzülür ve kaybolur.
func chip(at: Vector2, text: String, color: Color, big := false) -> void:
	var key := Vector2i(int(at.x / 40), int(at.y / 40))
	var slot: int = _chip_slots.get(key, 0)
	_chip_slots[key] = slot + 1
	get_tree().create_timer(0.5).timeout.connect(func(): _chip_slots[key] = maxi(0, int(_chip_slots.get(key, 1)) - 1))
	var fs := 22 if big else 15
	var font := get_theme_default_font()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 22
	var h := fs + 14.0
	var p := TornPaper.new()
	p.paper_color = color
	p.tear = 2.5
	p.shadow = Vector2(2, 3)
	p.shadow_alpha = 0.25
	p.tilt_degrees = _rng.randf_range(-4, 4)
	p.paper_seed = _rng.randi() % 1000
	p.size = Vector2(w, h)
	p.pivot_offset = p.size / 2.0
	p.position = at - p.size / 2.0 + Vector2(0, -slot * (h + 2))
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", LIGHT if color.get_luminance() < 0.55 else INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = p.size
	p.add_child(l)
	add_child(p)
	p.scale = Vector2(0.2, 0.2)
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(p, "position:y", p.position.y - 10, 0.22)
	tw.tween_interval(0.55 if not big else 1.1)
	tw.tween_property(p, "position:y", p.position.y - (46 if not big else 70), 0.6).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(p, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(p.queue_free)


## Kağıt konfeti: renkli kırpıntılar havaya fırlar, dönerek düşer.
func confetti(at: Vector2, n := 30, spread := 1.0) -> void:
	Ses.play("konfeti")
	for i in range(n):
		var bit := Polygon2D.new()
		var s := _rng.randf_range(5, 10)
		bit.polygon = PackedVector2Array([Vector2(-s, -s * 0.6), Vector2(s, -s * 0.4), Vector2(s * 0.7, s * 0.6), Vector2(-s * 0.8, s * 0.5)])
		bit.color = CONFETTI[_rng.randi() % CONFETTI.size()]
		bit.position = at
		bit.rotation = _rng.randf() * TAU
		add_child(bit)
		var ang := _rng.randf_range(-PI * 0.92, -PI * 0.08)
		var speed := _rng.randf_range(180, 420) * spread
		var peak := at + Vector2(cos(ang), sin(ang)) * speed * 0.45
		var land := peak + Vector2(_rng.randf_range(-60, 60), _rng.randf_range(160, 320))
		var t := _rng.randf_range(1.1, 1.8)
		var tw := bit.create_tween()
		tw.tween_property(bit, "position", peak, t * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(bit, "position", land, t * 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(bit, "modulate:a", 0.0, t * 0.35).set_delay(t * 0.35)
		var spin := bit.create_tween()
		spin.tween_property(bit, "rotation", bit.rotation + _rng.randf_range(-12, 12), t)
		var flip := bit.create_tween().set_loops(4)
		flip.tween_property(bit, "scale:y", -1.0, t / 8.0)
		flip.tween_property(bit, "scale:y", 1.0, t / 8.0)
		tw.tween_callback(bit.queue_free)


## Lastik mühür: büyük ve eğik iner, yerine oturur, sonra solar.
func stamp(center: Vector2, text: String, color: Color, hold := 0.9) -> void:
	var font := get_theme_default_font()
	var fs := 34
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 36
	var box := _Stamp.new()
	box.text = text
	box.color = color
	box.font_size = fs
	box.size = Vector2(w, fs + 26)
	box.pivot_offset = box.size / 2.0
	box.position = center - box.size / 2.0
	box.rotation = deg_to_rad(-11)
	box.scale = Vector2(2.4, 2.4)
	box.modulate.a = 0.0
	add_child(box)
	var tw := box.create_tween()
	tw.tween_property(box, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(box, "modulate:a", 1.0, 0.1)
	tw.tween_callback(Ses.play.bind("muhur"))
	tw.tween_property(box, "scale", Vector2(1.06, 1.06), 0.05)
	tw.tween_property(box, "scale", Vector2.ONE, 0.08)
	tw.tween_interval(hold)
	tw.tween_property(box, "modulate:a", 0.0, 0.35)
	tw.tween_callback(box.queue_free)


## Zar kartı: sayı hızla döner, yavaşlar ve atılan sayıda durur; şans çubuğunda işaret yerine oturur,
## ardından mühür basılır. Bitince (ya da karta tıklanınca) dice_done yayılır.
func dice(center: Vector2, title: String, chance: int, roll: int, success: bool) -> void:
	if is_instance_valid(_dice_card):
		_dice_card.queue_free()
	var card := _DiceCard.new()
	card.title = title
	card.chance = chance
	card.final_roll = roll
	card.size = Vector2(340, 190)
	card.pivot_offset = card.size / 2.0
	card.position = center - card.size / 2.0
	card.scale = Vector2(0.3, 0.05)
	add_child(card)
	_dice_card = card
	var finished := [false]
	var finish := func():
		if finished[0]:
			return
		finished[0] = true
		card.shown_roll = roll
		card.marker = roll
		card.landed = true
		card.queue_redraw()
		stamp(center + Vector2(0, 18), "BAŞARILI" if success else "BAŞARISIZ", GOOD if success else BAD, 0.55)
		Ses.play("basari" if success else "olmadi")
		if success:
			confetti(center, 18, 0.7)
		var out := card.create_tween()
		out.tween_interval(0.9)
		out.tween_property(card, "modulate:a", 0.0, 0.25)
		out.tween_callback(func():
			card.queue_free()
			dice_done.emit())
	card.skip.connect(finish)
	Ses.play("zar")
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2(1, 0.05), 0.12)
	tw.tween_property(card, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Dönen sayı: başta hızlı, sona doğru yavaşlayan adımlar.
	var t := 0.0
	var steps := 16
	for i in range(steps):
		var r := _rng.randi_range(1, 100) if i < steps - 1 else roll
		var dt := 0.03 + 0.012 * i
		t += dt
		tw.tween_callback(func():
			card.shown_roll = r
			card.marker = r
			card.queue_redraw()).set_delay(dt)
	tw.tween_callback(finish).set_delay(0.12)


## Takvim yaprağı: köşedeki küçük kağıt kopar ve dönerek düşer.
func page_flip(at: Vector2, label: String, delay := 0.0) -> void:
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(Ses.play.bind("sayfa"))
	else:
		Ses.play("sayfa")
	var p := TornPaper.new()
	p.paper_color = SHEET
	p.tear = 2.0
	p.shadow = Vector2(2, 3)
	p.shadow_alpha = 0.25
	p.paper_seed = _rng.randi() % 1000
	p.size = Vector2(70, 58)
	p.pivot_offset = Vector2(6, 4)
	p.position = at
	p.modulate.a = 0.0
	var top := ColorRect.new()
	top.color = BAD
	top.size = Vector2(70, 14)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(top)
	var l := Label.new()
	l.text = label
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 12)
	l.size = Vector2(70, 44)
	p.add_child(l)
	add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(p, "modulate:a", 1.0, 0.05)
	tw.tween_interval(0.12)
	tw.tween_property(p, "rotation", deg_to_rad(_rng.randf_range(18, 34)), 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "position", at + Vector2(_rng.randf_range(10, 50), 120), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(p, "rotation", deg_to_rad(_rng.randf_range(60, 110)), 0.45)
	tw.parallel().tween_property(p, "modulate:a", 0.0, 0.3).set_delay(0.15)
	tw.tween_callback(p.queue_free)


## Kapanan olay kağıdı: önce ortadan katlanır, küçülür, kağıt uçağa dönüşüp hedefe (deftere) uçar.
func fold_away(rect: Rect2, to: Vector2) -> void:
	Ses.play("kat")
	var p := TornPaper.new()
	p.paper_color = SHEET
	p.tear = 4.0
	p.shadow = Vector2(4, 6)
	p.paper_seed = 125
	p.size = rect.size
	p.position = rect.position
	p.pivot_offset = rect.size / 2.0
	p.fold = 0.04
	add_child(p)
	var center := rect.get_center()
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2(1.0, 0.06), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "scale", Vector2(0.06, 0.06), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		p.queue_free()
		plane(center, to))


func plane(from: Vector2, to: Vector2) -> void:
	Ses.play("vuss", -6.0)
	var pl := OrigamiDeco.new()
	pl.kind = "plane"
	pl.color = SHEET
	pl.flip = to.x < from.x
	pl.size = Vector2(46, 34)
	pl.pivot_offset = pl.size / 2.0
	pl.position = from - pl.size / 2.0
	pl.scale = Vector2(0.3, 0.3)
	add_child(pl)
	var mid := (from + to) / 2.0 + Vector2(0, -120)
	var tw := pl.create_tween()
	tw.tween_property(pl, "scale", Vector2.ONE, 0.15)
	tw.tween_method(func(t: float):
		var a := from.lerp(mid, t)
		var b := mid.lerp(to, t)
		var pos := a.lerp(b, t)
		var ahead := a.lerp(b, minf(t + 0.05, 1.0))
		pl.position = pos - pl.size / 2.0
		if ahead != pos:
			pl.rotation = (ahead - pos).angle() - (PI if pl.flip else 0.0),
		0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(pl, "modulate:a", 0.0, 0.15)
	tw.tween_callback(pl.queue_free)


class _Stamp:
	extends Control
	var text := ""
	var color := Color.RED
	var font_size := 32

	func _draw() -> void:
		var r := Rect2(Vector2(3, 3), size - Vector2(6, 6))
		draw_rect(r, Color(color, 0.08))
		draw_rect(r, color, false, 4.0)
		draw_rect(r.grow(-6), color, false, 1.5)
		var font := get_theme_default_font()
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, Vector2((size.x - w) / 2.0, size.y / 2.0 + font_size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


class _DiceCard:
	extends Control
	signal skip
	var title := ""
	var chance := 50
	var final_roll := 50
	var shown_roll := 0
	var marker := 0
	var landed := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
			accept_event()
			skip.emit()

	func _draw() -> void:
		var font := get_theme_default_font()
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(0, 0, 0, 0.25))
		draw_rect(r, Color("#FBF4E2"))
		draw_rect(r, Color("#C4B38A"), false, 2.0)
		draw_rect(Rect2(0, 0, size.x, 34), Color("#2E3B55"))
		var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(font, Vector2((size.x - tw) / 2.0, 23), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#FBF3E1"))
		# Zar yüzü: origami kutu
		var c := Vector2(size.x / 2.0, 84)
		var d := 34.0
		var face := PackedVector2Array([c + Vector2(-d, -d), c + Vector2(d, -d), c + Vector2(d, d), c + Vector2(-d, d)])
		draw_colored_polygon(PackedVector2Array([c + Vector2(-d, -d), c + Vector2(-d + 8, -d - 8), c + Vector2(d + 8, -d - 8), c + Vector2(d, -d)]), Color("#E4D5AE"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(d, -d), c + Vector2(d + 8, -d - 8), c + Vector2(d + 8, d - 8), c + Vector2(d, d)]), Color("#C9B184"))
		draw_colored_polygon(face, Color("#FFFDF4"))
		draw_polyline(face + PackedVector2Array([face[0]]), Color("#2B2622"), 2.0)
		var n := str(shown_roll)
		var col := Color("#2B2622")
		if landed:
			col = Color("#3F7A3A") if final_roll <= chance else Color("#8E3B3B")
		var nw := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		draw_string(font, Vector2(c.x - nw / 2.0, c.y + 12), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, col)
		# Şans şeridi: 1..şans kazandırır
		var bar := Rect2(24, 140, size.x - 48, 14)
		var cut := bar.position.x + bar.size.x * chance / 100.0
		draw_rect(Rect2(bar.position, Vector2(cut - bar.position.x, bar.size.y)), Color("#7FA36F"))
		draw_rect(Rect2(Vector2(cut, bar.position.y), Vector2(bar.end.x - cut, bar.size.y)), Color("#C98A7C"))
		draw_rect(bar, Color("#2B2622", 0.4), false, 1.0)
		var mx := bar.position.x + bar.size.x * clampf(marker / 100.0, 0.0, 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(mx - 7, bar.position.y - 10), Vector2(mx + 7, bar.position.y - 10), Vector2(mx, bar.position.y + 2)]), Color("#2B2622"))
		var hint := "%d ve altı kazanır" % chance
		var hw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, Vector2((size.x - hw) / 2.0, 176), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#6B5B45"))
