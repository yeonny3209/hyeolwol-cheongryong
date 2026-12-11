class_name InputLabel
extends RefCounted
## InputMap 액션에 지금 묶인 키나 패드 버튼의 이름. 키를 다시 정해도 화면의 안내가 따라온다.
## 패드 아이콘 그림이 생기기 전까지 글자로 보여 준다. (GDD 4장: 패드 아이콘 자동 전환)

const PAD_BUTTONS: Dictionary = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
}
const PAD_AXES: Dictionary = {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"}


static func of(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		var text: String = _pad_name(event) if InputRouter.using_pad else _key_name(event)
		if text != "":
			return text
	return ""


static func _key_name(event: InputEvent) -> String:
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
