class_name CheonggiOrbs
extends Node2D
## 청기 개수만큼 몸 주위를 도는 기운 구슬. (GDD 10장) 물방울이 꼬리를 끄는 곡옥 모양이다.
## 뒤로 돌아간 구슬은 몸에 가려지고, 일곱 개가 모두 차면 하얗게 빛나며 빨라진다.

const ORBIT: Vector2 = Vector2(25.0, 8.0)
## 용 상태에서는 몸을 감은 용과 겹치지 않게 바깥을 돈다
const ORBIT_DRAGON: Vector2 = Vector2(45.0, 13.0)
const TURN_SPEED: float = 2.1
const TURN_SPEED_FULL: float = 4.6
const REFLOW: float = 9.0
const RADIUS: float = 3.1
const TAIL_STEPS: int = 6
const TAIL_TURN: float = 0.52
const POP_TIME: float = 0.26
const GLOW: float = 10.0
## 유지 시간이 이 비율보다 적게 남으면 깜빡여 곧 줄어듦을 알린다
const WARNING_RATIO: float = 0.28
const Z_BACK: int = 6
const Z_FRONT: int = 9

const BLUE: Color = Color(0.07, 0.50, 0.96)
const JADE: Color = Color(0.22, 0.90, 0.72)
const PALE: Color = Color(0.92, 1.0, 1.0)
const INK: Color = Color(0.0, 0.03, 0.08, 0.9)

var wide: bool = false

var _gauge: CheonggiGauge
var _maximum: int
var _clock: float = 0.0
var _turn: float = 0.0
var _spread: float = 0.0
## 구슬마다의 자리(각도)와 막 생긴 정도 (1에서 0으로 식는다)
var _angles: PackedFloat32Array = PackedFloat32Array()
var _fresh: PackedFloat32Array = PackedFloat32Array()
var _batches: Array[ShapeBatch] = [ShapeBatch.new(), ShapeBatch.new()]
var _layers: Array[Node2D] = []
var _glows: Array[Node2D] = []


static func make(gauge: CheonggiGauge, maximum: int) -> CheonggiOrbs:
	var orbs := CheonggiOrbs.new()
	orbs._gauge = gauge
	orbs._maximum = maximum
	return orbs


func _ready() -> void:
	for i in 2:
		var glow: Node2D = _layer(Z_BACK if i == 0 else Z_FRONT, FxKit.additive())
		glow.draw.connect(_draw_glow.bind(i))
		_glows.append(glow)
		var layer: Node2D = _layer(Z_BACK if i == 0 else Z_FRONT, FxKit.unshaded())
		layer.draw.connect(func() -> void: _batches[i].draw(layer))
		_layers.append(layer)


func _layer(z: int, with_material: Material) -> Node2D:
	var layer := Node2D.new()
	layer.z_index = z
	layer.material = with_material
	add_child(layer)
	return layer


## 떠 있던 구슬을 한꺼번에 거두고 그 자리들(월드 좌표)을 돌려준다. 몸으로 빨려 드는 연출이 여기서 시작한다.
func take_all() -> Array[Vector2]:
	var found: Array[Vector2] = []
	# 같은 물리 틱에 G가 만충을 만들고 Shift가 사용되면 마지막 구슬이 그려지기 전이다.
	for i in _maximum:
		var angle := _angles[i] if i < _angles.size() else _turn + TAU * i / _maximum
		found.append(to_global(_at(angle)))
	_angles.clear()
	_fresh.clear()
	return found


func is_full() -> bool:
	return _gauge.count >= _maximum


func _process(delta: float) -> void:
	_clock += delta
	_turn += delta * (TURN_SPEED_FULL if is_full() else TURN_SPEED)
	_spread = move_toward(_spread, 1.0 if wide else 0.0, delta * 2.5)
	_match_count()
	for i in _angles.size():
		var goal: float = _turn + TAU * i / _angles.size()
		_angles[i] = lerp_angle(_angles[i], goal, 1.0 - exp(-REFLOW * delta))
		_fresh[i] = maxf(_fresh[i] - delta / POP_TIME, 0.0)
	_rebuild()
	for layer: Node2D in _layers + _glows:
		layer.queue_redraw()


## 늘어난 구슬은 앞쪽에서 톡 피어나고, 줄어든 구슬은 물방울이 되어 떨어진다.
func _match_count() -> void:
	while _angles.size() < _gauge.count:
		_angles.append(_turn + TAU * _angles.size() / _gauge.count)
		_fresh.append(1.0)
	while _angles.size() > _gauge.count:
		var last: int = _angles.size() - 1
		FxField.drops(get_parent().get_parent().get_parent(), to_global(_at(_angles[last])), 4, Vector2.UP, 120.0, 70.0, BLUE, 0.5)
		_angles.resize(last)
		_fresh.resize(last)


func _at(angle: float) -> Vector2:
	var orbit: Vector2 = ORBIT.lerp(ORBIT_DRAGON, _spread)
	# 궤도를 살짝 기울여 앞뒤로 도는 것이 읽히게 한다
	return Vector2(cos(angle) * orbit.x, sin(angle) * orbit.y + cos(angle) * 3.5 + sin(_clock * 2.2 + angle) * 1.4)


func _opacity() -> float:
	var left: float = _gauge.hold_ratio()
	if left >= WARNING_RATIO:
		return 1.0
	return 0.70 + 0.28 * sin(_clock * lerpf(18.0, 10.0, left / WARNING_RATIO)) * GameState.flash_scale


func _rebuild() -> void:
	for batch in _batches:
		batch.clear()
	var opacity: float = _opacity()
	if is_full():
		# 일곱 구슬이 연결되면 고리가 닫힌다. 초기화는 이 고리가 사라질 때만 일어난다.
		for half in 2:
			var previous := _at(PI * half)
			var batch := _batches[1 - half]
			for i in range(1, 19):
				var next := _at(PI * (half + i / 18.0))
				batch.limb(previous, next, 2.2, 2.2, Color(INK, 0.72 * opacity))
				batch.limb(previous, next, 1.1, 1.1, Color(PALE, 0.89 * opacity))
				previous = next
	for i in _angles.size():
		_add_orb(_batches[1 if sin(_angles[i]) >= 0.0 else 0], _angles[i], _fresh[i], i, opacity)


func _add_orb(batch: ShapeBatch, angle: float, fresh: float, index: int, opacity: float) -> void:
	var size: float = RADIUS * lerpf(1.0, 1.55, fresh * fresh) * lerpf(0.82, 1.08, sin(angle) * 0.5 + 0.5)
	var tint: Color = BLUE.lerp(JADE, 0.5 + 0.5 * sin(index * 2.4)).lerp(PALE, maxf(fresh * 0.6, _charge() * 0.45))
	var line := PackedVector2Array()
	var widths := PackedFloat32Array()
	var inks := PackedColorArray()
	var fills := PackedColorArray()
	for j in TAIL_STEPS:
		var k: float = float(j) / (TAIL_STEPS - 1)
		var point := _at(angle - k * TAIL_TURN)
		line.append(point * (1.0 + 0.58 * fresh * fresh))
		widths.append(size * 1.9 * (1.0 - k) + 0.3)
		inks.append(Color(INK, INK.a * opacity * (1.0 - k)))
		fills.append(Color(tint.darkened(0.30 * k), opacity * (1.0 - k * 0.7)))
	var outline := PackedFloat32Array()
	for value in widths:
		outline.append(value + 2.2)
	batch.strip(line, outline, inks)
	batch.disc(line[0], size + 1.2, Color(INK, INK.a * opacity), 12)
	batch.strip(line, widths, fills)
	batch.disc(line[0], size, Color(tint, opacity), 12)
	batch.disc(line[0] + Vector2(0.9, 1.0), size * 0.62, Color(tint.darkened(0.22), opacity), 10)
	batch.disc(line[0] + Vector2(-0.9, -1.1), size * 0.34, Color(PALE, opacity), 7)


## 일곱 개가 찼을 때 함께 숨 쉬는 정도
func _charge() -> float:
	return 0.5 + 0.5 * sin(_clock * 9.0) * GameState.flash_scale if is_full() else 0.0


func _draw_glow(layer: int) -> void:
	var opacity: float = _opacity()
	var charge: float = _charge()
	for i in _angles.size():
		if (1 if sin(_angles[i]) >= 0.0 else 0) != layer:
			continue
		var tint := Color(0.10, 0.60, 1.0, (0.42 + 0.35 * charge + 0.7 * _fresh[i]) * opacity)
		var at := _at(_angles[i]) * (1.0 + 0.58 * _fresh[i] * _fresh[i])
		FxKit.draw_glow(_glows[layer], at, GLOW * (1.0 + 0.5 * charge + _fresh[i]), tint)
