class_name PaperBar
extends Control
## Kağıt şerit gösterge: açık renkli bir oluk ve içinde katlanarak ilerleyen renkli şerit.
## Şeridin ucu origami katı gibi geriye kıvrılır. ProgressBar ile aynı `value` / `max_value` arayüzü.

@export var max_value := 100.0:
	set(v): max_value = v; queue_redraw()
@export var value := 0.0:
	set(v): value = v; queue_redraw()
@export var color := Color("#4E8C88"):
	set(v): color = v; queue_redraw()
@export var track := Color("#E3D6B6"):
	set(v): track = v; queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(40, 14)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 6 or h < 4:
		return
	var slant := h * 0.45
	# Oluk: hafif eğik kesilmiş kağıt şerit ve iç gölgesi
	var groove := PackedVector2Array([Vector2(slant, 0), Vector2(w, 0), Vector2(w - slant, h), Vector2(0, h)])
	draw_colored_polygon(groove, track)
	draw_polyline(PackedVector2Array([Vector2(0, h), Vector2(slant, 0), Vector2(w, 0)]), Color(0, 0, 0, 0.22), 1.0, true)
	draw_polyline(PackedVector2Array([Vector2(w, 0), Vector2(w - slant, h), Vector2(0, h)]), Color(1, 1, 1, 0.5), 1.0, true)
	var ratio := clampf(value / maxf(max_value, 0.001), 0.0, 1.0)
	if ratio <= 0.0:
		return
	var fw := maxf((w - slant) * ratio, 3.0)
	var fill := PackedVector2Array([Vector2(slant, 0), Vector2(slant + fw, 0), Vector2(fw, h), Vector2(0, h)])
	draw_colored_polygon(fill, color)
	# Üst yarı aydınlık yüz, alt yarı gölgeli yüz
	draw_colored_polygon(PackedVector2Array([Vector2(slant, 0), Vector2(slant + fw, 0), Vector2(slant * 0.5 + fw, h * 0.5), Vector2(slant * 0.5, h * 0.5)]), Color(1, 1, 1, 0.16))
	# Uçtaki geri kıvrım
	if ratio < 0.985 and fw > h:
		var tip := PackedVector2Array([Vector2(slant + fw, 0), Vector2(fw, h), Vector2(fw - h * 0.55, h * 0.35)])
		draw_colored_polygon(tip, color.darkened(0.28))
		draw_line(Vector2(slant + fw, 0), Vector2(fw, h), Color(0, 0, 0, 0.25), 1.0, true)
