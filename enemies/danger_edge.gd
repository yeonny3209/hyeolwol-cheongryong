extends RefCounted
## 화면 밖 적과 그 적이 쏜 물체가 같은 방향과 높이의 가장자리 표식을 공유한다.

const INK: Color = Color(0.10, 0.06, 0.05, 0.92)
const GOLD: Color = Color(1.0, 0.90, 0.51)
const INSET: float = 10.0


static func draw(canvas: Node2D, world: Vector2, direction: Vector2, kind: MonsterMove.Kind) -> void:
	var view: Rect2 = canvas.get_viewport_rect()
	var at: Vector2 = canvas.get_canvas_transform() * world
	if view.has_point(at) or direction.is_zero_approx():
		return
	var bounds: Rect2 = view.grow(-INSET)
	var edge: Vector2 = at.clamp(bounds.position, bounds.end)
	var inward: Vector2 = (edge - at).normalized()
	if direction.dot(inward) <= 0.0:
		return
	# 투사체 꼬리나 액터 크기에 영향받지 않게 표시를 뷰포트 안쪽에 고정한다.
	var local: Vector2 = canvas.get_global_transform_with_canvas().affine_inverse() * edge
	var side: Vector2 = inward.orthogonal()
	canvas.draw_circle(local, 7.0, INK)
	canvas.draw_arc(local, 7.0, 0.0, TAU, 16, GOLD, 1.0)
	if kind == MonsterMove.Kind.BEAM:
		canvas.draw_line(local - inward * 5.0, local + inward * 5.0, GOLD, 2.4)
		canvas.draw_line(local - side * 4.0 - inward * 3.0, local + side * 4.0 - inward * 3.0, GOLD, 1.4)
	elif kind == MonsterMove.Kind.DIVE:
		for d: int in [-1, 1]:
			canvas.draw_line(local - inward * 4.0 + side * 4.0 * d, local + inward * 3.0, GOLD, 1.6)
	elif kind in [MonsterMove.Kind.SWEEP, MonsterMove.Kind.SLAM]:
		for shift: float in [-2.0, 2.0]:
			canvas.draw_line(local + side * shift - inward * 4.0, local + side * shift + inward * 4.0, GOLD, 1.5)
	elif kind in [MonsterMove.Kind.RING, MonsterMove.Kind.SHOOT, MonsterMove.Kind.RAIN, MonsterMove.Kind.LOB]:
		canvas.draw_circle(local, 3.0, GOLD)
	else:
		canvas.draw_line(local - side * 3.0 - inward * 2.0, local + inward * 2.0, GOLD, 1.5)
		canvas.draw_line(local + side * 3.0 - inward * 2.0, local + inward * 2.0, GOLD, 1.5)
	canvas.draw_colored_polygon(PackedVector2Array([local + inward * 13.0, local + inward * 8.0 + side * 3.0, local + inward * 8.0 - side * 3.0]), GOLD)
