class_name SlashEffect
extends RefCounted
## 혈월 베기 연출. 붉은 초승달 검기가 휘두르는 방향으로 번쩍 펼쳐졌다 사라진다. 판정과는 무관한 그림이다.

const COLOR: Color = Color(0.95, 0.12, 0.18, 0.9)
const CORE_COLOR: Color = Color(1.0, 0.85, 0.8, 0.95)
const ARC_HALF_DEG: float = 62.0
const ARC_POINTS: int = 12
const INNER_RATIO: float = 0.55
const CORE_RADIUS_RATIO: float = 0.92
const CORE_INNER_RATIO: float = 0.78
const FADE_TIME: float = 0.16
const START_SCALE: float = 0.55
const END_SCALE: float = 1.12
## 타마다 비스듬히 기울여 연속 베기가 서로 다르게 보이게 한다.
const TILT_DEG: Array[float] = [-25.0, 25.0, 0.0]
## 휘두르는 동안 칼날이 돌아가는 각도 (3타는 크게 내려친다)
const SWING_DEG: Array[float] = [30.0, -30.0, 55.0]
const Z: int = 5


static func spawn(host: Node, center: Vector2, facing: int, radius: float, step_index: int) -> void:
	var index: int = step_index % TILT_DEG.size()
	var root := Node2D.new()
	root.z_index = Z
	host.add_child(root)
	root.global_position = center
	root.scale = Vector2(facing * START_SCALE, START_SCALE)
	var tilt: float = deg_to_rad(TILT_DEG[index]) * facing
	var swing: float = deg_to_rad(SWING_DEG[index]) * facing
	root.rotation = tilt - swing * 0.5
	root.add_child(_blade(radius, COLOR, INNER_RATIO))
	# 안쪽 날을 밝게 덧그려 날이 선 느낌을 낸다
	root.add_child(_blade(radius * CORE_RADIUS_RATIO, CORE_COLOR, CORE_INNER_RATIO))
	var tween: Tween = root.create_tween().set_parallel(true)
	tween.tween_property(root, "scale", Vector2(facing * END_SCALE, END_SCALE), FADE_TIME).set_ease(Tween.EASE_OUT)
	tween.tween_property(root, "rotation", tilt + swing * 0.5, FADE_TIME).set_ease(Tween.EASE_OUT)
	tween.tween_property(root, "modulate:a", 0.0, FADE_TIME)
	tween.chain().tween_callback(root.queue_free)


static func _blade(radius: float, color: Color, inner_ratio: float) -> Polygon2D:
	var blade := Polygon2D.new()
	blade.polygon = _crescent(radius, inner_ratio)
	blade.color = color
	return blade


static func _crescent(radius: float, inner_ratio: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var half: float = deg_to_rad(ARC_HALF_DEG)
	for i in ARC_POINTS:
		var a: float = lerpf(-half, half, float(i) / (ARC_POINTS - 1))
		points.append(Vector2(cos(a), sin(a)) * radius)
	for i in ARC_POINTS:
		var a: float = lerpf(half, -half, float(i) / (ARC_POINTS - 1))
		points.append(Vector2(cos(a), sin(a)) * radius * inner_ratio)
	return points
