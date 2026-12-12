class_name PortraitHint
extends CanvasLayer
## 폰을 세로로 들면 16:9 게임 화면이 폭에 묶여 작아진다. 가로로 돌리라고 위쪽에 알려 준다.
## 게임을 멈추거나 입력을 가로채지 않는다. 세로로 하고 싶으면 그대로 해도 된다.

const LAYER: int = 30
const TEXT: String = "폰을 가로로 돌리면 화면이 크게 보여요"
const FONT_SIZE: int = 20
const BAND_HEIGHT: float = 30.0
const BASELINE: float = 22.0
## 계속 떠 있으면 체력 칸과 제목을 가리므로 잠깐만 보여 준다
const SHOW_TIME: float = 6.0
const BAND: Color = Color(0.0, 0.0, 0.0, 0.8)

var _canvas: Control
var _left: float = 0.0


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	get_window().size_changed.connect(_refresh)
	_refresh()


static func is_portrait(size: Vector2i) -> bool:
	return size.y > size.x


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		visible = false


## 창 크기가 바뀔 때마다(폰을 돌릴 때) 세로면 다시 보여 준다
func _refresh() -> void:
	_left = SHOW_TIME
	visible = is_portrait(get_window().size)
	_canvas.queue_redraw()


func _paint() -> void:
	var width: float = _canvas.size.x
	_canvas.draw_rect(Rect2(0.0, 0.0, width, BAND_HEIGHT), BAND)
	MenuType.write_centered(_canvas, MenuType.TEXT, TEXT, Vector2(width * 0.5, BASELINE), FONT_SIZE, MenuType.PAPER)
