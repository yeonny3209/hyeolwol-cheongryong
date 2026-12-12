class_name KeysPage
extends GridContainer
## 키 재설정 (GDD 4장). 줄을 고르고 확인하면 다음에 누른 키나 마우스 단추를 묶는다. 이미 쓰던 키면 서로 맞바꾼다.
## 이 컨셉이 쓰지 않는 키(혈월의 변신)는 숨긴다. 패드 버튼은 기본 배치를 쓴다.

signal back

const NAMES: Dictionary = {
	&"move_left": "왼쪽", &"move_right": "오른쪽", &"interact": "상호작용 · 위", &"move_down": "아래",
	&"jump": "점프", &"dash": "대시", &"attack": "기본 공격", &"guard": "막기", &"skill_q": "Q 스킬",
	&"skill_f": "F 스킬", &"skill_g": "G 스킬", &"skill_shift": "Shift 스킬", &"skill_r": "R 스킬", &"transform": "변신",
}
const WAITING: String = "새 키를 누른다 · Esc 취소"
const ROW_GAP: int = 0
const COLUMNS: int = 2
const COLUMN_GAP: int = 8

## 이 컨셉이 쓰지 않는 키를 숨긴다. 비어 있으면 모두 보여 준다 (슬롯 화면).
var concept: StringName = &""
var _rows: Dictionary = {}
var _reset: OptionRow
var _waiting: StringName = &""


func _ready() -> void:
	columns = COLUMNS
	add_theme_constant_override(&"v_separation", ROW_GAP)
	add_theme_constant_override(&"h_separation", COLUMN_GAP)
	var accent: Color = ConceptLook.current().accent
	for action in Settings.rebindable_for(concept):
		var row := OptionRow.make_button(_title(action), "", "확인 키를 누른 뒤 새로 쓸 키나 마우스 단추를 누른다.")
		row.accent = accent
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.activated.connect(_listen.bind(action))
		row.back.connect(back.emit)
		add_child(row)
		_rows[action] = row
	_reset = OptionRow.make_button("기본값으로", "되돌리기", "모든 키를 처음 배치로 되돌린다. 패드 버튼은 늘 기본 배치다.")
	_reset.accent = accent
	_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset.activated.connect(_reset_all)
	_reset.back.connect(back.emit)
	add_child(_reset)
	_refresh()


func focus_first() -> void:
	(_rows.values()[0] as OptionRow).grab_focus()


func current_hint() -> String:
	if _waiting != &"":
		return WAITING
	for row: OptionRow in get_children():
		if row.has_focus():
			return row.hint
	return ""


func is_waiting() -> bool:
	return _waiting != &""


## 기다리는 동안에는 모든 입력을 먼저 가로챈다. 메뉴를 움직이는 키도 새 키로 받을 수 있어야 하기 때문이다.
func _input(event: InputEvent) -> void:
	if _waiting == &"" or not event.is_pressed():
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_stop_listening()
		return
	if not Settings.accepts(event):
		return
	get_viewport().set_input_as_handled()
	Settings.rebind(_waiting, event)
	Sfx.play(&"ui_ok")
	_stop_listening()


func _listen(action: StringName) -> void:
	# 확인 키를 누른 그 입력이 곧바로 새 키로 잡히지 않게 한 프레임 뒤부터 받는다
	await get_tree().process_frame
	_waiting = action
	_refresh()


func _stop_listening() -> void:
	var row: OptionRow = _rows.get(_waiting)
	_waiting = &""
	_refresh()
	if row != null:
		row.grab_focus()


func _reset_all() -> void:
	Settings.reset_keys()
	_refresh()


func _refresh() -> void:
	for action: StringName in _rows:
		var row: OptionRow = _rows[action]
		row.value_text = "…" if action == _waiting else InputLabel.desk(Settings.key_of(action))
		row.queue_redraw()


func _title(action: StringName) -> String:
	var base: String = NAMES.get(action, String(action))
	if AbilityText.ENTRIES.has(action) and AbilityText.shown(action):
		return "%s · %s" % [base, AbilityText.name_of(action)]
	return base
