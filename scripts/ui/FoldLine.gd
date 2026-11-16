class_name FoldLine
extends Control
## Origami şemalarındaki kat çizgisi: "vadi" katı kesik çizgi, "dağ" katı çizgi-nokta.

@export var mountain := false:
	set(v): mountain = v; queue_redraw()
@export var color := Color(0.36, 0.28, 0.18, 0.55):
	set(v): color = v; queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(0, 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var y := size.y / 2.0
	var x := 2.0
	while x < size.x - 2.0:
		var dash := minf(9.0, size.x - 2.0 - x)
		draw_line(Vector2(x, y), Vector2(x + dash, y), color, 1.4)
		x += 9.0 + 5.0
		if mountain and x < size.x - 4.0:
			draw_circle(Vector2(x, y), 1.1, color)
			x += 6.0
