class_name Prologue
extends Control
## 프롤로그 (GDD 2장 확정된 틀): 하늘의 금, 단풍, 사부의 부탁, 하늬, 두 비급. 끝나면 컨셉 선택으로 넘어간다.
## 장면마다 수묵 그림을 그리고 대화창으로 대사를 흘린다. 일시정지 키를 길게 누르면 통째로 건너뛴다.

const SCENE: String = "res://ui/story/prologue.tscn"
const CONCEPT_SCENE: String = "res://ui/concept_select/concept_select.tscn"
const SCREEN: Vector2 = Vector2(640.0, 360.0)
const FADE_TIME: float = 0.7
const HOLD_BEFORE_TEXT: float = 0.7
const SKIP: StringName = &"pause"
const SKIP_HOLD: float = 0.9
const HINT_SIZE: int = 9
## 키보드가 없는 휴대폰에서는 오른쪽 위 안내 글자를 길게 눌러 건너뛴다
const SKIP_AREA: Rect2 = Rect2(400.0, 0.0, 240.0, 36.0)
const TOUCH_HINT: String = "여기를 길게 눌러 건너뛰기"

var _shot: StringName = &""
var _clock: float = 0.0
var _fade: float = 1.0
var _skip_hold: float = 0.0
var _leaving: bool = false
var _box: DialogueBox


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	MenuType.enter_sharp(get_window())
	Music.play(MusicScore.TITLE)
	Ambience.stop()
	_run()


func _exit_tree() -> void:
	MenuType.leave_sharp(get_window())


func _process(delta: float) -> void:
	_clock += delta
	if Input.is_action_pressed(SKIP) or _pressing_skip_area():
		_skip_hold += delta
	else:
		_skip_hold = maxf(_skip_hold - delta * 2.0, 0.0)
	if _skip_hold >= SKIP_HOLD:
		_leave()
	queue_redraw()


func _pressing_skip_area() -> bool:
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and SKIP_AREA.has_point(get_local_mouse_position())


func _run() -> void:
	for shot: Array in Story.PROLOGUE:
		if _leaving:
			return
		_shot = shot[0]
		_clock = 0.0
		await _fade_to(0.0)
		await get_tree().create_timer(HOLD_BEFORE_TEXT).timeout
		if _leaving:
			return
		_box = DialogueBox.play(self, shot[1])
		await _box.finished
		_box = null
		if _leaving:
			return
		await _fade_to(1.0)
	_leave()


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	if _box != null and is_instance_valid(_box):
		_box.close()
	InkVeil.travel(get_tree(), CONCEPT_SCENE, GameState.CONCEPT_HYEOLWOL, SCREEN * 0.5)


func _fade_to(goal: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "_fade", goal, FADE_TIME).set_trans(Tween.TRANS_SINE)
	await tween.finished


func _draw() -> void:
	StoryArt.paint(self, _shot, _clock)
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.0, 0.0, 0.0, _fade))
	var hint: String = TOUCH_HINT if InputRouter.using_touch else "%s 길게 눌러 건너뛰기" % InputLabel.of(SKIP)
	var at := Vector2(SCREEN.x - 14.0 - MenuType.width(MenuType.TEXT, hint, HINT_SIZE), 20.0)
	MenuType.write(self, MenuType.TEXT, hint, at, HINT_SIZE, Color(MenuType.SOFT, 0.55))
	if _skip_hold > 0.0:
		var width: float = MenuType.width(MenuType.TEXT, hint, HINT_SIZE)
		draw_rect(Rect2(at + Vector2(0.0, 4.0), Vector2(width * minf(_skip_hold / SKIP_HOLD, 1.0), 1.0)), MenuType.PAPER)
