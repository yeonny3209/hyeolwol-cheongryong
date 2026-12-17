class_name DebuffCheonggiComponent
extends Node2D
## 적에게 붙는 디버프 청기(청룡). 적 1체당 1개이고 시간 제한이 없다. 개수와 최대치는 적 쪽에서 관리한다. (GDD 8.2, 11.2)
## 효과가 없는 상태이므로 머리 위에 푸른 문양을 띄워 보여 준다. (GDD 10장) 두 물결이 서로 감아 도는 모양이다.

const RADIUS: float = 6.6
const POP_SCALE: float = 2.1
const POP_TIME: float = 0.24
const SPIN_SPEED: float = 2.4
const BOB: float = 1.2
const GLOW_RADIUS: float = 17.0
const WAVE_STEPS: int = 9

const BACK_COLOR: Color = Color(0.0, 0.02, 0.05, 0.88)
const RIM_COLOR: Color = Color(0.55, 0.96, 1.0)
const BLUE: Color = Color(0.10, 0.56, 0.98)
const JADE: Color = Color(0.34, 0.96, 0.70)
const FRESH: Color = Color(0.94, 1.0, 0.99)
const GLOW_COLOR: Color = Color(0.10, 0.58, 1.0, 0.75)

var active: bool = false

var _clock: float = 0.0
## 막 걸린 정도 (1에서 0으로 식는다)
var _fresh: float = 0.0
var _batch: ShapeBatch = ShapeBatch.new()
var _glow: Node2D


func _ready() -> void:
	material = FxKit.unshaded()
	z_index = 11
	visible = false
	_glow = Node2D.new()
	_glow.material = FxKit.additive()
	_glow.draw.connect(_draw_glow)
	_glow.show_behind_parent = true
	add_child(_glow)


## 이미 걸려 있으면 아무 일도 없다. 새로 걸렸으면 true.
func apply() -> bool:
	if active:
		return false
	active = true
	visible = true
	_fresh = 1.0
	return true


## 걸려 있던 것을 터뜨린다. 터졌으면 true. 추가 피해는 파란 기운(AzureQi)이 준다.
func burst() -> bool:
	if not active:
		return false
	clear()
	return true


## 터뜨리지 않고 지운다. (방을 벗어났을 때, 컨셉을 바꿨을 때)
func clear() -> void:
	active = false
	visible = false


func _process(delta: float) -> void:
	if not active:
		return
	_clock += delta
	_fresh = maxf(_fresh - delta / POP_TIME, 0.0)
	queue_redraw()
	_glow.queue_redraw()


func _draw() -> void:
	var size: float = RADIUS * lerpf(1.0, POP_SCALE, _fresh * _fresh)
	var center := Vector2(0.0, sin(_clock * 2.6) * BOB)
	_batch.clear()
	var body := Vector2.UP * 20.0 - position
	for side: float in [-1.0, 1.0]:
		var shoulder := body + Vector2(side * (12.0 + _fresh * 11.0), -9.0)
		var foot := body + Vector2(side * 9.0, 13.0)
		var veil := Color(RIM_COLOR, 0.31 + 0.55 * _fresh)
		_batch.limb(foot, shoulder, 0.3, 2.1 + 1.0 * _fresh, veil)
		_batch.limb(shoulder, center, 1.2, 0.3, veil)
	# 구슬과 구별되는 물방울 꼭지. 색이 보이지 않아도 누가 터뜨릴 대상인지 알 수 있다.
	_batch.limb(center, center + Vector2.UP * (size + 6.0), size * 2.1, 1.0, BACK_COLOR)
	_batch.disc(center, size + 1.6, BACK_COLOR, 18)
	_batch.limb(center, center + Vector2.UP * (size + 4.0), size * 1.9, 0.8, RIM_COLOR.lerp(FRESH, _fresh))
	_batch.disc(center, size, RIM_COLOR.lerp(FRESH, _fresh), 18)
	_batch.disc(center, size - 1.3, BACK_COLOR, 18)
	for i in 2:
		_add_wave(center, size - 1.6, _clock * SPIN_SPEED + PI * i, (BLUE if i == 0 else JADE).lerp(FRESH, _fresh))
	_batch.draw(self)


## 머리가 둥글고 꼬리가 가늘어지는 물결 하나. 둘이 맞물려 돌면 태극처럼 보인다.
func _add_wave(center: Vector2, size: float, turn: float, tint: Color) -> void:
	var line := PackedVector2Array()
	var widths := PackedFloat32Array()
	var tints := PackedColorArray()
	for i in WAVE_STEPS:
		var k: float = float(i) / (WAVE_STEPS - 1)
		line.append(center + Vector2.from_angle(turn - k * 2.7) * size * lerpf(0.50, 0.82, k))
		widths.append(size * 0.72 * (1.0 - k * 0.86))
		tints.append(tint.darkened(0.35 * k))
	_batch.strip(line, widths, tints)
	_batch.disc(line[0], size * 0.37, tint, 10)
	_batch.disc(line[0] + Vector2(-0.6, -0.6), size * 0.13, FRESH, 6)


func _draw_glow() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_clock * 4.2)
	var tint: Color = GLOW_COLOR
	tint.a *= 0.55 + 0.25 * pulse + 0.6 * _fresh
	FxKit.draw_glow(_glow, Vector2.ZERO, GLOW_RADIUS * (1.0 + 0.12 * pulse + 0.8 * _fresh), tint)
