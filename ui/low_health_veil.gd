class_name LowHealthVeil
extends CanvasLayer
## 체력이 최대치의 20% 이하면 화면 가장자리가 심장 박동처럼 붉게 뛴다.
## 번쩍임 설정을 줄이면 뛰는 폭도 함께 줄고, 끄면 옅은 테두리만 남는다.

const LAYER: int = 9
const EDGE: float = 46.0
const BASE_ALPHA: float = 0.16
const BEAT_ALPHA: float = 0.22
## 1분에 약 70번 뛰는 박동. 한 번 뛸 때 두 번 쿵쿵한다.
const BEAT_PERIOD: float = 0.86
const COLOR: Color = Color(0.70, 0.02, 0.06)
const LOW_RATIO: float = 0.2

var player: Player
var _clock: float = 0.0
var _canvas: Control


static func is_low(current: float, maximum: int) -> bool:
	return current > 0.0 and current <= maximum * LOW_RATIO


func _ready() -> void:
	layer = LAYER
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)


func _process(delta: float) -> void:
	var low: bool = player != null and is_low(player.health, player.max_health)
	_canvas.visible = low
	if low:
		_clock += delta
		_canvas.queue_redraw()


func _beat() -> float:
	var t: float = fmod(_clock, BEAT_PERIOD) / BEAT_PERIOD
	return maxf(exp(-pow((t - 0.08) * 22.0, 2.0)), 0.7 * exp(-pow((t - 0.28) * 22.0, 2.0)))


func _paint() -> void:
	var alpha: float = BASE_ALPHA + BEAT_ALPHA * _beat() * GameState.flash_scale
	var solid := Color(COLOR, alpha)
	var clear := Color(COLOR, 0.0)
	var w: float = _canvas.size.x
	var h: float = _canvas.size.y
	_band(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - EDGE, EDGE), Vector2(EDGE, EDGE)]), solid, clear)
	_band(PackedVector2Array([Vector2(0, h), Vector2(w, h), Vector2(w - EDGE, h - EDGE), Vector2(EDGE, h - EDGE)]), solid, clear)
	_band(PackedVector2Array([Vector2(0, 0), Vector2(0, h), Vector2(EDGE, h - EDGE), Vector2(EDGE, EDGE)]), solid, clear)
	_band(PackedVector2Array([Vector2(w, 0), Vector2(w, h), Vector2(w - EDGE, h - EDGE), Vector2(w - EDGE, EDGE)]), solid, clear)


## 바깥 두 점은 진하고 안쪽 두 점은 투명한 사다리꼴
func _band(points: PackedVector2Array, outer: Color, inner: Color) -> void:
	_canvas.draw_polygon(points, PackedColorArray([outer, outer, inner, inner]))
