class_name MoonGlyph
extends RefCounted
## 붉은 초승달 문양이 커지며 번쩍이다 사라진다. 큰 기술의 배경과 폭발 파편에 쓴다.

const Z: int = -2


## 초승달은 tilt_deg만큼 기울고, 커지면서 옅어진다. flip이 -1이면 좌우를 뒤집는다.
static func spawn(host: Node, at: Vector2, radius: float, color: Color, life: float, tilt_deg: float = 0.0, flip: int = 1, grow: float = 1.4) -> void:
	var moon := Polygon2D.new()
	moon.polygon = MoonShape.crescent(radius)
	moon.color = color
	moon.z_index = Z
	host.add_child(moon)
	moon.global_position = at
	moon.scale = Vector2(flip, 1.0) * 0.6
	moon.rotation = deg_to_rad(tilt_deg) * flip
	var tween: Tween = moon.create_tween().set_parallel(true)
	tween.tween_property(moon, "scale", Vector2(flip, 1.0) * grow, life).set_ease(Tween.EASE_OUT)
	tween.tween_property(moon, "modulate:a", 0.0, life)
	tween.chain().tween_callback(moon.queue_free)
