extends Node
## 마지막으로 쓴 장치를 기억한다. 커서 조준은 마우스와 패드의 규칙이 달라서 필요하다. (GDD 4장)
## 장치를 구분하는 곳은 여기 한 곳뿐이고, 나머지 코드는 InputMap 액션만 본다.

## 스틱이 가만히 있어도 들어오는 미세한 떨림은 무시한다.
const STICK_NOISE: float = 0.3
## 책상 떨림 같은 작은 마우스 움직임으로 패드 조준이 풀리지 않게 한다. (px)
const MOUSE_NOISE: float = 2.0

var using_pad: bool = false
## 화면 버튼으로 하는 중인가 (휴대폰 웹). 커서가 없으므로 조준은 패드처럼 바라보는 방향을 쓴다.
var using_touch: bool = false


## 커서 대신 바라보는 방향(과 스틱)으로 조준하는가
func aims_forward() -> bool:
	return using_pad or using_touch


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		using_touch = true
		using_pad = false
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		# 화면을 누르면 함께 오는 흉내 마우스는 장치를 바꾸지 않는다
		return
	elif event is InputEventJoypadButton:
		using_touch = false
		using_pad = true
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > STICK_NOISE:
			using_touch = false
			using_pad = true
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length() > MOUSE_NOISE:
			using_pad = false
			using_touch = false
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false
		using_touch = false
