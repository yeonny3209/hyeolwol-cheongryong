class_name BossBar
extends CanvasLayer
## 보스와 정예의 이름과 체력 막대. 화면 아래 가운데에 붓으로 그은 듯한 띠로 보여 준다.
## 맞은 만큼 먼저 줄고, 뒤따라 옅은 띠가 천천히 따라 내려와 얼마나 깎였는지 읽힌다.

const GROUP: StringName = &"boss_bar"
const LAYER: int = 10
const WIDTH: float = 300.0
const HEIGHT: float = 5.0
const BOTTOM: float = 20.0
const NAME_SIZE: int = 11
const TRAIL_DELAY: float = 0.5
const TRAIL_SPEED: float = 0.5
const FADE_TIME: float = 0.6
const BACK: Color = Color(0.03, 0.02, 0.05, 0.8)
const FILL: Color = Color(0.86, 0.16, 0.18)
const ELITE_FILL: Color = Color(0.86, 0.62, 0.22)
const TRAIL: Color = Color(1.0, 0.9, 0.8, 0.8)
const EDGE: Color = Color(0.7, 0.62, 0.55, 0.6)

var _target: Enemy
var _title: String = ""
var _shown: float = 1.0
var _trail: float = 1.0
var _trail_wait: float = 0.0
var _alpha: float = 0.0
var _canvas: Control


## 이 적의 막대를 띄운다. 이미 막대가 있으면 그 막대가 이 적을 보여 준다.
static func track(enemy: Enemy, title: String) -> void:
	var tree: SceneTree = enemy.get_tree()
	var bar := tree.get_first_node_in_group(GROUP) as BossBar
	if bar == null:
		bar = BossBar.new()
		tree.current_scene.add_child(bar)
	bar._follow(enemy, title)


func _ready() -> void:
	layer = LAYER
	add_to_group(GROUP)
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)


func _follow(enemy: Enemy, title: String) -> void:
	_target = enemy
	_title = title
	_shown = _ratio()
	_trail = _shown


func _process(delta: float) -> void:
	var alive: bool = is_instance_valid(_target) and not _target.is_dead
	_alpha = move_toward(_alpha, 1.0 if alive else 0.0, delta / FADE_TIME)
	if is_instance_valid(_target):
		var now: float = _ratio()
		if now < _shown:
			_trail_wait = TRAIL_DELAY
		_shown = now
	_trail_wait = maxf(_trail_wait - delta, 0.0)
	if _trail_wait <= 0.0:
		_trail = move_toward(_trail, _shown, TRAIL_SPEED * delta)
	_trail = maxf(_trail, _shown)
	_canvas.queue_redraw()


func _ratio() -> float:
	if not is_instance_valid(_target) or _target.max_hp <= 0.0:
		return 0.0
	return clampf(_target.hp / _target.max_hp, 0.0, 1.0)


func _paint() -> void:
	if _alpha <= 0.0:
		return
	var view: Vector2 = _canvas.get_viewport_rect().size
	var left := Vector2((view.x - WIDTH) * 0.5, view.y - BOTTOM)
	var fade := Color(1, 1, 1, _alpha)
	_canvas.draw_rect(Rect2(left - Vector2(2, 2), Vector2(WIDTH + 4, HEIGHT + 4)), BACK * fade)
	_canvas.draw_rect(Rect2(left, Vector2(WIDTH * _trail, HEIGHT)), TRAIL * fade)
	var is_boss: bool = is_instance_valid(_target) and _target.is_boss
	_canvas.draw_rect(Rect2(left, Vector2(WIDTH * _shown, HEIGHT)), (FILL if is_boss else ELITE_FILL) * fade)
	_canvas.draw_rect(Rect2(left - Vector2(2, 2), Vector2(WIDTH + 4, HEIGHT + 4)), EDGE * fade, false, 1.0)
	MenuType.write_over_art(_canvas, MenuType.TEXT, _title, Vector2(view.x * 0.5, left.y - 5.0), NAME_SIZE, Color(MenuType.PAPER, _alpha), 2)
