class_name SettingsPage
extends VBoxContainer
## 설정 화면 (GDD 13장 접근성: 피해 감소, 화면 흔들림 끄기, 색 대비, 창 모드). 바꾸는 즉시 적용하고 저장한다.

signal back

const LEVELS: PackedStringArray = ["끄기", "약하게", "보통"]
const SWITCH: PackedStringArray = ["끄기", "켜기"]
const WINDOW: PackedStringArray = ["창", "전체 화면"]
const TOUCH: PackedStringArray = ["자동", "켜기", "끄기"]
const TEXT_SPEED: PackedStringArray = ["느리게", "보통", "빠르게", "바로"]
const ROW_GAP: int = 2

var _rows: Array[OptionRow] = []


func _ready() -> void:
	add_theme_constant_override(&"separation", ROW_GAP)
	_add(OptionRow.make_bar("음악 크기", Settings.VOLUME_MAX, Settings.music, "배경 음악의 크기."), _set_music)
	_add(OptionRow.make_bar("효과음 크기", Settings.VOLUME_MAX, Settings.volume, "모든 효과음의 크기."), _set_volume)
	_add(OptionRow.make_values("대사 속도", TEXT_SPEED, Settings.text_speed, "대화 글자가 찍히는 빠르기. 바로를 고르면 한 번에 다 보인다."), _set_text_speed)
	_add(OptionRow.make_values("화면 흔들림", LEVELS, Settings.shake, "타격과 폭발 때 화면이 흔들리는 정도. 어지러우면 끈다."), _set_shake)
	_add(OptionRow.make_values("번쩍임", LEVELS, Settings.flash, "강한 공격 때 화면이 번쩍이는 정도. 눈이 부시면 줄인다."), _set_flash)
	_add(OptionRow.make_values("피해 감소", SWITCH, int(Settings.assist), "받는 피해가 절반이 된다. 체력 1칸 피해를 두 번 맞아야 1칸이 준다."), _set_assist)
	_add(OptionRow.make_values("배경 어둡게", SWITCH, int(Settings.contrast), "배경을 어둡게 덮어 발판과 적, 공격을 또렷하게 본다 (색 대비)."), _set_contrast)
	if Settings.can_fullscreen():
		_add(OptionRow.make_values("화면", WINDOW, int(Settings.fullscreen), "창으로 할지 화면을 가득 채울지."), _set_window)
	_add(OptionRow.make_values("터치 버튼", TOUCH, Settings.touch, "휴대폰과 태블릿의 화면 버튼. 자동이면 터치 화면에서만 나온다."), _set_touch)


func _add(row: OptionRow, setter: Callable) -> void:
	row.accent = ConceptLook.current().accent
	row.changed.connect(setter)
	row.changed.connect(_saved.unbind(1))
	row.back.connect(back.emit)
	add_child(row)
	_rows.append(row)


func focus_first() -> void:
	_rows[0].grab_focus()


## 초점이 있는 줄의 설명. 없으면 빈 글이다.
func current_hint() -> String:
	for row in _rows:
		if row.has_focus():
			return row.hint
	return ""


func _saved() -> void:
	Settings.apply()
	Settings.save_file()


func _set_volume(value: int) -> void:
	Settings.volume = value


func _set_music(value: int) -> void:
	Settings.music = value


func _set_text_speed(value: int) -> void:
	Settings.text_speed = value


func _set_shake(value: int) -> void:
	Settings.shake = value


func _set_flash(value: int) -> void:
	Settings.flash = value


func _set_assist(value: int) -> void:
	Settings.assist = value == 1


func _set_contrast(value: int) -> void:
	Settings.contrast = value == 1


func _set_window(value: int) -> void:
	Settings.fullscreen = value == 1


func _set_touch(value: int) -> void:
	Settings.touch = value as Settings.Touch
