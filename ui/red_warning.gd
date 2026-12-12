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


static func play(host: Node, time: float) -> void:
	var warning := RedWarning.new()
	warning._time = maxf(time, 0.1)
	warning._left = warning._time
	host.get_tree().current_scene.add_child(warning)
	Sfx.play(&"warn_red")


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
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * PULSE * (1.0 + progress))
	var alpha: float = (0.25 + 0.45 * progress) * beat
	for i in 4:
		var inset: float = EDGE * float(i) / 4.0
		var color := Color(RED, alpha * (1.0 - float(i) / 4.0))
		_canvas.draw_rect(Rect2(Vector2(inset, inset), view - Vector2(inset, inset) * 2.0), color, false, EDGE / 4.0)
	var center := Vector2(view.x * 0.5, view.y * 0.28)
	var size: float = 14.0 + 4.0 * beat
	_canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -size), center + Vector2(size * 1.1, size * 0.8), center + Vector2(-size * 1.1, size * 0.8)]), Color(RED, 0.55 + 0.35 * beat))
	_canvas.draw_rect(Rect2(center + Vector2(-1.5, -size * 0.45), Vector2(3, size * 0.7)), Color(1, 0.95, 0.9))
	_canvas.draw_rect(Rect2(center + Vector2(-1.5, size * 0.4), Vector2(3, 3)), Color(1, 0.95, 0.9))
