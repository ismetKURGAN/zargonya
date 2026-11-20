class_name PaperPlaneView
extends Control
## Kağıt Uçak Yarışı sahnesi: okul bahçesi şeridi, metre çizgileri, rakip bayrakları ve uçağı atan
## kişi olarak oyuncunun kendi kağıt karakteri.
##
## Nişan (balık tutma mekaniği gibi): sağdaki dikey şeritte yeşil bölge sürekli değişen hızlarla
## gidip geliyor. Kağıt uçak imleci fareyi / parmağı izler (klavyede ↑↓ ya da Boşluk'u basılı tut).
## Uçak yeşilin içindeyken isabet çubuğu dolar, dışındayken boşalır. Çubuk dolunca ya da süre
## bitince karakter kolunu savurup uçağı fırlatır; isabet ne kadar yüksekse atış o kadar iyi.

signal thrown(distance: float)
signal phase_changed(phase: String)

const INK := Color("#2B2622")
const GROUND := Color("#D9C79E")
const GROUND_DARK := Color("#C4B083")
const SKY := Color("#E9F0EC")
const PAPER := Color("#FBF4E2")
const RED := Color("#8E3B3B")
const GREEN := Color("#7FA36F")
const GREEN_DARK := Color("#3F7A3A")
const COLORS := [Color("#4E8C88"), Color("#6B4E71"), Color("#B8674A")]
const RANGE_M := 32.0
const AIM_TIME := 7.0 # saniye; süre bitince eldeki isabetle atılır
const FILL_IN := 0.40 # içerdeyken saniyede dolma
const DRAIN_OUT := 0.28 # dışarıdayken saniyede boşalma
const START_METER := 0.3
const KEY_SPEED := 1.5 # klavyeyle imlecin hızı (şerit/sn)
const WINDUP_TIME := 0.45

var design := "sivri"
var wind := 0.0
var rivals: Array = []
var marks: Array = [] # oyuncunun önceki atışları (metre)
var rng: RandomNumberGenerator
var character: Texture2D: # oyuncunun kağıt karakteri (yoksa basit figür)
	set(t):
		character = t
		_sample_colors()
var sleeve := Color("#2E3B55")
var skin := Color("#E8C9A6")
var _arm := -1.2 # atan kolun açısı (radyan, 0 = ileri, eksi = yukarı)

var phase := "hazir" # hazir | nisan | atis | ucus | bekle
var meter := START_METER # isabet çubuğu 0-1
var quality := 0.0 # atışta kullanılan isabet
var marker := 0.5 # uçak imleci: 0 alt, 1 üst
var zone := 0.5 # yeşil bölgenin merkezi
var zone_size := 0.25
var inside := false
var angle := 30.0
var power := 0.0
var _zone_vel := 0.0
var _zone_target_vel := 0.0
var _zone_timer := 0.0
var _aim_t := 0.0
var _keyboard := false
var _t := 0.0
var _anim := 0.0 # atış animasyonu süresi
var _lean := 0.0 # karakterin eğimi (radyan; eksi = geriye)
var _path := PackedVector2Array()
var _shown := 0.0
var _result := 0.0
var _profile := {}
var _release_off := Vector2.ZERO


func _init() -> void:
	custom_minimum_size = Vector2(320, 270)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func start_throw() -> void:
	phase = "hazir"
	_t = 0.0
	_path = PackedVector2Array()
	_shown = 0.0
	_release_off = Vector2.ZERO
	meter = START_METER
	marker = 0.5
	zone = 0.5
	_zone_vel = 0.0
	_zone_timer = 0.0
	_profile = PaperPlane.aim_profile(design, wind)
	zone_size = float(_profile["zone"])
	phase_changed.emit(phase)
	queue_redraw()


## Tıklama / dokunma / Boşluk: hazırdaysa nişanı başlatır.
func press() -> void:
	if phase == "hazir":
		phase = "nisan"
		_aim_t = 0.0
		phase_changed.emit(phase)
		queue_redraw()


func is_aiming() -> bool:
	return phase == "nisan"


## Nişan şeridinin ekrandaki yeri (sağ kenarda dikey).
func track_rect() -> Rect2:
	var ground := size.y - 46.0
	return Rect2(size.x - 46.0, 30.0, 26.0, ground - 44.0)


## Ekran y'sini şerit değerine (0 alt, 1 üst) çevirir.
func value_at(y: float) -> float:
	var tr := track_rect()
	return clampf(1.0 - (y - tr.position.y) / tr.size.y, 0.0, 1.0)


## İmleci doğrudan bir değere koyar (fare / parmak / test botu).
func set_marker(v: float) -> void:
	marker = clampf(v, 0.0, 1.0)
	_keyboard = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		set_marker(value_at(event.position.y))
		return
	var hit: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if hit:
		accept_event()
		set_marker(value_at(event.position.y))
		press()


func _process(delta: float) -> void:
	_t += delta
	match phase:
		"hazir":
			_move_zone(delta * 0.5)
			_lean = lerpf(_lean, 0.0, delta * 6.0)
			_arm = lerpf(_arm, -1.2 + sin(_t * 2.0) * 0.08, delta * 6.0)
		"nisan":
			_aim_t += delta
			_read_keys(delta)
			_move_zone(delta)
			inside = absf(marker - zone) <= zone_size / 2.0
			meter = clampf(meter + (FILL_IN if inside else -DRAIN_OUT) * delta, 0.0, 1.0)
			# İsabet arttıkça karakter kolunu geriye alır (gerilir)
			_lean = lerpf(_lean, -0.05 - 0.13 * meter, delta * 5.0)
			# Kol geriye kurulur: isabet arttıkça başın arkasına doğru
			_arm = lerpf(_arm, -1.5 - 0.9 * meter, delta * 6.0)
			if meter >= 1.0 or meter <= 0.0 or _aim_t >= AIM_TIME:
				_release()
		"atis":
			_anim += delta
			var k := clampf(_anim / WINDUP_TIME, 0.0, 1.0)
			_lean = lerpf(-0.18 * maxf(quality, 0.3), 0.16, ease(k, 0.35))
			_arm = lerpf(-1.5 - 0.9 * quality, -0.25, ease(k, 0.3))
			if _anim >= WINDUP_TIME:
				# Uçak elden çıktığı yerden yola girsin: yolun başını ele bağlayan kayma
				_release_off = _figure()["hand"] - _to_screen(_path[0])
				phase = "ucus"
				phase_changed.emit(phase)
		"ucus":
			_lean = lerpf(_lean, 0.0, delta * 3.0)
			_arm = lerpf(_arm, 1.2, delta * 4.0)
			_shown += delta / PaperPlane.DT * 2.2
			if _shown >= _path.size() - 1:
				_shown = _path.size() - 1
				phase = "bekle"
				marks.append(_result)
				thrown.emit(_result)
		_:
			_lean = lerpf(_lean, 0.0, delta * 3.0)
			_arm = lerpf(_arm, 1.35, delta * 3.0)
	queue_redraw()


func _read_keys(delta: float) -> void:
	var up := Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W)
	var down := Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	if up or down:
		_keyboard = true
	if _keyboard:
		# Boşluk/↑ basılıyken yükselir, bırakınca yavaşça düşer (olta makarası gibi)
		var v := KEY_SPEED if up else (-KEY_SPEED if down else -KEY_SPEED * 0.6)
		marker = clampf(marker + v * delta, 0.0, 1.0)


## Yeşil bölge: her birkaç yüz milisaniyede yeni bir hız ve yön seçer, arada ani fırlar.
func _move_zone(delta: float) -> void:
	_zone_timer -= delta
	if _zone_timer <= 0.0:
		_zone_timer = rng.randf_range(0.35, 1.3) if rng else 0.8
		var sp := rng.randf_range(float(_profile["speed_min"]), float(_profile["speed_max"])) if rng else 0.4
		if rng and rng.randf() < float(_profile["dart"]):
			sp *= 1.9
			_zone_timer *= 0.5
		var dir := (-1.0 if rng.randf() < 0.5 else 1.0) if rng else 1.0
		# Kenara yakınsa içeri dön
		var half := zone_size / 2.0
		if zone < half + 0.12:
			dir = 1.0
		elif zone > 1.0 - half - 0.12:
			dir = -1.0
		_zone_target_vel = sp * dir
	_zone_vel = lerpf(_zone_vel, _zone_target_vel, minf(1.0, delta * 6.0))
	zone += _zone_vel * delta
	var h := zone_size / 2.0
	if zone < h or zone > 1.0 - h:
		zone = clampf(zone, h, 1.0 - h)
		_zone_vel = -_zone_vel * 0.5
		_zone_target_vel = -_zone_target_vel


func _release() -> void:
	quality = meter
	var p: Dictionary = PaperPlane.throw_params(design, quality, rng)
	angle = float(p["angle"])
	power = float(p["power"])
	var r: Dictionary = PaperPlane.simulate(design, angle, power, wind, rng)
	_path = r["points"]
	_result = r["distance"]
	_shown = 0.0
	_anim = 0.0
	phase = "atis"
	phase_changed.emit(phase)


func _px() -> float:
	return (size.x - 144.0) / RANGE_M


func _origin_x() -> float:
	return 88.0


func _to_screen(m: Vector2) -> Vector2:
	var ground := size.y - 46.0
	return Vector2(_origin_x() + m.x * _px(), ground - m.y * _px())


## Uçuş yolunun ekrandaki noktası: başta karakterin eline bağlı, yol ilerledikçe gerçek yola oturur.
func _path_point(i: int) -> Vector2:
	var fade := clampf(1.0 - float(i) / maxf(1.0, (_path.size() - 1) * 0.35), 0.0, 1.0)
	return _to_screen(_path[i]) + _release_off * fade * fade


## Karakterin ayakları, boyu ve uçağı tuttuğu el.
func _figure() -> Dictionary:
	var ground := size.y - 46.0
	var h := clampf(size.y * 0.62, 100.0, 200.0)
	var feet := Vector2(50.0, ground + 4.0)
	var shoulder := Vector2(h * 0.11, -h * 0.57)
	var hand_local := shoulder + Vector2.from_angle(_arm) * h * 0.27
	var hand := feet + hand_local.rotated(_lean)
	return { "feet": feet, "h": h, "hand": hand, "shoulder": shoulder, "hand_local": hand_local }


## Kolu karakterin kendi renkleriyle çizmek için gömlek ve ten rengini dokudan örnekler.
func _sample_colors() -> void:
	if character == null:
		return
	var img := character.get_image()
	if img == null or img.is_empty():
		return
	if img.is_compressed():
		img.decompress()
	var sz := img.get_size()
	var shirt := img.get_pixel(int(sz.x * 0.42), int(sz.y * 0.47))
	var face := img.get_pixel(int(sz.x * 0.5), int(sz.y * 0.22))
	if shirt.a > 0.5:
		sleeve = Color(shirt, 1.0)
	if face.a > 0.5:
		skin = Color(face, 1.0)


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
			draw_string(font, Vector2(x - 10, ground + 32), "%d m" % m, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(INK, 0.6))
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

	_draw_thrower()
	var fig := _figure()
	var hand: Vector2 = fig["hand"]
	if phase == "ucus" or phase == "bekle":
		var n := int(_shown)
		var trail := PackedVector2Array()
		for i in range(0, n + 1, 3):
			trail.append(_path_point(i))
		for i in range(trail.size() - 1):
			if i % 2 == 0:
				draw_line(trail[i], trail[i + 1], Color(INK, 0.35), 1.2)
		var p := _path_point(n)
		var prev := _path_point(maxi(0, n - 2))
		_draw_plane(p, (p - prev).angle() if p != prev else 0.0)
	else:
		# Uçak elde: nişanda hafifçe titrer, atışta öne savrulur
		var shake := Vector2(0, sin(_t * 24.0) * 1.2) if phase == "nisan" and not inside else Vector2.ZERO
		_draw_plane(hand + shake, -0.25 + _lean)
	_draw_track(font)
	# Rüzgâr oku
	var wt := PaperPlane.wind_text(wind)
	draw_string(font, Vector2(w / 2.0 - 60, 18), wt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	if absf(wind) >= 0.2:
		var ax := w / 2.0 - 90
		var len := 14.0 + absf(wind) * 16.0
		var sgn := signf(wind)
		draw_line(Vector2(ax - len / 2.0 * sgn, 13), Vector2(ax + len / 2.0 * sgn, 13), INK, 2)
		draw_colored_polygon(PackedVector2Array([Vector2(ax + len / 2.0 * sgn, 13), Vector2(ax + (len / 2.0 - 7) * sgn, 8), Vector2(ax + (len / 2.0 - 7) * sgn, 18)]), INK)
	var tip := ""
	match phase:
		"hazir":
			tip = "Dokun / tıkla: nişan al"
		"nisan":
			tip = "Uçağı yeşilin içinde tut!" if not inside else "Böyle devam…"
		"atis":
			tip = "Fırlat!" if quality >= 0.5 else "Eli titredi…"
	if tip != "":
		var tw := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var bx := Rect2((w - 60.0) / 2.0 - tw / 2.0, ground - 96, tw + 20, 26)
		draw_rect(bx, Color(PAPER, 0.92))
		draw_rect(bx, Color(INK, 0.3), false, 1.0)
		draw_string(font, Vector2(bx.position.x + 10, bx.position.y + 19), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GREEN_DARK if inside and phase == "nisan" else RED)


## Oyuncunun kendi kağıt karakteri: ayaklarından menteşeli bir kağıt kukla gibi geriye gerilir,
## sonra öne savrulur. Karakter dokusu yoksa basit bir figür çizilir.
func _draw_thrower() -> void:
	var fig := _figure()
	var feet: Vector2 = fig["feet"]
	var fh: float = fig["h"]
	# Gölge
	draw_set_transform(feet + Vector2(4, -2), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, fh * 0.17, Color(0, 0, 0, 0.12))
	draw_set_transform(feet, _lean, Vector2.ONE)
	if character:
		var ts := character.get_size()
		var fw := fh * ts.x / ts.y
		draw_texture_rect(character, Rect2(Vector2(-fw / 2.0, -fh), Vector2(fw, fh)), false)
	else:
		draw_rect(Rect2(Vector2(-7, -fh * 0.6), Vector2(14, fh * 0.35)), Color("#2E3B55"))
		draw_circle(Vector2(0, -fh * 0.68), fh * 0.07, Color("#E8C9A6"))
		draw_line(Vector2(-4, -fh * 0.25), Vector2(-5, 0), INK, 2)
		draw_line(Vector2(4, -fh * 0.25), Vector2(5, 0), INK, 2)
	# Atan kol: omuzdan çıkan kağıt kol (karakterin kendi gömlek rengiyle) ve el
	var shoulder: Vector2 = fig["shoulder"]
	var hand_local: Vector2 = fig["hand_local"]
	var dir := (hand_local - shoulder).normalized()
	var nrm := Vector2(-dir.y, dir.x)
	var aw := fh * 0.032
	var elbow := shoulder + (hand_local - shoulder) * 0.62
	var arm := PackedVector2Array([shoulder + nrm * aw, elbow + nrm * aw * 0.9, elbow - nrm * aw * 0.9, shoulder - nrm * aw])
	draw_colored_polygon(PackedVector2Array(Array(arm).map(func(v): return v + Vector2(1.5, 2))), Color(0, 0, 0, 0.18))
	draw_colored_polygon(arm, sleeve)
	draw_line(shoulder, elbow, Color(sleeve.darkened(0.25), 0.8), 1.0)
	var fore := PackedVector2Array([elbow + nrm * aw * 0.6, hand_local + nrm * aw * 0.55, hand_local - nrm * aw * 0.55, elbow - nrm * aw * 0.6])
	draw_colored_polygon(fore, skin)
	draw_circle(hand_local, aw * 0.8, skin.darkened(0.06))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Sağdaki nişan şeridi: hareketli yeşil bölge, uçak imleci ve isabet çubuğu.
func _draw_track(font: Font) -> void:
	var tr := track_rect()
	draw_rect(Rect2(tr.position + Vector2(2, 3), tr.size), Color(0, 0, 0, 0.15))
	draw_rect(tr, Color("#E3D6B6"))
	var active := phase == "hazir" or phase == "nisan"
	# Yeşil bölge
	var zh := zone_size * tr.size.y
	var zy := tr.position.y + (1.0 - zone) * tr.size.y - zh / 2.0
	var zc := GREEN if active else Color(GREEN, 0.35)
	if inside and phase == "nisan":
		zc = GREEN.lightened(0.15)
	draw_rect(Rect2(tr.position.x, zy, tr.size.x, zh), zc)
	draw_line(Vector2(tr.position.x, zy), Vector2(tr.end.x, zy), Color(GREEN_DARK, 0.6), 1.0)
	draw_line(Vector2(tr.position.x, zy + zh), Vector2(tr.end.x, zy + zh), Color(GREEN_DARK, 0.6), 1.0)
	draw_rect(tr, Color(INK, 0.45), false, 1.0)
	# Uçak imleci
	if active:
		var my := tr.position.y + (1.0 - marker) * tr.size.y
		draw_line(Vector2(tr.position.x - 4, my), Vector2(tr.end.x + 4, my), Color(INK, 0.5), 1.0)
		_draw_plane(Vector2(tr.get_center().x, my), 0.0, 0.62)
	# İsabet çubuğu (şeridin solunda ince dikey çubuk)
	var mb := Rect2(tr.position.x - 14, tr.position.y, 7, tr.size.y)
	draw_rect(mb, Color(INK, 0.12))
	var shown_meter := meter if active else quality
	var fill := mb.size.y * shown_meter
	var mc := RED.lerp(GREEN_DARK, shown_meter)
	draw_rect(Rect2(mb.position.x, mb.end.y - fill, mb.size.x, fill), mc)
	draw_rect(mb, Color(INK, 0.4), false, 1.0)
	# Kalan süre: şeridin üstünde küçük kum saati çizgisi
	if phase == "nisan":
		var left := 1.0 - _aim_t / AIM_TIME
		draw_line(Vector2(mb.position.x, tr.position.y - 8), Vector2(mb.position.x + (tr.end.x - mb.position.x) * left, tr.position.y - 8), Color(INK, 0.5), 3.0)
	var lbl := "İsabet %d%%" % int(round(shown_meter * 100))
	var lw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(font, Vector2(tr.end.x - lw, tr.end.y + 16), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)


func _draw_plane(at: Vector2, rot: float, scale_k := 1.0) -> void:
	var s := 15.0 * scale_k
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
