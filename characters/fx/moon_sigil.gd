class_name MoonSigil
extends Node2D
## 붉은 낙인(G)의 인장. 대상 몸 주위를 도는 달 문양이 폭발까지 점점 좁아지고 빨라져 남은 시간을 알려 준다.

const Z: int = 4
const CENTER_Y: float = -20.0
const START_RADIUS: float = 34.0
const END_RADIUS: float = 15.0
const MOON_COUNT: int = 3
const MOON_SIZE: float = 6.0
const SPIN_START: float = 2.0
const SPIN_END: float = 9.0
const PULSE_START: float = 5.0
const PULSE_END: float = 26.0
const RING_WIDTH: float = 1.5
const COLOR: Color = Color(0.95, 0.12, 0.2)

var _total: float = 1.0
var _time: float = 0.0
var _angle: float = 0.0
var _moon: PackedVector2Array = MoonShape.crescent(MOON_SIZE)


## 대상 적에게 붙인다. 시간이 다 되거나 적이 죽으면 스스로 사라진다.
static func attach(target: Enemy, duration: float) -> void:
	var sigil := MoonSigil.new()
	sigil._total = duration
	sigil.position = Vector2(0.0, CENTER_Y)
	sigil.z_index = Z
	target.add_child(sigil)


func _process(delta: float) -> void:
	_time += delta
	var parent: Enemy = get_parent() as Enemy
	if _time >= _total or parent == null or parent.hp <= 0.0:
		queue_free()
		return
	var p: float = _time / _total
	_angle += lerpf(SPIN_START, SPIN_END, p) * delta
	queue_redraw()


func _draw() -> void:
	var p: float = clampf(_time / _total, 0.0, 1.0)
	var radius: float = lerpf(START_RADIUS, END_RADIUS, p)
	var pulse: float = 0.5 + 0.5 * sin(_time * lerpf(PULSE_START, PULSE_END, p))
	var alpha: float = lerpf(0.45, 0.95, pulse)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(COLOR, alpha * 0.7), RING_WIDTH, true)
	for i in MOON_COUNT:
		var a: float = _angle + TAU * i / MOON_COUNT
		# 초승달의 뾰족한 쪽이 진행 방향을 향하도록 접선 방향으로 돌린다.
		draw_set_transform(Vector2.from_angle(a) * radius, a + PI * 0.5, Vector2.ONE)
		draw_colored_polygon(_moon, Color(COLOR, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
