class_name DragonQi
extends Node
## 패시브 '용의 기운'. (GDD 8.2) 스킬을 쓸 때마다 청기를 쌓고, 가득 찬 채로 쓰면 쿨타임을 되돌리며 용의 기운을 준다.
## skill_used 신호만 듣는다. 스킬은 이 패시브를 부르지 않는다. (GDD 11.2)

## 초기화가 터졌다. gained는 용의 기운이 늘었는지 (용 상태이거나 이미 가득이면 늘지 않는다)
signal reset_fired(gained: bool)
signal form_started
signal form_ended

var qi: int = 0

var _gauge: CheonggiGauge
var _tuning: Tuning
## 초기화 대상 스킬. R은 들어 있지 않다.
var _resettable: Array[StringName]
var _form_left: float = 0.0


func setup(gauge: CheonggiGauge, tuning: Tuning, resettable: Array[StringName]) -> void:
	_gauge = gauge
	_tuning = tuning
	_resettable = resettable
	GameState.skill_used.connect(_on_skill_used)


func is_dragon() -> bool:
	return _form_left > 0.0


func form_left() -> float:
	return _form_left


func can_transform() -> bool:
	return not is_dragon() and qi >= _tuning.CR_DRAGON_QI_NEEDED


func start_form() -> void:
	_form_left = _tuning.CR_DRAGON_FORM_TIME
	form_started.emit()


func tick(delta: float) -> void:
	if not is_dragon():
		return
	_form_left -= delta
	if _form_left <= 0.0:
		_end_form()


## 용 상태에서 죽으면 용의 기운도 사라진다. 변신하기 전이라면 모은 기운은 남는다.
func on_died() -> void:
	if is_dragon():
		_end_form()


## 용의 기운은 0으로 돌아가고 청기는 그대로 남아 자연히 줄어든다.
func _end_form() -> void:
	_form_left = 0.0
	qi = 0
	form_ended.emit()


func _on_skill_used(_skill_id: StringName) -> void:
	if _gauge.is_full():
		_fire_reset()
	else:
		_gauge.gain(1)


## R로 써도 초기화는 터지지만 R 자신은 되돌리지 않는다. 초기화를 일으킨 스킬의 적립은 없다.
func _fire_reset() -> void:
	_gauge.clear()
	for skill_id in _resettable:
		GameState.cooldown_reset.emit(skill_id)
	var gained: bool = not is_dragon() and qi < _tuning.CR_DRAGON_QI_NEEDED
	if gained:
		qi += 1
	reset_fired.emit(gained)
