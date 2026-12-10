class_name MoonShape
extends RefCounted
## 초승달 모양 도형. 큰 원에서 옆으로 어긋난 작은 원을 뺀 모양이며, 뾰족한 끝은 오른쪽을 향한다.

const STEPS: int = 20


## inner_ratio는 빼는 원의 크기, offset_ratio는 그 원이 오른쪽으로 어긋난 정도(반지름 대비).
static func crescent(radius: float, inner_ratio: float = 0.82, offset_ratio: float = 0.38) -> PackedVector2Array:
	var inner_radius: float = radius * inner_ratio
	var shift: float = radius * offset_ratio
	# 두 원이 만나는 점: 그 점에서 바깥 호와 안쪽 호가 이어진다.
	var cross_x: float = (shift * shift + radius * radius - inner_radius * inner_radius) / (2.0 * shift)
	var cross_y: float = sqrt(maxf(radius * radius - cross_x * cross_x, 0.0))
	var outer_start: float = atan2(cross_y, cross_x)
	var inner_start: float = atan2(cross_y, cross_x - shift)
	var points := PackedVector2Array()
	for i in STEPS + 1:
		var a: float = lerpf(outer_start, TAU - outer_start, float(i) / STEPS)
		points.append(Vector2(cos(a), sin(a)) * radius)
	for i in STEPS + 1:
		var a: float = lerpf(TAU - inner_start, inner_start, float(i) / STEPS)
		points.append(Vector2(shift, 0.0) + Vector2(cos(a), sin(a)) * inner_radius)
	return points
