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
var _row_offset := Vector2.ZERO


func _ready() -> void:
	material = FxKit.unshaded()
	z_index = 11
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
		_fit_above_target()
		Sfx.play(&"mark_set", 1.0 + 0.025 * (count - 1), -4.0)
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
	if count > cap and get_parent() is Enemy:
		# 각성 끝에 떨어지는 두 잎은 표식 소비 신호를 내지 않는다.
		for i in range(cap, count):
			SkillStroke.paint(get_parent().get_parent(), SkillStroke.Motif.FOLD, to_global(_slot_at(i, count)), Vector2.DOWN, 0.30).scale = Vector2(0.28, 0.34)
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
	# 각성 때 기존 다섯 자리가 옆으로 밀리면 남은 표식이 갑자기 바뀌어 보인다.
	# 여섯 번째와 일곱 번째만 양옆에 펼쳐 같은 위치에서 소모·절단되게 한다.
	var middle: float = (BASE_SLOTS - 1) * 0.5
	var offset: float = index - middle
	if index >= BASE_SLOTS:
		var wing: int = index - BASE_SLOTS
		offset = (middle + 1.0 + floorf(wing * 0.5)) * (-1.0 if wing % 2 == 0 else 1.0)
	var t: float = offset / maxf((_slots(filled) - 1) * 0.5, 1.0)
	return Vector2(offset * PIP_GAP, t * t * ARC_DROP) + _row_offset


## 화면 밖의 적을 가장자리로 끌어오지 않고, 보이는 적의 꽃받침만 HUD 아래로 옮긴다.
func _fit_above_target() -> void:
	var at := get_global_transform_with_canvas().origin
	var space := get_viewport_rect()
	var margin := 6.0 + floorf(float(_slots(count)) * 0.5) * PIP_GAP
	var desired := Vector2.ZERO
	if space.grow(4.0).has_point(at + Vector2.DOWN * -position.y):
		desired.x = clampf(at.x, margin, space.end.x - margin) - at.x
		desired.y = maxf(0.0, 34.0 - at.y)
	if desired != _row_offset:
		_row_offset = desired
		_refresh()


func _light_up(from: int, to: int) -> void:
	if _fresh.size() < to:
		_fresh.resize(to)
	for i in range(from, to):
		_fresh[i] = 1.0


func _process(delta: float) -> void:
	if count <= 0 and not _glow.visible:
		return
	_clock += delta
	if count > 0:
		_fit_above_target()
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
	var start := _slot_at(0, count)
	var end := _slot_at(BASE_SLOTS - 1, count)
	var base := _row_offset + Vector2.DOWN * 5.0
	for edge: Vector2 in [start, end]:
		_batch.limb(base, edge + Vector2.DOWN * 5.0, 2.8, 0.8, BACK_COLOR)
		_batch.limb(base, edge + Vector2.DOWN * 4.5, 1.2, 0.4, MOON_LIT)
	for i in _slots(count):
		var at: Vector2 = _slot_at(i, count)
		if i >= BASE_SLOTS:
			var edge := Vector2(signf(at.x) * PIP_RADIUS, -PIP_RADIUS)
			_batch.limb(at, at + edge * 1.7, 4.0, 1.0, BACK_COLOR)
			_batch.limb(at, at + edge * 1.6, 2.8, 0.6, MOON_LIT)
		if i < count:
			var fresh := _fresh[i] if i < _fresh.size() else 0.0
			if fresh > 0.0:
				var source := Vector2.UP * 20.0 - position
				_batch.limb(at, at.lerp(source, fresh), fresh * 3.0, 0.4, Color(MOON_LIT, fresh))
				_batch.limb(at, at.lerp(source, fresh * 0.77), 1.5, 0.6, Color(MOON_COLOR, fresh))
			_draw_moon(at, fresh)
		else:
			_batch.disc(at, 2.8, BACK_COLOR)
			_batch.disc(at, 2.2, EMPTY_COLOR)
			_batch.disc(at, 1.4, BACK_COLOR)
	_batch.draw(self)


## 어두운 테두리를 두른 붉은 달. 왼쪽 위로 빛이 걸려 작은 크기에서도 둥글게 보인다.
func _draw_moon(at: Vector2, fresh: float) -> void:
	var size: float = PIP_RADIUS * lerpf(1.0, POP_SCALE, fresh * fresh)
	_batch.disc(at, size + 1.3, BACK_COLOR, 14)
	_batch.disc(at, size, MOON_LIT.lerp(MOON_NEW, fresh), 14)
	_batch.disc(at + Vector2(0.9, 0.8) * (1.0 - fresh), size * 0.82, MOON_COLOR.lerp(MOON_NEW, minf(fresh * 1.5, 1.0)), 14)
	_batch.limb(at + Vector2(-0.25, 0.66) * size, at + Vector2(0.6, -0.5) * size, 1.2, 0.7, MOON_NEW)


## 가득 차면 함께 숨 쉬듯 밝아져 지금 터뜨리면 된다고 알린다.
func _draw_glow() -> void:
	for i in count:
		var fresh: float = _fresh[i] if i < _fresh.size() else 0.0
		var pulse: float = 0.5 + 0.5 * sin(_clock * PULSE_SPEED - i * 0.5) if _is_full() else 0.0
		var tint: Color = GLOW_COLOR
		tint.a *= 0.6 + 0.5 * pulse + fresh
		FxKit.draw_glow(_glow, _slot_at(i, count), GLOW_RADIUS * (1.0 + 0.35 * pulse + fresh * 0.8), tint)
