class_name SlashEffect
extends RefCounted
## 혈월 베기 연출. 붉은 초승달 모양이 잠깐 번쩍이고 사라진다. 판정과는 무관한 그림이다.

const COLOR: Color = Color(0.95, 0.12, 0.18, 0.9)
const ARC_HALF_DEG: float = 55.0
const ARC_POINTS: int = 9
const INNER_RATIO: float = 0.6
const FADE_TIME: float = 0.14
## 타마다 비스듬히 기울여 연속 베기가 서로 다르게 보이게 한다.
const TILT_DEG: Array[float] = [-25.0, 25.0, 0.0]


static func spawn(host: Node, center: Vector2, facing: int, radius: float, step_index: int) -> void:
	var arc := Polygon2D.new()
	arc.polygon = _crescent(radius)
	arc.color = COLOR
	arc.z_index = 5
	host.add_child(arc)
	arc.global_position = center
	arc.scale.x = facing
	arc.rotation = deg_to_rad(TILT_DEG[step_index % TILT_DEG.size()]) * facing
	var tween: Tween = arc.create_tween()
	tween.tween_property(arc, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(arc.queue_free)


static func _crescent(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var half: float = deg_to_rad(ARC_HALF_DEG)
	for i in ARC_POINTS:
		var a: float = lerpf(-half, half, float(i) / (ARC_POINTS - 1))
		points.append(Vector2(cos(a), sin(a)) * radius)
	for i in ARC_POINTS:
		var a: float = lerpf(half, -half, float(i) / (ARC_POINTS - 1))
		points.append(Vector2(cos(a), sin(a)) * radius * INNER_RATIO)
	return points
