class_name PurseHud
extends CanvasLayer
## 화면 오른쪽 위의 엽전과 영석 개수 (GDD 3.7). 세이브가 없으면 그리지 않는다.

const LAYER: int = 20
## 터치 화면의 일시정지 단추 왼쪽에 오른쪽 끝을 맞춘다
const RIGHT: float = 598.0
const TOP: float = 17.0
const TEXT_SIZE: int = 10
const COIN: Color = Color(1.0, 0.80, 0.28)
const STONE: Color = Color(0.55, 0.80, 1.0)

var _canvas: Control
var _shown: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	layer = LAYER
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)


func _process(_delta: float) -> void:
	var data: SaveData = SaveManager.data
	var now := Vector2i(-1, -1) if data == null else Vector2i(data.coins, data.stones)
	if now != _shown:
		_shown = now
		_canvas.queue_redraw()


func _paint() -> void:
	if _shown.x < 0:
		return
	var x: float = _number(str(_shown.y), RIGHT) - 3.0
	_canvas.draw_colored_polygon(PackedVector2Array([Vector2(x - 5.0, TOP - 9.0), Vector2(x - 1.0, TOP - 4.0), Vector2(x - 5.0, TOP + 1.0), Vector2(x - 9.0, TOP - 4.0)]), STONE)
	x = _number(str(_shown.x), x - 18.0) - 2.0
	_canvas.draw_circle(Vector2(x - 6.0, TOP - 4.0), 4.0, COIN)
	_canvas.draw_rect(Rect2(x - 7.0, TOP - 5.0, 2.0, 2.0), COIN.darkened(0.55))


## right에 오른쪽 끝을 맞춰 쓰고 왼쪽 끝을 돌려준다
func _number(text: String, right: float) -> float:
	var left: float = right - MenuType.width(MenuType.TEXT, text, TEXT_SIZE)
	# write_over_art는 문자열의 중심 좌표를 받는다. 네 자리 엽전도 아이콘에 가리지 않는다.
	MenuType.write_over_art(_canvas, MenuType.TEXT, text, Vector2((left + right) * 0.5, TOP), TEXT_SIZE, MenuType.PAPER, 3)
	return left
