class_name MarkComponent
extends Node2D
## 적에게 붙는 표식(혈월). 개수와 최대치는 적 쪽에서 관리한다. (GDD 11.2)
## 효과가 없는 상태이므로 개수만큼 머리 위에 붉은 달을 띄워 보여 준다. (GDD 10장)

const BASE_SLOTS: int = 5
const PIP_RADIUS: float = 3.2
const PIP_GAP: float = 9.0
## 가운데가 높은 활 모양으로 늘어놓는 정도(px)
const ARC_DROP: float = 4.5
const POP_SCALE: float = 1.9
const POP_TIME: float = 0.22
const PULSE_SPEED: float = 7.0
const GLOW_RADIUS: float = 11.0

const MOON_COLOR: Color = Color(0.96, 0.09, 0.13)
const MOON_LIT: Color = Color(1.0, 0.80, 0.68)
const MOON_NEW: Color = Color(1.0, 0.97, 0.94)
const BACK_COLOR: Color = Color(0.05, 0.0, 0.02, 0.85)
const EMPTY_COLOR: Color = Color(0.62, 0.12, 0.17, 0.55)
const GLOW_COLOR: Color = Color(1.0, 0.10, 0.12, 0.75)

var count: int = 0

var _cap: int = BASE_SLOTS
var _clock: float = 0.0
## 칸마다 막 새겨진 정도 (1에서 0으로 식는다)
var _fresh: PackedFloat32Array = PackedFloat32Array()
var _glow: Node2D
var _batch: ShapeBatch = ShapeBatch.new()


func _ready() -> void:
	material = FxKit.unshaded()
	_glow = Node2D.new()
	_glow.material = FxKit.additive()
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


## 최대치(cap)를 넘는 부여는 버린다. 실제로 늘어난 개수를 돌려준다.
func add(amount: int, cap: int) -> int:
	_cap = cap
	var added: int = clampi(amount, 0, maxi(cap - count, 0))
	if added > 0:
		_light_up(count, count + added)
		count += added
		_refresh()
	return added


## 표식을 터뜨린다. 한 번의 호출은 신호 한 번이다. (여러 개가 터져도 Q 초기화는 1회)
func consume(amount: int) -> int:
	var used: int = mini(amount, count)
	if used <= 0:
		return 0
	count -= used
	_refresh()
	GameState.mark_consumed.emit(get_parent(), used)
	return used


func consume_all() -> int:
	return consume(count)


## 각성이 끝나 최대치가 줄었을 때 초과분을 자른다. 터뜨림이 아니므로 신호는 없다.
func clamp_to(cap: int) -> void:
	_cap = cap
	count = mini(count, cap)
	_refresh()


## 터뜨리지 않고 지운다. 신호가 없으므로 추가 피해도 Q 초기화도 없다.
func clear() -> void:
	count = 0
	_refresh()


func _refresh() -> void:
	queue_redraw()
	_glow.queue_redraw()


## 방금 터진 used개가 떠 있던 자리 (월드 좌표). 깨지는 연출이 여기서 나온다.
func burst_points(used: int) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for i in used:
		points.append(to_global(_slot_at(count + i, count + used)))
	return points


func _slots(filled: int) -> int:
	return maxi(maxi(BASE_SLOTS, _cap), filled)


func _slot_at(index: int, filled: int) -> Vector2:
	var middle: float = (_slots(filled) - 1) * 0.5
	var t: float = (index - middle) / maxf(middle, 1.0)
	return Vector2((index - middle) * PIP_GAP, t * t * ARC_DROP)


func _light_up(from: int, to: int) -> void:
	if _fresh.size() < to:
		_fresh.resize(to)
	for i in range(from, to):
		_fresh[i] = 1.0


func _process(delta: float) -> void:
	if count <= 0 and not _glow.visible:
		return
	_clock += delta
	var is_popping: bool = false
	for i in _fresh.size():
		is_popping = is_popping or _fresh[i] > 0.0
		_fresh[i] = maxf(_fresh[i] - delta / POP_TIME, 0.0)
	_glow.visible = count > 0
	# 막 새겨졌거나 가득 차 숨 쉴 때만 모양이 변한다
	if is_popping or _is_full():
		_refresh()


func _is_full() -> bool:
	return count >= _cap


func _draw() -> void:
	if count <= 0:
		return
	_batch.clear()
	for i in _slots(count):
		var at: Vector2 = _slot_at(i, count)
		if i < count:
			_draw_moon(at, _fresh[i] if i < _fresh.size() else 0.0)
		else:
			_batch.disc(at, 1.9, BACK_COLOR)
			_batch.disc(at, 1.1, EMPTY_COLOR)
	_batch.draw(self)


## 어두운 테두리를 두른 붉은 달. 왼쪽 위로 빛이 걸려 작은 크기에서도 둥글게 보인다.
func _draw_moon(at: Vector2, fresh: float) -> void:
	var size: float = PIP_RADIUS * lerpf(1.0, POP_SCALE, fresh * fresh)
	_batch.disc(at, size + 1.3, BACK_COLOR, 14)
	_batch.disc(at, size, MOON_LIT.lerp(MOON_NEW, fresh), 14)
	_batch.disc(at + Vector2(0.9, 0.8) * (1.0 - fresh), size * 0.82, MOON_COLOR.lerp(MOON_NEW, minf(fresh * 1.5, 1.0)), 14)


## 가득 차면 함께 숨 쉬듯 밝아져 지금 터뜨리면 된다고 알린다.
func _draw_glow() -> void:
	for i in count:
		var fresh: float = _fresh[i] if i < _fresh.size() else 0.0
		var pulse: float = 0.5 + 0.5 * sin(_clock * PULSE_SPEED - i * 0.5) if _is_full() else 0.0
		var tint: Color = GLOW_COLOR
		tint.a *= 0.6 + 0.5 * pulse + fresh
		FxKit.draw_glow(_glow, _slot_at(i, count), GLOW_RADIUS * (1.0 + 0.35 * pulse + fresh * 0.8), tint)
