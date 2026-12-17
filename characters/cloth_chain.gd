class_name ClothChain
extends RefCounted
## 목도리와 머리칼처럼 몸에 끌려다니는 끈. 월드 좌표에서 움직이므로 빠를수록 길게 뒤로 흐른다.

const DRAG: float = 5.5
const FLUTTER_SPEED: float = 10.0
const FLUTTER_FORCE: float = 150.0
## 한 번에 이만큼 옮겨졌으면 걸어간 것이 아니라 순간이동이다
const JUMP_DISTANCE: float = 36.0
const MIN_DELTA: float = 0.0001

var points: PackedVector2Array = PackedVector2Array()

var _velocity: PackedVector2Array = PackedVector2Array()
var _segment: float
var _clock: float = FxKit.art_rng.randf() * TAU
var _placed: bool = false


func _init(count: int, segment: float) -> void:
	_segment = segment
	points.resize(count)
	_velocity.resize(count)


## 곧게 펴서 놓는다. 순간이동 뒤에는 떠나온 쪽으로 펴서 지나온 방향이 보이게 한다.
func lay(anchor: Vector2, direction: Vector2) -> void:
	_placed = true
	for i in points.size():
		points[i] = anchor + direction * _segment * i
		_velocity[i] = Vector2.ZERO


func step(anchor: Vector2, force: Vector2, delta: float) -> void:
	if delta < MIN_DELTA:
		return
	if not _placed:
		lay(anchor, force.normalized())
	elif anchor.distance_to(points[0]) > JUMP_DISTANCE:
		lay(anchor, (points[0] - anchor).normalized())
	_clock += delta
	points[0] = anchor
	var keep: float = exp(-DRAG * delta)
	for i in range(1, points.size()):
		var before: Vector2 = points[i]
		var flutter: float = sin(_clock * FLUTTER_SPEED - i * 0.95) * FLUTTER_FORCE * i / points.size()
		var moved: Vector2 = before + ((_velocity[i] * keep) + (force + Vector2(0.0, flutter)) * delta) * delta
		# 앞 마디에서 일정 길이만큼만 떨어지게 당겨 끈이 늘어나지 않게 한다
		points[i] = points[i - 1] + (moved - points[i - 1]).normalized() * _segment
		_velocity[i] = (points[i] - before) / delta
