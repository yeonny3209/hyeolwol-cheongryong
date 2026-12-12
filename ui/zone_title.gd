class_name ZoneTitle
extends CanvasLayer
## 구역에 처음 들어설 때 화면 위쪽에 구역 이름이 떠올랐다 사라진다 (Story.ZONE_TITLES).
## 게임은 멈추지 않는다. 일시정지나 대화가 열리면 잠깐 숨었다가 닫히면 이어진다.

const LAYER: int = 11
## 방을 넘어오는 먹물이 걷힌 뒤에 뜨도록 잠깐 기다린다
const DELAY: float = 0.7
const GONG_DB: float = -10.0
const LIFE: float = 4.4
const FADE_IN: float = 0.9
const FADE_OUT: float = 1.2
## 이름 밑의 붓 획이 다 그어지는 시간
const SWEEP_TIME: float = 0.9
const ORDER_SIZE: int = 10
const NAME_SIZE: int = 22
const LINE_SIZE: int = 11
## 화면 높이에 대한 이름의 높이. 대화창(위)과 캐릭터(아래) 사이에 둔다.
const CENTER_Y: float = 0.30
const ORDER_RISE: float = 25.0
const LINE_DROP: float = 27.0
const STROKE_DROP: float = 9.0
const STROKE_MARGIN: float = 22.0
const STROKE: Color = Color(0.85, 0.2, 0.2)

var _order: String = ""
var _name: String = ""
var _line: String = ""
var _age: float = -DELAY
var _canvas: Control


## title은 [몇째 구역, 구역 이름, 한 줄].
static func play(host: Node, title: Array) -> void:
	var card := ZoneTitle.new()
	card._order = str(title[0])
	card._name = str(title[1])
	card._line = str(title[2])
	host.add_child(card)


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)


func _process(delta: float) -> void:
	var held: bool = get_tree().paused
	_canvas.visible = not held
	if held:
		return
	if _age < 0.0 and _age + delta >= 0.0:
		# 글이 떠오르는 순간 징을 한 번 울려 새 땅에 들어섰음을 알린다
		Music.strike(&"jing", GONG_DB)
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	_canvas.queue_redraw()


func _alpha() -> float:
	if _age <= 0.0:
		return 0.0
	return clampf(minf(_age / FADE_IN, (LIFE - _age) / FADE_OUT), 0.0, 1.0)


func _paint() -> void:
	var a: float = _alpha()
	if a <= 0.0:
		return
	var view: Vector2 = _canvas.get_viewport_rect().size
	var center := Vector2(view.x * 0.5, view.y * CENTER_Y)
	MenuType.write_over_art(_canvas, MenuType.TEXT, _order, center + Vector2(0.0, -ORDER_RISE), ORDER_SIZE, Color(MenuType.SOFT, a), 2)
	MenuType.write_over_art(_canvas, MenuType.TEXT, _name, center, NAME_SIZE, Color(MenuType.PAPER, a), 4)
	var half: float = MenuType.width(MenuType.TEXT, _name, NAME_SIZE) * 0.5 + STROKE_MARGIN
	var sweep: float = clampf(_age / SWEEP_TIME, 0.0, 1.0)
	_canvas.draw_rect(Rect2(center + Vector2(-half, STROKE_DROP), Vector2(half * 2.0 * sweep, 1.5)), Color(STROKE, a * 0.85))
	MenuType.write_over_art(_canvas, MenuType.TEXT, _line, center + Vector2(0.0, LINE_DROP), LINE_SIZE, Color(MenuType.SOFT, a), 2)
