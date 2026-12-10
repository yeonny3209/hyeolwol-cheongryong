class_name SwordQi
extends RefCounted
## 검기: 끝이 뾰족한 붉은 선과 그 안의 밝은 심. 순간이동 경로와 베기 자국에 쓴다.

const CORE_COLOR: Color = Color(1.0, 0.9, 0.85, 1.0)
const CORE_RATIO: float = 0.35
const CROSS_DEG: float = 35.0
const Z: int = 6

static var _taper: Curve


## 점들을 따라 선이 한 번 번쩍이고 가늘어지며 사라진다. 점은 월드 좌표이고 host는 원점에 있는 노드여야 한다.
static func line(host: Node, points: PackedVector2Array, width: float, color: Color, life: float) -> void:
	var outer: Line2D = _make_line(points, width, color)
	var core: Line2D = _make_line(points, width * CORE_RATIO, CORE_COLOR)
	host.add_child(outer)
	host.add_child(core)
	for l in [outer, core]:
		var tween: Tween = l.create_tween().set_parallel(true)
		tween.tween_property(l, "width", 0.0, life)
		tween.tween_property(l, "modulate:a", 0.0, life)
		tween.chain().tween_callback(l.queue_free)


## 두 점을 잇는 직선 검기
static func streak(host: Node, from: Vector2, to: Vector2, width: float, color: Color, life: float) -> void:
	line(host, PackedVector2Array([from, to]), width, color, life)


## 베어 낸 자리에 남는 X자 베기
static func cross(host: Node, center: Vector2, half_length: float, width: float, color: Color, life: float) -> void:
	for sign_y in [-1.0, 1.0]:
		var dir: Vector2 = Vector2.RIGHT.rotated(deg_to_rad(CROSS_DEG) * sign_y) * half_length
		streak(host, center - dir, center + dir, width, color, life)


static func _make_line(points: PackedVector2Array, width: float, color: Color) -> Line2D:
	var l := Line2D.new()
	l.points = points
	l.width = width
	l.width_curve = _taper_curve()
	l.default_color = color
	l.z_index = Z
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	return l


## 시작은 가늘고 가운데가 굵고 끝은 뾰족한 모양
static func _taper_curve() -> Curve:
	if _taper == null:
		_taper = Curve.new()
		_taper.add_point(Vector2(0.0, 0.05))
		_taper.add_point(Vector2(0.45, 1.0))
		_taper.add_point(Vector2(1.0, 0.0))
	return _taper
