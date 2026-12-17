extends Node2D
## 실행에 쓰는 계획을 월드 좌표로 받아 그린다. 그림에는 적 참조를 저장하지 않는다.
## 희미한 선은 준비된 기술, 채워진 칼끝은 후딜까지 끝나 쓸 수 있는 Q다.

const INK := Color("100e1adb")
const RED := Color("ff786d")
const PALE := Color("fff1d9")
const AZURE := Color("76efff")
const JADE := Color("8fffd0")
const FOOT_OFFSET := Vector2(0.0, 20.0)
const ARC_STEPS: int = 24
const RING_DASHES: int = 16
## 예고의 그림만 갱신 빈도를 낮춘다. 실행할 때는 항상 새로 검사한다.
const REFRESH_INTERVAL: float = 1.0 / 30.0

var _remaining: float = 0.0
var _origin: Vector2
var _can_cast: bool
var _route := PackedVector2Array()
var _width: float
var _target := Vector2.INF
var _brand := Vector2.INF
var _brand_empty: bool
var _arrival := Vector2.INF
var _recipient := Vector2.INF
var _pool := Vector2.INF
var _cursor := Vector2.INF
var _radius: float
var _water_targets := PackedVector2Array()
var _jet := Vector2.INF


func _ready() -> void:
	top_level = true
	z_index = 8
	material = FxKit.unshaded()


func begin(delta: float, origin: Vector2, can_cast: bool, alive: bool) -> bool:
	visible = alive
	_remaining -= delta
	if not visible or (_remaining > 0.0 and _can_cast == can_cast):
		return false
	_remaining = REFRESH_INTERVAL
	_origin = origin
	_can_cast = can_cast
	_route.clear()
	_target = Vector2.INF
	_brand = Vector2.INF
	_arrival = Vector2.INF
	_recipient = Vector2.INF
	_pool = Vector2.INF
	_jet = Vector2.INF
	_water_targets.clear()
	queue_redraw()
	return true


func red_move(line: PackedVector2Array, target: Vector2, width: float) -> void:
	_route = line
	_target = target
	_width = width


func brand(at: Vector2, empty: bool) -> void:
	_brand = at
	_brand_empty = empty


func shift(at: Vector2, recipient: Vector2) -> void:
	_arrival = at
	_recipient = recipient


func waterfall(at: Vector2, radius: float, cursor: Vector2 = Vector2.INF) -> void:
	_pool = at
	_radius = radius
	_cursor = cursor


func jet(end: Vector2) -> void:
	_jet = end


func water_target(at: Vector2) -> void:
	_water_targets.append(at)


func _draw() -> void:
	if not _route.is_empty():
		_draw_red_move()
	if _brand.is_finite():
		_draw_brand()
	if _arrival.is_finite():
		_draw_foot(_arrival, PALE)
		if _recipient.is_finite():
			_draw_point(_recipient + Vector2(0, 14), PALE, true)
	if _pool.is_finite():
		_draw_waterfall()
	if _jet.is_finite():
		draw_line(_origin, _jet, Color(AZURE, 0.28))
		_draw_point(_jet, AZURE, false)
	for at in _water_targets:
		_draw_point(at + Vector2(0, -13), JADE, _can_cast)


func _draw_red_move() -> void:
	# 마지막 띠는 도착점이 아닌 표적 중심까지 판정된다. 발 모양만 실제 도착점에 둔다.
	for i in range(1, _route.size()):
		var end: Vector2 = _target if i == _route.size() - 1 else _route[i]
		draw_line(_route[i - 1], end, Color(RED, 0.07), _width)
		draw_line(_route[i - 1], end, Color(RED, 0.50))
	_draw_foot(_route[-1] + FOOT_OFFSET, RED)
	var right: bool = _route[-1].x > _target.x
	var angle: float = 0.0 if right else PI
	draw_arc(_target, 16.0, angle - 0.86, angle + 0.86, ARC_STEPS, INK, 4.0)
	draw_arc(_target, 16.0, angle - 0.86, angle + 0.86, ARC_STEPS, RED, 2.0)
	_draw_point(_target + Vector2.from_angle(angle) * 16.0, PALE, _can_cast)


func _draw_brand() -> void:
	var at: Vector2 = _brand if _brand_empty else _brand + Vector2(0, -17)
	var stamp := PackedVector2Array([at + Vector2(-4, -3), at + Vector2(-4, 4),
		at + Vector2(4, 4), at + Vector2(4, -3)])
	if not _brand_empty:
		stamp.append(stamp[0])
	draw_polyline(stamp, INK, 3.0)
	draw_polyline(stamp, Color(RED, 0.55) if _brand_empty else PALE, 1.0)
	if not _brand_empty:
		draw_line(at + Vector2(0, -2), at + Vector2(0, 2), RED, 2.0)


func _draw_foot(at: Vector2, color: Color) -> void:
	var foot := PackedVector2Array([at + Vector2(-6, -3), at + Vector2(-4, 0),
		at + Vector2(4, 0), at + Vector2(6, -3)])
	draw_polyline(foot, INK, 3.0)
	draw_polyline(foot, color, 1.0)


func _draw_point(at: Vector2, color: Color, filled: bool) -> void:
	var tip := PackedVector2Array([at + Vector2.UP * 4, at + Vector2.RIGHT * 3,
		at + Vector2.DOWN * 4, at + Vector2.LEFT * 3])
	draw_colored_polygon(tip, INK)
	tip.append(tip[0])
	draw_polyline(tip, color, 1.0)
	if filled:
		draw_circle(at, 1.8, color)


func _draw_waterfall() -> void:
	if _cursor.is_finite() and _cursor.distance_to(_pool) > 3.0:
		var axis := _pool.direction_to(_cursor)
		var tip := _pool + (_cursor - _pool).limit_length(26.0)
		draw_line(_pool, tip, Color(INK, 0.62), 2.0)
		draw_line(_pool, tip, Color(JADE, 0.74))
		draw_line(tip - axis.orthogonal() * 3.0, tip + axis.orthogonal() * 3.0, JADE)
	for i in RING_DASHES:
		var angle: float = TAU * i / RING_DASHES
		var end: float = angle + PI / RING_DASHES
		draw_arc(_pool, _radius, angle, end, 4, Color(INK, 0.4), 2.0)
		draw_arc(_pool, _radius, angle, end, 4, Color(AZURE, 0.8))
	draw_circle(_pool, 2.0, JADE, false, 1.0)
