class_name InputLabel
extends RefCounted
## InputMap 액션에 지금 묶인 키나 패드 버튼의 이름. 키를 다시 정해도 화면의 안내가 따라온다.
## 패드 아이콘 그림이 생기기 전까지 글자로 보여 준다. (GDD 4장: 패드 아이콘 자동 전환)

const PAD_BUTTONS: Dictionary = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
}
const PAD_AXES: Dictionary = {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"}
const MOUSE_BUTTONS: Dictionary = {
	MOUSE_BUTTON_LEFT: "좌클릭", MOUSE_BUTTON_RIGHT: "우클릭", MOUSE_BUTTON_MIDDLE: "휠 클릭",
	MOUSE_BUTTON_XBUTTON1: "마우스 4", MOUSE_BUTTON_XBUTTON2: "마우스 5",
}


## 휴대폰 화면 버튼에 적힌 이름 (TouchControls와 같다)
const TOUCH_NAMES: Dictionary = {
	&"move_left": "막대 왼쪽", &"move_right": "막대 오른쪽", &"interact": "막대 위", &"move_down": "막대 아래",
	&"jump": "점프", &"attack": "공격", &"guard": "막기", &"dash": "대시", &"skill_q": "Q", &"skill_f": "F",
	&"skill_g": "G", &"skill_shift": "Shift", &"skill_r": "R", &"transform": "T", &"pause": "메뉴",
}


static func of(action: StringName) -> String:
	if InputRouter.using_touch and TOUCH_NAMES.has(action):
		return TOUCH_NAMES[action]
	for event in InputMap.action_get_events(action):
		var text: String = _pad_name(event) if InputRouter.using_pad else desk(event)
		if text != "":
			return text
	return ""


## 키보드 키나 마우스 단추의 이름. 키 재설정 화면도 이 이름을 쓴다.
static func desk(event: InputEvent) -> String:
	if event is InputEventMouseButton:
		return MOUSE_BUTTONS.get((event as InputEventMouseButton).button_index, "")
	if not event is InputEventKey:
		return ""
	var key := event as InputEventKey
	return OS.get_keycode_string(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)


static func _pad_name(event: InputEvent) -> String:
	if event is InputEventJoypadButton:
		return PAD_BUTTONS.get((event as InputEventJoypadButton).button_index, "")
	if event is InputEventJoypadMotion:
		return PAD_AXES.get((event as InputEventJoypadMotion).axis, "")
	return ""
