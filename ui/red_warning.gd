class_name RedWarning
extends CanvasLayer
## 피할 수 없는 보스 공격의 적색 경고. 화면 가장자리가 붉게 맥박치고 가운데에 경고 문양이 뜬다. (GDD 3.5)
## 일반 공격의 예고(노란빛)와 헷갈리지 않도록 이 경고에만 붉은색을 쓴다.

const LAYER: int = 9
const EDGE: float = 26.0
const RED: Color = Color(1.0, 0.08, 0.1)
const PULSE: float = 9.0

var _time: float = 1.0
var _left: float = 1.0
var _canvas: Control


static func play(host: Node, time: float) -> RedWarning:
	var warning := RedWarning.new()
	warning._time = maxf(time, 0.1)
	warning._left = warning._time
	host.add_child(warning)
	Sfx.play(&"warn_red")
	return warning


func _ready() -> void:
	layer = LAYER
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	_canvas.queue_redraw()


func _paint() -> void:
	var view: Vector2 = _canvas.get_viewport_rect().size
	var progress: float = 1.0 - _left / _time
	var beat: float = 0.5 + 0.5 * GameState.flash_scale * sin((_time - _left) * PULSE * (1.0 + progress * 0.5))
	var alpha: float = (0.25 + 0.45 * progress) * (0.4 + beat * 0.6)
	for i in 4:
		var inset: float = EDGE * float(i) / 4.0
		var color := Color(RED, alpha * (1.0 - float(i) / 4.0))
		_canvas.draw_rect(Rect2(Vector2(inset, inset), view - Vector2(inset, inset) * 2.0), color, false, EDGE / 4.0)
	for i: float in [4.0, 11.0]:
		var inset := Vector2(i, i)
		_canvas.draw_rect(Rect2(inset, view - inset * 2.0), Color(0.12, 0.015, 0.035, 0.72), false, 3.0)
		_canvas.draw_rect(Rect2(inset, view - inset * 2.0), Color(RED.lightened(0.28), 0.88), false, 1.2)
	var center := Vector2(view.x * 0.5, view.y * 0.28)
	var size: float = 14.0 + 4.0 * beat
	# 혈월 경로선·묵설의 붉은 탄과 달리 색 없이도 읽히는 끊어진 방패다.
	_canvas.draw_circle(center, size * 1.32, Color(0.08, 0.02, 0.02, 0.90))
	_canvas.draw_arc(center, 25.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 38, Color.WHITE, 1.7)
	for side: int in [-1, 1]:
		var points := PackedVector2Array()
		for p: Vector2 in [Vector2(0.1, -1.0), Vector2(0.9, -0.7), Vector2(0.8, 0.3), Vector2(0.1, 1.0)]:
			points.append(center + Vector2(p.x * side, p.y) * size)
		_canvas.draw_colored_polygon(points, Color(RED, 0.65 + beat * 0.3))
		_canvas.draw_polyline(points, Color.WHITE, 1.5)
	var slash: Vector2 = Vector2(1.0, -1.0) * size
	_canvas.draw_line(center - slash, center + slash, Color.BLACK, 5.0)
	_canvas.draw_line(center - slash, center + slash, Color.WHITE, 2.0)
