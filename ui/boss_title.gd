class_name BossTitle
extends CanvasLayer
## 보스 싸움이 시작될 때 위아래로 검은 띠가 내려오고 이름과 부제가 붓글씨처럼 떠올랐다 사라진다.

const LAYER: int = 11
const LIFE: float = 2.6
const FADE_IN: float = 0.4
const FADE_OUT: float = 0.6
const BAR: float = 30.0
const NAME_SIZE: int = 26
const TITLE_SIZE: int = 12
const INK: Color = Color(0.02, 0.01, 0.03, 0.92)

var _name: String = ""
var _title: String = ""
var _left: float = LIFE
var _canvas: Control


static func play(host: Node, boss_name: String, title: String) -> void:
	var card := BossTitle.new()
	card._name = boss_name
	card._title = title
	host.get_tree().current_scene.add_child(card)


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


func _alpha() -> float:
	var age: float = LIFE - _left
	return minf(minf(age / FADE_IN, _left / FADE_OUT), 1.0)


func _paint() -> void:
	var view: Vector2 = _canvas.get_viewport_rect().size
	var a: float = _alpha()
	var bar: float = BAR * a
	_canvas.draw_rect(Rect2(0, 0, view.x, bar), INK)
	_canvas.draw_rect(Rect2(0, view.y - bar, view.x, bar), INK)
	var center := Vector2(view.x * 0.5, view.y * 0.42)
	var sweep: float = clampf((LIFE - _left) / 0.5, 0.0, 1.0)
	_canvas.draw_rect(Rect2(center + Vector2(-130 * sweep, 8), Vector2(260 * sweep, 1)), Color(0.85, 0.2, 0.2, a * 0.8))
	MenuType.write_over_art(_canvas, MenuType.TEXT, _name, center, NAME_SIZE, Color(MenuType.PAPER, a), 4)
	if _title != "":
		MenuType.write_over_art(_canvas, MenuType.TEXT, _title, center + Vector2(0, 24), TITLE_SIZE, Color(MenuType.SOFT, a), 2)
