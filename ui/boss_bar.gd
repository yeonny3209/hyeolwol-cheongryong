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
	var label: String = _title
	var boss: Boss = _target as Boss if is_instance_valid(_target) else null
	if is_instance_valid(_target) and _target is BossFlag:
		boss = (_target as BossFlag).boss
		label += "  ·  군기"
		var knot: Vector2 = left + Vector2(-10.0, HEIGHT * 0.5)
		_canvas.draw_circle(knot, 6.0, BossPropVisual.BANNER_MARK * fade)
		_canvas.draw_circle(knot, 4.0, BossPropVisual.BANNER_SHADE * fade)
		_canvas.draw_circle(knot, 2.0, BossPropVisual.BANNER_MARK * fade)
	if is_instance_valid(boss) and boss.boss_data() != null:
		# HP 경계와 전환한 단계를 함께 표시하면 자세 전환을 새 페이즈와 구분할 수 있다.
		var data: BossData = boss.boss_data()
		for threshold: float in [data.phase2_ratio, data.phase3_ratio]:
			if threshold > 0.0:
				var mark: Vector2 = left + Vector2(WIDTH * threshold, 0.0)
				_canvas.draw_line(mark, mark + Vector2(0, HEIGHT), BACK * fade, 2.0)
		label += "  " + "◆".repeat(boss.stage)
		if boss.mechanic() == BossData.STANCE and boss._stance > 0:
			var period: float = data.alt_period * (boss.tuning.BOSS_STANCE_STAGE2_SCALE if boss.stage >= 2 else 1.0)
			var fraction := clampf(boss._stance_left / maxf(period, 0.001), 0.0, 1.0)
			var color: Color = MonsterVisual.STANCE_RED if boss._stance == 1 else MonsterVisual.STANCE_BLUE
			label += "  ·  " + ("혈월" if boss._stance == 1 else "청룡")
			_clock_bar(left + Vector2(WIDTH - 38.0, -7.0), fraction, color * fade)
		if boss._beats_left > 0:
			label += "  ·  다음 박"
		if boss.exposed():
			label += "  ·  취약 ×" + String.num(boss.tuning.BOSS_EXPOSE_MULT)
			_clock_bar(left + Vector2(WIDTH - 38.0, -7.0), boss._exposed_left / maxf(0.001, boss.tuning.BOSS_EXPOSE_TIME), BossPropVisual.GOLD * fade)
			if boss._kneel_left > 0.0:
				_clock_bar(left + Vector2(WIDTH - 38.0, -12.0), boss._kneel_left / maxf(0.001, boss.tuning.BOSS_KNEEL_TIME), MonsterVisual.STANCE_RED * fade)
			_canvas.draw_rect(Rect2(left - Vector2(2, 2), Vector2(WIDTH + 4, HEIGHT + 4)), BossPropVisual.GOLD * fade, false, 1.0)
	MenuType.write_over_art(_canvas, MenuType.TEXT, label, Vector2(view.x * 0.5, left.y - 5.0), NAME_SIZE, Color(MenuType.PAPER, _alpha), 2)


## 취약과 무릎 꿇음은 끝나는 시각이 다르다. 자세 교체 중에는 새 자세가 확정될 때만 색을 바꾼다.
func _clock_bar(at: Vector2, ratio: float, tint: Color) -> void:
	_canvas.draw_rect(Rect2(at - Vector2(1, 1), Vector2(40, 4)), BACK, true)
	_canvas.draw_rect(Rect2(at, Vector2(38.0 * clampf(ratio, 0.0, 1.0), 2)), tint, true)
