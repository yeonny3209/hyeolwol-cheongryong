class_name CheonggiGauge
extends RefCounted
## 자신에게 쌓이는 청기의 개수와 남은 시간. (GDD 8.2) 그 자체는 효과가 없고 다른 규칙이 개수를 읽는다.
## 개수가 바뀔 때마다 GameState.cheonggi_changed로 알린다. 구슬과 HUD는 그 신호나 count만 본다.

var count: int = 0

var _maximum: int
var _hold: float
var _decay: float
## 마지막으로 쌓인 순간의 개수와 그 뒤로 흐른 시간. 줄어드는 양은 늘 이 둘에서 다시 계산한다.
var _banked: int = 0
var _idle: float = 0.0


func _init(tuning: Tuning) -> void:
	_maximum = tuning.CR_CHEONGGI_MAX
	_hold = tuning.CR_CHEONGGI_HOLD
	_decay = tuning.CR_CHEONGGI_DECAY


func is_full() -> bool:
	return CheonggiMath.triggers_reset(count, _maximum)


## 쌓일 때마다 유지 시간이 처음부터 다시 흐른다. 최대치를 넘는 몫은 버린다.
func gain(amount: int) -> void:
	_bank(mini(count + amount, _maximum))


func clear() -> void:
	_bank(0)


func tick(delta: float) -> void:
	if count <= 0:
		return
	_idle += delta
	_set_count(CheonggiMath.remaining(_banked, _idle, _hold, _decay))


## 유지 시간이 남은 비율 (1에서 0). 0이면 줄어드는 중이다.
func hold_ratio() -> float:
	return clampf(1.0 - _idle / _hold, 0.0, 1.0) if count > 0 else 0.0


func _bank(value: int) -> void:
	_banked = value
	_idle = 0.0
	_set_count(value)


func _set_count(value: int) -> void:
	if value == count:
		return
	count = value
	GameState.cheonggi_changed.emit(count)
