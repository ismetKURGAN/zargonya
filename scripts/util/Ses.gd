class_name Ses
extends RefCounted
## Sfx autoload'una güvenli kısa yol: autoload yoksa (bazı test betiklerinde derleme sırası)
## sessizce hiçbir şey yapmaz. Görünümler ve efektler sesleri bunun üstünden çalar.


static func _node() -> Node:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null("Sfx")
	return null


static func play(sound: String, volume_db := 0.0, pitch_var := 0.06) -> void:
	var n := _node()
	if n:
		n.play(sound, volume_db, pitch_var)
