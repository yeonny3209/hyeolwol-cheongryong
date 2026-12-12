class_name OptionRow
extends Control
## 설정 화면의 한 줄: 왼쪽에 이름, 오른쪽에 값. 세 가지 모양이 있다.
## 값 고르기(좌우 키로 바꾸고 확인 키는 다음 값), 막대(0~최댓값), 단추(확인 키나 누르기로 activated).
## 위아래 이동은 방향키에 더해 상호작용(W)과 아래(S) 키로도 한다.

signal changed(index: int)
signal activated
signal back

enum Kind { VALUES, BAR, BUTTON }

const HEIGHT: float = 22.0
const TEXT_SIZE: int = 11
const PAD: float = 10.0
const ARROW_GAP: float = 9.0
const BAR_WIDTH: float = 110.0
const FOCUS_FILL: Color = Color(1.0, 1.0, 1.0, 0.07)

var kind: Kind = Kind.VALUES
var label: String = ""
var values: PackedStringArray = []
var bar_max: int = 0
var index: int = 0
var hint: String = ""
## 단추 모양일 때 오른쪽에 보여 줄 글
var value_text: String = ""
var accent: Color = Color.WHITE


static func make_values(new_label: String, new_values: PackedStringArray, start: int, new_hint: String) -> OptionRow:
	var row := OptionRow.new()
	row.label = new_label
	row.values = new_values
	row.index = start
	row.hint = new_hint
	return row


static func make_bar(new_label: String, maximum: int, start: int, new_hint: String) -> OptionRow:
	var row := OptionRow.new()
	row.kind = Kind.BAR
	row.label = new_label
	row.bar_max = maximum
	row.index = start
	row.hint = new_hint
	return row


static func make_button(new_label: String, text: String, new_hint: String) -> OptionRow:
	var row := OptionRow.new()
	row.kind = Kind.BUTTON
	row.label = new_label
	row.value_text = text
	row.hint = new_hint
	return row


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0.0, HEIGHT)
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		back.emit()
	elif event.is_action_pressed(&"interact"):
		_move_focus(SIDE_TOP)
	elif event.is_action_pressed(&"move_down"):
		_move_focus(SIDE_BOTTOM)
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		_sideways(-1)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		_sideways(1)
	elif event.is_action_pressed(&"ui_accept"):
		_press()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_click((event as InputEventMouseButton).position)
	else:
		return
	accept_event()


func _move_focus(side: Side) -> void:
	var next: Control = find_valid_focus_neighbor(side)
	if next != null:
		next.grab_focus()
		Sfx.play(&"ui_move")


## 값이 있는 줄은 값을 바꾸고, 단추 줄은 옆 칸으로 초점을 옮긴다 (키 목록은 두 칸으로 놓인다)
func _sideways(direction: int) -> void:
	if kind == Kind.BUTTON:
		_move_focus(SIDE_RIGHT if direction > 0 else SIDE_LEFT)
	else:
		_step(direction, false)


func _press() -> void:
	if kind == Kind.BUTTON:
		Sfx.play(&"ui_ok")
		activated.emit()
	else:
		_step(1, true)


func _click(at: Vector2) -> void:
	grab_focus()
	if kind == Kind.BAR and at.x >= size.x - PAD - BAR_WIDTH:
		_set_index(roundi((at.x - (size.x - PAD - BAR_WIDTH)) / BAR_WIDTH * bar_max))
	else:
		_press()


func _count() -> int:
	return bar_max + 1 if kind == Kind.BAR else values.size()


func _step(direction: int, wrap: bool) -> void:
	if kind == Kind.BUTTON:
		return
	var next: int = index + direction
	next = posmod(next, _count()) if wrap else clampi(next, 0, _count() - 1)
	_set_index(next)


func _set_index(value: int) -> void:
	value = clampi(value, 0, _count() - 1)
	if value == index:
		return
	index = value
	Sfx.play(&"ui_move")
	changed.emit(index)
	queue_redraw()


func _draw() -> void:
	var focused: bool = has_focus()
	if focused:
		draw_rect(Rect2(Vector2.ZERO, size), FOCUS_FILL)
		draw_rect(Rect2(Vector2.ZERO, Vector2(2.0, size.y)), accent)
	var baseline: float = size.y * 0.5 + TEXT_SIZE * 0.36
	MenuType.write(self, MenuType.TEXT, label, Vector2(PAD, baseline), TEXT_SIZE, MenuType.PAPER if focused else MenuType.SOFT)
	match kind:
		Kind.BAR:
			_draw_bar(baseline, focused)
		Kind.BUTTON:
			_draw_right(value_text, baseline, focused)
		_:
			_draw_choice(baseline, focused)


func _draw_right(text: String, baseline: float, focused: bool) -> void:
	var width: float = MenuType.width(MenuType.TEXT, text, TEXT_SIZE)
	MenuType.write(self, MenuType.TEXT, text, Vector2(size.x - PAD - width, baseline), TEXT_SIZE, accent if focused else MenuType.PAPER)


func _draw_choice(baseline: float, focused: bool) -> void:
	var text: String = values[index] if index < values.size() else ""
	var width: float = MenuType.width(MenuType.TEXT, text, TEXT_SIZE)
	var right: float = size.x - PAD - ARROW_GAP
	MenuType.write(self, MenuType.TEXT, text, Vector2(right - width, baseline), TEXT_SIZE, MenuType.PAPER)
	if focused:
		_arrow(Vector2(right - width - ARROW_GAP + 2.0, size.y * 0.5), -1.0)
		_arrow(Vector2(size.x - PAD - 2.0, size.y * 0.5), 1.0)


func _draw_bar(baseline: float, focused: bool) -> void:
	var left: float = size.x - PAD - BAR_WIDTH
	var step: float = BAR_WIDTH / bar_max
	for i in bar_max:
		var lit: bool = i < index
		draw_rect(Rect2(left + i * step, size.y * 0.5 - 3.0, step - 2.0, 6.0), (accent if focused else MenuType.PAPER) if lit else Color(MenuType.SOFT, 0.25))
	var number: String = str(index)
	MenuType.write(self, MenuType.TEXT, number, Vector2(left - 8.0 - MenuType.width(MenuType.TEXT, number, TEXT_SIZE), baseline), TEXT_SIZE, MenuType.PAPER)


func _arrow(tip: Vector2, direction: float) -> void:
	var back_x: float = tip.x - direction * 4.0
	draw_colored_polygon(PackedVector2Array([tip, Vector2(back_x, tip.y - 4.0), Vector2(back_x, tip.y + 4.0)]), accent)
