class_name CraneDrift
extends Control
## Arka planda yavaşça süzülen soluk origami turnalar ve kağıt uçaklar. Tıklamayı engellemez.

const COUNT := 6
var _birds: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.seed = 11
	for i in range(COUNT):
		var d := OrigamiDeco.new()
		d.kind = "crane" if i % 3 != 2 else "plane"
		d.color = Color("#F3E7CC")
		var s := _rng.randf_range(0.7, 1.5)
		d.size = Vector2(46, 38) * s
		d.modulate.a = _rng.randf_range(0.10, 0.2)
		d.flip = i % 2 == 1
		add_child(d)
		_birds.append({ "node": d, "speed": _rng.randf_range(10, 22) * (-1.0 if d.flip else 1.0), "y": _rng.randf(), "phase": _rng.randf() * TAU,
			"x": _rng.randf() })


func _process(delta: float) -> void:
	if size.x < 10:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for b in _birds:
		var n: OrigamiDeco = b["node"]
		b["x"] = fposmod(float(b["x"]) + float(b["speed"]) * delta / (size.x + 120.0), 1.0)
		n.position = Vector2(float(b["x"]) * (size.x + 120.0) - 60.0, float(b["y"]) * size.y * 0.9 + sin(t * 0.5 + float(b["phase"])) * 14.0)
		n.rotation = sin(t * 0.7 + float(b["phase"])) * 0.06
