class_name RingEffect
extends Node2D
## 범위를 보여 주는 원형 파동 연출. 게임 규칙과 무관한 그림 효과만 담당한다.

const EXPAND_TIME: float = 0.35
const LINE_WIDTH: float = 2.0
const START_RATIO: float = 0.2
const FULL_ALPHA: float = 1.0
## 각성 틱처럼 자주 나오는 파동은 눈에 덜 띄게 한다
const TICK_ALPHA: float = 0.35
const FILL_ALPHA: float = 0.12

var _radius: float = 0.0
var _tint: Color = Color.WHITE
var _ratio: float = START_RATIO:
	set(value):
		_ratio = value
		queue_redraw()
var _fade: float = FULL_ALPHA:
	set(value):
		_fade = value
		queue_redraw()


static func spawn(host: Node, at: Vector2, radius: float, tint: Color, strength: float = FULL_ALPHA) -> void:
	var ring := RingEffect.new()
	ring._radius = radius
	ring._tint = tint
	host.add_child(ring)
	ring.global_position = at
	ring.z_index = -1
	var tween: Tween = ring.create_tween().set_parallel(true)
	tween.tween_property(ring, "_ratio", 1.0, EXPAND_TIME)
	tween.tween_property(ring, "_fade", 0.0, EXPAND_TIME).from(strength)
	tween.chain().tween_callback(ring.queue_free)


func _draw() -> void:
	var radius: float = _radius * _ratio
	draw_circle(Vector2.ZERO, radius, Color(_tint, FILL_ALPHA * _fade))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(_tint, _tint.a * _fade), LINE_WIDTH, true)
