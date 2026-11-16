class_name OrigamiDeco
extends Control
## Küçük origami süsleri: turna, kayık, uçak. Birkaç üçgen yüzden oluşur; her yüz farklı tonda.

@export var kind := "crane":
	set(v): kind = v; queue_redraw()
@export var color := Color("#F3E7CC"):
	set(v): color = v; queue_redraw()
@export var flip := false:
	set(v): flip = v; queue_redraw()

## Her şekil: [ton, noktalar(0-1)] yüzleri. ton: -1 koyu … +1 açık.
const SHAPES := {
	"crane": [
		[-0.25, [Vector2(0.50, 0.55), Vector2(0.02, 0.30), Vector2(0.36, 0.62)]],
		[0.10, [Vector2(0.50, 0.55), Vector2(0.36, 0.62), Vector2(0.44, 0.96)]],
		[0.25, [Vector2(0.50, 0.55), Vector2(0.44, 0.96), Vector2(0.62, 0.62)]],
		[-0.10, [Vector2(0.50, 0.55), Vector2(0.62, 0.62), Vector2(0.98, 0.18)]],
		[0.30, [Vector2(0.36, 0.62), Vector2(0.50, 0.04), Vector2(0.62, 0.62), Vector2(0.50, 0.55)]],
		[-0.35, [Vector2(0.50, 0.04), Vector2(0.62, 0.62), Vector2(0.56, 0.50)]],
		[0.0, [Vector2(0.02, 0.30), Vector2(0.10, 0.44), Vector2(0.16, 0.37)]],
	],
	"boat": [
		[0.25, [Vector2(0.50, 0.08), Vector2(0.50, 0.62), Vector2(0.22, 0.62)]],
		[-0.15, [Vector2(0.50, 0.08), Vector2(0.78, 0.62), Vector2(0.50, 0.62)]],
		[0.05, [Vector2(0.02, 0.60), Vector2(0.50, 0.62), Vector2(0.26, 0.94)]],
		[-0.25, [Vector2(0.50, 0.62), Vector2(0.98, 0.60), Vector2(0.74, 0.94), Vector2(0.26, 0.94)]],
	],
	"plane": [
		[0.25, [Vector2(0.02, 0.42), Vector2(0.98, 0.10), Vector2(0.44, 0.58)]],
		[-0.30, [Vector2(0.44, 0.58), Vector2(0.98, 0.10), Vector2(0.50, 0.90)]],
		[0.0, [Vector2(0.50, 0.90), Vector2(0.98, 0.10), Vector2(0.62, 0.66)]],
		[-0.12, [Vector2(0.62, 0.66), Vector2(0.98, 0.10), Vector2(0.86, 0.80)]],
	],
}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(40, 34)


func _draw() -> void:
	var faces: Array = SHAPES.get(kind, [])
	for pass_i in range(2):
		for face in faces:
			var pts := PackedVector2Array()
			for p in face[1]:
				var q: Vector2 = p
				if flip:
					q.x = 1.0 - q.x
				pts.append(q * size + (Vector2(2, 3) if pass_i == 0 else Vector2.ZERO))
			var tone: float = face[0]
			var c := color.lightened(tone) if tone >= 0 else color.darkened(-tone)
			draw_colored_polygon(pts, Color(0, 0, 0, 0.14) if pass_i == 0 else c)
