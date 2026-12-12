class_name DialogueBox
extends CanvasLayer
## 대화창 (GDD 2장: 하늬는 컷신과 대사로 등장한다). 한 줄씩 글자가 흘러나오고, 상호작용·점프·공격·확인 키나
## 화면을 눌러 넘긴다. 일시정지 키는 남은 대사를 건너뛴다. 열려 있는 동안 게임은 멈추고, 작은 한글이 뭉개지지 않게
## 글자를 창 해상도로 그린다.

signal finished

const LAYER: int = 70
const PANEL: Rect2 = Rect2(48.0, 266.0, 544.0, 80.0)
## 방 안에서는 말하는 인물이 화면 아래쪽에 서 있기 쉬우므로 창을 위쪽에 띄운다
const PANEL_TOP: Rect2 = Rect2(48.0, 34.0, 544.0, 80.0)
const TEXT_LEFT: float = 16.0
const TEXT_TOP: float = 27.0
const LINE_GAP: float = 17.0
const TEXT_SIZE: int = 12
const NAME_SIZE: int = 11
const CHAR_TIME: float = 0.03
const TICK_EVERY: int = 2
const TICK_DB: float = -14.0
## 연 키가 곧바로 첫 줄을 넘기지 않게, 또 한 번 누름이 두 번 넘기지 않게 잠깐 입력을 받지 않는다
const OPEN_GUARD: float = 0.25
const STEP_GUARD: float = 0.1
const BLINK_TIME: float = 0.8
const ADVANCE: Array[StringName] = [&"interact", &"jump", &"attack", &"ui_accept"]
const SKIP: StringName = &"pause"
const FILL: Color = Color(0.03, 0.03, 0.05, 0.92)
const NAME_FILL: Color = Color(0.10, 0.09, 0.11, 0.96)
const SPEAKER_TINT: Dictionary = {
	"단풍": Color(0.98, 0.80, 0.56), "하늬": Color(0.62, 0.92, 0.88),
	"사부": Color(0.88, 0.84, 0.70), "비석": Color(0.95, 0.45, 0.40),
}
## 위에 없는 말하는 이는 보스들이다. 붉은 기운에 물든 자주빛으로 구별한다.
const STRANGER_TINT: Color = Color(0.86, 0.34, 0.52)

var _lines: Array = []
var _index: int = -1
var _wrapped: PackedStringArray = []
var _total: int = 0
var _shown: float = 0.0
var _guard: float = OPEN_GUARD
var _blink: float = 0.0
var _was_paused: bool = false
var _closing: bool = false
var _accent: Color = Color(0.9, 0.3, 0.3)
var _canvas: Control
var _panel: Rect2 = PANEL


## lines는 [말하는 이, 대사]의 배열이다. 끝나면 finished가 울린다.
static func play(host: Node, lines: Array, top: bool = false) -> DialogueBox:
	var box := DialogueBox.new()
	box._lines = lines
	box._panel = PANEL_TOP if top else PANEL
	host.get_tree().root.add_child(box)
	return box


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_accent = ConceptLook.current().accent
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	_was_paused = get_tree().paused
	get_tree().paused = true
	MenuType.enter_sharp(get_window())
	_next()


func _process(delta: float) -> void:
	if _closing:
		return
	_guard = maxf(_guard - delta, 0.0)
	_blink += delta
	_type(delta)
	if _guard <= 0.0:
		if Input.is_action_just_pressed(SKIP):
			_close()
			return
		for action in ADVANCE:
			if Input.is_action_just_pressed(action):
				_advance()
				break
	_canvas.queue_redraw()


## 마우스 누르기. 휴대폰에서는 화면 누르기가 마우스 누르기로도 들어온다.
func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	get_viewport().set_input_as_handled()
	if _guard <= 0.0 and not _closing:
		_advance()


func _advance() -> void:
	_guard = STEP_GUARD
	if _shown < _total:
		_shown = _total
		return
	_next()


func _next() -> void:
	_index += 1
	if _index >= _lines.size():
		_close()
		return
	_wrapped = _wrap(str(_lines[_index][1]))
	_total = 0
	for part in _wrapped:
		_total += part.length()
	_shown = 0.0


func _type(delta: float) -> void:
	if _shown >= _total:
		return
	var before: int = int(_shown)
	_shown = minf(_shown + delta / CHAR_TIME, float(_total))
	if int(_shown) / TICK_EVERY != before / TICK_EVERY:
		Sfx.play(&"text", randf_range(0.92, 1.12), TICK_DB)


## 장면이 먼저 끝날 때(건너뛰기) 밖에서 닫는다.
func close() -> void:
	_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	get_tree().paused = _was_paused
	MenuType.leave_sharp(get_window())
	finished.emit()
	queue_free()


## 낱말 단위로 줄을 나눈다. 한 낱말이 너무 길면 그 줄에 그대로 둔다.
func _wrap(text: String) -> PackedStringArray:
	var width: float = _panel.size.x - TEXT_LEFT * 2.0
	var out: PackedStringArray = []
	var line: String = ""
	for word in text.split(" "):
		var trial: String = word if line.is_empty() else line + " " + word
		if line.is_empty() or MenuType.width(MenuType.TEXT, trial, TEXT_SIZE) <= width:
			line = trial
		else:
			out.append(line)
			line = word
	if not line.is_empty():
		out.append(line)
	return out


func _paint() -> void:
	if _index < 0 or _index >= _lines.size():
		return
	_canvas.draw_rect(_panel, FILL)
	_canvas.draw_rect(Rect2(_panel.position, Vector2(_panel.size.x, 1.0)), Color(_accent, 0.85))
	_canvas.draw_rect(Rect2(_panel.position + Vector2(0.0, _panel.size.y - 1.0), Vector2(_panel.size.x, 1.0)), Color(_accent, 0.35))
	var speaker: String = str(_lines[_index][0])
	if not speaker.is_empty():
		_paint_name(speaker)
	var tint: Color = MenuType.SOFT if speaker.is_empty() else MenuType.PAPER
	var left: int = int(_shown)
	for i in _wrapped.size():
		if left <= 0:
			break
		MenuType.write(_canvas, MenuType.TEXT, _wrapped[i].substr(0, left), _panel.position + Vector2(TEXT_LEFT, TEXT_TOP + LINE_GAP * i), TEXT_SIZE, tint)
		left -= _wrapped[i].length()
	if _shown >= _total and fmod(_blink, BLINK_TIME) < BLINK_TIME * 0.6:
		var tip: Vector2 = _panel.end - Vector2(20.0, 13.0)
		_canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(8.0, 0.0), tip + Vector2(4.0, 5.0)]), _accent)


func _paint_name(speaker: String) -> void:
	var tint: Color = SPEAKER_TINT.get(speaker, STRANGER_TINT)
	var tag := Rect2(_panel.position + Vector2(12.0, -15.0), Vector2(MenuType.width(MenuType.TEXT, speaker, NAME_SIZE) + 22.0, 19.0))
	_canvas.draw_rect(tag, NAME_FILL)
	_canvas.draw_rect(Rect2(tag.position, Vector2(2.0, tag.size.y)), tint)
	MenuType.write(_canvas, MenuType.TEXT, speaker, tag.position + Vector2(12.0, 14.0), NAME_SIZE, tint)
