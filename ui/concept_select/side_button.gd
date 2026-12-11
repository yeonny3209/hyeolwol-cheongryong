class_name SideButton
extends Button
## 나란히 놓인 두 그림 가운데 한쪽 전체를 누르는 단추. 비스듬한 경계는 선택 화면이 알려 주는 함수로 가른다.

## 화면의 점을 받아 이쪽에 속하는지 답하는 함수
var owns: Callable


func _init() -> void:
	for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(grab_focus)


## 창 밖에 있는 마우스까지 한쪽으로 치지 않도록 화면 안인지 먼저 본다.
func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point) and owns.call(point)


func set_active(active: bool) -> void:
	focus_mode = Control.FOCUS_ALL if active else Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
