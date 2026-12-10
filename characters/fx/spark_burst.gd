class_name SparkBurst
extends Node2D
## 사방으로 튀는 선형 불꽃. 타격과 폭발에 쓴다. 입자 시스템 대신 선 몇 개만 그려 가볍게 유지한다.

const Z: int = 7
const WIDTH: float = 1.5
const START_RATIO: float = 0.25
const LENGTH_JITTER: float = 0.4

var _dirs: PackedVector2Array = PackedVector2Array()
var _lengths: PackedFloat32Array = PackedFloat32Array()
var _color: Color = Color.WHITE
var _progress: float = 0.0:
	set(value):
		_progress = value
		queue_redraw()


## direction과 spread_deg로 방향을 한쪽으로 몰 수 있다. spread_deg가 360이면 사방이다.
static func spawn(host: Node, at: Vector2, count: int, length: float, color: Color, life: float = 0.25, direction: Vector2 = Vector2.RIGHT, spread_deg: float = 360.0) -> void:
	var burst := SparkBurst.new()
	burst._color = color
	for i in count:
		var angle: float = direction.angle() + deg_to_rad(randf_range(-spread_deg, spread_deg) * 0.5)
		burst._dirs.append(Vector2.from_angle(angle))
		burst._lengths.append(length * randf_range(1.0 - LENGTH_JITTER, 1.0))
	burst.z_index = Z
	host.add_child(burst)
	burst.global_position = at
	var tween: Tween = burst.create_tween()
	tween.tween_property(burst, "_progress", 1.0, life).set_ease(Tween.EASE_OUT)
	tween.tween_callback(burst.queue_free)


func _draw() -> void:
	var fade: float = 1.0 - _progress
	for i in _dirs.size():
		var tip: float = _lengths[i] * _progress
		var tail: float = tip * START_RATIO
		draw_line(_dirs[i] * tail, _dirs[i] * tip, Color(_color, _color.a * fade), maxf(WIDTH * fade, 0.5))
