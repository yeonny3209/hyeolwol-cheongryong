class_name TouchControls
extends CanvasLayer
## 휴대폰과 태블릿의 화면 조작. 왼쪽 아무 데나 누르면 그 자리에 생기는 이동 막대, 오른쪽에 공격·점프·대시와 익힌 스킬 단추,
## 오른쪽 위에 메뉴 단추. 누르면 InputMap 액션을 눌렀다 뗐다 하므로 나머지 코드는 키보드와 똑같이 움직인다.
## 게임 중에는 화면 누르기가 마우스 좌클릭(=공격)으로 흉내 내지지 않게 막고, 메뉴나 대화로 멈추면 다시 켜서 눌러 고를 수 있게 한다.

const LAYER: int = 40
const SCREEN: Vector2 = Vector2(640.0, 360.0)
## 이동 막대가 생길 수 있는 곳 (왼쪽 위 HUD는 피한다)
const STICK_ZONE: Rect2 = Rect2(0.0, 80.0, 300.0, 280.0)
const STICK_HOME: Vector2 = Vector2(92.0, 292.0)
const STICK_RADIUS: float = 34.0
## 이만큼 기울여야 좌우로 걷고, 위아래(상호작용·사다리·내려가기)는 더 크게 기울여야 한다
const STICK_DEAD: float = 0.35
const STICK_VERTICAL: float = 0.62
## 단추는 그림보다 조금 넓게 눌린다
const HIT_SLACK: float = 1.25
## [액션, 가운데, 반지름]
const BUTTONS: Array = [
	[&"attack", Vector2(566.0, 300.0), 30.0], [&"jump", Vector2(480.0, 330.0), 24.0], [&"dash", Vector2(618.0, 330.0), 19.0],
	[&"skill_q", Vector2(489.0, 286.0), 16.0], [&"skill_f", Vector2(506.0, 250.0), 16.0], [&"skill_g", Vector2(539.0, 227.0), 16.0],
	[&"skill_shift", Vector2(580.0, 223.0), 16.0], [&"skill_r", Vector2(616.0, 240.0), 16.0], [&"transform", Vector2(596.0, 160.0), 16.0],
	[&"guard", Vector2(430.0, 326.0), 20.0], [&"pause", Vector2(620.0, 20.0), 13.0],
]
const ALWAYS_SHOWN: Array[StringName] = [&"attack", &"jump", &"dash", &"guard", &"pause"]
const STICK_FINGER: StringName = &"__stick"
const FILL: Color = Color(0.0, 0.0, 0.0, 0.32)
const RING: Color = Color(1.0, 1.0, 1.0, 0.38)
const LABEL: Color = Color(1.0, 1.0, 1.0, 0.85)
const LABEL_SIZE: int = 9
const ROTATE_TEXT: String = "휴대폰을 가로로 돌려 주세요"

var _canvas: Control
var _enabled: bool = false
## 손가락 번호 → 누르고 있는 액션 (이동 막대는 STICK_FINGER)
var _fingers: Dictionary = {}
var _stick_origin: Vector2 = STICK_HOME
var _stick_vector: Vector2 = Vector2.ZERO
var _held: Dictionary = {}


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	Settings.changed.connect(_refresh)
	_refresh()


func _exit_tree() -> void:
	_release_all()
	Input.emulate_mouse_from_touch = true


func _refresh() -> void:
	_enabled = Settings.touch_enabled()
	if not _enabled:
		_release_all()


func _process(_delta: float) -> void:
	var playing: bool = _enabled and not get_tree().paused
	# 게임 중에는 누르기가 좌클릭으로 새지 않게, 멈춘 화면(메뉴, 대화)에서는 눌러 고를 수 있게 한다
	if playing and Input.emulate_mouse_from_touch:
		_flush_emulated()
	Input.emulate_mouse_from_touch = not playing
	if not playing and not _fingers.is_empty():
		_release_all()
	_canvas.visible = _enabled and (playing or _portrait())
	if _canvas.visible:
		_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if not _enabled or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_drag(event as InputEventScreenDrag)


func _touch(event: InputEventScreenTouch) -> void:
	# 이 층이 누르기를 먼저 받아 처리해 버리므로, 장치가 바뀐 것은 여기서 직접 알린다
	InputRouter.using_touch = true
	InputRouter.using_pad = false
	if not event.pressed:
		_lift(event.index)
		return
	var action: StringName = _button_at(event.position)
	if action != &"":
		_fingers[event.index] = action
		_set_held(action, true)
	elif STICK_ZONE.has_point(event.position) and not STICK_FINGER in _fingers.values():
		_fingers[event.index] = STICK_FINGER
		_stick_origin = event.position
		_stick_vector = Vector2.ZERO
	get_viewport().set_input_as_handled()


func _drag(event: InputEventScreenDrag) -> void:
	if _fingers.get(event.index) != STICK_FINGER:
		return
	_stick_vector = (event.position - _stick_origin).limit_length(STICK_RADIUS)
	_apply_stick()
	get_viewport().set_input_as_handled()


func _lift(index: int) -> void:
	var action: StringName = _fingers.get(index, &"")
	_fingers.erase(index)
	if action == STICK_FINGER:
		_stick_vector = Vector2.ZERO
		_stick_origin = STICK_HOME
		_apply_stick()
	elif action != &"":
		_set_held(action, false)


func _apply_stick() -> void:
	var v: Vector2 = _stick_vector / STICK_RADIUS
	_set_held(&"move_left", v.x < -STICK_DEAD)
	_set_held(&"move_right", v.x > STICK_DEAD)
	_set_held(&"interact", v.y < -STICK_VERTICAL)
	_set_held(&"move_down", v.y > STICK_VERTICAL)


func _set_held(action: StringName, down: bool) -> void:
	if _held.get(action, false) == down:
		return
	_held[action] = down
	_send(action, down)


## 눌림 상태만 바꾸지 않고 액션 입력을 실제로 흘려보낸다. 입력 이벤트로 여는 화면(일시정지)도 똑같이 받게 하려는 것이다.
static func _send(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	event.strength = 1.0 if down else 0.0
	Input.parse_input_event(event)


## 흉내 마우스를 끄는 순간 손가락이 아직 닿아 있으면 뗌 신호가 오지 않으므로, 마우스에 묶인 액션을 직접 뗀다
func _flush_emulated() -> void:
	for action in InputMap.get_actions():
		if _held.get(action, false) or not Input.is_action_pressed(action):
			continue
		for event in InputMap.action_get_events(action):
			if event is InputEventMouseButton:
				Input.action_release(action)
				break


func _release_all() -> void:
	for action: StringName in _held:
		if _held[action]:
			_send(action, false)
	_held.clear()
	_fingers.clear()
	_stick_vector = Vector2.ZERO
	_stick_origin = STICK_HOME


## 이 컨셉이 익혀서 쓸 수 있는 단추만 보여 주고 받는다
func _shown(action: StringName) -> bool:
	if action in ALWAYS_SHOWN:
		return true
	if action == &"transform" and GameState.concept != GameState.CONCEPT_CHEONGRYONG:
		return false
	return GameState.has_ability(action)


func _button_at(at: Vector2) -> StringName:
	for button: Array in BUTTONS:
		if _shown(button[0]) and at.distance_to(button[1]) <= float(button[2]) * HIT_SLACK:
			return button[0]
	return &""


func _portrait() -> bool:
	var size: Vector2i = get_window().size
	return size.y > size.x


# --- 그리기 ---

func _paint() -> void:
	if _portrait():
		_canvas.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.0, 0.0, 0.0, 0.85))
		MenuType.write_centered(_canvas, MenuType.TEXT, ROTATE_TEXT, SCREEN * 0.5, 14, MenuType.PAPER)
		return
	var accent: Color = ConceptLook.current().accent
	_paint_stick(accent)
	for button: Array in BUTTONS:
		if _shown(button[0]):
			_paint_button(button[0], button[1], button[2], accent)


func _paint_stick(accent: Color) -> void:
	var active: bool = STICK_FINGER in _fingers.values()
	_canvas.draw_circle(_stick_origin, STICK_RADIUS, Color(FILL, FILL.a * (1.0 if active else 0.6)))
	_canvas.draw_arc(_stick_origin, STICK_RADIUS, 0.0, TAU, 40, Color(RING, RING.a * (1.0 if active else 0.6)), 1.0)
	_canvas.draw_circle(_stick_origin + _stick_vector, STICK_RADIUS * 0.42, Color(accent, 0.55) if active else Color(RING, 0.3))


func _paint_button(action: StringName, center: Vector2, radius: float, accent: Color) -> void:
	var down: bool = _held.get(action, false)
	_canvas.draw_circle(center, radius, Color(accent, 0.5) if down else FILL)
	_canvas.draw_arc(center, radius, 0.0, TAU, 32, RING, 1.0)
	if action == &"pause":
		for i in 3:
			_canvas.draw_rect(Rect2(center + Vector2(-5.0, -4.0 + i * 3.5), Vector2(10.0, 1.4)), LABEL)
		return
	var text: String = InputLabel.TOUCH_NAMES.get(action, "")
	MenuType.write_centered(_canvas, MenuType.TEXT, text, center + Vector2(0.0, LABEL_SIZE * 0.36), LABEL_SIZE + (2 if radius > 22.0 else 0), LABEL)
