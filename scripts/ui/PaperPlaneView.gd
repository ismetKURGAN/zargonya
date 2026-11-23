class_name PaperPlaneView
extends Control
## Kağıt Uçak Yarışı sahnesi: kâğıttan tepeler, rüzgârda sallanan kağıt ağaçlar, okul bahçesi şeridi,
## rakip bayrakları ve uçağı elinde tutan oyuncunun kendi kağıt karakteri.
##
## Nişan (balık tutma mekaniği gibi): sağdaki dikey kağıt şeritte yeşil bölge, hızı sürekli değişen
## yumuşak bir dalgayla süzülür; arada birden fırlar. Kağıt uçak imleci fareyi / parmağı izler
## (klavyede Boşluk/↑ basılı tut, bırakınca düşer). Uçak yeşilin içindeyken isabet dolar, dışarıdayken
## boşalır. Dolunca ya da süre bitince uçak elden çıkar; isabet ne kadar yüksekse atış o kadar iyi.

signal thrown(distance: float)
signal phase_changed(phase: String)

const INK := Color("#2B2622")
const PAPER := Color("#FBF4E2")
const RED := Color("#8E3B3B")
const GREEN := Color("#7FA36F")
const GREEN_DARK := Color("#3F7A3A")
const SKY_TOP := Color("#DCE9E6")
const SKY_LOW := Color("#F3EEDD")
const HILL_FAR := Color("#B9CDB4")
const HILL_NEAR := Color("#9DBB92")
const GROUND := Color("#D9C79E")
const GROUND_DARK := Color("#C4B083")
const COLORS := [Color("#4E8C88"), Color("#6B4E71"), Color("#B8674A")]
const RANGE_M := 32.0
const AIM_TIME := 7.0 # saniye; süre bitince eldeki isabetle atılır
const FILL_IN := 0.38 # içerdeyken saniyede dolma
const DRAIN_OUT := 0.18 # dışarıdayken saniyede boşalma
const START_METER := 0.35
const GRACE := 1.2 # ilk saniyelerde isabet düşmez: parmağını şeride getirmeye vakit
const KEY_SPEED := 1.5 # klavyeyle imlecin hızı (şerit/sn)
const RELEASE_TIME := 0.3

var design := "sivri"
var wind := 0.0
var rivals: Array = []
var marks: Array = [] # oyuncunun önceki atışları (metre)
var rng: RandomNumberGenerator
var character: Texture2D # oyuncunun kağıt karakteri (yoksa basit figür)

var phase := "hazir" # hazir | nisan | atis | ucus | bekle
var meter := START_METER # isabet çubuğu 0-1
var quality := 0.0 # atışta kullanılan isabet
var marker := 0.5 # uçak imleci (yumuşatılmış): 0 alt, 1 üst
var zone := 0.5 # yeşil bölgenin merkezi
var zone_size := 0.25
var inside := false
var angle := 30.0
var power := 0.0
var _target := 0.5 # imlecin gitmek istediği yer (fare / parmak)
var _wave := 0.0 # yeşil bölgenin dalga zamanı (hızı sürekli değişir)
var _phases := [0.0, 0.0, 0.0, 0.0]
var _dart := 0.0 # ani fırlama hızı (söner)
var _aim_t := 0.0
var _keyboard := false
var _t := 0.0
var _anim := 0.0
var _path := PackedVector2Array()
var _shown := 0.0
var _result := 0.0
var _profile := {}
var _release_off := Vector2.ZERO
var _sparkle := 0.0 # yeşile girince kısa parıltı
var _trees: Array = [] # [x oranı, boy, renk tonu]
var _hill_seed := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(320, 280)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_build_scenery()


func _build_scenery() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4711
	_hill_seed = r.randf() * 10.0
	_trees.clear()
	for i in range(7):
		_trees.append([0.18 + i * 0.105 + r.randf_range(-0.03, 0.03), r.randf_range(0.7, 1.15), r.randf_range(-0.08, 0.08)])


func start_throw() -> void:
	phase = "hazir"
	_t = 0.0
	_path = PackedVector2Array()
	_shown = 0.0
	_release_off = Vector2.ZERO
	meter = START_METER
	marker = 0.5
	_target = 0.5
	zone = 0.5
	_dart = 0.0
	_profile = PaperPlane.aim_profile(design, wind)
	zone_size = float(_profile["zone"])
	for i in range(_phases.size()):
		_phases[i] = rng.randf() * TAU if rng else i * 1.7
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
	return Rect2(size.x - 46.0, 34.0, 26.0, ground - 50.0)


## Ekran y'sini şerit değerine (0 alt, 1 üst) çevirir.
func value_at(y: float) -> float:
	var tr := track_rect()
	return clampf(1.0 - (y - tr.position.y) / tr.size.y, 0.0, 1.0)


## İmlecin hedefini koyar (fare / parmak / test botu); imleç oraya yumuşakça süzülür.
func set_marker(v: float) -> void:
	_target = clampf(v, 0.0, 1.0)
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
	_sparkle = maxf(0.0, _sparkle - delta * 2.5)
	match phase:
		"hazir":
			_move_zone(delta * 0.6)
			marker = lerpf(marker, _target, minf(1.0, delta * 14.0))
		"nisan":
			_aim_t += delta
			_read_keys(delta)
			marker = lerpf(marker, _target, minf(1.0, delta * 20.0))
			_move_zone(delta)
			var was := inside
			inside = absf(marker - zone) <= zone_size / 2.0
			if inside and not was:
				_sparkle = 1.0
				Ses.play("tik", -6.0, 0.15)
			var drain := DRAIN_OUT if _aim_t > GRACE else 0.0
			meter = clampf(meter + (FILL_IN if inside else -drain) * delta, 0.0, 1.0)
			# İsabet sıfırlansa da süre bitene kadar toparlamak mümkün
			if meter >= 1.0 or _aim_t >= AIM_TIME:
				_release()
		"atis":
			_anim += delta
			if _anim >= RELEASE_TIME:
				_release_off = _hand() - _to_screen(_path[0])
				phase = "ucus"
				phase_changed.emit(phase)
		"ucus":
			_shown += delta / PaperPlane.DT * 2.2
			if _shown >= _path.size() - 1:
				_shown = _path.size() - 1
				phase = "bekle"
				marks.append(_result)
				thrown.emit(_result)
	queue_redraw()


func _read_keys(delta: float) -> void:
	var up := Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W)
	var down := Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	if up or down:
		_keyboard = true
	if _keyboard:
		# Boşluk/↑ basılıyken yükselir, bırakınca yavaşça düşer (olta makarası gibi)
		var v := KEY_SPEED if up else (-KEY_SPEED if down else -KEY_SPEED * 0.6)
		_target = clampf(_target + v * delta, 0.0, 1.0)
		marker = _target


## Yeşil bölge: üç farklı frekanslı dalganın toplamı üzerinde süzülür. Dalganın akış hızı da kendi
## yavaş dalgasıyla sürekli değişir (bazen tembel, bazen telaşlı). Arada bir ani fırlama eklenir.
func _move_zone(delta: float) -> void:
	var smin := float(_profile.get("speed_min", 0.2))
	var smax := float(_profile.get("speed_max", 0.8))
	var mood := 0.5 + 0.5 * sin(_t * 0.43 + _phases[3])
	_wave += delta * lerpf(smin, smax, mood * mood) * 2.2
	if rng and rng.randf() < float(_profile.get("dart", 0.15)) * delta * 0.9:
		_dart = (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.8, 1.4)
	_dart = lerpf(_dart, 0.0, minf(1.0, delta * 3.0))
	var half := zone_size / 2.0
	var span := 0.5 - half - 0.02
	var raw := 0.55 * sin(_wave + _phases[0]) + 0.3 * sin(_wave * 1.73 + _phases[1]) + 0.15 * sin(_wave * 3.1 + _phases[2])
	var target_zone := 0.5 + raw * span
	zone = clampf(lerpf(zone, target_zone, minf(1.0, delta * 8.0)) + _dart * delta, half, 1.0 - half)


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
	Ses.play("vuss", 0.0 if quality >= 0.5 else -6.0)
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


func _fig_h() -> float:
	return clampf(size.y * 0.58, 100.0, 190.0)


func _feet() -> Vector2:
	return Vector2(48.0, size.y - 42.0)


## Uçağı tutan el: karakterin sağ eli hizası.
func _hand() -> Vector2:
	var h := _fig_h()
	return _feet() + Vector2(h * 0.2, -h * 0.33)


func _draw() -> void:
	var font := get_theme_default_font()
	var w := size.x
	var ground := size.y - 46.0
	_draw_backdrop(w, ground)
	_draw_field(font, w, ground)
	_draw_thrower()
	if phase == "ucus" or phase == "bekle":
		var n := int(_shown)
		# İz: uçağın arkasında solan kesik çizgi
		var trail := PackedVector2Array()
		for i in range(0, n + 1, 3):
			trail.append(_path_point(i))
		for i in range(trail.size() - 1):
			if i % 2 == 0:
				var fade := 0.12 + 0.3 * float(i) / maxf(1.0, trail.size())
				draw_line(trail[i], trail[i + 1], Color(INK, fade), 1.3)
		var p := _path_point(n)
		var prev := _path_point(maxi(0, n - 2))
		var rot := (p - prev).angle() if p != prev else 0.0
		var flap := 1.0
		if phase == "ucus":
			rot += sin(_t * 17.0) * 0.06 # kağıdın havadaki titreşimi
			flap = 0.75 + 0.25 * absf(cos(_t * 9.0))
		_draw_plane(p, rot, 1.0, flap)
	else:
		# Uçak elde; nişan sırasında yeşilin dışındaysan el hafifçe titrer, atışta uçak öne kayar
		var shake := Vector2.ZERO
		if phase == "nisan" and not inside:
			shake = Vector2(sin(_t * 31.0), cos(_t * 27.0)) * 1.3
		if phase == "atis":
			var k := ease(_anim / RELEASE_TIME, 0.4)
			shake = Vector2(k * 14.0, -k * 6.0)
		_draw_plane(_hand() + shake, -0.18, 1.0, 1.0)
	_draw_track(font)
	_draw_wind(font, w)
	_draw_tip(font, w, ground)


## Gökyüzü, kağıt güneş, iki kat kağıt tepe ve rüzgârda sallanan ağaçlar.
func _draw_backdrop(w: float, ground: float) -> void:
	var bands := 6
	for i in range(bands):
		var y0 := ground * i / bands
		draw_rect(Rect2(0, y0, w, ground / bands + 1), SKY_TOP.lerp(SKY_LOW, float(i) / (bands - 1)))
	# Güneş: kat izli kağıt daire
	var sun := Vector2(w * 0.62, 46)
	draw_circle(sun + Vector2(2, 3), 19, Color(0, 0, 0, 0.06))
	draw_circle(sun, 19, Color("#F2C870"))
	draw_colored_polygon(PackedVector2Array([sun, sun + Vector2(19, 0).rotated(-0.6), sun + Vector2(19, 0).rotated(0.9)]), Color("#E8B85A"))
	# Bulutlar: rüzgâr yönünde kayan kağıt bulutlar
	for i in range(3):
		var cx := fposmod(60.0 + i * w / 3.0 + _t * (wind * 18.0 + 3.0), w + 80.0) - 40.0
		var cy := 26.0 + i * 15.0
		for c in [[Vector2(0, 0), 13.0], [Vector2(15, 3), 10.0], [Vector2(-14, 4), 9.0]]:
			draw_circle(Vector2(cx, cy) + c[0] + Vector2(1.5, 2), c[1], Color(0, 0, 0, 0.04))
			draw_circle(Vector2(cx, cy) + c[0], c[1], Color(1, 1, 1, 0.92))
	# Tepeler
	for layer in range(2):
		var col := HILL_FAR if layer == 0 else HILL_NEAR
		var base := ground - (34.0 if layer == 0 else 14.0)
		var amp := 22.0 if layer == 0 else 14.0
		var pts := PackedVector2Array([Vector2(0, ground)])
		var steps := 24
		for i in range(steps + 1):
			var x := w * i / steps
			var y := base - amp * (0.6 + 0.4 * sin(x * (0.011 + layer * 0.006) + _hill_seed + layer * 2.0)) - amp * 0.3 * sin(x * 0.031 + layer)
			pts.append(Vector2(x, y))
		pts.append(Vector2(w, ground))
		var shadow := PackedVector2Array()
		for p in pts:
			shadow.append(p + Vector2(0, -3))
		draw_colored_polygon(shadow, col.lightened(0.18))
		draw_colored_polygon(pts, col)
	# Kağıt ağaçlar (sap + katlanmış taç), rüzgârla eğilir
	for tr in _trees:
		var x: float = float(tr[0]) * (w - 60.0)
		var hgt: float = 34.0 * float(tr[1])
		var sway := sin(_t * 1.6 + x * 0.05) * 0.04 + wind * 0.05
		var foot := Vector2(x, ground - 6.0)
		var top := foot + Vector2(0, -hgt).rotated(sway)
		draw_line(foot, top, Color("#7A5A3C"), 3.0)
		var crown := HILL_NEAR.darkened(0.12 + float(tr[2]))
		var r := hgt * 0.42
		var center := top + Vector2(0, -r * 0.4)
		var poly := PackedVector2Array()
		for k in range(6):
			poly.append(center + Vector2(r, 0).rotated(TAU * k / 6.0 + sway) * Vector2(1.0, 1.15))
		draw_colored_polygon(poly, crown)
		draw_colored_polygon(PackedVector2Array([poly[0], poly[1], poly[2], center]), crown.lightened(0.12))


## Okul bahçesi zemini, metre çizgileri, çimen tutamları, rakip bayrakları ve önceki atışların izi.
func _draw_field(font: Font, w: float, ground: float) -> void:
	draw_rect(Rect2(0, ground, w, size.y - ground), GROUND)
	var edge := PackedVector2Array()
	for i in range(41):
		edge.append(Vector2(w * i / 40.0, ground - 1.5 + sin(i * 2.7) * 1.5))
	edge.append(Vector2(w, ground + 6))
	edge.append(Vector2(0, ground + 6))
	draw_colored_polygon(edge, GROUND_DARK)
	for i in range(18):
		var gx := fposmod(i * 61.0 + 17.0, w)
		var sw := sin(_t * 2.0 + i) * 1.5 + wind * 2.0
		for k in range(3):
			draw_line(Vector2(gx + k * 3.0, ground + 1), Vector2(gx + k * 3.0 + sw + (k - 1) * 2.0, ground - 7.0 - (k % 2) * 3.0), Color("#7E9A6A"), 1.4)
	var m := 0
	while m <= int(RANGE_M):
		var x := _to_screen(Vector2(m, 0)).x
		if m % 5 == 0:
			draw_line(Vector2(x, ground + 6), Vector2(x, ground + 16), Color(INK, 0.45), 1.5)
			draw_string(font, Vector2(x - 10, ground + 32), "%d m" % m, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(INK, 0.6))
		else:
			draw_line(Vector2(x, ground + 6), Vector2(x, ground + 10), Color(INK, 0.25), 1.0)
		m += 1
	for i in range(rivals.size()):
		var r: Dictionary = rivals[i]
		var x := _to_screen(Vector2(float(r["distance"]), 0)).x
		var col: Color = COLORS[i % COLORS.size()]
		var top := ground - 34.0 - (i % 2) * 14.0
		var flap := sin(_t * 5.0 + i) * 2.0 + wind * 3.0
		draw_line(Vector2(x, ground), Vector2(x, top), INK, 1.5)
		draw_colored_polygon(PackedVector2Array([Vector2(x, top), Vector2(x + 16, top + 5 + flap * 0.3), Vector2(x + 2, top + 10)]), col)
		draw_string(font, Vector2(x + 3, top - 3), String(r["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col.darkened(0.2))
	for i in range(marks.size()):
		var x := _to_screen(Vector2(float(marks[i]), 0)).x
		draw_line(Vector2(x - 6, ground - 6), Vector2(x + 6, ground + 6), RED, 2.5)
		draw_line(Vector2(x + 6, ground - 6), Vector2(x - 6, ground + 6), RED, 2.5)
		draw_string(font, Vector2(x - 14, ground - 10), "%.1f m" % marks[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RED)


## Oyuncunun kendi kağıt karakteri; kıpırdamadan durur, uçak elinde.
func _draw_thrower() -> void:
	var feet := _feet()
	var fh := _fig_h()
	draw_set_transform(feet + Vector2(4, -1), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, fh * 0.17, Color(0, 0, 0, 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if character:
		var ts := character.get_size()
		var fw := fh * ts.x / ts.y
		draw_texture_rect(character, Rect2(feet + Vector2(-fw / 2.0, -fh), Vector2(fw, fh)), false)
	else:
		draw_rect(Rect2(feet + Vector2(-7, -fh * 0.6), Vector2(14, fh * 0.35)), Color("#2E3B55"))
		draw_circle(feet + Vector2(0, -fh * 0.68), fh * 0.07, Color("#E8C9A6"))
		draw_line(feet + Vector2(-4, -fh * 0.25), feet + Vector2(-5, 0), INK, 2)
		draw_line(feet + Vector2(4, -fh * 0.25), feet + Vector2(5, 0), INK, 2)


## Sağdaki nişan şeridi: kâğıt şerit, süzülen yeşil bölge, uçak imleci ve isabet çubuğu.
func _draw_track(font: Font) -> void:
	var tr := track_rect()
	var active := phase == "hazir" or phase == "nisan"
	draw_rect(Rect2(tr.position + Vector2(3, 4), tr.size), Color(0, 0, 0, 0.13))
	draw_rect(tr, Color("#EFE4C8"))
	for i in range(1, 8):
		var y := tr.position.y + tr.size.y * i / 8.0
		draw_line(Vector2(tr.position.x + 4, y), Vector2(tr.end.x - 4, y), Color(INK, 0.07), 1.0)
	var zh := zone_size * tr.size.y
	var zy := tr.position.y + (1.0 - zone) * tr.size.y - zh / 2.0
	var zc := GREEN if active else Color(GREEN, 0.35)
	if inside and phase == "nisan":
		zc = GREEN.lightened(0.12 + 0.2 * _sparkle)
	var zr := Rect2(tr.position.x + 1, zy, tr.size.x - 2, zh)
	draw_rect(zr, zc)
	# Katlanmış kâğıt izi: açık üçgen
	draw_colored_polygon(PackedVector2Array([zr.position, Vector2(zr.end.x, zr.position.y), Vector2(zr.position.x, zr.position.y + zr.size.y * 0.45)]), Color(1, 1, 1, 0.12))
	draw_line(Vector2(zr.position.x, zy), Vector2(zr.end.x, zy), Color(GREEN_DARK, 0.6), 1.0)
	draw_line(Vector2(zr.position.x, zy + zh), Vector2(zr.end.x, zy + zh), Color(GREEN_DARK, 0.6), 1.0)
	draw_rect(tr, Color(INK, 0.4), false, 1.0)
	if active:
		var my := tr.position.y + (1.0 - marker) * tr.size.y
		if _sparkle > 0.0:
			draw_circle(Vector2(tr.get_center().x, my), 10.0 + 10.0 * (1.0 - _sparkle), Color(GREEN.lightened(0.4), _sparkle * 0.5))
		_draw_plane(Vector2(tr.get_center().x, my), sin(_t * 3.0) * 0.08, 0.62, 1.0)
	var mb := Rect2(tr.position.x - 14, tr.position.y, 7, tr.size.y)
	draw_rect(mb, Color(INK, 0.1))
	var shown_meter := meter if active else quality
	var fill := mb.size.y * shown_meter
	draw_rect(Rect2(mb.position.x, mb.end.y - fill, mb.size.x, fill), RED.lerp(GREEN_DARK, shown_meter))
	draw_rect(mb, Color(INK, 0.35), false, 1.0)
	if phase == "nisan":
		var left := 1.0 - _aim_t / AIM_TIME
		draw_line(Vector2(mb.position.x, tr.position.y - 9), Vector2(mb.position.x + (tr.end.x - mb.position.x) * left, tr.position.y - 9), Color(INK, 0.5), 3.0)
	var lbl := "İsabet %d%%" % int(round(shown_meter * 100))
	var lw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(font, Vector2(tr.end.x - lw, tr.end.y + 16), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)


func _draw_wind(font: Font, w: float) -> void:
	var wt := PaperPlane.wind_text(wind)
	draw_string(font, Vector2(w / 2.0 - 60, 18), wt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	if absf(wind) >= 0.2:
		var ax := w / 2.0 - 90
		var len := 14.0 + absf(wind) * 16.0
		var sgn := signf(wind)
		draw_line(Vector2(ax - len / 2.0 * sgn, 13), Vector2(ax + len / 2.0 * sgn, 13), INK, 2)
		draw_colored_polygon(PackedVector2Array([Vector2(ax + len / 2.0 * sgn, 13), Vector2(ax + (len / 2.0 - 7) * sgn, 8), Vector2(ax + (len / 2.0 - 7) * sgn, 18)]), INK)


func _draw_tip(font: Font, w: float, ground: float) -> void:
	var tip := ""
	match phase:
		"hazir":
			tip = "Dokun / tıkla: nişan al"
		"nisan":
			tip = "Uçağı yeşilin içinde tut!" if not inside else "Böyle devam…"
		"atis":
			tip = "Fırlat!" if quality >= 0.5 else "Eli titredi…"
	if tip == "":
		return
	var tw := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var bx := Rect2((w - 60.0) / 2.0 - tw / 2.0, ground - 110, tw + 20, 26)
	draw_rect(Rect2(bx.position + Vector2(2, 3), bx.size), Color(0, 0, 0, 0.08))
	draw_rect(bx, Color(PAPER, 0.95))
	draw_rect(bx, Color(INK, 0.25), false, 1.0)
	draw_string(font, Vector2(bx.position.x + 10, bx.position.y + 19), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GREEN_DARK if inside and phase == "nisan" else RED)


## Kağıt uçak: iki kanat yüzü ve gövde katı. flap: kanat açıklığı (uçuşta çırpınır).
func _draw_plane(at: Vector2, rot: float, scale_k := 1.0, flap := 1.0) -> void:
	var s := 15.0 * scale_k
	var wide := 1.5 if design == "genis" else 1.0
	var tr := Transform2D(rot, at)
	var nose: Vector2 = tr * (Vector2(1.0, 0.0) * s)
	var tail: Vector2 = tr * (Vector2(-0.45, 0.0) * s)
	var wing_t: Vector2 = tr * (Vector2(-0.8, -0.55 * wide * flap) * s)
	var wing_b: Vector2 = tr * (Vector2(-0.8, 0.5 * wide * flap) * s)
	var keel: Vector2 = tr * (Vector2(-0.7, 0.16) * s)
	var sh := Vector2(1.5, 2.5)
	draw_colored_polygon(PackedVector2Array([nose + sh, wing_t + sh, tail + sh, wing_b + sh]), Color(0, 0, 0, 0.12))
	draw_colored_polygon(PackedVector2Array([nose, wing_t, tail]), PAPER)
	draw_colored_polygon(PackedVector2Array([nose, tail, wing_b]), Color("#E2D6B8"))
	draw_colored_polygon(PackedVector2Array([nose, tail, keel]), Color("#CDBF9E"))
	draw_polyline(PackedVector2Array([nose, wing_t, tail, wing_b, nose]), Color(INK, 0.55), 1.0)
	draw_line(nose, tail, Color(INK, 0.35), 1.0)
