extends Node
## 마지막으로 쓴 장치를 기억한다. 커서 조준은 마우스와 패드의 규칙이 달라서 필요하다. (GDD 4장)
## 장치를 구분하는 곳은 여기 한 곳뿐이고, 나머지 코드는 InputMap 액션만 본다.

## 스틱이 가만히 있어도 들어오는 미세한 떨림은 무시한다.
const STICK_NOISE: float = 0.3
## 책상 떨림 같은 작은 마우스 움직임으로 패드 조준이 풀리지 않게 한다. (px)
const MOUSE_NOISE: float = 2.0

var using_pad: bool = false
var _pad_id: int = -1
var _pending_hit: int = -1
var _last_hit: int = -1
var _pulsing_until: int = 0

## 약한 모터, 강한 모터, 지속시간(초). ScreenFx.Hit 순서. 기본 타격은 짧고 반격은 날카롭다.
const PULSES: Array[Vector3] = [
	Vector3(0.32, 0.10, 0.045), Vector3(0.48, 0.53, 0.090),
	Vector3(0.38, 0.62, 0.080), Vector3(0.90, 0.36, 0.065),
	Vector3(0.55, 0.65, 0.105), Vector3(0.78, 0.92, 0.165),
]
## 화면 버튼으로 하는 중인가 (휴대폰 웹). 커서가 없으므로 조준은 패드처럼 바라보는 방향을 쓴다.
var using_touch: bool = false

var pulses_played := 0
var _generation := 0


func _ready() -> void:
	Input.joy_connection_changed.connect(_connection)


func _connection(device: int, connected: bool) -> void:
	if not connected and device == _pad_id:
		stop_pulse()
		_pad_id = -1
		using_pad = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		stop_pulse()


func stop_pulse() -> void:
	_generation += 1
	if _pad_id >= 0 and _pulsing_until > 0 and Input.get_connected_joypads().has(_pad_id):
		Input.stop_joy_vibration(_pad_id)
	_pulsing_until = 0
	_pending_hit = -1
	_last_hit = -1


## 커서 대신 바라보는 방향(과 스틱)으로 조준하는가
func aims_forward() -> bool:
	return using_pad or using_touch


## 1회 베기에서 여러 적을 맞히거나 표식까지 터져도 대표 충격 하나만 재생한다.
func contact(hit: ScreenFx.Hit) -> void:
	if not using_pad or _pad_id < 0 or Settings.rumble == 0:
		return
	if _pending_hit < 0:
		_play_pulse.call_deferred(_pad_id, _generation)
	_pending_hit = maxi(_pending_hit, hit)


func _play_pulse(device: int, generation: int = -1) -> void:
	if generation >= 0 and generation != _generation:
		return
	var hit := _pending_hit
	_pending_hit = -1
	if hit < 0 or get_tree().paused or not using_pad or _pad_id != device or not Input.get_connected_joypads().has(device):
		return
	var now := Time.get_ticks_msec()
	if Settings.rumble == 0 or (now < _pulsing_until and hit <= _last_hit):
		return
	var strength: float = Settings.LEVEL_SCALES[Settings.rumble]
	var pulse := PULSES[hit]
	_last_hit = hit
	pulses_played += 1
	_pulsing_until = now + roundi(pulse.z * 1000.0)
	Input.start_joy_vibration(device, pulse.x * strength, pulse.y * strength, pulse.z)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		using_touch = true
		using_pad = false
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		# 화면을 누르면 함께 오는 흉내 마우스는 장치를 바꾸지 않는다
		return
	elif event is InputEventJoypadButton:
		_pad_id = event.device
		using_touch = false
		using_pad = true
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > STICK_NOISE:
			_pad_id = event.device
			using_touch = false
			using_pad = true
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length() > MOUSE_NOISE:
			using_pad = false
			using_touch = false
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false
		using_touch = false
