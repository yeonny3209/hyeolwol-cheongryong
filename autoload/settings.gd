extends Node
## 설정 (GDD 13장 출시 전 점검: 피해 감소, 화면 흔들림 끄기, 색 대비, 해상도와 창 모드)과 키 재설정 (GDD 4장).
## user://settings.cfg 한 파일에 두고 게임을 켤 때 적용한다. 패드 버튼은 바꾸지 않는다 (패드 재설정은 Steam Input이 맡는다).

signal changed

const WINDOW_TITLE: String = "월하단풍"
const FILE: String = "settings.cfg"
const TUNING: Tuning = preload("res://data/tuning.tres")
const VOLUME_MAX: int = 10
## 흔들림과 번쩍임 단계: 끄기, 약하게, 보통
const LEVEL_SCALES: Array[float] = [0.0, 0.5, 1.0]
const LEVEL_MAX: int = 2
## 터치 버튼: 자동(터치 화면이면 켬), 켜기, 끄기
enum Touch { AUTO, ON, OFF }
enum CombatDebugMode { OFF, SHAPES, TIMING, DAMAGE, ALL }
## 대사 한 글자가 찍히는 시간: 느리게, 보통, 빠르게, 바로
const TEXT_SPEEDS: Array[float] = [0.05, 0.03, 0.016, 0.0]
const TEXT_SPEED_NORMAL: int = 1
## 키 재설정 목록. 이 순서로 화면에 나온다. 일시정지는 메뉴로 돌아올 길이라 바꾸지 않는다.
const REBINDABLE: Array[StringName] = [
	&"move_left", &"move_right", &"interact", &"move_down", &"jump", &"dash", &"attack", &"guard",
	&"skill_q", &"skill_f", &"skill_g", &"skill_shift", &"skill_r", &"transform",
]
## 그 컨셉이 쓰지 않는 키는 목록에서 숨긴다 (GDD 4장)
const UNUSED: Dictionary = {&"hyeolwol": [&"transform"], &"cheongryong": []}
const KEY_PREFIX: String = "key:"
const MOUSE_PREFIX: String = "mouse:"

## 저장 폴더. 시험에서는 사용자의 설정을 건드리지 않도록 바꾼다.
var directory: String = "user://"
var volume: int = 8
var music: int = 7
var text_speed: int = TEXT_SPEED_NORMAL
var shake: int = LEVEL_MAX
var rumble: int = 1
var flash: int = LEVEL_MAX
var assist: bool = false
var contrast: bool = false
var fullscreen: bool = false
var touch: Touch = Touch.AUTO
var combat_debug: CombatDebugMode = CombatDebugMode.OFF

## 프로젝트에 정해 둔 키보드·마우스 입력. 기본값으로 되돌릴 때 쓴다.
var _defaults: Dictionary = {}


func _ready() -> void:
	for action in REBINDABLE:
		_defaults[action] = _desk_events(action)
	load_file()
	_fit_screen()
	# 창과 브라우저 탭의 제목. 프로젝트 이름(config/name)은 저장 폴더 이름이라 바꾸면 기존 세이브를 잃으므로 그대로 둔다.
	get_window().set_title.call_deferred(WINDOW_TITLE)


## 기기에 맞는 화면 배율을 고르고, 폰이면 세로로 들었을 때의 안내를 붙인다
func _fit_screen() -> void:
	get_window().content_scale_stretch = screen_stretch(is_handheld())
	if is_handheld():
		add_child(PortraitHint.new())


# --- 값 ---

## 피해 감소를 켜면 받는 피해에 곱하는 배율
func damage_scale() -> float:
	return TUNING.ASSIST_DAMAGE_SCALE if assist else 1.0


## 1 HP 미만의 피해는 다음 피격으로 넘긴다.
## 돌려주는 값: x = 이번에 깎을 체력, y = 다음으로 넘길 몫
static func split_damage(damage: float, scale: float, carry: float) -> Vector2:
	var total: float = carry + damage * scale
	var lost: float = floorf(total + 0.0001)
	return Vector2(lost, maxf(0.0, total - lost))


func shake_scale() -> float:
	return LEVEL_SCALES[clampi(shake, 0, LEVEL_MAX)]


func flash_scale() -> float:
	return LEVEL_SCALES[clampi(flash, 0, LEVEL_MAX)]


## 터치 버튼을 보여 줄지. 자동이면 터치 화면이 있는 기기에서만 켠다.
func touch_enabled() -> bool:
	match touch:
		Touch.ON:
			return true
		Touch.OFF:
			return false
	return DisplayServer.is_touchscreen_available()


## 손에 드는 터치 기기(웹 브라우저나 모바일 앱)인지
func is_handheld() -> bool:
	return (OS.has_feature("web") or OS.has_feature("mobile")) and DisplayServer.is_touchscreen_available()


## 컴퓨터에서는 도트가 고르게 보이도록 정수 배율로만 키운다. 폰처럼 작은 화면에서는 남는 여백이 너무 커서
## 소수 배율로 화면에 꽉 차게 키운다. 도트 굵기가 조금 고르지 않은 대신 훨씬 크게 보인다.
func screen_stretch(handheld: bool) -> Window.ContentScaleStretch:
	return Window.CONTENT_SCALE_STRETCH_FRACTIONAL if handheld else Window.CONTENT_SCALE_STRETCH_INTEGER


## 창 모드는 데스크톱과 웹에서만 바꿀 수 있다
func can_fullscreen() -> bool:
	return not OS.has_feature("mobile")


## 대사 한 글자가 찍히는 시간(초). 0이면 한 번에 다 보인다.
func char_time() -> float:
	return TEXT_SPEEDS[clampi(text_speed, 0, TEXT_SPEEDS.size() - 1)]


# --- 적용과 저장 ---

## 효과음 버스만 여기서 맞춘다. 음악 버스는 대화 중에 줄이는 일까지 Music이 맡는다.
func apply() -> void:
	AudioBuses.ensure()
	AudioBuses.set_level(AudioBuses.SFX, volume, VOLUME_MAX)
	GameState.shake_scale = shake_scale()
	GameState.flash_scale = flash_scale()
	_apply_window()
	changed.emit()


func _apply_window() -> void:
	if not can_fullscreen() or DisplayServer.get_name() == "headless":
		return
	var want: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


func save_file() -> void:
	var file := ConfigFile.new()
	for key in ["volume", "music", "text_speed", "shake", "rumble", "flash", "assist", "contrast", "fullscreen", "touch", "combat_debug"]:
		file.set_value("settings", key, get(key))
	for action in REBINDABLE:
		var bound: String = _encode(key_of(action))
		if bound != _encode(_first(_defaults[action])):
			file.set_value("keys", String(action), bound)
	file.save(directory.path_join(FILE))


func load_file() -> void:
	var file := ConfigFile.new()
	if file.load(directory.path_join(FILE)) == OK:
		volume = clampi(int(file.get_value("settings", "volume", volume)), 0, VOLUME_MAX)
		music = clampi(int(file.get_value("settings", "music", music)), 0, VOLUME_MAX)
		text_speed = clampi(int(file.get_value("settings", "text_speed", text_speed)), 0, TEXT_SPEEDS.size() - 1)
		shake = clampi(int(file.get_value("settings", "shake", shake)), 0, LEVEL_MAX)
		rumble = clampi(int(file.get_value("settings", "rumble", 1)), 0, LEVEL_MAX)
		flash = clampi(int(file.get_value("settings", "flash", flash)), 0, LEVEL_MAX)
		assist = file.get_value("settings", "assist", assist) == true
		contrast = file.get_value("settings", "contrast", contrast) == true
		fullscreen = file.get_value("settings", "fullscreen", fullscreen) == true
		touch = clampi(int(file.get_value("settings", "touch", touch)), 0, Touch.OFF) as Touch
		combat_debug = clampi(int(file.get_value("settings", "combat_debug", 0)), 0, CombatDebugMode.ALL) as CombatDebugMode
		for action in REBINDABLE:
			var event: InputEvent = _decode(str(file.get_value("keys", String(action), "")))
			if event != null:
				_bind(action, event)
	apply()


# --- 키 재설정 ---

## 그 컨셉의 키 목록
func rebindable_for(concept: StringName) -> Array[StringName]:
	var hidden: Array = UNUSED.get(concept, [])
	var out: Array[StringName] = []
	for action in REBINDABLE:
		if not action in hidden:
			out.append(action)
	return out


## 그 액션의 키보드나 마우스 입력 하나
func key_of(action: StringName) -> InputEvent:
	return _first(_desk_events(action))


## 새 키를 묶는다. 다른 액션이 그 키를 쓰고 있었으면 서로 맞바꾼다.
func rebind(action: StringName, event: InputEvent) -> void:
	var old: InputEvent = key_of(action)
	for other in REBINDABLE:
		if other != action and _same(key_of(other), event):
			_bind(other, old)
	_bind(action, event)
	save_file()
	changed.emit()


func reset_keys() -> void:
	for action in REBINDABLE:
		_clear_desk(action)
		for event: InputEvent in _defaults[action]:
			InputMap.action_add_event(action, event)
	save_file()
	changed.emit()


## 재설정에 받을 수 있는 입력인가: 키보드 키나 마우스 단추. 일시정지 키는 받지 않는다.
static func accepts(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key := event as InputEventKey
		return key.pressed and not key.echo and not event.is_action(&"pause")
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		return mouse.pressed and mouse.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]
	return false


func _bind(action: StringName, event: InputEvent) -> void:
	if event == null:
		return
	_clear_desk(action)
	InputMap.action_add_event(action, _clean(event))


func _clear_desk(action: StringName) -> void:
	for event in _desk_events(action):
		InputMap.action_erase_event(action, event)


func _desk_events(action: StringName) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	if not InputMap.has_action(action):
		return out
	for event in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			out.append(event)
	return out


static func _first(events: Array) -> InputEvent:
	return events[0] if not events.is_empty() else null


## 눌린 순간의 정보(눌림, 위치)를 떼어 낸 깨끗한 입력
static func _clean(event: InputEvent) -> InputEvent:
	return _decode(_encode(event))


static func _same(a: InputEvent, b: InputEvent) -> bool:
	return a != null and b != null and _encode(a) == _encode(b)


static func _encode(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		return KEY_PREFIX + str(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	if event is InputEventMouseButton:
		return MOUSE_PREFIX + str((event as InputEventMouseButton).button_index)
	return ""


static func _decode(text: String) -> InputEvent:
	if text.begins_with(KEY_PREFIX):
		var key := InputEventKey.new()
		key.physical_keycode = int(text.trim_prefix(KEY_PREFIX)) as Key
		return key
	if text.begins_with(MOUSE_PREFIX):
		var mouse := InputEventMouseButton.new()
		mouse.button_index = int(text.trim_prefix(MOUSE_PREFIX)) as MouseButton
		return mouse
	return null
