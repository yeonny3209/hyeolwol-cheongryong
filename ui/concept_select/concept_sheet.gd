class_name ConceptSheet
extends Control
## 펼친 컨셉의 설명. 화면 오른쪽에 먹을 쓸어 넣고 그 위에 이름, 싸우는 방식, 자원, 스킬을 차례로 적는다.

signal chosen
signal closed

const WASH: Shader = preload("res://ui/concept_select/ink_wash.gdshader")
const WASH_AREA: Rect2 = Rect2(262.0, 0.0, 378.0, 360.0)
const LEFT: float = 346.0
const RIGHT: float = 622.0
const WASH_TIME: float = 0.55
const FADE_TIME: float = 0.20
## 줄마다 나타나는 간격과 걸리는 시간(초), 오른쪽에서 밀려오는 거리(px)
const LINE_GAP: float = 0.045
const LINE_TIME: float = 0.30
const LINE_SLIDE: float = 26.0
const LINES: int = 16

const PATH_Y: float = 26.0
const NAME_Y: float = 66.0
const NAME_SIZE: int = 40
const HANJA_SIZE: int = 17
const RULE_Y: float = 75.0
const RULE_HEAD: float = 22.0
const SUMMARY_Y: float = 91.0
const SUMMARY_STEP: float = 14.5
const RESOURCE_Y: float = 126.0
const RESOURCE_STEP: float = 12.5
const SKILLS_TOP: float = 163.0
const SKILLS_BOTTOM: float = 318.0
const SKILL_MAX_HEIGHT: float = 28.0
const KEY_SIZE: Vector2 = Vector2(30.0, 14.0)
const PIP: float = 3.2
const PIP_STEP: float = 10.0
const CHOOSE_AREA: Rect2 = Rect2(346.0, 323.0, 162.0, 25.0)
const CLOSE_AREA: Rect2 = Rect2(518.0, 323.0, 104.0, 25.0)

var _intro: ConceptIntro
var _accent: Color
var _age: float = 0.0
var _line: int = 0
var _using_pad: bool = false
var _wash: ShaderMaterial
var _paper: Control
var _choose: InkButton
var _close: InkButton
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_wash()
	_paper = Control.new()
	_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.draw.connect(_write)
	add_child(_paper)
	_choose = InkButton.make("선택하기", CHOOSE_AREA)
	_close = InkButton.make("돌아가기", CLOSE_AREA)
	_choose.pressed.connect(chosen.emit)
	_close.pressed.connect(closed.emit)
	for button: InkButton in [_choose, _close]:
		add_child(button)
	_choose.focus_neighbor_right = _choose.get_path_to(_close)
	_close.focus_neighbor_left = _close.get_path_to(_choose)
	hide()


func _add_wash() -> void:
	_wash = ShaderMaterial.new()
	_wash.shader = WASH
	_wash.set_shader_parameter(&"noise_tex", FxKit.noise())
	_wash.set_shader_parameter(&"area", WASH_AREA.size)
	var rect := ColorRect.new()
	rect.material = _wash
	rect.position = WASH_AREA.position
	rect.size = WASH_AREA.size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)


func open(concept: StringName) -> void:
	_intro = ConceptIntro.of(concept)
	var look: ConceptLook = ConceptLook.of(concept)
	_accent = look.accent
	_wash.set_shader_parameter(&"ink", look.impact_ink)
	_wash.set_shader_parameter(&"rim", Vector3(_accent.r, _accent.g, _accent.b))
	for button: InkButton in [_choose, _close]:
		button.accent = _accent
	_age = 0.0
	modulate.a = 1.0
	show()
	set_active(true)
	_restart()
	_tween.tween_method(_sweep, 0.0, 1.0, WASH_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close() -> void:
	set_active(false)
	_restart()
	_tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	_tween.tween_callback(hide)


## 확인창이 떠 있는 동안 뒤의 단추가 눌리지 않게 한다.
func set_active(active: bool) -> void:
	for button: InkButton in [_choose, _close]:
		button.focus_mode = Control.FOCUS_ALL if active else Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
	if active:
		_choose.grab_focus()


func _restart() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()


func _sweep(amount: float) -> void:
	_wash.set_shader_parameter(&"open", amount)


func _process(delta: float) -> void:
	if not visible:
		return
	var settled: bool = _age > LINES * LINE_GAP + LINE_TIME
	_age += delta
	for button: InkButton in [_choose, _close]:
		button.modulate.a = _shown(LINES - 3)
	if not settled or _using_pad != InputRouter.using_pad:
		_using_pad = InputRouter.using_pad
		_paper.queue_redraw()


# --- 적기 ---

## i번째 줄이 드러난 정도
func _shown(i: int) -> float:
	return 1.0 - pow(1.0 - clampf((_age - i * LINE_GAP) / LINE_TIME, 0.0, 1.0), 3.0)


## 다음 줄로 넘어가며, 그 줄이 밀려오는 자리와 진하기를 정해 준다.
func _next_line() -> float:
	var shown: float = _shown(_line)
	_line += 1
	_paper.draw_set_transform(Vector2((1.0 - shown) * LINE_SLIDE, 0.0))
	return shown


func _write() -> void:
	if _intro == null:
		return
	_line = 0
	_write_title()
	_write_summary()
	_write_resource()
	_write_skills()
	_paper.draw_set_transform(Vector2.ZERO)


func _write_title() -> void:
	var alpha: float = _next_line()
	_diamond(Vector2(LEFT + 3.5, PATH_Y - 4.0), 3.2, Color(_accent, alpha))
	MenuType.write(_paper, MenuType.TEXT, _intro.path, Vector2(LEFT + 12.0, PATH_Y), 11, Color(_accent.lightened(0.25), alpha))
	alpha = _next_line()
	var name_width: float = MenuType.width(MenuType.TITLE, _intro.name, NAME_SIZE)
	MenuType.write(_paper, MenuType.TITLE, _intro.name, Vector2(LEFT - 1.0, NAME_Y), NAME_SIZE, Color(MenuType.PAPER, alpha))
	MenuType.write(_paper, MenuType.TITLE, _intro.hanja, Vector2(LEFT + name_width + 8.0, NAME_Y - 2.0), HANJA_SIZE, Color(_accent, alpha))
	var style_width: float = MenuType.width(MenuType.TEXT, _intro.style, 10)
	var tag := Rect2(RIGHT - style_width - 14.0, NAME_Y - 14.0, style_width + 14.0, 16.0)
	_paper.draw_rect(tag, Color(_accent.darkened(0.62), alpha * 0.85))
	_paper.draw_rect(tag, Color(_accent, alpha * 0.75), false, 0.5)
	MenuType.write(_paper, MenuType.TEXT, _intro.style, Vector2(tag.position.x + 7.0, NAME_Y - 2.4), 10, Color(MenuType.PAPER, alpha))
	_rule(RULE_Y, alpha)


func _write_summary() -> void:
	for i in _intro.summary.size():
		var alpha: float = _next_line()
		MenuType.write(_paper, MenuType.TEXT, _intro.summary[i], Vector2(LEFT, SUMMARY_Y + i * SUMMARY_STEP), 12, Color(MenuType.PAPER, alpha))


## 자원의 이름 옆에 최대 개수만큼 표시를 늘어놓는다.
func _write_resource() -> void:
	var alpha: float = _next_line()
	MenuType.write(_paper, MenuType.TEXT, _intro.resource_name, Vector2(LEFT, RESOURCE_Y), 12, Color(_accent.lightened(0.25), alpha))
	var from: float = LEFT + MenuType.width(MenuType.TEXT, _intro.resource_name, 12) + 10.0
	for i in _intro.resource_max:
		var pip: float = _shown(_line + i * 0.5) * PIP
		_diamond(Vector2(from + i * PIP_STEP, RESOURCE_Y - 4.2), pip + 0.9, Color(_accent.darkened(0.6), alpha))
		_diamond(Vector2(from + i * PIP_STEP, RESOURCE_Y - 4.2), pip, Color(_accent, alpha))
	for i in _intro.resource_text.size():
		alpha = _next_line()
		MenuType.write(_paper, MenuType.TEXT, _intro.resource_text[i], Vector2(LEFT, RESOURCE_Y + (i + 1) * RESOURCE_STEP), 10, Color(MenuType.SOFT, alpha))


func _write_skills() -> void:
	var height: float = minf((SKILLS_BOTTOM - SKILLS_TOP) / _intro.skills.size(), SKILL_MAX_HEIGHT)
	_rule(SKILLS_TOP - 4.0, _shown(_line))
	for i in _intro.skills.size():
		_write_skill(_intro.skills[i], SKILLS_TOP + i * height, _next_line())


func _write_skill(skill: ConceptIntro.Skill, top: float, alpha: float) -> void:
	_write_key(InputLabel.of(skill.action), Vector2(LEFT, top + 3.0), alpha)
	var text_left: float = LEFT + KEY_SIZE.x + 9.0
	MenuType.write(_paper, MenuType.TEXT, skill.name, Vector2(text_left, top + 9.0), 11, Color(MenuType.PAPER, alpha))
	MenuType.write(_paper, MenuType.TEXT, skill.text, Vector2(text_left, top + 21.0), 9, Color(MenuType.SOFT, alpha * 0.92))
	if skill.cooldown > 0.0:
		var wait: String = "%s초" % String.num(skill.cooldown, 1).trim_suffix(".0")
		MenuType.write(_paper, MenuType.TEXT, wait, Vector2(RIGHT - MenuType.width(MenuType.TEXT, wait, 9), top + 9.0), 9, Color(_accent.lerp(MenuType.SOFT, 0.45), alpha))


func _write_key(label: String, at: Vector2, alpha: float) -> void:
	var cap := Rect2(at, KEY_SIZE)
	_paper.draw_rect(cap, Color(_accent.darkened(0.72), alpha))
	_paper.draw_rect(Rect2(cap.position + Vector2(0.0, KEY_SIZE.y - 1.5), Vector2(KEY_SIZE.x, 1.5)), Color(_accent.darkened(0.2), alpha))
	_paper.draw_rect(cap, Color(_accent, alpha * 0.55), false, 0.5)
	MenuType.write_centered(_paper, MenuType.TEXT, label, cap.get_center() + Vector2(0.0, 2.8), 9, Color(MenuType.PAPER, alpha))


## 왼쪽 머리는 굵고 오른쪽으로 갈수록 옅어지는 선
func _rule(y: float, alpha: float) -> void:
	var right: float = lerpf(LEFT, RIGHT, alpha)
	var full := Color(_accent, 0.80 * alpha)
	var clear := Color(_accent, 0.10 * alpha)
	_paper.draw_polygon(PackedVector2Array([Vector2(LEFT, y), Vector2(right, y), Vector2(right, y + 0.5), Vector2(LEFT, y + 0.5)]), PackedColorArray([full, clear, clear, full]))
	_paper.draw_rect(Rect2(LEFT, y - 0.5, RULE_HEAD, 1.5), Color(_accent, alpha))


func _diamond(at: Vector2, reach: float, tint: Color) -> void:
	if reach > 0.1:
		_paper.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -reach), at + Vector2(reach, 0.0), at + Vector2(0.0, reach), at + Vector2(-reach, 0.0)]), tint)
